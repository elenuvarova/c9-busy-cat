# Devpost submission: Busy Cat

Everything the Devpost form asks for, ready to paste. Hackathon: Cloud9 × JetBrains "Sky's The Limit" 2026, **Category 3: Event Mini Game**. Deadline: 12 Jan 2027, 11:00 PST (20:00 CET), as recorded in Quack's `docs/devpost.md` on 11 Dec 2026; re-read the rules before submitting.

Numbers below were taken from the repository on 24 Dec 2026. The steps of the day, with the form field by field, are in [submission-day.md](submission-day.md).

| Devpost asks for | Where it is |
|---|---|
| Working project (judge-accessible build) | <https://busycat.ontwrpn.com> in any browser; macOS and Windows builds in [release v1.0](https://github.com/elenuvarova/c9-busy-cat/releases/tag/v1.0) (made on submission day) |
| Code repository (public, open-source licence) | <https://github.com/elenuvarova/c9-busy-cat>, MIT, `.idea` and `.junie` committed (private until submission day) |
| Demo video (public, YouTube, under 3 min) | Not uploaded yet; the cut and what it still needs are in [video-plan.md](video-plan.md) |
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

Every office has someone who looks busiest exactly when the boss walks past. We made that a duel for two people at a booth: one is the worker, a cat; the other is the boss. The boss is not a timer or a computer: it is the person beside you, who can bluff.

## What it does

- **Cat: tap to party.** Every tap fills the pot of FUN. Keep the streak going and the party grows: ×2 GAMING, ×3 IN THE ZONE, ×5 PARTY with a disco ball.
- **Boss: hold to turn round.** Holding the button turns the bulldog; a short press is a bluff that makes the cat stop for nothing. A real turn takes long enough to be seen, so a sharp cat can always stop in time and slip into a "working" pose: typing furiously, studying fish sales, asleep with painted-on eyes.
- **Caught partying** costs the pot and a warning: verbal, written, then fired.
- **A working day in 60 seconds.** At 18:00 the cat wins if it reached the FUN quota; otherwise the boss wins. A timesheet names the winner, the closest call and a job title ("Vice President of Naps").
- **Alone? A bot plays either side**, so you can be the worker or the boss. Press the bot's button at any time and a second person takes it over.
- **Both sides have something to win.** The winner signs today's board with three letters, using the same button: "Cats of the day" by FUN, "Boss of the day" for the fastest firing. The boards never need the internet; if the booth has another screen, they move there and leave the first one to the duel.
- **Staff get a hidden menu.** Two seconds on Esc opens it: a shorter or longer day, sound, screens, clean boards. The boss's hold can become a press on, press off, for a hand that tires.
- **On a phone, the screen is cut in half**: the left side is the boss's button, the right side the cat's. The same page runs in a desktop browser.

## Who it is for

Booths at Cloud9 and JetBrains events: two strangers in a queue, or one, and somebody on staff who cannot watch the machine all day. A day is over in a minute, and the screens move on by themselves when players walk away.

## How we built it

The game is a Godot 4.7 project, written in GDScript in **JetBrains Rider** by Claude, which ran as an agent in **JetBrains Air**.

A duel has two inputs, so its core takes two: `Run.step(dt, cat_down, boss_down)` moves the day forward by one frame and knows nothing about pictures or sound. That makes either chair easy to fill. A person, a bot, a test or a random button-masher can sit on the cat's side or the boss's, and the rules cannot tell them apart. The FUN quota came from filling both chairs with bots and reading the table of results.

Elena chose the duel, the two characters (a lanky black cat and a bulldog in braces), the plan for the art and the fonts. Claude did the programming and the testing, and made the sprites, sounds and music in PixelLab. Where each asset comes from is in `assets/ASSETS.md`; which choices were a person's and which the agent's is in `AI_SHOWCASE.md`.

Not everything here is new. The screens around the duel, the board storage, the staff menu and the endurance test were copied, with their tests, from Quack, another entry by Elena. The duel, its bots, the characters and the art were made for Busy Cat.

## Challenges we ran into

- **The first version was too close to another entry.** Busy Cat started as a one-player hold-and-release game. That matched Elena's other entry, Moo, and the rules ask one author's entries to be substantially different, so on day two it became a two-player duel. The old loop is still in the git history.
- **Fair looks.** A boss who can turn instantly is no fun to play against. A brute-force test plays 200 sequences of button presses and checks that no look ever happens without a full 0.6 s turn first.
- **The weak side was the boss.** Bots and modelled people showed that a boss who did only what his card said lost 97 days of 100, and nothing told him that a bluff works. Now the game tells him.
- **The quota.** Bots of three skill levels play each other in a table; the FUN quota (1650) is the value at which a calm bot cat beats an average bot boss a little more than half the time (56 %).
- **Green tests that missed things.** We broke 56 rules and drawing lines one at a time in copies of the game. The tests noticed 31. New ones now look at what is really drawn on the screen.

## Accomplishments that we're proud of

- A second player can walk up in the middle of a day, press the bot's button and be in the duel at once.
- A referee program that knows only the written rules. It watches scripted duels in the browser build and compares every frame with what the rules say should happen.
- 477 automated tests pass, and the machine has played 3000 days back to back without leaking nodes.
- Drawn on a 320×180 canvas that scales by whole pixels on desktop and booth screens and fills the screen on phones; checked at 13 screen sizes.

## What we learned

A duel needs two good sides, and it took bots playing day after day to show us which one was weak. We also learned to distrust "done". Many of the late faults were found by looking at real frames, or by breaking the game on purpose, while every test was green.

## What's next

- Strangers. So far only bots have set the balance; the game writes down who won each day, so the first real queue can correct the quota.
- Hardware we have not had in our hands yet: two gamepads, a phone, a booth with two screens.
```

### Open issues the text above must keep honest

True on 24 Dec 2026. Update "Challenges" and "What's next" if any is resolved before you submit.

- No playtest with people is recorded; the balance comes from bots only.
- Real gamepads have not been tried; the rules for them are covered by tests and by virtual pads.
- The second-monitor board has not been seen on real hardware.
- Touch was checked in emulated phone browsers only (Chromium, and WebKit as an iPhone and an iPad).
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
- https://github.com/elenuvarova/c9-busy-cat/releases/tag/v1.0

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

Upload in this order. All are real frames of the web build, 1920×1080: one session played by a script on 24 Dec, with made-up names on the board.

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
