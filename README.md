# Busy Cat

A duel at the office. One player is a cat who taps to party at work; the other is the bulldog boss who holds his button to turn round and catch it. Alone, a bot plays the other side.

A booth mini-game for the Cloud9 × JetBrains "Sky's The Limit" hackathon (Category 3: event mini-game).

**Play:** <https://busycat.ontwrpn.com> (web build; on a phone each half of the screen is one player's button).

**Status:** complete game with art and sound, checked for whether it can stand on a booth all day, [report](docs/qa-2026-12-23.md), and for how it plays on each side, [report](docs/qa-2026-12-23-play.md) (branch `proto/greybox`). Rules: [docs/design.md](docs/design.md). Plan: [docs/plan.md](docs/plan.md). Submission texts: [docs/devpost.md](docs/devpost.md).

## Controls

Two buttons, each under its character:

- **Boss (left):** Z, A, ←, the first gamepad, or the left half of the screen. Hold to turn and look; a short press is a fake.
- **Cat (right):** M, L, →, Enter, Space, the second gamepad, or the right half of the screen. Tap to party; stop before he looks.

With a single gamepad two people share it: left hand boss, right hand cat.

Flags: `--demo` (bot against bot), `--grey` (shapes instead of sprites), `--seed=N`, `--cat=novice|calm|expert` and `--boss=weak|average|strong` (bot levels).

## Stack

- Godot 4.7.2, GDScript, Compatibility renderer (one look for the booth build and the web build)
- JetBrains Rider with Godot support, Claude through JetBrains Air (see [AI_SHOWCASE.md](AI_SHOWCASE.md))
- 320×180 canvas, integer scaling to 1920×1080
- GdUnit4 for tests

The booth shell (screen flow, offline leaderboard, second-monitor board, operator menu, soak test, web export) is shared with Elena's other booth game, Quack, and was copied from it with its tests.

## Run

Open the folder in Godot 4.7.2, or from a terminal:

```
godot --path .
```

## Test and build

You need `godot` 4.7.2 on the PATH, or its full path in `GODOT_BIN`. An export also needs the 4.7.2 export templates (Editor → Manage Export Templates, or the `.tpz` from the [release page](https://github.com/godotengine/godot/releases/tag/4.7.2-stable)), Python 3 and `zip`. The browser checks need Node with `playwright-core` and its browsers: `npm install --no-save playwright-core && npx playwright-core install chromium webkit firefox`. On a computer without a graphics card put `JOBS=1` before them, or the game runs too slowly for the scenarios.

```
tools/test.sh                 # all tests, headless; exit code 0 = green
node tools/web_play.cjs <dir> # plays build/web in headless Chromium: every mode, keys, mouse, touch (needs playwright-core)
tools/export.sh web           # or macos, windows, all; output in build/
tools/soak.sh 1000            # 1000 bot days on the booth's own screens; --monkey N C for senseless input
BROWSER=webkit node tools/web_play.cjs <dir> # the same paths in Safari's engine, or firefox (two fingers at once only in Chromium); always muted
tools/balance.sh              # cat bots × boss bots: cat wins, median FUN, catches
```

## Licence

Code: MIT, see [LICENSE](LICENSE). Art, fonts and audio: see [assets/ASSETS.md](assets/ASSETS.md).
