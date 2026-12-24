# Duel playtest — 13 December 2026

> Written for 13 December; the test has not been run yet. The game has its booth shell, art and sound since then, so the sheet still holds, with a finished game in front of the players.

## Purpose

Check whether the duel is clear, funny and makes people ask for a rematch. This is a listening session, not a usability exam: do not explain the rules or correct a player while they play.

## Build and controls

- Builds: `tools/export.sh web` and `tools/export.sh macos` (output in `build/`). For a local run, `godot --path .` from the project root. `--grey` draws grey shapes instead of sprites.
- **Boss, left button:** Z, A, ←, the first gamepad, or the left half of the screen. Hold to turn round and look; a short press is a fake.
- **Cat, right button:** M, L, →, Enter, Space, the second gamepad, or the right half of the screen. Tap to party; stop before he looks.
- On the title each person presses their own side. Alone: after 3 s a bot takes the other side; pressing the bot's button takes it over.

## Who plays

1. Elena and one other person, a full day on each side (two days), then swap.
2. Each of them alone against the bot, once as the cat and once as the boss.
3. One or two people who do not usually play games, in pairs if possible.

## What to watch for

- **Does the cat's hand stop by itself when the shoulders turn?**
- **Does a boss who only fakes win?** Bots say it depends on how fast the cat taps again after a "?": within 0.3 s the cat always wins, waiting out every "?" he never does.
- Does the boss player use fakes, or only long presses? Does anyone call a turn off on purpose?
- Do people read the "?" as "maybe" and the turning shoulders as "for sure"?
- Do people laugh, at the party, at the catch, at the boss's lines?
- **Do they ask for a rematch, and do they swap sides without being told?**
- Is the boss side boring? Watch the boss player's face during long waits.

## The log

The log is `user://sessions.csv`; on macOS it is `~/Library/Application Support/Godot/app_userdata/Busy Cat/sessions.csv`. Each row has the mode (`duel`, `cat_vs_bot`, `boss_vs_bot`, `demo`) and the winner. Note the first and last `unix_time` of the session. Summary: `godot --headless --path . -s res://tools/sessions_report.gd` (median length and FUN, how days ended, wins per mode).

## Days

| Day | Cat | Boss | Winner and how | Rematch asked? | Swapped sides? | Funny, confusing or hard to see? |
|---|---|---|---|---|---|---|
| 1 |  |  |  |  |  |  |
| 2 |  |  |  |  |  |  |
| 3 |  |  |  |  |  |  |
| 4 |  |  |  |  |  |  |
| 5 |  |  |  |  |  |  |
| 6 |  |  |  |  |  |  |

## New-to-games participants

First show five seconds of `--demo` without explaining it. Ask: **"What is going on, and which button would you want?"** Write the answer down before they play. Afterwards ask:

- Who won, and why?
- Which side was more fun?
- How did you know the boss was about to look? (cat) / How did you try to catch the cat? (boss)
- Was anything confusing, frustrating or hard to see?

| Participant | After 5 seconds | Side preferred | Rematch asked? | How they read / used the turn | Confusing or hard to see |
|---|---|---|---|---|---|
| P1 |  |  |  |  |  |
| P2 |  |  |  |  |  |

## Decision at the gate

Discuss with Elena; no single number passes or fails the game:

- Is it funny?
- Did people ask for a rematch, and swap sides?
- Could a new viewer tell, without words, who presses what?
- Is the boss side fun, not just waiting?
- Does one side win almost every day? (wins per mode in the report; the bots aim for about half)

**Elena's decision:** `proceed / revise / stop`
