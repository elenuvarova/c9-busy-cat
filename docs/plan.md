# Busy Cat: plan from an empty project to the 11 January submission

> English copy of the plan Elena approved on 9 Dec 2026 (the working copy is in Russian, outside the repo). Steps use `- [ ]` checkboxes. Loop for every task with code: test → see it fail for the right reason → code → whole suite green → commit → one row in `AI_SHOWCASE.md`.

> **Pivot, 10 December 2026: the game is now a two-player duel.** The hold-and-release loop below matched Elena's other entry, Moo, and the rules ask one author's entries to be "substantially different". Busy Cat became a duel: the cat taps for FUN, the bulldog boss holds his button to turn and look; alone, a bot plays the other side. The current rules are in `docs/design.md`. Sections 2–3 below describe the dropped solo loop (git tag `solo-loop`) and are kept as history. What changed in the stages:
>
> - Stage 1 (10–12 Dec): duel core (`Boss`, `Run.step(dt, cat_down, boss_down)`, `CatBot`, `BossBot`, `DuelSim`, balance table), two-button controls, join screen, HUD with cups and quota, timesheet with the winner, log with mode and winner, `--grey`. Done; playtest on 13 Dec with `docs/playtest.md`.
> - Stage 2 (14–16 Dec): the Quack shell as planned, but the winner signs the board with their own button, and the board adds a "boss of the day" line. The boss bot replaces the old boss schedule; the five scripted moves (glance, fake, step out, double take, stare) are gone because the boss player makes them.
> - Stage 3 (art): the boss no longer leaves the room; the art list drops the door poses and adds an ear twitch, a fake (sneeze or yawn) and coffee cups.

> **Status, 23 December 2026.** Stages 0–5 are built; the unticked boxes below were not kept up. The two-button booth shell, art, music and 17 effects are in; ambience, keys, phone, door, lunch bell and trombone were never made. What stands today is in `docs/design.md`, `docs/booth-guide.md` and `docs/qa-2026-12-23.md`.

**Goal:** a funny one-button booth mini-game: a cat slacks off at work while the boss has his back turned. Full loop "attract → play → result → name → board", works without Wi-Fi, web build for the judges.

**Architecture:** as in Quack. The whole game is computed in plain classes with no nodes (`scripts/core/`, one method `Run.step(dt, held)`); scenes only draw the state. The same core serves the player, the tests, the attract bot and the soak run. The booth shell (leaderboard, name entry, operator menu, second monitor, web) is copied from `c9-quack` and adapted to one button.

**Stack:** Godot 4.7.2, typed GDScript, Compatibility renderer, 320×180 canvas, Rider + Air with Claude, GdUnit4 6.2.3.

---

## 1. Context

The repository started as an empty scaffold with one sentence about the game: "hold and the cat plays, let go and it pretends to work, before the boss turns around".

What the plan builds on:

- **Hackathon rules** (`c9-skys-the-limit/docs/rules-category-3.md`): session under 3 minutes, controls understood without a tutorial, a complete loop with a result screen, a clean reset between players; a local leaderboard on a second monitor and working offline are a big plus. Judges may judge from the video alone. Deadline 12 Jan 2027, 20:00 CET; we submit on the 11th.
- **Busy Cat descends from the "Hold it!" idea** (`decision.md`, `research-7-summary.md` §4). Its research carries over: greed (the longer you hold, the more you get, non-linearly), three stages of warning, at least 0.6 s from a clear tell to a loss (booth TVs lag up to 100 ms), "let go and you are safe at once", a freeze frame that shows why you were caught, four guard personalities.
- **Elena's taste** (8 Dec): humour over drama; one large character on a flat coloured background, thick outline, 2–3 tones, everyday absurdity with a deadpan face.
- **Quack** (`c9-quack`, branch `proto/greybox`) already has the whole booth shell: `BoothFlow`, `ScoreTable`, `Booth` (second monitor), operator menu, `HoldToggle`, soak run, web shell, `publish_web.sh`, covered by 236 tests.

Everything in section 2 except the sentence about the cat is a proposal. Numbers are starting values in one settings file.

## 2. The game

### 2.1 One sentence, one frame

The workday from 09:00 to 18:00 lasts 81 seconds. Hold the button and the cat slacks off and collects **FUN**. Let go and the cat instantly pretends to work. The boss stands with his back turned and now and then turns around. If he sees the fun: a warning. Three warnings: fired.

