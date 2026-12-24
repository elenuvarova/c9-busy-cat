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

> A two-button duel at the office: the cat taps to party, the bulldog boss holds to turn round and catch it. One working day in 60 seconds, a scoreboard that works without Wi-Fi.

(176 characters.)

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
- **Both sides have something to win.** The winner signs today's board with three letters, using the same button: "Cats of the day" by FUN, "Boss of the day" for the fastest firing. The boards are local files and work with Wi-Fi off; with a second monitor plugged in they open on it by themselves.
- **Run by one person.** Hold Esc for two seconds: volume, day length, a press-to-hold mode for players who cannot hold a button, display, reset of the boards.
- **Plays in a browser too**, on a phone as well: each half of the screen is one player's button.

## Who it is for

Booths at Cloud9 and JetBrains events: two strangers in a queue, or one, and somebody on staff who cannot watch the machine all day. A day is over in a minute, and the screens move on by themselves when players walk away.

## How we built it

Godot 4.7 and GDScript in **JetBrains Rider**, with **JetBrains Air** running Claude as the agent.

The whole duel is one plain class, `Run.step(dt, cat_down, boss_down)`, with no scene nodes; scenes only draw its state. Players, automated tests, bots, a balance table that plays bots against each other and a soak harness all drive that class.

Elena made the product decisions: the duel itself, the cast (a lanky black cat and a bulldog in braces), the plan for the art, the fonts. The agent wrote the code, the tests and the tools, and generated the pixel art and sound with PixelLab. Every asset is listed in `assets/ASSETS.md`; `AI_SHOWCASE.md` logs who did and decided what.

The booth plumbing (screen flow, offline scoreboard, second monitor, operator menu, soak test, web export) is shared with Elena's other entry, Quack, and was copied from it with its tests. The game itself is new.

## Challenges we ran into

- **The first version was too close to another entry.** Busy Cat started as a one-player hold-and-release game. That matched Elena's other entry, Moo, and the rules ask one author's entries to be substantially different, so on day two it became a two-player duel. The old loop is still in the git history.
- **Fair looks.** A boss who can turn instantly is no fun to play against. A brute-force test plays 200 sequences of button presses and checks that no look ever happens without a full 0.6 s turn first.
- **The weak side was the boss.** Bots and modelled people showed that a boss who did only what his card said lost 97 days of 100, and nothing told him that a bluff works. Now the game tells him.
- **The quota.** Bots of three skill levels play each other in a table; the FUN quota (1650) is the value at which a calm bot cat beats an average bot boss a little more than half the time (56 %).

## Accomplishments that we're proud of

- A complete booth loop, from attract screen through the duel, timesheet, name and board, and back, with no reset between players.
- 424 automated tests, all green; 3000 booth cycles in a row with no leaked nodes; the browser build played by a script in Chrome's and Safari's engines, with a referee program that compares every frame of a duel with the written rules.
- Drawn on a 320×180 canvas that scales by whole pixels on desktop and booth screens and fills the screen on phones; checked at 13 screen sizes.

## What we learned

With an agent writing the code, the scarce resource is decisions. A written plan, a log of who decided what, and a habit of looking at real frames before calling anything done mattered more than speed.

## What's next

- A playtest with people, and balance from their days: the game logs the mode and the winner of every one.
- A check with real gamepads, on a real phone and on a real second monitor.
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
The category asks for a quick, replayable game that a passer-by understands at once and that runs all day at a booth. We built it round the one thing a booth has plenty of: two people standing next to each other.

**Instantly understood.** Two buttons, each under its character: the cat taps, the boss holds. The title screen says it in three short lines per side, and the attract screen plays a scripted day of both sides. Anyone alone plays against a bot.

**Fast.** A working day is 60 seconds. The timesheet and board are short, and a quiet name screen saves itself after fifteen seconds, so the next pair is never kept waiting.

**Fair.** The boss's look always follows a visible turn of at least 0.6 s, enforced by a brute-force test. The cat also gets an early tell, the bulldog's ear and a "?", which may be a bluff; it is shown as a shape and a pose, not only a colour or a sound.

**Booth-ready.** Each day starts from a new game object; a soak harness plays 1000 booth cycles and checks that node and object counts stay flat. The boards are saved so that one whole copy is always on the disk. A key or gamepad button held down for eight seconds is ignored, so something lying on it cannot block a side.
```

Form question "Did you use JetBrains IDEs with JetBrains Air to build or orchestrate your project?": **Yes**.

## JetBrains tools

```markdown
- **JetBrains Rider**: the IDE for the whole project: Godot project and GDScript editing, running and debugging, version control. The `.idea` folder is committed.
- **JetBrains Air, with Claude as the agent, inside Rider**: the builder. From a written, dated plan it wrote the duel core test-first, the bots and the balance table, the booth screens, the web loading screen and the publishing scripts, and generated the sound and the pixel art in PixelLab; Elena picked the cast and approved the art plan. The last checks were done by several agents at once, two of them in the cloud. `AI_SHOWCASE.md` is a running log of the tasks: what was kept, what was rejected and who decided.
```

## Bonus: Best AI-Powered Workflow Story

Link to paste: `https://github.com/elenuvarova/c9-busy-cat/blob/main/AI_SHOWCASE.md`

## Gallery

Upload in this order. All are real frames of the web build, 1920×1080: the game frames from seeded bot runs, the board with sample names. Before uploading, compare them with the game as it is now: the frames of 12 Dec show older screens (the boss's card on the title, for one).

| File | Caption |
|---|---|
| `img/devpost/1-title.png` | Two buttons: the boss holds to look, the cat taps to party. |
| `img/devpost/2-boss-looks.png` | He turned. Stop! |
| `img/devpost/3-party.png` | ×5 PARTY: the streak brings out the disco ball. |
| `img/devpost/4-caught.png` | Caught: "Is that a joystick?" Verbal warning. |
| `img/devpost/5-boss-wins.png` | 18:00, FUN under quota: "Model employee. HR is concerned." |
| `img/devpost/6-cat-wins.png` | Quota reached: Vice President of Naps. |
| `img/devpost/7-board.png` | Cats of the day and the boss of the day, stored locally. |
| `img/devpost/caught.gif` | Six seconds of play (640×360). |

## YouTube upload

- **File:** the final cut (outside the repository; see [video-plan.md](video-plan.md)).
- **Visibility:** Public. Not "made for kids".
- **Title:** `Busy Cat: a two-button office duel for event booths (Cloud9 × JetBrains hackathon)`
- **Description:**

```
Busy Cat is a two-player duel for event booths: the cat taps to party at work, the bulldog boss holds his button to turn round and catch it. One working day lasts 60 seconds; alone, a bot plays the other side. The scoreboard works offline and can sit on a second monitor.

Play it in your browser: https://busycat.ontwrpn.com
Source (MIT): https://github.com/elenuvarova/c9-busy-cat
How AI and JetBrains tools built it: https://github.com/elenuvarova/c9-busy-cat/blob/main/AI_SHOWCASE.md

Built with Godot 4.7 in JetBrains Rider, with JetBrains Air (Claude). Pixel art and sound made in PixelLab.
Entry for the Cloud9 × JetBrains "Sky's The Limit" hackathon 2026, Category 3: Event Mini Game.
```

- **Tags:** `godot, indie game, pixel art, booth game, two player, jetbrains, rider, ai agents, hackathon`

## Submission day

One list, in order, with the commands and the form field by field: [submission-day.md](submission-day.md).
