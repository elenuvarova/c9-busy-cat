# Submission video plan

Under 3 minutes, readable with the sound off: every instruction is a caption in the game's own type (Bevan, Libre Franklin, Courier Prime) on a paper strip, as in the game.

## Cut v1 (24 Dec 2026)

1:48, 1920×1080, 30 fps, H.264 and AAC, -16 LUFS. Filmed again on 25 Dec from commit a98446f, with the words the game shows now; the first render, from 4c4efc9, is kept as `renders/busycat-v1-4c4efc9.mp4`. The game sits at exactly 5× in a frame, with the caption below it, so no caption covers the game. The render with cards in place of the JetBrains recording is kept as `renders/busycat-v1-cards.mp4`.

| Time | Shot | Caption |
|---|---|---|
| 0:00 | Title screen | Busy Cat: a two-button office duel for event booths |
| 0:04 | Duel: the day starts | Left button: the boss holds to look. Right: the cat taps to party |
| 0:09 | He turns, the cat looks busy | He turns round: stop tapping and look busy |
| 0:13 | ×2, ×3, ×5 | Keep the streak going |
| 0:20 | Late stop | Stop late, while he is still turning, for a bigger bank |
| 0:24 | First catch | Caught: the pot is gone. First warning |
| 0:27 | Second catch | Caught again: written warning |
| 0:30 | Third catch, the stamp, the walk out | Third catch: FIRED |
| 0:35 | Timesheet | The timesheet names the winner |
| 0:38 | Name entry, the board | The winner signs today's board with their own button |
| 0:43 | Join alone | Alone? A bot plays the other side |
| 0:47 | Day against the bot | A day lasts 60 seconds. Reach the FUN quota |
| 0:52 | Party, 18:00 | A whole working day, one dance step per tap |
| 0:59 | Timesheet: cat wins | Quota reached |
| 1:03 | Today's board | Made for a booth: the board works offline, and on a second monitor |
| 1:07 | Operator menu | Hold Esc for two seconds |
| 1:09 | Rider: the boss's rule and its test in the editor. Air: Claude reads both, runs six test suites and the bots' balance table | Built in JetBrains Rider, with Claude run through JetBrains Air |
| 1:37 | How it was made | |
| 1:43 | End card | |

**Footage** is one scripted session of the web build in headless Chromium: a two-player day that ends in a firing, a day against the bot that the cat wins, both signed on the board, then the operator menu. Both buttons are pressed by the script. The game runs on a virtual clock (1/60 s steps), so the takes do not depend on how busy the computer is, and the same seed gives the same days.

**Sound** is put together from `assets/audio/`: the recorder notes every sound the game itself starts (hooked in Web Audio, nothing in the game changes), and `edit-v1.cjs` places the file at that frame with the game's pitch. The music is both party mixes running from the first frame, with `Sound.mix`'s levels during play and the muffled mix elsewhere. In the game the title and timesheet are silent; in the video the music carries on under them.

**The JetBrains part** is filmed in the real project on 25 Dec, with waiting cut out: the editor first (the shot of `boss.gd` is held for its last second), then a session of Claude in Air. `jetbrains-take/recwin.swift` records the Rider window alone, without a cursor or sound; `jetbrains-take/cut.sh` cuts the two takes to 28 s in `footage-v1/jetbrains.mov`. Without that file the build falls back to three cards.

**Commands**, with the project in `~/Movies/Busy Cat video/` and `NODE_PATH` pointing at a folder with `playwright-core`:

```
tools/export.sh web                                   # in the repository
node film-v1.cjs <repo> session 3                     # footage-v1/session/
(cd <repo> && tools/test.sh res://tests/core/test_boss.gd) > jetbrains-cards/test_boss.txt
JB_START=0 JB_LEN=28 ./build-v1.sh <repo>            # renders/busycat-v1.mp4
python3 sync-v1.py <repo>                             # checks sound against picture
```

The gallery frames are the same session replayed at 1920×1080: `STILLS=30,2299,527,837,1505,4035,4461 node film-v1.cjs <repo> stills 3`. The GIF is six seconds of the session around the first catch (from frame 750).

## Still to do

- Listen to the cut: it was checked by measurement only, never played aloud.
- The maintainer's review.

## Cut v0 (12 Dec 2026)

1:13, 1920×1080, 30 fps, no sound. Project outside the repo in `~/Movies/Busy Cat video/`: `footage/` (takes), `cards.cjs` (renders captions and cards), `build.sh` (one line per shot; cuts, overlays and joins with ffmpeg), `renders/busycat-v0.mp4`.

| Time | Shot | Caption |
|---|---|---|
| 0:00–0:03 | Card: BUSY CAT | A duel at the office. Two buttons, one working day in 60 seconds |
| 0:03–0:07 | Title screen | |
| 0:07–0:17 | Day starts, the boss turns, the cat stops | Cat: tap to party |
| 0:17–0:22 | The boss looks; the cat is asleep with painted-on eyes | Boss: hold to turn round |
| 0:22–0:31 | x3 IN THE ZONE to x5 PARTY, disco ball | Keep the streak going |
| 0:31–0:41 | Verbal, then written warning | Caught partying / The third one: fired |
| 0:41–0:48 | Timesheets: boss wins, cat wins | 18:00 / Reach the FUN quota |
| 0:48–0:56 | Name entry, today's board | The winner signs the board |
| 0:56–1:13 | Cards: how it was made, booth numbers, end card | |

**Footage** is real web-build play in headless Chromium, filmed by `tools/web_frames.cjs --record` (no window opens):

| Take | Command arguments |
|---|---|
| demo3 | `--args "--demo --seed=3" --size 1920x1080 --record --times 70` |
| fired | `--args "--demo --seed=5 --cat=novice --boss=strong" ... --times 100` |
| title | `--args "--seed=2" ... --times 8` |
| name, board | `--args "--peek=name"` / `"--peek=board"` `... --times 8` |

Web timing is not frame-exact, so a take refilmed on a new build needs its shot times in `build.sh` checked again.