```
 ! ! !            10:42  ▓▓▓░░░░░░░              FUN 1240
 ──────────────────────────────────────────────────────────
                                        ┌────────────┐
   +340  x3 IN THE ZONE                 │ ▂▃▅▇  Q4   │ board
    /\_/\   ┌─────┐                           ?
   ( o.o )  │game │                        ▄████▄   boss
   /|   |\  └──┬──┘                        ██████   (back turned)
  ═════════════╧════                       ═══════════
```

Cat on the left (about 64 px), boss on the right (about 72 px). Flat background, floor line, minimal furniture.

### 2.2 Greed: the pot and the multiplier

- While you hold, FUN goes into a **pot**, not the score. Let go: the pot banks into the score at once. Caught: the pot is lost.
- The longer you hold without a break, the higher the multiplier. Letting go resets it to ×1.

| Held for | Multiplier | What the cat does | Label |
|---|---|---|---|
| from 0 s | ×1 | phone under the desk, shifty eyes | — |
| from 1.5 s | ×2 | joystick, tongue out, monitor glowing | `×2 GAMING` |
| from 3.5 s | ×3 | headphones, chips, feet on the desk | `×3 IN THE ZONE` |
| from 6.0 s | ×5 | disco ball, sunglasses, confetti | `×5 PARTY!` |

Base rate 10 FUN/s. Seven seconds in one go give 180; seven separate seconds give 70.

- **Let go and the whole party vanishes in two frames** (the disco ball flies into the ceiling, chips into a drawer, a puff of dust), and the cat sits stone-faced over a spreadsheet. This is the main joke and also the fairness rule: safe at once, the animation only catches up.
- **Close call.** Letting go during the boss's clear turn gives a bonus of up to +50 % of the pot, more the later you let go. In the last 0.25 s: a big `PHEW! 0.08 s`.
- **Music as a joke.** While you hold, music plays: muffled "from headphones" at ×1, full at ×5. Let go: it cuts off, office silence and keyboard clatter.

### 2.3 The boss: one character, five moves

The four guards from the research become moves of one boss: one character is three times cheaper to draw than four. Moves unlock by the hour, which replaces a tutorial.

| Move | What happens | From |
|---|---|---|
| **Glance** | ear twitch and "?" (0.5 s) → shoulders turn (0.9 s) → looks 1.2 s → turns back | 09:00 |
| **Fake** | ear twitch and "?" → sneezes or yawns, does not turn | 11:00 |
| **Step out** | phone rings → leaves for 4–6 s → **the door handle turns** (0.8 s) → looks from the doorway | 12:00 (lunch, once, always), then at random from 14:00 |
| **Double take** | looks, turns away, and 0.35 s later whips round again (turn 0.6 s) | 13:00 |
| **Stare** | looks for 3 s, leaning towards the cat; the cat sweats | 15:00 |

One reading rule for the whole game: **ear and "?" mean "maybe"; shoulders turning or the door handle mean "for sure"**. From "for sure" to the look there are always at least 0.6 s, plus 0.1 s of grace in the player's favour. The fake punishes the over-cautious (let go and lose the multiplier), the double take punishes the impatient.

Lunch at 12:00 is a gift to every player: the boss leaves, and even a beginner reaches the disco ball. It is also the best shot for the video.

Towards evening the pauses between moves shrink (from 2.5–5.0 s to 1.5–3.5 s) and the turn speeds up (0.9 → 0.75 → 0.6 s).

### 2.4 Caught

Freeze frame 0.8 s: the boss looks, the cat frozen mid-party, `CAUGHT! −340 FUN`. The pot is lost, a warning stamp, a 2-second lecture (the clock keeps running; that is the price).

- Warnings: `VERBAL WARNING` → `WRITTEN WARNING` → `FIRED`.
- The line depends on what he caught: ×1 `Is that a phone?`, ×2 `Is that a joystick?`, ×3 `Are those MY snacks?`, ×5 `Is that… a disco ball?`
- Mercy for beginners: after a warning, the next two turns are 30 % slower.

### 2.5 End of the day and the result

- **18:00, `CLOCK OUT`:** survived the day; an unbanked pot counts.
- **Fired:** the cat leaves with a box holding a cactus and a goldfish.
- **The result screen is a `TIMESHEET`** with a stamp:

