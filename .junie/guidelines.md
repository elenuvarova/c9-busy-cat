# Busy Cat: rules for coding agents

Read `docs/design.md` first (the game rules), then the newest `docs/qa-*.md` (where the work stands). `docs/plan.md` is the plan of 9 December, kept as it was approved.

## Project

- Godot 4.7.2, GDScript only (C# does not export to the web), Compatibility renderer.
- 320×180 canvas, integer scaling, Nearest filter.
- Booth mini-game for the Cloud9 × JetBrains hackathon, Category 3. Deadline 12 Jan 2027, 20:00 CET; we submit on 11 Jan.
- A two-player duel: the cat taps (input action `cat`, right side), the boss holds to look (input action `boss`, left side). A bot takes an empty side.
- The booth shell (screens, leaderboard, second monitor, operator menu, soak, web) comes from the sibling game Quack (`c9-quack`). Keep both copies behaving the same unless the plan says otherwise.

## Architecture

- `scripts/core/` holds the game logic. These are plain `RefCounted` classes with no nodes: `Run.step(dt, cat_down, boss_down)` advances the game. Tests, the bots (`CatBot`, `BossBot`), the balance simulation (`DuelSim`) and the screens all drive this same class.
- `scripts/game/` and `scripts/ui/` only draw what they find in a `Run`. Keep logic out of them.
- `scripts/app/` holds screens and plumbing.
- Every balance number lives in `Tuning` (`scripts/core/tuning.gd`, values in `data/tuning.tres`). Never hard-code a balance number in logic.
- Fairness rule: from the first frame of the boss's turn to the boss seeing the cat there are always at least 0.6 s, whatever the boss's button does. A brute-force test in `tests/core/test_boss.gd` guards it; never weaken that test.

## How to work

- Test first, always. Write the GdUnit4 test, run it and **see it fail for the right reason**, then write the code, then run the whole suite.
- Run tests with `tools/test.sh` (all) or `tools/test.sh res://tests/core/test_run.gd` (one file). Exit code 0 means green. Not twice at the same time, not even in two worktrees: every copy of the project keeps its test files in the same `user://`, and one run deletes the other's.
- Build with `tools/export.sh [web|macos|windows|all]` into `build/`. Visual checks: `node tools/web_frames.cjs evidence/<name> --args "--demo" --times 1,2,3` (headless Chromium, no window on screen).
- Commit after each task. Short imperative subject saying what the player or developer gets.
- After each task, add one row to `AI_SHOWCASE.md`: date, task, what the agent did, what was kept or rejected, who decided. Keep it honest.
- Text in the game, README and docs is in English. Talk to Elena in Russian, in plain words.

## Do not

- Do not add or replace sprites or sounds without Elena seeing them first. Art is PixelLab pixel art from Higgsfield concepts (decided for Quack on 8 Dec 2026). List every file with its source in `assets/ASSETS.md`.
- Do not add Cloud9 or JetBrains logos, or technology mascots.
- Without Elena's explicit yes, do not change DNS, Coolify or Cloudflare, do not make the repository public, and do not push to `main`.
- Do not open windows on Elena's screen (no windowed `godot` runs).
- Do not delete `.idea/` from git. It is evidence of JetBrains use.

## Known traps (inherited from Quack)

- A new `class_name` file is invisible to the test run until Godot rescans. `tools/test.sh` runs `--import` first, so always use the script.
- `tools/test.sh` passes `--remote-debug tcp://127.0.0.1:0` so a parse error does not hang Godot at a `debug>` prompt.
- `docs/` and `build/` contain `.gdignore`. Keep it that way.
- Float sums such as `1.0 + 0.6` land just under `1.6`. Compare timers with a small margin.
