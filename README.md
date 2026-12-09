# Busy Cat

A cat plays games at work. Hold to play, let go to look busy before the boss turns around.

A booth mini-game for the Cloud9 × JetBrains "Sky's The Limit" hackathon (Category 3: event mini-game).

**Status:** grey-box prototype in progress (branch `proto/greybox`). Rules: [docs/design.md](docs/design.md). Plan: [docs/plan.md](docs/plan.md).

## Controls

One button: hold to play, release to look busy. Space, Enter, Z, gamepad A/B, the left mouse button, or a touch anywhere on the screen.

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

```
tools/test.sh                 # all tests, headless; exit code 0 = green
tools/export.sh web           # or macos, windows, all; output in build/
```

## Licence

Code: MIT, see [LICENSE](LICENSE). Art, fonts and audio: see [assets/ASSETS.md](assets/ASSETS.md).