```
 TIMESHEET                       ┌──────────────────┐
 Worked ........ 2 h 50 min      │    PROMOTED      │
 Played ........ 6 h 10 min      │ Chief Fun Officer│
 Closest call .. 0.04 s          └──────────────────┘
 Warnings ...... 1
 FUN ........... 1640
```

The punchline: the better you slacked, the higher the title.

| FUN | Verdict |
|---|---|
| fired before 12:00 | `FIRED BEFORE LUNCH. A record.` |
| fired later | `FIRED. Reason: "cat."` |
| under 150 | `Model employee. HR is concerned.` |
| 150–499 | `Quiet quitter` |
| 500–999 | `Senior Slacker` |
| 1000–1499 | `Vice President of Naps` |
| 1500 and up | `PROMOTED to Chief Fun Officer` |

No warnings at all: a `Spotless record +10 %` line.

### 2.6 Small gags (each is one line in the art list and can be cut)

- **"Working" poses,** a random one on every release: types furiously into an empty document; phone to the ear, nodding; studies a fish-sales chart; asleep in glasses with painted eyes; shuffles papers; drinks from a `WORLD'S OKAYEST EMPLOYEE` mug.
- **Boss lines** when he looked and saw nothing: `Hm.` `Good.` `Synergy.` `Circle back.` `Per my last email.` `Let's take this offline.`
- **A goldfish in a bowl on the cat's desk** is a spectator inside the game: follows with its eyes, gasps at close calls, looks away when the cat is caught.
- **The boss's whiteboard** changes every hour: `Q4 ↑`, `SYNERGY`, `FISH?`.
- On the cat's screen in the "working" pose: `Dear Sir or Meowdam,`.

### 2.7 Checked against cheese strategies

- Never hold: 0 points and the HR verdict. After 20 s without input the run ends quietly.
- Mash the button: the multiplier never grows, and half the time you are "exposed".
- Let go at every "?": safe, but fakes eat the multiplier.
- Hold forever: three warnings in 20 seconds.
- Balance is checked by simulating three bots before the first people (T7).

### 2.8 Nothing borrowed

"Red light, green light" is a common genre. Our own: the pot with a multiplier, one boss with moves, the instant party-to-work switch, the timesheet with a promotion. No Cloud9 or JetBrains logos, no technology mascots. Before the art: a search of the Devpost gallery for a slacker-cat entry (T0.4).

## 3. Booth screens (all with one button)

`ATTRACT → PLAY → RESULT → NAME → BOARD → ATTRACT`, order and timers from Quack's `BoothFlow`.

- **Attract:** `BUSY CAT`, the line `HOLD ● to play · LET GO when the boss turns`, `PRESS ● TO START`; then 8 s of the bot playing with captions `boss not looking: HOLD` / `boss turns: LET GO`; then today's board. The bot is calm and gets caught once per demo, so people see what a mistake costs.
- **First seconds of a run:** the boss always first stirs at second 3, with a slow turn (1.4 s), and a `LET GO!` arrow above the cat. The hints disappear after the first successful release.
- **Name, three letters, with the same gesture as the game:** hold and the letters spin (0.14 s per letter), let go and they stop; 1.2 s untouched and the letter locks, next one. Screen `SIGN HERE`.
- **Board:** `EMPLOYEES OF THE DAY`, ten framed certificates, today only; the all-time best on its own line.
- **Second monitor, operator menu (Esc 2 s), "press to hold" mode for people who cannot hold a button, run log:** from Quack, same meaning.
- **Web and phone:** the whole screen is the button (touch or left mouse = holding). No separate touch pad as in Quack.

## 4. General constraints

- One button: Space, Enter, Z, gamepad A/B, left mouse, touch. Arrows only for the operator in the menu.
- Game and board work offline. Storage: `user://scores.json`, `user://booth.cfg`, `user://sessions.csv`.
- Everything committed (code, comments, docs, `AI_SHOWCASE.md`) is in English. Chat with Elena is in Russian.
- GDScript, no C#. Every balance number lives in `data/tuning.tres`, none in logic.
- Art: PixelLab pixel art from Higgsfield concepts, as decided for Quack on 8 Dec; no sprite goes into the game before Elena has seen it. Every picture and sound gets a row in `assets/ASSETS.md`. Fonts (12 Dec): Bevan titles, Libre Franklin text, Courier Prime figures, all OFL.
- At least 0.6 s from a clear tell to the look; every sound has a visual twin; at most three flashes per second (the disco ball).
- No windows on Elena's screen: visual checks come from the web build in headless Chromium, as sheets in `evidence/`.
- `.idea` and `.air` are committed. `AI_SHOWCASE.md` is kept from day one.
- **Plan approval = permission to commit task by task to `proto/greybox`.** Ask once before the first push. DNS, Coolify, making the repo public and pushing to `main` each need a separate yes.

