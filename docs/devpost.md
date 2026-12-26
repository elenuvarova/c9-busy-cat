# Devpost submission: Busy Cat

Everything the Devpost form asks for, ready to paste. Hackathon: Cloud9 × JetBrains "Sky's The Limit" 2026, **Category 3: Event Mini Game**. Deadline: 12 Jan 2027, 11:00 PST (20:00 CET), as recorded in Quack's `docs/devpost.md` on 11 Dec 2026; re-read the rules before submitting.

Numbers below were taken from the repository on 24 Dec 2026. The steps of the day, with the form field by field, are in [submission-day.md](submission-day.md).

| Devpost asks for | Where it is |
|---|---|
| Working project (judge-accessible build) | <https://busycat.ontwrpn.com> in any browser; macOS and Windows builds in [release v1.0.1](https://github.com/elenuvarova/c9-busy-cat/releases/tag/v1.0.1) |
| Code repository (public, open-source licence) | <https://github.com/elenuvarova/c9-busy-cat>, MIT, `.idea` and `.junie` committed; public since 26 Dec 2026 |
| Demo video (public, YouTube, under 3 min) | <https://youtu.be/gwz7Js_Mv3Y>, 1:48, public since 26 Dec 2026; how it was cut: [video-plan.md](video-plan.md) |
| Methodology write-up | Section "Methodology" below |
| Tooling explanation | Section "JetBrains tools" below |
| Bonus: Best AI-Powered Workflow Story | [AI_SHOWCASE.md](../AI_SHOWCASE.md) |
| Gallery images | [img/devpost/](img/devpost/): seven 1920×1080 PNGs and a GIF |

---

## Project name

Busy Cat

## Tagline (max 200 characters)

> A two-button duel at the office: the cat taps to party, the bulldog boss holds to turn round and catch it. One working day in 60 seconds, a board to sign for the winner.

(169 characters.)

## About the project

```markdown
## Inspiration

Every office has someone who looks busiest exactly when the boss walks past. We made that a duel for two people at a booth: one is the worker, a cat; the other is the boss, who can bluff.

## What it does

- **Cat: tap to party.** Every tap fills the pot of FUN, and a streak grows it up to ×5 PARTY with a disco ball.
- **Boss: hold to turn round.** A short press is a bluff. A real turn takes long enough to be seen, so a sharp cat can always slip into a "working" pose in time.
- **Caught partying** costs the pot and a warning: verbal, written, then fired.
- **A working day in 60 seconds.** At 18:00 the cat wins if it reached the FUN quota; otherwise the boss wins. The winner signs today's board.
- **Alone? A bot plays either side.** A second person can press its button at any moment and take over.

## Why it suits a booth

People in a queue stand next to each other with nothing to do, so the neighbour becomes the opponent. Two buttons, one minute, and the screens move on by themselves when players walk away. The boards never need the internet. It also runs in a browser; on a phone the left half of the screen is the boss's button and the right half the cat's.

## How we built it

Godot 4.7 and GDScript, written in **JetBrains Rider** by Claude, which ran as an agent in **JetBrains Air**. Elena chose the duel, the two characters, the plan for the art and the fonts. Claude did the programming and the automated testing, and made the sprites, sounds and music in PixelLab. `AI_SHOWCASE.md` in the repository says which choices were whose. The screens around the duel were copied from Quack, another entry by Elena; the duel, its bots and the art are new.

## Challenges we ran into

- **The first version was too close to another entry.** It was a one-player hold-and-release game, like Elena's Moo, so on day two it became a two-player duel.
- **The weak side was the boss.** Simulated games showed that a boss who did only what his card said lost 97 days of 100, and nothing told him that a bluff works. Now the game tells him.

## Tested by people and by machines

About five people played Busy Cat, on a laptop and on phones, and we changed the game after their remarks. Behind them stand 478 automated tests and 3000 days played back to back without leaking nodes.

## What we learned

A duel needs two good sides. We also learned to distrust "done": many late faults were found by looking at real frames while every test was green.

## What's next

A day at a real booth with a real queue: the game writes down who won each day, so it can correct the FUN quota, which was set with bots. Then two real gamepads and a booth with two screens.
```

### Open issues the text above must keep honest

True on 24 Dec 2026. Update "Challenges" and "What's next" if any is resolved before you submit.

- About five people played it during development, on a laptop and on phones, and the game was changed after their remarks (as told by Elena on 26 Dec 2026; no session notes were kept). The FUN quota was set with bots.
- Real gamepads have not been tried; the rules for them are covered by tests and by virtual pads.
- The second-monitor board has not been seen on real hardware.
- The scripted checks of touch ran in emulated phone browsers (Chromium, and WebKit as an iPhone and an iPad); on real phones only testers played.
- No person has listened to the sounds, and some sprites are still marked "pending" in `AI_SHOWCASE.md`.
- The downloadable builds have been played by a script on GitHub's machines (commit `9834943`), not by a person.
- The video: see [video-plan.md](video-plan.md).

