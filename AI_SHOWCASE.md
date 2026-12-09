# How AI was used in Busy Cat

A running log: what the AI agent did, what was kept, what was rejected, and who decided. The agent is Claude, running inside JetBrains Rider through JetBrains Air.

**Shared booth shell.** Busy Cat is one of three booth games Elena is making for the same hackathon. The booth plumbing (screen flow, offline leaderboard, second-monitor board, operator menu, soak test, web export) was first built for Quack (`c9-quack`) and is copied here with its tests. The game itself (rules, boss, cat, screens' content) is new.

| Date | Task | What the agent did | Kept / rejected | Decided by |
|---|---|---|---|---|
| 2026-12-09 | Game design and plan | Elena gave one sentence: hold and the cat plays, let go and it pretends to work before the boss turns around. The agent read the earlier "Hold it!" research (greed, three-stage warnings, 0.6 s fairness window, four guard personalities) and turned it into a pot-and-multiplier rule, one boss with five moves unlocked by the hour, and a timesheet result screen where slacking gets you promoted. Wrote a dated plan to 11 Jan | Approved without changes | Elena |
| 2026-12-09 | Tooling (T0.1–T0.3) | Brought the project settings, GdUnit4 runner and export presets in line with Quack; wrote a new clock-in loading screen for the web build and a headless-Chromium screenshot tool, so visual checks never open a window on Elena's screen | Kept | Agent |
