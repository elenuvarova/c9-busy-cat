#!/usr/bin/env python3
"""Plays the exported Busy Cat.app or BusyCat.exe like a booth visitor: real key events, two virtual
gamepads and a virtual second monitor that are plugged in and out (both Windows only). The game runs with --qa
and writes what it is doing to qa.jsonl; every step checks that.

It takes over the screen, the keyboard and the displays, so it refuses to run anywhere but on a
throwaway CI machine (.github/workflows/stand-ins.yml).

Usage: check.py <path to the game> <out dir> <monitor> [scenario ...]
  <monitor> on Windows: the instance id of the virtual display device, switched off; on a Mac: -
"""
import json
import os
import subprocess
import sys
import threading
import time

if os.environ.get("CI") != "true":
    sys.exit("check.py takes over the screen and keyboard: CI machines only")

WIN = sys.platform == "win32"
GAME, OUT, MONITOR = sys.argv[1], sys.argv[2], sys.argv[3]
DATA = os.path.join(os.environ["APPDATA"], "Godot", "app_userdata", "Busy Cat") if WIN else \
    os.path.expanduser("~/Library/Application Support/Godot/app_userdata/Busy Cat")
QA = os.path.join(DATA, "qa.jsonl")
DAY, SCREEN = 1, 5  # OperatorMenu.Item
os.makedirs(OUT, exist_ok=True)
failures = 0
shots = 0


def check(ok, what, detail=""):
    global failures
    print(("PASS " if ok else "FAIL ") + what, detail if detail != "" else "", flush=True)
    failures += not ok
    return ok


# --- keyboard ---------------------------------------------------------------------------------
if WIN:
    import ctypes
    VK = dict(space=0x20, enter=0x0D, esc=0x1B, left=0x25, up=0x26, right=0x27, down=0x28, alt=0x12, f4=0x73, z=0x5A, m=0x4D)

    def key(name, down):
        vk = VK[name]
        flags = (0 if down else 2) | (1 if name in ("left", "up", "right", "down") else 0)
        ctypes.windll.user32.keybd_event(vk, ctypes.windll.user32.MapVirtualKeyW(vk, 0), flags, 0)
else:
    import Quartz
    CODE = dict(space=49, enter=36, esc=53, left=123, right=124, down=125, up=126, cmd=55, q=12, z=6, m=46)

    def key(name, down, flags=0):
        e = Quartz.CGEventCreateKeyboardEvent(None, CODE[name], down)
        Quartz.CGEventSetFlags(e, flags)  # always: Cmd would stay down after Cmd+Q
        Quartz.CGEventPost(Quartz.kCGHIDEventTap, e)


def tap(name, hold=0.09, rest=0.15):
    key(name, True)
    time.sleep(hold)
    key(name, False)
    time.sleep(rest)


def shot(label):
    global shots
    shots += 1
    base = os.path.join(OUT, "%02d-%s" % (shots, label))
    if WIN:
        import mss
        import mss.tools
        with mss.mss() as s:
            for i, m in enumerate(s.monitors[1:], 1):
                g = s.grab(m)
                mss.tools.to_png(g.rgb, g.size, output="%s-%d.png" % (base, i))
    else:
        subprocess.run(["screencapture", "-x", base + "-1.png", base + "-2.png"], timeout=30)


# --- the game ---------------------------------------------------------------------------------
proc = None


def state():
    for _ in range(40):
        try:
            with open(QA, encoding="utf-8") as f:
                f.seek(0, 2)
                f.seek(max(0, f.tell() - 6000))
                lines = f.read().split("\n")
            if len(lines) >= 2:
                return json.loads(lines[-2])
        except (OSError, ValueError):
            pass
        time.sleep(0.1)
    raise RuntimeError("no qa state")


def until(pred, seconds, what):
    end = time.time() + seconds
    s = state()
    while not pred(s):
        if time.time() > end:
            check(False, "timed out waiting: " + what, json.dumps(s))
            shot("timeout")
            raise RuntimeError(what)
        time.sleep(0.1)
        s = state()
    return s


def launch():
    global proc
    if os.path.exists(QA):
        os.remove(QA)
    log = open(os.path.join(OUT, "game.log"), "ab")
    proc = subprocess.Popen([GAME, "--", "--qa"], stdout=log, stderr=log)
    time.sleep(4)
    if not WIN:  # a program started from a terminal does not come to the front by itself
        subprocess.run(["osascript", "-e", 'tell application "System Events" to set frontmost of (first process whose unix id is %d) to true' % proc.pid], timeout=30)
        time.sleep(2)
    return until(lambda s: s["screen"] == "attract", 30, "the title")


