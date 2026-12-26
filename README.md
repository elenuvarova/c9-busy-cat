# Busy Cat

A two-button duel at the office, made for event booths. One player is a cat who **taps** to party at work; the other is the bulldog boss who **holds** his button to turn round and catch it. A working day lasts 60 seconds. Alone, a bot plays the other side.

**[Play it in your browser](https://busycat.ontwrpn.com)** (on a phone, hold it sideways: each half of the screen is one player's button). macOS and Windows builds: [release v1.0.1](https://github.com/elenuvarova/c9-busy-cat/releases/tag/v1.0.1); the apps are not registered with Apple or Microsoft, so the release notes say how to open them the first time.

![The cat parties, the boss turns, the cat gets caught](docs/img/devpost/caught.gif)

Entry for the Cloud9 × JetBrains "Sky's The Limit" hackathon 2026, Category 3: Event Mini Game.

## How to play

| | Boss (left) | Cat (right) |
|---|---|---|
| Keys | Z, A or ← | M, L, →, Enter or Space |
| Gamepad | the first one | the second one |
| Touch or mouse | left half of the screen | right half |
| What to do | Hold to turn and look. A short press is a bluff | Tap to party. Stop before he looks |

- With a single gamepad two people share it: left hand boss, right hand cat.
- The longer the cat keeps tapping, the higher the multiplier: ×2, ×3, ×5 with a disco ball. A catch loses the pot, and the third catch gets the cat fired.
- At 18:00 the cat wins with 1650 FUN or more; otherwise the boss wins.

## At the booth

- Start → play → timesheet → name → board → attract screen, and round again. Nothing has to be reset between players.
- Today's boards are local files, so they work without Wi-Fi; with a second monitor plugged in they open on it by themselves.
- Hold Esc for 2 seconds for the operator menu (volume, day length, "press = hold", reset of the boards).

Setup for whoever runs the booth: [docs/booth-guide.md](docs/booth-guide.md).

## How it was built, and with which tools

| Tool | What it did |
|---|---|
| **JetBrains Rider** (with Godot support) | The IDE: the Godot project, GDScript, running and debugging, version control. `.idea` is committed |
| **JetBrains Air with Claude**, inside Rider | The agent: from a written plan it wrote the code test-first, the bots and the balance table, the booth screens, the tools and the checks, and generated the pixel art and sound in PixelLab |

The maintainer, Elena Uvarova, gave the premise and made the product decisions. **[AI_SHOWCASE.md](AI_SHOWCASE.md)** logs each task: what the agent did, what was kept or rejected, and who decided.

The whole duel is one plain class, `Run` in [scripts/core/run.gd](scripts/core/run.gd), stepped by `Run.step(dt, cat_down, boss_down)` with no scene nodes; players, tests and bots drive the same class. Balance numbers are in [scripts/core/tuning.gd](scripts/core/tuning.gd).

The booth shell (screen flow, offline leaderboard, second-monitor board, operator menu, soak test, web export) is shared with the same author's other entry, [Quack](https://github.com/elenuvarova/c9-quack), and was copied from it with its tests. The game itself is new.

## Run it

You need [Godot 4.7.2](https://godotengine.org/download/archive/4.7.2-stable/) (the standard version, not .NET). In the Godot editor: **Import**, pick `project.godot`, wait for the import, press **F5**. From a terminal, import once after cloning, then start:

```
godot --headless --path . --import
godot --path .
```

Without the first line a fresh clone stops with `SCRIPT ERROR: Parse Error`. If `godot` is not a command on your computer, use the path of the Godot file you downloaded.

Flags go after `--`, as in `godot --path . -- --demo`: `--demo` (bot against bot), `--grey` (shapes instead of sprites), `--seed=N`, `--cat=novice|calm|expert` and `--boss=weak|average|strong` (bot levels).

## Test and build

The scripts are Bash. They use `godot` from the PATH, or the full path in `GODOT_BIN`. An export also needs the 4.7.2 export templates (Editor → Manage Export Templates, or the `.tpz` from the [release page](https://github.com/godotengine/godot/releases/tag/4.7.2-stable)), Python 3 and `zip`.

```
tools/test.sh                 # all tests, headless; exit code 0 = green
tools/export.sh web           # or macos, windows, all; output in build/
tools/soak.sh 1000            # 1000 bot days on the booth's own screens
tools/soak.sh --monkey        # senseless random input, held against rules that must never break
tools/balance.sh              # cat bots × boss bots: cat wins, median FUN, catches
```

To play the web build you exported, serve the folder (opening `index.html` as a file does not work): `python3 -m http.server -d build/web 8000`, then open <http://localhost:8000>.

The browser checks play `build/web` in headless, muted browsers: every mode, keys, mouse and touch. They need Node and `playwright-core`:

```
npm install --no-save playwright-core && npx playwright-core install chromium webkit firefox
tools/export.sh web
node tools/web_play.cjs <out-dir>                  # Chromium
BROWSER=webkit node tools/web_play.cjs <out-dir>   # Safari's engine, or firefox
```

On a computer without a graphics card put `JOBS=1` before them, or the game runs too slowly for the scenarios.

On Linux the browsers also need system libraries, once: `sudo npx playwright-core install-deps chromium webkit firefox`. On a Linux machine with no display (a server, a container) Firefox gets no WebGL 2, so run the check through a virtual one: `BROWSER=firefox xvfb-run -a node tools/web_play.cjs <out-dir>` (package `xvfb`). With no sound device either, the checks that listen for sound fail; a silent one is enough: `pulseaudio -D --exit-idle-time=-1 --load=module-null-sink`.

## Known gaps

- About five people played it during development, on a laptop and on phones, and the game was changed after their remarks (as told by Elena on 26 Dec 2026; no session notes were kept). The FUN quota was set with bots.
- Real gamepads and a real second monitor have not been tried.

The checks that were run, and what they found: [13 Dec](docs/qa-2026-12-13.md), [23 Dec](docs/qa-2026-12-23.md), [how it plays](docs/qa-2026-12-23-play.md), [24 Dec](docs/qa-2026-12-24.md). Rules: [docs/design.md](docs/design.md). Plan: [docs/plan.md](docs/plan.md). Submission texts: [docs/devpost.md](docs/devpost.md).

## Licence

Code: MIT, see [LICENSE](LICENSE). Art, fonts and audio: see [assets/ASSETS.md](assets/ASSETS.md). Licences of the engine and the fonts: [NOTICES.txt](NOTICES.txt), which ships with every build.
