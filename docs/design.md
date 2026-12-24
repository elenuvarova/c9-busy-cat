# Busy Cat: game design

The rules of the game. All numbers are in `scripts/core/tuning.gd`; `data/tuning.tres` can override any of them without touching code, except the length of the day, which the operator menu sets. The build plan is `docs/plan.md`.

## One sentence, one frame

A duel at the office, two buttons, two players. The bulldog boss stands with his back to the room; the cat sits at its desk behind him. **The cat taps** to party and collect FUN. **The boss holds** his button to turn round and look. A workday from 09:00 to 18:00 lasts 60 seconds.

```
 ! ! ! ▪▪▪▪▪▪          10:42           ▓▓▓░░░│  FUN 742/1650
 ───────────────────────────────────────────────────────────
  x3 IN THE ZONE                  ?
  pot 128             ┌─────┐   ▄████▄                /\_/\
                      │ Q4  │   ██████   boss       ( o.o ) cat
                      └─────┘   ██████  (back)   ┌──┴─────┴──┐
 ═══════════════════════════════════════════════════════════════
  BOSS: hold Z / left half              CAT: tap M / right half
```

Each button sits under its character: **the boss on the left** (Z, A, ←, the first gamepad, the left half of the screen) and **the cat on the right** (M, L, →, Enter, Space, the second gamepad, the right half). Two people can share a single gamepad: the left hand (D-pad, L1, L2) is the boss, the right hand (A B X Y, R1, R2) the cat.

**Winning.** The boss wins if he catches the cat three times (fired), or if at 18:00 the cat has less FUN than the quota (1650). The cat wins by reaching 18:00 with the quota.

**Other day lengths.** The operator can make the day 0:45 to 1:30. The quota and the coffee follow it, so the duel stays even; a change starts with the next day.

| Workday | Quota | Cups |
|---|---|---|
| 0:45 | 1240 | 5 |
| 1:00 | 1650 | 6 |
| 1:15 | 2060 | 7 |
| 1:30 | 2480 | 8 |

## The cat: tap for FUN

- Every tap is one dance step (the sprite advances a frame per tap) and adds FUN to a **pot**, not the score.
- An unbroken streak of taps raises the multiplier. A pause of 0.5 s ends the streak: the pot banks into the score and the multiplier resets.
- Taps closer than 0.12 s apart add nothing, so the fastest finger does not win.

| Streak for | Multiplier | What the cat does | Label |
|---|---|---|---|
| from 0 s | ×1 | phone under the desk | — |
| from 1.5 s | ×2 | joystick | `×2 GAMING` |
| from 3.5 s | ×3 | headphones and chips | `×3 IN THE ZONE` |
| from 6.0 s | ×5 | disco ball | `×5 PARTY!` |

- **The strip under the label shows the pot.** Until the person at the cat's button has kept one from a streak that reached ×2, it also says how: `pot 28 – stop to keep it`. A bank shows `+28 FUN`. In the demo and over a bot the strip has only the number.
- **A tap while the boss sees is a catch.** The pot is lost. Holding the cat's button down is one tap: 4 FUN, then nothing.
- **Close call.** If the cat's last tap before a bank came during the boss's turn, the bank gets up to +50 %, more the later the tap. In the last 0.25 s: `PHEW! 0.08 s`.

## The boss: hold to look

- **Every press he is free for** first shows the ear and "?" (0.25 s).
- **A short press is a fake:** let go within 0.25 s and the ear drops. Free, but at most once every 2 s. Its job is to make the cat stop and lose the multiplier. It works without coffee too, and he says so: `Out of coffee. TAP = bluff`.
- **A long press is a turn:** he drinks a coffee cup (6 in a 1:00 day, shown in the HUD) and turns his shoulders for 0.6 s, then looks for as long as the button stays down, at least 0.5 s and at most 2 s. Then he turns back and cannot turn again for 1.5 s. Each new action needs a fresh press; one made too soon counts when he is free, if the button is still down (not one made during a lecture).
- **Letting go during the turn calls it off:** no look, but the cup is spent.

One reading rule: **ear and "?" mean "maybe"; turning shoulders mean "for sure"**. From the first frame of the turn to the boss seeing there are always 0.6 s plus 0.1 s of grace in the cat's favour, however the button is played. A brute-force test of 200 random button sequences guards this.

## Caught

Freeze frame 0.8 s, `CAUGHT! pot lost: 340`, a warning stamp, a 2-second lecture. The cat's button does nothing meanwhile, and the clock keeps running.

- Warnings: `VERBAL WARNING` → `WRITTEN WARNING` → `FIRED`. The third has the same freeze, then the cat walks out with his box.
- The line depends on what he caught: ×1 `Is that a phone?`, ×2 `Is that a joystick?`, ×3 `Are those MY snacks?`, ×5 `Is that… a disco ball?`

## One player, two players, nobody