def quit_keys(let_go=True):
    """Cmd+Q or Alt+F4. let_go=False: Cmd or Alt stays down, for a second tap under it."""
    if WIN:
        key("alt", True)
        tap("f4")
        if let_go:
            key("alt", False)
    else:
        # Cmd itself goes down and up too, as under a finger: the game takes a second Cmd+Q for a new
        # press only once it has seen the keys let go.
        cmd = Quartz.kCGEventFlagMaskCommand
        key("cmd", True, cmd)
        time.sleep(0.05)
        key("q", True, cmd)
        time.sleep(0.1)
        key("q", False, cmd)
        time.sleep(0.05)
        if let_go:
            key("cmd", False)


def leave(let_go=True):
    """Quits as an operator would: Alt+F4 or Cmd+Q, twice. Once only asks. let_go=False: Cmd or Alt stays down between."""
    asked = time.time()
    quit_keys(let_go)
    try:
        code = proc.wait(2)
        check(False, "the quit keys pressed once only ask", code)
        return
    except subprocess.TimeoutExpired:
        check(state()["quit_asked"], "the quit keys pressed once only ask")
        shot("quit")
    if time.time() - asked > 3: # a slow machine: the game waits 5 s for the second press, so ask afresh
        until(lambda s: not s["quit_asked"], 10, "the question to go away")
        quit_keys(let_go)
        time.sleep(1)
    quit_keys()
    try:
        code = proc.wait(10)
    except subprocess.TimeoutExpired:
        proc.kill()
        code = "still running"
    check(code == 0, "pressed again, they close it cleanly" if let_go else "tapped again under a held Cmd or Alt, they close it cleanly", code)


def fresh_start():
    for f in ("cats.json", "cats.json.bak", "bosses.json", "bosses.json.bak", "sessions.csv", "booth.cfg"):
        if os.path.exists(os.path.join(DATA, f)):
            os.remove(os.path.join(DATA, f))
    return launch()


def covers(rect, screen):
    """A full-screen window may be placed below a notch or taskbar-free strip: allow 40 px."""
    return all(abs(a - b) <= 40 for a, b in zip(rect, screen))


def open_menu(item):
    key("esc", True)
    until(lambda s: s["menu"], 6, "the operator menu")
    key("esc", False)
    time.sleep(0.3)
    for _ in range(12):
        if state()["menu_item"] == item:
            return
        tap("down")
    check(False, "the menu reaches item", item)


def short_days():
    open_menu(DAY)
    tap("left")
    shot("menu")
    check(state()["day_length"] == 45, "operator menu sets a 0:45 day", state()["day_length"])
    tap("esc")
    until(lambda s: not s["menu"], 3, "the menu to close")
    time.sleep(0.7)


class Keys:
    """Two people at one keyboard: Z is the boss, M the cat."""
    name = "keyboard"

    def boss(self, down):
        key("z", down)

    def cat(self, down):
        key("m", down)


def both_press(hands):
    time.sleep(0.7)
    hands.boss(True)
    hands.cat(True)
    time.sleep(0.12)
    hands.boss(False)
    hands.cat(False)
    return until(lambda s: s["screen"] == "play" and s["mode"] == "duel", 5, "a duel to start")


def duel(hands, seconds, pred=None):
    """The cat never stops tapping, the boss looks whenever he can: three catches, soon."""
    end, down = time.time() + seconds, False
    while time.time() < end:
        s = state()
        if s["screen"] != "play" or s["over"] or (pred and pred(s)):
            break
        want = s["boss"] in ("hint", "turn", "look") or (s["boss"] == "away" and not down)
        if want != down:
            down = want
            hands.boss(down)
        hands.cat(True)
        time.sleep(0.06)
        hands.cat(False)
        time.sleep(0.1)
    if down:
        hands.boss(False)
    return state()