## 5. Files

**New (this game):**

```
data/tuning.tres                    all numbers
scripts/core/tuning.gd              Tuning (Resource)
scripts/core/fun_pot.gd             pot, multiplier, bank/bust
scripts/core/boss_move.gd           a move = list of phases with durations
scripts/core/boss_brain.gd          which move when (seeded), current phase, sees()
scripts/core/day_stats.gd           day stats and verdict
scripts/core/run.gd                 the whole run: step(dt, held)
scripts/core/cat_bot.gd             bot: attract, soak, balance
scripts/core/name_spin.gd           one-button name entry
scripts/game/office.gd (+ .tscn)    draws Run: cat, boss, desk, door
scripts/game/gags.gd                poses, lines, board (own RNG, no effect on rules)
scripts/ui/hud.gd, attract.gd, result_timesheet.gd, name_entry.gd
scripts/app/main.gd                 screens
tools/balance.gd, tools/balance.sh  bot simulation
docs/design.md, docs/plan.md, docs/booth-guide.md, docs/playtest.md
AI_SHOWCASE.md, .junie/guidelines.md
```

**From `c9-quack` (copied with their tests; README and `AI_SHOWCASE.md` say openly that the shell is shared):**

| How | Files |
|---|---|
| As is | `addons/gdUnit4/`, `tools/test.sh`, `scripts/core/{score_table,hold_toggle}.gd`, `scripts/app/{scores,session_log,sessions_report,sound}.gd`, `scripts/game/juice.gd` |
| Rename `quack` → `hold`, drop movement | `scripts/core/{booth_flow,booth_config,operator_menu}.gd`, `scripts/app/{controls,booth}.gd` |
| Restyle for the office | `scripts/ui/{leaderboard,operator_menu_view,screen_kit}.gd`, `scripts/game/{style,palette}.gd` |
| Adjust paths and names | `export_presets.cfg`, `tools/{export,soak,publish_web,record_take}.sh`, `tools/make_web_shell.py`, `tools/contact_sheet.gd`, `web/shell.src.html`, `scenes/dev/`, `scripts/dev/` |

## 6. Easy to miss (each has a test in its owner task)

1. **Button held across screens.** A run starts with a press and the button is still down: the cat plays at once, which is fine. But a held or stuck button must not skip the result, spin letters or start a new run from attract (T9, T10).
2. **Frame hitch.** A sleeping browser tab gives `dt` = 2 s: a step must not jump over the turn and catch the player without warning. `Run.step` clamps `dt` to 0.1 s (T5).
3. **Walked away mid-run.** Nothing pressed for 20 s: the run ends without name entry. A backpack on the button: three warnings, the result returns to attract by itself (T5, T9).
4. **"Press to hold" mode.** Start, play and name entry work the same in it (T10).
5. **Fair window.** For every move and every hour there is a turn or handle of at least 0.6 s before the look — checked by brute force, not by faith (T3).
6. Score file empty, corrupt or unwritable: empty table, no crash (tests come with `ScoreTable`).
7. Thousands of runs in a row: node and object counts do not grow (T12).

## 7. Stage 0. Preparation (9–10 December)

- [ ] **T0.1 Tidy the repo.** Branch `proto/greybox`. `.gitignore`, `project.godot` and `.gdignore` per section 5. Commit `.idea`. This plan in English in `docs/plan.md`.
- [ ] **T0.2 Tests run.** Copy `addons/gdUnit4` and `tools/test.sh` from Quack; `tests/core/test_smoke.gd`. Check: `tools/test.sh` exits 0.
- [ ] **T0.3 Builds build.** `export_presets.cfg` (Web without threads, macOS, Windows), `tools/export.sh`, `web/shell.src.html` with a cat on the loading screen. Check: the build opens from `build/web` in headless Chromium with a clean console.
- [ ] **T0.4 Documents.** `docs/design.md` (section 2), `.junie/guidelines.md`, `AI_SHOWCASE.md`, README links. Devpost gallery search for cat / office / red-light entries; result as a paragraph in `docs/design.md`.
- [ ] **T0.5 Probe pictures for Elena.** The same 320×180 frame in three variants: who the boss is (sleepy bulldog in a tie — my pick; deadpan capybara; a human seen only to the shoulders), which cat (ginger with an `INTERN` badge — my pick; grey; black), wall colour. Plus the cat large in four fun states and a "working" pose. PixelLab, sheet in `evidence/`. **Elena picks or rejects all.** The grey prototype does not wait for this.

