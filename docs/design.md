# Busy Cat: game design

The rules of the game. All numbers are starting values in `data/tuning.tres` and change without touching code. The build plan is `docs/plan.md`.

## One sentence, one frame

The workday from 09:00 to 18:00 lasts 81 seconds. Hold the button and the cat slacks off and collects **FUN**. Let go and the cat instantly pretends to work. The boss stands with his back turned and now and then turns around. If he sees the fun: a warning. Three warnings: fired.

```
 ! ! !            10:42  ▓▓▓░░░░░░░              FUN 1240
 ──────────────────────────────────────────────────────────
                                        ┌────────────┐
   +340  x3 IN THE ZONE                 │ ▂▃▅▇  Q4   │ board
    /\_/\   ┌─────┐                           ?
   ( o.o )  │game │                        ▄████▄   boss
   /|   |\  └──┬──┘                        ██████   (back turned)
  ═════════════╧════                       ═══════════
```

Cat on the left (about 64 px), boss on the right (about 72 px). Flat background, floor line, minimal furniture.

## Greed: the pot and the multiplier

- While you hold, FUN goes into a **pot**, not the score. Let go: the pot banks into the score at once. Caught: the pot is lost.
- The longer you hold without a break, the higher the multiplier. Letting go resets it to ×1.

| Held for | Multiplier | What the cat does | Label |
|---|---|---|---|
| from 0 s | ×1 | phone under the desk, shifty eyes | — |
| from 1.5 s | ×2 | joystick, tongue out, monitor glowing | `×2 GAMING` |
| from 3.5 s | ×3 | headphones, chips, feet on the desk | `×3 IN THE ZONE` |
| from 6.0 s | ×5 | disco ball, sunglasses, confetti | `×5 PARTY!` |

Base rate 10 FUN/s. Seven seconds in one go give 180; seven separate seconds give 70.

- **Let go and the whole party vanishes in two frames** (the disco ball flies into the ceiling, chips into a drawer, a puff of dust), and the cat sits stone-faced over a spreadsheet. This is the main joke and also the fairness rule: safe at once, the animation only catches up.
- **Close call.** Letting go during the boss's clear turn gives a bonus of up to +50 % of the pot, more the later you let go. In the last 0.25 s: a big `PHEW! 0.08 s`.
- **Music as a joke.** While you hold, music plays: muffled "from headphones" at ×1, full at ×5. Let go: it cuts off, office silence and keyboard clatter.

## The boss: one character, five moves

The four guards from the research become moves of one boss: one character is three times cheaper to draw than four. Moves unlock by the hour, which replaces a tutorial.

| Move | What happens | From |
|---|---|---|
| **Glance** | ear twitch and "?" (0.5 s) → shoulders turn (0.9 s) → looks 1.2 s → turns back | 09:00 |
| **Fake** | ear twitch and "?" → sneezes or yawns, does not turn | 11:00 |
| **Step out** | phone rings → leaves for 4–6 s → **the door handle turns** (0.8 s) → looks from the doorway | 12:00 (lunch, once, always), then at random from 14:00 |
| **Double take** | looks, turns away, and 0.35 s later whips round again (turn 0.6 s) | 13:00 |
| **Stare** | looks for 3 s, leaning towards the cat; the cat sweats | 15:00 |

One reading rule for the whole game: **ear and "?" mean "maybe"; shoulders turning or the door handle mean "for sure"**. From "for sure" to the look there are always at least 0.6 s, plus 0.1 s of grace in the player's favour. The fake punishes the over-cautious (let go and lose the multiplier), the double take punishes the impatient.

Lunch at 12:00 is a gift to every player: the boss leaves, and even a beginner reaches the disco ball. It is also the best shot for the video.

Towards evening the pauses between moves shrink (from 2.5–5.0 s to 1.5–3.5 s) and the turn speeds up (0.9 → 0.75 → 0.6 s).

## Caught

Freeze frame 0.8 s: the boss looks, the cat frozen mid-party, `CAUGHT! −340 FUN`. The pot is lost, a warning stamp, a 2-second lecture (the clock keeps running; that is the price).

- Warnings: `VERBAL WARNING` → `WRITTEN WARNING` → `FIRED`.
- The line depends on what he caught: ×1 `Is that a phone?`, ×2 `Is that a joystick?`, ×3 `Are those MY snacks?`, ×5 `Is that… a disco ball?`
- Mercy for beginners: after a warning, the next two turns are 30 % slower.

## End of the day and the result

- **18:00, `CLOCK OUT`:** survived the day; an unbanked pot counts.
- **Fired:** the cat leaves with a box holding a cactus and a goldfish.
- **The result screen is a `TIMESHEET`** with a stamp:

