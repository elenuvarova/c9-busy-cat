# Busy Cat booth guide

One page for whoever runs the booth.

## Start

1. Unzip the game: `BusyCat.zip` gives `Busy Cat.app`, `BusyCat-windows.zip` gives `BusyCat.exe`. Plug in the two gamepads if there are any, and a keyboard in any case: only a keyboard opens the operator menu. Then start Busy Cat; the first time the computer will object, see "The first start" below. It opens full screen on the attract screen. To get a window instead, turn off Fullscreen in the operator menu.
2. Two buttons, each under its character. **Left = the boss** (Z, A, Left arrow, or the first gamepad). **Right = the cat** (M, L, Right arrow, Enter, Space, or the second gamepad). Put the first gamepad on the left: the screen says "take the left gamepad to play". **Gamepads:** the D-pad, the face buttons, both shoulders and triggers, Back and Start work; the stick clicks, the logo button and extra buttons (share, touchpad, paddles) do nothing. The first pad plugged in is the boss, the second the cat, and a pad that drops out and comes back keeps its side (two pads of the same make that tell the computer no serial number cannot be told apart: if both cables came out, plug the boss's in first). With only one pad two people share it: the left hand (D-pad, L1, L2, Back) is the boss, the right hand (A B X Y, R1, R2, Start) the cat. Going from two pads to one for good: restart the game. On a touch screen or with a mouse, the left half of the screen is the boss and the right half the cat.
3. Press your side to play it; its card on the title says which button. The other side has 3 seconds to join; after that a bot plays it. Pressing the bot's button during the day takes that side over; the boss's first press only joins, the cat's already taps. Somebody who takes the cat over while the boss is looking gets no warning for it; the cat's button works once he turns back. After a takeover the cats' board counts only that person's own FUN (the timesheet shows it), and a boss signs a firing only if all its warnings came after they took over.
4. A workday lasts 1:00 (the operator can change it). After it: the timesheet, then the winner signs today's board (a person only, never a bot), then the board, then back to attract. Nothing needs resetting between players.

**The first start.** The game is not registered with Apple or Microsoft, so a computer that downloaded it asks first. Do this before the event, once per computer.

- **macOS** says "Busy Cat" Not Opened. Click Done, open System Settings → Privacy & Security, scroll down to the line about Busy Cat, click **Open Anyway** and confirm with the password.
- **Windows** may show "Windows protected your PC". Click **More info**, then **Run anyway**.

**Signing the board.** Only the winner's button works. Hold it and the letter spins; let go and after 1.2 seconds the letter is set and the next one starts. Three letters. If nobody touches the button for 15 seconds, the letters shown are saved; no name screen stays open longer than a minute. The commonest rude words (a short list) go on the board as CAT.

**Two boards.** *Cats of the day*: the five best FUN scores of cats who clocked out over the quota. *Boss of the day*: one line, the fastest firing (three warnings), shown as the time of day the cat was fired. A boss who wins because the cat missed the quota does not go on the board.

If nobody touches either button for 20 seconds during a two-player day, the day ends and the booth returns to attract by itself. If the cat has the quota by then, the day runs to 18:00 instead and the cat wins. Against a bot the bot keeps playing, so a day someone walked away from plays out to 18:00 (a minute at most); the timesheet and the board then pass by themselves and the booth is back on attract. If somebody who left had won, the name screen saves AAA after 15 seconds first. A bot's win is never signed.

The attract screen repeats: the title for 7 seconds, a demo day for 8 (the cat parties, gets caught once, and parties again, with a caption of what is happening), and today's boards for 5 (only with one monitor and once someone has signed today).

**Second monitor.** Connect one and today's boards open on it full screen by itself, with the FUN of the day being played. They sit on the monitor after the game's (Display in the operator menu picks the game's). Unplug it and the boards move back into the attract cycle; plug it back in and the window returns within a second.

## Operator menu

Hold **Esc** for **2 seconds**. The game pauses. Up and down choose, left and right change, Enter or Space selects, Esc closes. Changes are saved at once to `booth.cfg` and survive restarts; if the file cannot be written, the menu says "settings not saved" under its title until a save works ("boards not saved" for a name or a reset that did not reach the disk). A menu left alone closes by itself after a minute. The line above the key help names the build.

| Setting | What it does |
|---|---|
| Boss button | "hold" (default), or "press = hold": one press holds the boss's button until the look is over, a second press lets go early, for players who cannot hold a button. Two quick presses are a bluff. Works on the name screen too, one press to spin and one to set. The words on screen follow the setting. |
| Workday | 0:45, 1:00 (default), 1:15 or 1:30, from the next day on. Shorter days move a long queue faster. The FUN quota and the boss's coffee follow the length, so the duel stays as even. The board compares plain FUN, so after a change of length reset the boards, or cats of the shorter day will hardly get on. |
| Volume | 0–100 % in steps of 10 (default 80 %). The attract demo is always silent; sound starts with a real day. |
| Music | on (default) or off. Effects stay on. |
| Screen shake | on (default) or off. Only a catch moves the room: one jolt, 2 pixels at most. |
| Display | Which monitor the game uses, when more than one is connected. Desktop builds only. |
| Fullscreen | On by default. Off gives a window, e.g. to reach the desktop. Desktop builds only. |
| Reset boards | Clears both boards. Press twice to confirm. |

In the browser build the menu has no Display and Fullscreen rows (the browser decides both).

**Closing the game.** Cmd+Q (macOS) or Alt+F4 (Windows) once only asks: `QUIT?`. Let go of the keys, press it again within 5 seconds, and the game closes. Left alone, the question goes away and the day plays on. Close the game before you shut the computer down, because it asks the system the same question.

## In a browser or on a phone

The same game runs at https://busycat.ontwrpn.com. On a phone, hold it sideways: the left half of the screen is the boss, the right half the cat, and two people can share one phone. The operator menu needs a keyboard, so on a phone the boss's "press = hold" mode is switched on with the address instead: https://busycat.ontwrpn.com/?hold. A phone that asks for reduced motion gets no screen shake.

## Where files live

| File | macOS | Windows |
|---|---|---|
| Cats of the day | `~/Library/Application Support/Godot/app_userdata/Busy Cat/cats.json` | `%APPDATA%\Godot\app_userdata\Busy Cat\cats.json` |
| Boss of the day | same folder, `bosses.json` | same folder, `bosses.json` |
| Booth settings | same folder, `booth.cfg` | same folder, `booth.cfg` |
| Day log (CSV) | same folder, `sessions.csv` | same folder, `sessions.csv` |

Deleting `booth.cfg` restores the default settings. Every save keeps the one before it as `cats.json.bak` / `bosses.json.bak`. A damaged or locked board file is moved aside (`cats.json.damaged-…`) and the last good copy is used; the game keeps running.

## If something goes wrong

- **A button does nothing on a screen:** let go of it for half a second. Screens ignore a button that is still held from the screen before.
- **A button does nothing at all:** a key or gamepad button held down for 8 seconds is ignored until it is let go. Look for a pad lying on its face or something resting on the keyboard.
- **Wrong monitor:** operator menu → Display.
- **Game frozen or closed:** close the old window first (two copies overwrite each other's boards), then start it again. The boards are saved after every name.