## Built with

```
godot, gdscript, jetbrains-rider, jetbrains-air, claude, pixellab, higgsfield, gdunit4, html5, webassembly
```

## "Try it out" links

- https://busycat.ontwrpn.com
- https://github.com/elenuvarova/c9-busy-cat
- https://github.com/elenuvarova/c9-busy-cat/releases/tag/v1.0.1

## Methodology write-up

```markdown
A booth has plenty of one thing: people standing next to each other with nothing to do. We took the brief for an event mini game (quick to grasp, quick to finish, worth another go) and made the neighbour in the queue the opponent.

**Instantly understood.** Two buttons, each under its character: the cat taps, the boss holds. The title screen says it in three short lines per side, and the attract screen plays a scripted day of both sides. Anyone alone plays against a bot.

**Fast.** A working day is 60 seconds. The timesheet and the board are short. A winner who walks off without signing holds the next pair up for fifteen seconds at most.

**Fair.** The bulldog cannot spin round: every look starts with a turn the cat can see, 0.6 s or longer, and a brute-force test guards that. The cat also gets an early tell, the bulldog's ear and a "?", which may be a bluff; it is shown as a shape and a pose, not only a colour or a sound.

**Booth-ready.** Nothing carries over from one day to the next, and an endurance run of 1000 days watches the memory for anything that does. The boards are saved so that one whole copy is always on the disk. A key or gamepad button held down for eight seconds is ignored, so something lying on it cannot block a side.
```

Form question "Did you use JetBrains IDEs with JetBrains Air to build or orchestrate your project?": **Yes**.

## JetBrains tools

```markdown
- **JetBrains Rider** is where the project lives: the GDScript, the Godot scenes, running and debugging the game, and the git history. Its settings are in the repository (`.idea`).
- **JetBrains Air** ran Claude inside Rider, and Claude built the game there. It started with the rules of the duel, each with a failing test first, then made the bots that play both sides, the balance table, the loading screen and the scripts that publish the site. Sprites and sound came from PixelLab; Elena picked the cast and approved the art plan. For the last checks several agents worked at once, some on this computer and some in the cloud. Each task has a row in `AI_SHOWCASE.md`, rejected work included.
```

## Bonus: Best AI-Powered Workflow Story

Link to paste: `https://github.com/elenuvarova/c9-busy-cat/blob/main/AI_SHOWCASE.md`

## Gallery

Upload in this order. All are real frames of the web build, 1920×1080: one session played by a script, with made-up names on the board.

| File | Caption |
|---|---|
| `img/devpost/1-title.png` | Two buttons: the boss holds to look, the cat taps to party. |
| `img/devpost/2-boss-looks.png` | He turned. Stop! |
| `img/devpost/3-party.png` | ×5 PARTY: the streak brings out the disco ball. |
| `img/devpost/4-caught.png` | Caught: "Are those MY snacks?" Verbal warning. |
| `img/devpost/5-boss-wins.png` | The third catch: FIRED. Reason: "cat." |
| `img/devpost/6-cat-wins.png` | Quota reached: PROMOTED to Chief Fun Officer. |
| `img/devpost/7-board.png` | Cats of the day and the boss of the day, stored locally. |
| `img/devpost/caught.gif` | Six seconds of play (640×360). |

## YouTube upload

- **File:** the final cut (outside the repository; see [video-plan.md](video-plan.md)).
- **Visibility:** Public. Not "made for kids".
- **Title:** `Busy Cat: a two-button office duel for event booths (Cloud9 × JetBrains hackathon)`
- **Description:**

```
Busy Cat is a two-player duel for event booths: the cat taps to party at work, the bulldog boss holds his button to turn round and catch it. One working day lasts 60 seconds; alone, a bot plays the other side. The winner signs the board of the day, with no internet needed.

Play now, nothing to install: https://busycat.ontwrpn.com
Source (MIT): https://github.com/elenuvarova/c9-busy-cat
How AI and JetBrains tools built it: https://github.com/elenuvarova/c9-busy-cat/blob/main/AI_SHOWCASE.md

Made in JetBrains Rider with Godot 4.7; Claude wrote the code in JetBrains Air. Sprites and sounds: PixelLab.
Entry for the Cloud9 × JetBrains "Sky's The Limit" hackathon 2026, Category 3: Event Mini Game.
```

- **Tags:** `godot, indie game, pixel art, booth game, two player, jetbrains, rider, ai agents, hackathon`

## Submission day

One list, in order, with the commands and the form field by field: [submission-day.md](submission-day.md).