```
 TIMESHEET                       ┌──────────────────┐
 Worked ........ 2 h 50 min      │    PROMOTED      │
 Played ........ 6 h 10 min      │ Chief Fun Officer│
 Closest call .. 0.04 s          └──────────────────┘
 Warnings ...... 1
 FUN ........... 1640
```

The punchline: the better you slacked, the higher the title.

| FUN | Verdict |
|---|---|
| fired before 12:00 | `FIRED BEFORE LUNCH. A record.` |
| fired later | `FIRED. Reason: "cat."` |
| under 150 | `Model employee. HR is concerned.` |
| 150–499 | `Quiet quitter` |
| 500–999 | `Senior Slacker` |
| 1000–1499 | `Vice President of Naps` |
| 1500 and up | `PROMOTED to Chief Fun Officer` |

No warnings at all: a `Spotless record +10 %` line.

## Small gags (each is one line in the art list and can be cut)

- **"Working" poses,** a random one on every release: types furiously into an empty document; phone to the ear, nodding; studies a fish-sales chart; asleep in glasses with painted eyes; shuffles papers; drinks from a `WORLD'S OKAYEST EMPLOYEE` mug.
- **Boss lines** when he looked and saw nothing: `Hm.` `Good.` `Synergy.` `Circle back.` `Per my last email.` `Let's take this offline.`
- **A goldfish in a bowl on the cat's desk** is a spectator inside the game: follows with its eyes, gasps at close calls, looks away when the cat is caught.
- **The boss's whiteboard** changes every hour: `Q4 ↑`, `SYNERGY`, `FISH?`.
- On the cat's screen in the "working" pose: `Dear Sir or Meowdam,`.

## Checked against cheese strategies

- Never hold: 0 points and the HR verdict. After 20 s without input the run ends quietly.
- Mash the button: the multiplier never grows, and half the time you are "exposed".
- Let go at every "?": safe, but fakes eat the multiplier.
- Hold forever: three warnings in 20 seconds.
- Balance is checked by simulating three bots before the first people (T7).

## Nothing borrowed

"Red light, green light" is a common genre. Our own: the pot with a multiplier, one boss with moves, the instant party-to-work switch, the timesheet with a promotion. No Cloud9 or JetBrains logos, no technology mascots.

**Prior art, named honestly.** The freeze-when-watched rule is the playground game Red Light, Green Light (Grandmother's Footsteps). Hiding a game from the boss is an old joke: the "boss key" in 1980s–90s PC software swapped the screen for a fake spreadsheet, and small "don't get caught slacking" browser games exist.

**Devpost check (9 Dec 2026).** The hackathon's project gallery (cloud9.devpost.com/project-gallery) is not published yet, so it could not be browsed. Devpost's site search was swept for cat, office, boss, slacking, red light green light, pretend to work, stealth, don't get caught, and hold/release to hide, alone and with "cloud9". About 60 booth mini-game entries mentioning Cloud9 turned up; none has a cat, an office, a watching boss, or hold-to-act / release-to-hide. The nearest are one-button reaction or stacking games (Sky Clutch, Updraft, Skyline Stack). Outside this hackathon, "Antiwork: Stealth Escape" (escape a boss's meeting before he catches you) is the closest theme. Search is by keyword, so an entry with a vague tagline could be missed; check the gallery again once it is published.

## Booth screens (all with one button)

`ATTRACT → PLAY → RESULT → NAME → BOARD → ATTRACT`, order and timers from Quack's `BoothFlow`.

- **Attract:** `BUSY CAT`, the line `HOLD ● to play · LET GO when the boss turns`, `PRESS ● TO START`; then 8 s of the bot playing with captions `boss not looking: HOLD` / `boss turns: LET GO`; then today's board. The bot is calm and gets caught once per demo, so people see what a mistake costs.
- **First seconds of a run:** the boss always first stirs at second 3, with a slow turn (1.4 s), and a `LET GO!` arrow above the cat. The hints disappear after the first successful release.
- **Name, three letters, with the same gesture as the game:** hold and the letters spin (0.14 s per letter), let go and they stop; 1.2 s untouched and the letter locks, next one. Screen `SIGN HERE`.
- **Board:** `EMPLOYEES OF THE DAY`, ten framed certificates, today only; the all-time best on its own line.
- **Second monitor, operator menu (Esc 2 s), "press to hold" mode for people who cannot hold a button, run log:** from Quack, same meaning.
- **Web and phone:** the whole screen is the button (touch or left mouse = holding). No separate touch pad as in Quack.

