# Submission video plan

Under 3 minutes, readable with the sound off: every instruction is a caption in the game's own type (Bevan, Libre Franklin, Courier Prime) on a paper strip, as in the game.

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

## Still to do

- Sound: headless recording captures no audio. Add music and the game's effects in an editor, or film takes with sound on the Mac.
- A JetBrains part with real screen capture: Rider with `Run.step()`, a test run, Air at work. Judges may score from the video alone.
- Elena's review of the cut.