## 8. Stage 1. Grey prototype (10–12 December), shown on 13 December with Quack

Shapes and labels instead of sprites. Goal: is it funny, do people want another go.

- [ ] **T1 `Tuning` and `FunPot`.** `FunPot.new(tuning)`; `tick(dt) -> int` (new tier if the multiplier grew, else −1); `tier()`, `mult()`, `bank(lateness := 0.0) -> int`, `bust() -> int`; fields `pot`, `hold_time`. Tests: 1.0 s → pot 10, ×1; 1.5 s → ×2; 3.5 s → 55, ×3; 6.0 s → 130, ×5; one 7.0 s step → 180 (split at tier boundaries); `bank()` → 180 and resets; `bank(1.0)` on 100 → 150; `bank(0.5)` → 125; `bust()` returns the lost pot, pot 0.
- [ ] **T2 `BossMove`.** `enum Kind { GLANCE, FAKE, STEP_OUT, DOUBLE_TAKE, STARE }`, `enum Phase { AWAY, HINT, TURN, LOOK, RETURN, OUT, HANDLE, LECTURE }`; `static func beats(kind, tuning, hour, turn_scale := 1.0) -> Array` of `[phase, seconds]`. Tests: GLANCE at 9 → `HINT 0.5, TURN 0.9, LOOK 1.2, RETURN 0.3`; at 16 the turn is 0.6; FAKE has no LOOK; DOUBLE_TAKE has two LOOKs, the second turn 0.6; STEP_OUT has `OUT` 4–6 s and `HANDLE` 0.8; `turn_scale` 1.3 stretches only TURN and HANDLE.
- [ ] **T3 `BossBrain`.** `BossBrain.new(tuning, seed)`; `step(dt, hour)`; fields `phase`, `phase_time`, `phase_left`, `move`; `sees()` (LOOK and ≥ 0.1 s in); `tell_left()`; `lecture(seconds)`; signal `phase_changed(phase)`. Tests: one seed → one sequence; the first move is GLANCE with HINT at 3.0 s and a 1.4 s turn; FAKE not before 11, DOUBLE_TAKE not before 13, STARE not before 15; exactly one STEP_OUT in hour 12; AWAY pauses within their time-of-day bounds; after `lecture()` the next two turns are ×1.3; **brute force 200 seeds × the whole day: every `sees()` is preceded by a continuous TURN or HANDLE of ≥ 0.6 s**; 9–16 looks per day.
- [ ] **T4 `DayStats`.** Fields `held_time, close_calls, best_tell_left, best_bank, catches, top_tier`; `played_minutes(run_length)`, `worked_minutes(run_length)`; `static verdict(score, cause, fired_hour, tuning) -> String`; `spotless_bonus(score, catches, tuning) -> int`. Tests: held 40.5 s of 81 → 270 and 270 minutes; verdict boundaries 149/150, 499/500, 999/1000, 1499/1500; fired at 11 → `FIRED BEFORE LUNCH. A record.`; 1000 with no warnings → +100.
- [ ] **T5 `Run`.** `Run.new(tuning, seed)`; `step(dt, held)`; fields `elapsed, score, pot, strikes, boss, stats, is_over, freeze_left`; `hour()`, `clock_text()`. Signals `play_started`, `tier_up(tier)`, `banked(amount, bonus, tell_left)`, `caught(lost, strikes)`, `hour_changed(hour)`, `finished(score, cause)` with `&"clocked_out"`, `&"fired"`, `&"idle"`. Tests: held 1 s while AWAY → pot 10, score 0; release → score 10, `banked(10, 0, -1)`; holding at `sees()` → `caught`, strikes 1, pot 0, score unchanged, input ignored 0.8 + 2.0 s; release mid 0.9 s turn with pot 100 → score 125; release inside the 0.1 s grace → not caught; press during the look after grace → caught at once; held through a FAKE → nothing, pot grows; three catches → `finished(_, &"fired")`, `step` changes nothing after; 81 s → `&"clocked_out"`, pot counted; 20 s idle → `&"idle"`; `clock_text()` at 0 / 40.5 / 81 → `09:00` / `13:30` / `18:00`; `step(5.0, true)` from AWAY does not catch; one seed + one input recording → one score; 10,000 random steps: score never decreases, no errors.
- [ ] **T6 Office from shapes and a short loop.** `scenes/game/office.tscn` + `office.gd` draws the cat, boss, door, pot and multiplier, the catch freeze. `hud.gd`: warnings, clock, score. `controls.gd`: action `hold`. `main.gd`: `PRESS ● TO START` → run → text timesheet → again; a row in `user://sessions.csv` per run. `--demo` runs the bot. Check: web build in headless Chromium with `--demo`, an 8-frame sheet in `evidence/`.
- [ ] **T7 `CatBot` and balance by simulation.** `CatBot.new(seed, skill)` with `&"novice"`, `&"calm"`, `&"expert"`; `decide(run) -> bool`. `tools/balance.sh` runs 300 runs each and prints median score, median length and fired share. Target tests: a bot never holds at `sees()`; novice median score 250–700, median length ≥ 60 s, fired < 30 %; expert median 1200–2200 and at least twice the novice.
- [ ] **T8 Playtest build and `docs/playtest.md`.** Web and macOS. Sheet: five runs by Elena, then 1–2 non-gamers; the "5 seconds" test.