- On the title, each side is drawn above its own button, and its card says all the time what to press: `press Z to start` and `press M to start` in a browser (`Z or pad to start` once a gamepad is in, `Z or D-pad to start` and `M or pad A to start` when two share one), `left button to start` or `left pad to start` at the booth (`D-pad to start` and `gamepad A to start` on a shared one), `tap here to start` on a touch screen. Press yours to play it. That press only means "me!": even held into the day it is no tap, no bluff and no cup, and the first press after letting go is the first move. The other side has 3 s to press; then a bot takes it. Pressing the bot's button at any time takes that side over. On the boss's side that press is no move either: an ear the bot had up drops; if the bot was turning him just then, letting go calls it off. On the cat's side, with the boss turned away, it is the first tap. Taking the cat over while the boss turns or looks costs nothing: the cat's button is off and `STOP!` stands over him until the boss turns back.
- A side taken over mid-day signs the board only for what the person did. The cat's board takes their own FUN (the total less what the bot's play put into it, its pot included if it was saved, with any spotless bonus on that share only; the timesheet shows it, and 0 does not sign), and the boss signs only if every warning of the day came after they took over. The day itself (quota, winner, total) does not change.
- Playing the boss against a cat bot is a mode neither Quack nor Moo has.
- After 20 s with neither button pressed the run ends quietly, unless the cat has made the quota: he may be sitting still on purpose, so that day runs to 18:00 and he wins it.
- The attract screen plays a scripted day under a strip that always says `DEMO – press to play` (only its colour changes). `--demo` is bot against bot, for soak runs and filming.

## Result: the timesheet

The headline names the winner (`CAT WINS - quota reached`, `BOSS WINS - the cat is fired`, `BOSS WINS - FUN under quota`) and who played (`you (cat) vs bot (boss)`). Then worked and played hours, the closest call, warnings, cups drunk, FUN against the quota, and a verdict:

| Ending | Verdict |
|---|---|
| fired before 12:00 | `FIRED BEFORE LUNCH. A record.` |
| fired later | `FIRED. Reason: "cat."` |
| under half the quota | `Model employee. HR is concerned.` |
| half the quota up to the quota | `Quiet quitter` |
| quota (the cat wins) | `Senior Slacker` |
| 1.3 × quota | `Vice President of Naps` |
| 1.6 × quota | `PROMOTED to Chief Fun Officer` |

A day with no warnings adds 10 % of the score (`Spotless record +276`).

## Balance

Bots that react only to what a person would see play each other (`tools/balance.sh`). The quota is set so an average cat beats an average boss in about half the days. With the quota at 1650 the average cat wins 56 % against the average boss, 86 % against a weak one and 15 % against a strong one. Between the novice and expert cat bots the gap is too wide for any quota (0 % to 100 %). On the other day lengths the same pair stays between 50 % and 52 % (400 days each). The bots are guesses: real numbers come from the playtest log, which records the mode and the winner of every day.

## How it differs from Moo

Elena's other entry, Moo, is one player hiding from a computer: hold the button to beam, let go when the farmer looks. The hackathon rules ask that entries by one author be "unique and substantially different", at the organisers' discretion. Busy Cat therefore dropped its own hold-and-release loop on 10 December. Here two people bluff each other: the cat plays a rhythm, not a hold, and the look is in the hands of a person who can fake, wait, or call a turn off.

## Small gags (each is one line in the art list and can be cut)

- **"Working" poses,** a random one after every bank: types furiously into an empty document; phone to the ear, nodding; shuffles papers; drinks from a `WORLD'S OKAYEST EMPLOYEE` mug; studies a chart of fish sales; sleeps with painted-on eyes.
- **Boss lines** when he looked and saw nothing: `Hm.` `Good.` `Synergy.` `Circle back.` `Per my last email.` `Let's take this offline.`
- **The boss's whiteboard** changes every hour: `Q4 UP`, `SYNERGY`, `LUNCH?`.

## Checked against cheese strategies

- The cat never taps: 0 FUN, the boss wins on quota.
- The cat holds its button: one tap, then nothing.
- The cat mashes: taps faster than 0.12 s add nothing, and a mash through a look is a catch.
- The boss mashes his button: every press is a 0.25 s ear; fakes are capped at one per 2 s; a look always needs a full turn.
- The boss holds forever: one look of at most 2 s, then nothing until he lets go.

## Nothing borrowed

The freeze-when-watched rule is the playground game Red Light, Green Light (Grandmother's Footsteps); hiding a game from the boss is the old "boss key" joke. Our own: the two-player bluff between a tapping cat and a holding boss, the streak multiplier, coffee cups as the boss's budget, the timesheet with a promotion. No Cloud9 or JetBrains logos, no technology mascots.

**Devpost check (9 Dec 2026).** The hackathon's project gallery was not published yet. Devpost's site search for cat, office, boss, slacking, red light green light, pretend to work, stealth and "don't get caught" found about 60 Cloud9 booth entries; none has a cat, an office or a watching boss. Check the gallery again once it is published.

## Booth screens

`ATTRACT → JOIN → PLAY → TIMESHEET → NAME (the winner, if a person) → BOARD → ATTRACT`. The booth shell (name entry, board, second monitor, operator menu) comes from Quack: the winner signs the board with their own button; the board lists the best cats of the day by FUN and, on its own line, the "boss of the day" (fastest firing). For people who cannot hold a button: with "press = hold" in the operator menu (or `?hold` in the web address) one press holds the boss's button until the look is over, two quick ones are a bluff, and the words on screen say so. There is no such help for the cat: a held button is one tap.
