# Devpost submission: Busy Cat

Everything the Devpost form asks for, ready to paste. Hackathon: Cloud9 × JetBrains "Sky's The Limit" 2026, **Category 3: Event Mini Game**. Deadline: 12 Jan 2027, 11:00 PST (20:00 CET), as recorded in Quack's `docs/devpost.md` on 11 Dec 2026; re-read the rules before submitting.

Numbers below were taken from the repository on 23 Dec 2026. Re-check them on the day you submit (checklist at the end).

| Devpost asks for | Where it is |
|---|---|
| Working project (judge-accessible build) | <https://busycat.ontwrpn.com> in any browser; macOS and Windows builds in GitHub Releases (not made yet) |
| Code repository (public, open-source licence) | <https://github.com/elenuvarova/c9-busy-cat>, MIT, `.idea` and `.junie` committed (private until submission day) |
| Demo video (public, YouTube, under 3 min) | `~/Movies/Busy Cat video/renders/busycat-v0.mp4`, 1:13, first cut, silent; see [video-plan.md](video-plan.md) |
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

Every office has someone who looks busiest exactly when the boss walks past. We turned that into a duel for two strangers at a booth: one plays the cat, one plays the boss, and the whole game is a staring contest with two buttons.

## What it does

- **Cat: tap to party.** Every tap fills the pot of FUN. Keep the streak going and the party grows: ×2 GAMING, ×3 IN THE ZONE, ×5 PARTY with a disco ball.
- **Boss: hold to turn round.** Holding the button turns the bulldog; a short press is a fake. Turning takes long enough to be seen, so a sharp cat can always stop in time and slip into a "working" pose: typing furiously, studying fish sales, asleep with painted-on eyes.
- **Caught partying** costs the pot and a warning: verbal, written, then fired.
- **A working day in 60 seconds.** At 18:00 the cat wins if it reached the FUN quota; otherwise the boss wins. A timesheet names the winner, the closest call and a job title ("Vice President of Naps").
- **Alone? A bot plays the other side.** Bots react only to what a person could see.
- **Made for a booth.** The winner signs today's board with three letters, using the same button. "Cats of the day" and "Boss of the day" (fastest firing) live in local files and work with Wi-Fi off; with a second monitor plugged in, the board opens on it by itself. An operator menu behind a two-second Esc hold covers volume, run length, a press-to-hold mode for players who cannot hold a button, and score reset.
- **Plays in a browser too**, on a phone as well: each half of the screen is one player's button.

## How we built it

Godot 4.7 and GDScript in **JetBrains Rider**, with **JetBrains Air** running Claude as the agent.

The whole duel is one plain class, `Run.step(dt, cat_down, boss_down)`, with no scene nodes; scenes only draw its state. The same class is driven by players, by the automated tests, by the bots, by a balance table that plays bots against each other, and by a soak harness that plays 1000 full booth cycles in a row.

Elena made the product decisions: the duel itself, the cast (a lanky black cat and a bulldog in braces), the plan for the art, the 1940s poster type. The agent wrote the code, the tests and the tools, and generated the pixel art and sound with PixelLab. Every asset is listed in `assets/ASSETS.md`; `AI_SHOWCASE.md` logs who did and decided what.

The booth plumbing (screen flow, offline scoreboard, second monitor, operator menu, soak test, web export) is shared with Elena's other entry, Quack, and was copied from it with its tests. The game itself is new.

## Challenges we ran into

- **The first version was too close to another entry.** Busy Cat started as a one-player hold-and-release game. That matched Elena's other entry, Moo, and the rules ask one author's entries to be substantially different, so on day two it became a two-player duel. The old loop is still in the git history.
- **Fair looks.** A boss who can turn instantly is no fun to play against. A brute-force test plays 200 sequences of button presses and checks that no look ever happens without a full 0.6 s turn first.
- **The quota.** Bots of three skill levels play each other in a table; the FUN quota (1650) is the value at which an average cat beats an average boss about half the time.

## Accomplishments that we're proud of

