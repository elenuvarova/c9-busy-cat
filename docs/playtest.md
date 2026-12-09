# Grey-box playtest — 13 December 2026

## Purpose

Check whether Busy Cat is clear, funny and replayable before Stage 2 begins. This is a listening session, not a usability exam: do not explain the rules or correct a player while they play.

## Build and controls

- Builds: `tools/export.sh web` and `tools/export.sh macos` (output in `build/`). For a local run, `godot --path .` from the project root.
- One button: hold Space, Enter, Z, a gamepad A/B button, or the left mouse button (a touch on a phone). Holding = the cat plays; letting go = the cat pretends to work.
- The title shows the one rule. Let each person start from the title and play without coaching.
- Elena plays five runs first. Then one or two people who do not usually play games.

## What to watch for

- **Does the hand let go by itself when the boss turns?** That is the reflex the game is built on.
- Do people read the "?" as "maybe" and the turning shoulders / door handle as "for sure"?
- Do people laugh when the party vanishes, or at the boss's lines?
- Does anyone push their luck for ×5 PARTY!, or do they let go early every time?

## Elena's five runs

Note the first and last `unix_time` before starting: the report covers every row in the log, so use only these five if older runs are present. Do not delete the log.

The log is `user://sessions.csv`; on macOS it is `~/Library/Application Support/Godot/app_userdata/Busy Cat/sessions.csv`. Summary: `godot --headless --path . -s res://tools/sessions_report.gd` (median length and FUN, how runs ended).

| Run | Length | FUN | Ended (clock out / fired / idle) | Warnings | Played again unasked? | Funny, confusing or hard to see? |
|---|---:|---:|---|---:|---|---|
| 1 |  |  |  |  |  |  |
| 2 |  |  |  |  |  |  |
| 3 |  |  |  |  |  |  |
| 4 |  |  |  |  |  |  |
| 5 |  |  |  |  |  |  |

## New-to-games participants

First show a five-second clip of the game without explaining it (the web build with `--demo`). Ask: **"What do you think this game is about, and what would you do?"** Write the answer down before they play. Then let them play without hints and ask:

- Did you want to play again? What made you decide?
- What was funny?
- How did you know the boss was about to look?
- Was anything confusing, frustrating or hard to see?

| Participant | After 5 seconds | Played again unasked? | Funny moment | How they knew the boss would look | Confusing or hard to see |
|---|---|---|---|---|---|
| P1 |  |  |  |  |  |
| P2 |  |  |  |  |  |

## Decision at the gate

Discuss all five checks with Elena; no single number passes or fails the game:

- Is it funny?
- Did anyone play again without being asked?
- Could a new viewer explain the game after five seconds, without words?
- Does the hand let go by itself when the boss turns?
- Is the median run 60–90 s? (A full day is 81 s; a fired run is shorter.)

**Elena's decision:** `proceed / revise / stop`

**What to change, if anything:**

**Approved by / date:**

Balance changes go in `data/tuning.tres`; rerun `tools/balance.sh` and `tools/test.sh` after any change.