**Check on 13 December, Elena decides:** is it funny; do people play again unasked; is it clear in 5 seconds without words; does the hand let go by itself when the boss turns; median run 60–90 s per `sessions.csv`.

## 9. Stage 2. Full booth game (14–16 December)

- [x] **T9 Screens.** Copy and adapt `BoothFlow`, `ScoreTable`, `Scores`, `screen_kit`, `leaderboard` with their tests; `main.gd` runs the full flow. Tests: transition table; a button held throughout goes through the cycle no faster than the screen timers and does not start a second run; no nodes of the previous run after returning to attract.
- [x] **T10 `NameSpin` and "press to hold".** `NameSpin.new(tuning)`; `tick(dt, held) -> bool`; `slot`, `name()`, `lock_progress()`. Tests: held 0.42 s → `D`; release and wait 1.2 s → next letter; `Z` wraps to `A`; press before 1.2 s resets the countdown; a button held from the previous screen does not spin until released; no press, no lock; with `HoldToggle` the same steps work by presses.
- [x] **T11 Attract.** Title 7 s → calm bot 8 s with captions → board 5 s. The demo bot gets caught once. The first press on the web enables sound.
- [x] **T12 Second monitor, operator menu, soak.** From Quack (`now playing: N FUN`; screen options hidden on the web); `docs/booth-guide.md`. `tools/soak.sh`: 1000 bot cycles through the real `Main`, same node and object counts after cycle 1 and 1000.
- [x] **T13 Web address**. `busycat.ontwrpn.com` as for Quack: built files in the private `busycat-web` repo, published with `tools/publish_web.sh`.

## 10. Stage 3. Art and sound (14–21 December, alongside stage 2)

Order keeps the game playable: what is always on screen first. Each batch shown as a sheet; only approved art goes in.

1. Cat, 64 px: four fun tiers (4 frames each), two "working" poses (2 each), frozen when caught, a smear frame for the switch.
2. Boss, 72 px: back turned (2–4), ear and "?", turn (3), look (2), lean (2), sneeze and yawn (3 each), angry (2), leave and enter (4).
3. Room: flat wall and floor, desk, monitor (spreadsheet / game), whiteboard, door with handle, wall clock.
4. Party: disco ball, chips, headphones, confetti, notes. Disco ball flashes at most three times per second.
5. Interface: warning icons, clock, pot and multiplier, speech bubbles, stamps.
6. Screens: attract with a large cat, timesheet, `SIGN HERE`, certificate wall.
7. Extras if time allows: four more poses, goldfish, whiteboard texts, leaving with a box, icon and loading screen.
8. Sound (PixelLab, mono 22.05 kHz): one music loop in a muffled and a full mix played in sync (only volume changes, so no bus effects on the web); office ambience and keys; "hm?", turn creak, look sting; record scratch and thud when caught; stamp; bank chime; three tier-up cues; phone, handle, door; sneeze, yawn; lunch bell; end-of-day bell; a short sad trombone.
9. Juice: `juice.gd` from Quack — freeze frame, shake up to 2 px only when caught, floating numbers, multiplier pop.