- A complete booth loop, from attract screen through the duel, timesheet, name and board, and back, with no reset between players.
- 352 automated tests, all green; 3000 booth cycles in a row with no leaked nodes; every mode played in the browser build by a script, in Chrome's and Safari's engines, with a referee program that compares every frame of a duel with the written rules.
- The game reads at 320×180 and scales by whole pixels on desktop and booth screens and fills the screen on phones; checked at 13 screen sizes.

## What we learned

With an agent writing the code, the scarce resource is decisions. A written plan, a log of who decided what, and a habit of looking at real frames before calling anything done mattered more than speed.

## What's next

- Balance from real people: the game logs the mode and the winner of every day.
- A check on a real phone and on a real second monitor.
```

### Open issues the text above must keep honest

True on 23 Dec 2026. Update "Challenges" and "What's next" if any is resolved before you submit.

- No playtest with people is recorded; the balance comes from bots only.
- Real gamepads have not been tried; the rules for them are covered by tests and by virtual pads.
- The second-monitor board has not been seen on real hardware.
- Touch was checked in emulated phone browsers only (Chromium, and WebKit as an iPhone and an iPad).
- The video is a first cut without sound (headless recording captures no audio).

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
The category asks for a booth game that is fast, instantly understood, and survives a day of strangers. We designed for two strangers who meet at the booth.

**Instantly understood.** Two buttons, each under its character: the cat taps, the boss holds. The title screen says it in three short lines per side, and the attract screen plays a scripted demo of both sides. Anyone alone plays against a bot.

**Fast.** A working day is 60 seconds. The timesheet and board are short, and a quiet name screen saves itself after fifteen seconds, so the next pair is never kept waiting.

**Fair.** The boss's look always follows a visible turn of at least 0.6 s, enforced by a brute-force test. The cat's tell is the bulldog's ear and a "?" before he turns, shown as a pose, not only a colour or a sound.

**Booth-ready.** Every day gets a fresh game object; a soak harness plays 1000 booth cycles and checks node and object counts stay flat. The boards are local files, saved so that one whole copy is always on the disk, so they work offline. A second monitor shows today's boards. An operator menu behind a two-second Esc hold covers volume, run length and accessibility.
```

## JetBrains tools

```markdown
- **JetBrains Rider**: the IDE for the whole project: Godot project and GDScript editing, running and debugging, version control. The `.idea` folder is committed.
- **JetBrains Air, with Claude as the agent, inside Rider**: the builder. From a written, dated plan it wrote the duel core test-first, the bots and the balance table, the booth screens, the web loading screen and the publishing scripts, and generated the sound and the pixel art in PixelLab; Elena picked the cast and approved the art plan. `AI_SHOWCASE.md` is a running log of the tasks: what was kept, what was rejected and who decided.
```

## Bonus: Best AI-Powered Workflow Story

Link to paste: `https://github.com/elenuvarova/c9-busy-cat/blob/main/AI_SHOWCASE.md`

## Gallery

Upload in this order. All are real frames of the web build, 1920×1080: the game frames from seeded bot runs, the board with sample names.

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

- **File:** `~/Movies/Busy Cat video/renders/busycat-v0.mp4` (first cut; replace with the final one).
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

## Submission-day checklist

Each step is Elena's; none of them has been done.

1. Re-run `tools/test.sh` and `tools/soak.sh 1000`; update the numbers here, in the README and in `AI_SHOWCASE.md` if they changed.
2. Merge `proto/greybox` into `main`.
3. Make the GitHub repository public; check the About panel shows "MIT license", set the website to https://busycat.ontwrpn.com.
4. Build with `tools/export.sh`, tag `v1.0`, attach the macOS and Windows builds to a GitHub Release, with "The first start" from the [booth guide](booth-guide.md) in its notes: a judge's Mac blocks the app too.
5. Remove `noindex` from `web/shell.src.html` here and from `nginx.conf` in the `busycat-web` repo, and `Disallow: /` from its `robots.txt`, then republish with `tools/publish_web.sh`.
6. Upload the final video to YouTube as Public with the text above.
7. On Devpost: create the project, choose Category 3, opt into the Best AI-Powered Workflow Story bonus, paste each section, upload the gallery, add the YouTube link, submit by 11 Jan.
8. Open every link from a private browser window.