def full_circle(hands, label):
    s = both_press(hands)
    # The cat's joining press is its first tap, and on a slow machine it is banked before we look.
    check(s["strikes"] == 0 and s["taps"] <= 1, "%s: both buttons at once start a fresh duel" % label, [s["score"], s["strikes"], s["taps"]])
    s = duel(hands, 6)
    shot(label + "-day")
    check(s["taps"] > 5, "%s: the cat taps" % label, s["taps"])
    check(s["fps"] >= 20, "%s: frames a second on a machine without a graphics card" % label, s["fps"])
    s = duel(hands, 60)
    check(s["looks"] >= 3 and s["strikes"] == 3, "%s: he looks, and catches three times" % label, [s["looks"], s["strikes"]])
    s = until(lambda s: s["screen"] == "result", 12, "the timesheet")
    check(s["cause"] == "fired", "%s: the cat is fired" % label, s["cause"])
    time.sleep(1.7)
    shot(label + "-timesheet")
    hands.boss(True)
    time.sleep(0.1)
    hands.boss(False)
    s = until(lambda s: s["screen"] == "name", 5, "the boss to sign")
    time.sleep(0.7)
    for slot in range(3):
        hands.boss(True)
        time.sleep(0.5)
        hands.boss(False)
        time.sleep(0.3)
        if slot == 0:
            check(state()["name"][0] != "A", "%s: holding spins the letter" % label, state()["name"])
            shot(label + "-name")
        until(lambda s: s["screen"] == "board" or s["slot"] > slot, 4, "letter %d to set" % (slot + 1))
    s = until(lambda s: s["screen"] == "board", 5, "the board")
    check(s["bosses"] == 1, "%s: the boss of the day is on the board" % label, s["bosses"])
    time.sleep(0.5)
    shot(label + "-board")
    until(lambda s: s["screen"] == "attract", 12, "the title again")


# --- scenarios --------------------------------------------------------------------------------
def visit():
    s = fresh_start()
    print("     ", json.dumps({k: s[k] for k in ("screens", "window", "window_mode", "fps", "focused", "pads")}))
    shot("title")
    check(covers(s["window"], s["screens"][s["window_screen"]]), "starts full screen", [s["window"], s["screens"]])
    check(s["focused"], "has the keyboard")
    if not WIN and not s["focused"]:
        return
    short_days()
    full_circle(Keys(), "keyboard")
    leave()
    s = launch()
    check(s["bosses"] == 1, "the board survives a restart", s["bosses"])
    check(s["day_length"] == 45, "the setting survives a restart", s["day_length"])
    network()
    leave(let_go=False)


def network():
    import psutil
    seen = []
    for _ in range(20):
        seen += [str(c.raddr) for c in psutil.Process(proc.pid).net_connections() if c.raddr]
        time.sleep(0.1)
    check(not seen, "opens no network connection", seen)


def plug(on):
    """Windows only: a CI Mac accepts no second monitor, not even a virtual one."""
    r = subprocess.run(["pnputil", "/enable-device" if on else "/disable-device", MONITOR], capture_output=True, text=True, timeout=60)
    print("     ", " ".join(r.stdout.split())[:200])
    if on:  # a new monitor may start as a mirror
        time.sleep(2)
        subprocess.run(["DisplaySwitch.exe", "/extend"], timeout=30)


def cat_plays(seconds, pred=None):
    """Taps in bursts, so FUN reaches the score; nobody holds the boss's button."""
    end, i = time.time() + seconds, 0
    while time.time() < end and not (pred and pred(state())):
        tap("m", 0.06, 0.1 if i % 8 else 0.8)
        i += 1


def two(s):
    return len(s["screens"]) == 2 and s["board"] and s["board_screen"] == 1 - s["window_screen"] and covers(s["board"], s["screens"][s["board_screen"]])