> **Status 12 Dec 2026:** items 1–6 and 8–9 are in (art batches 1–9, sound, juice); the door poses in item 2 were dropped with the duel. Of item 7, all four work poses (phone call included) and leaving with a box are in, and the wall clock's hands follow the time of day; the goldfish bowl, icon and loading screen went in on 12 Dec. Every clip is still unheard by a person.

**Milestone 21 December:** full game with art and sound; the web link can go to friends.

## 11. Stage 4. Polish (4–7 January)

- [ ] Balance from live `sessions.csv`: median 60–90 s, close losses; rerun `tools/balance.sh`.
- [x] Flash check, hints not by colour and sound alone, "press to hold" mode. *(12 Dec: every blink is 2 Hz or slower, the shake 2 px and only on a catch; the boss's look also shows as a pose and a "!"; press-to-hold is in the operator menu.)*
- [ ] Two-hour soak on the final build; two monitors and Wi-Fi off. *(12–13 Dec, 23:11–01:12: 86 booth cycles at normal speed, `RESULT clean`, nodes 16, orphans 0, objects flat at 1834, memory 34.3 MB, average frame 16.7 ms; a few long frames up to 277 ms while the Mac was building videos. Two monitors and Wi-Fi off are still open.)*
- [ ] Web build at 13 screen sizes and on a real phone. *(12 Dec: 13 sizes from 320×180 to 2560×1440, phones emulated with touch, clean console; portrait phones get a "turn your phone sideways" line. 13 Dec QA pass (`docs/qa-2026-12-13.md`): every mode and player set-up played in the browser build by `tools/web_play.cjs`, WebKit as iPhone and iPad by `tools/webkit_smoke.cjs`, three expert reviews; 19 fixes, among them quick phone taps that did not count. A real phone is still open.)*
- [ ] Only if the 13 Dec playtest says the evening gets monotonous: a second watcher (camera or colleague).

## 12. Stage 5. Submission (8–11 January)

- [ ] Video under 3 minutes with subtitles, shots from seeded bot runs via the web build. *(12 Dec: cut v0, 1:13, silent; see `docs/video-plan.md`.)*
- [x] README with an honest line about the shell shared with Quack.
- [ ] `AI_SHOWCASE.md` as a story for the Best AI-Powered Workflow Story bonus.
- [ ] Devpost text, screenshots, GIF; add Busy Cat to the `cloud9-booth-games` case. *(12 Dec: text in `docs/devpost.md`, gallery in `docs/img/devpost/`; the case is open.)*
- [ ] Make the repo public *(after Elena's yes)*; tag `v1.0`, builds in Releases; remove noindex.
- [ ] **Submit on 11 January.**

## 13. Risks

| Risk | What we do |
|---|---|
| The grey prototype is not funny | 13 Dec check; the joke rests on the switch and the lines, which shapes and text can already show |
| Beginners get fired in 20 seconds | Tutorial first look, mercy after a warning, T7 target: novice median ≥ 60 s |
| Boss tells do not read from a distance | One rule "shoulders or handle = for sure", large icons, 5-second test, attract bot |
| Two entries sharing a shell look alike | Different mechanic, world and controls; the shared shell is named openly |
| Not enough time to draw three games | Short required list, extras separate, shapes until the end |
| Web audio lags or lacks effects | Two pre-mixed loops, volume only |
| Holidays eat time | 21 Dec milestone before the break, submit a day early |

## 14. How we check

- `tools/test.sh`: whole suite green after every task.
- `tools/balance.sh`: three bots' medians within targets.
- `tools/soak.sh`: 1000 cycles with no growth; then two hours at normal speed.
- `tools/export.sh web` + headless Chromium: frame sheets in `evidence/`; clean console; sound after the first press; scores survive a reload.
- A full lap by hand (Elena; the agent opens no windows): attract → run → timesheet → name → board → attract; walk away mid-run; put something on the button; leave every screen untouched for 15 s.
- Booth: two monitors, Wi-Fi off, the board updates right after the name.
- People: `docs/playtest.md` on 13 Dec and again after 21 Dec.