def monitor():
    fresh_start()
    hands = Keys()
    plug(True)
    s = until(two, 25, "the leaderboard to open on the second monitor")
    check(True, "the leaderboard fills the second monitor", [s["window"], s["board"]])
    time.sleep(1)
    shot("two-title")
    s = state()
    check(covers(s["window"], s["screens"][s["window_screen"]]), "the game still fills its own", s["window"])
    check(s["focused"], "the game keeps the keyboard")
    both_press(hands)
    cat_plays(8)
    s = state()
    check(s["live"] == s["score"] and s["score"] > 0, "the board shows the live score", [s["live"], s["score"]])
    shot("two-day")
    before = s["elapsed"]
    # The cat plays on meanwhile: twenty quiet seconds would end the day by the rules.
    pulling = threading.Thread(target=plug, args=(False,))
    pulling.start()
    cat_plays(25, lambda s: len(s["screens"]) == 1 and not s["board"])
    pulling.join()
    until(lambda s: len(s["screens"]) == 1 and not s["board"], 20, "the board window to close after unplugging")
    taps = state()["taps"]
    cat_plays(4)
    s = state()
    check(s["screen"] == "play" and s["elapsed"] > before + 2, "the day goes on after unplugging", [before, s["elapsed"], s["screen"], s["cause"]])
    check(s["taps"] > taps + 2, "keys still tap", [taps, s["taps"]])
    check(covers(s["window"], s["screens"][0]), "the game still fills the screen", [s["window"], s["screens"]])
    shot("unplugged")
    plug(True)
    s = until(two, 25, "the board to come back")
    check(True, "the board comes back", s["board"])
    time.sleep(2)
    s = state()
    check(s["focused"], "the game still has the keyboard")
    # Swap the two monitors from the operator menu.
    home = state()["window_screen"]
    open_menu(SCREEN)
    tap("right")
    s = until(lambda s: s["window_screen"] == 1 - home, 10, "the game to move to the other monitor")
    shot("menu-moved")
    s = until(two, 20, "the board to swap places with the game")
    time.sleep(2)
    s = state()
    check(two(s) and covers(s["window"], s["screens"][s["window_screen"]]), "Display swaps the game and the board", [s["window"], s["board"]])
    check(s["focused"], "the keyboard follows the game")
    shot("swapped")
    # The game's own monitor goes away and comes back.
    if s["window_screen"] == 1:
        plug(False)
        s = until(lambda s: len(s["screens"]) == 1 and s["window_screen"] == 0, 20, "the game to flee to the monitor that is left")
        time.sleep(3)
        s = state()
        check(covers(s["window"], s["screens"][0]), "the game fills the monitor that is left", [s["window"], s["screens"]])
        shot("game-monitor-gone")
        plug(True)
        s = until(lambda s: s["window_screen"] == 1 and two(s), 30, "the game to go back to its monitor")
        check(True, "the game goes back to its own monitor", [s["window"], s["board"]])
        shot("game-monitor-back")
    leave()
    plug(False)


class Pads:
    """Two PlayStation 4 pads: a server Windows has no driver for the Xbox one."""
    name = "gamepads"

    def __init__(self):
        import vgamepad
        self.v = vgamepad
        self.pads = []
        for _ in range(2):  # the first is the boss, the second the cat
            self.pads.append(vgamepad.VDS4Gamepad())
            time.sleep(3)  # Windows needs a moment to plug it in

    def press(self, i, down):
        button = self.v.DS4_BUTTONS.DS4_BUTTON_CROSS
        (self.pads[i].press_button if down else self.pads[i].release_button)(button=button)
        self.pads[i].update()

    def boss(self, down):
        self.press(0, down)

    def cat(self, down):
        self.press(1, down)


def held(side):
    s = state()
    return s["boss_held"] == (side == "boss") and s["cat_held"] == (side == "cat")


def gamepads():
    fresh_start()
    short_days()
    pads = Pads()
    s = until(lambda s: s["pads"] == 2, 15, "both gamepads to be seen")
    check(True, "both gamepads are seen", s["pads"])
    full_circle(pads, "gamepads")
    # The boss's pad is pulled out in the middle of a day with its button down.
    both_press(pads)
    pads.boss(True)
    time.sleep(0.4)
    check(held("boss"), "the first pad is the boss")
    pads.pads[0] = None
    time.sleep(1.5)
    s = state()
    check(s["pads"] == 1 and not s["boss_held"], "unplugged, the boss lets go", [s["pads"], s["boss_held"]])
    pads.cat(True)
    time.sleep(0.3)
    check(held("cat"), "the pad that is left is still the cat")
    pads.cat(False)
    pads.pads[0] = pads.v.VDS4Gamepad()
    until(lambda s: s["pads"] == 2, 15, "the gamepad to come back")
    time.sleep(0.5)
    pads.boss(True)
    time.sleep(0.3)
    check(held("boss"), "plugged back in, it is the boss again")
    pads.boss(False)
    leave()


SCENARIOS = dict(visit=visit, monitor=monitor, gamepads=gamepads)
for name in sys.argv[4:] or ["visit"]:
    print("---- " + name, flush=True)
    try:
        SCENARIOS[name]()
    except Exception as e:  # the next scenario still runs
        check(False, name + " stopped", repr(e))
        if proc and proc.poll() is None:
            proc.kill()
            proc.wait(10)
with open(os.path.join(OUT, "game.log"), encoding="utf-8", errors="replace") as f:
    errors = [line.strip() for line in f if "SCRIPT ERROR" in line or "Parse Error" in line]
check(not errors, "no script errors in the game's log", errors[:5])
print("%d failed" % failures)
sys.exit(1 if failures else 0)
