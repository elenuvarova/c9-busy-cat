# Portfolio case: claims table

Every fact the ontwrpn.com case says about Busy Cat, with its source. Busy Cat is a part of the case `cloud9-booth-games` on ontwrpn.com, after Quack (whose claims are in `c9-quack/docs/case/claims.md`). Checked on 13 Dec 2026 at `7fbdd3f` (branch `proto/greybox`), after the QA pass.

## Evidence

| ID | Source |
|---|---|
| E1 | `git log`: first commit `7d3f5b4` (8 Dec 2026, empty Godot 4.7.2 project); 63 commits from 8 to 13 Dec at `7fbdd3f`; `git log --grep='Co-Authored-By: Claude' -i` lists all 63 |
| E2 | `docs/design.md` §"How it differs from Moo" (line 83 on): the hold-and-release loop dropped on 10 Dec because the rules ask one author's entries to be "unique and substantially different" |
| E3 | `AI_SHOWCASE.md`: one row per task, who did and who decided; row 2026-12-11 "Duel core": Elena chose the duel; quota 1650 from bot simulation |
| E4 | `a4e7d22` Duel core; `tools/balance.sh` output 13 Dec: calm cat vs average boss 56 %, vs weak 86 %, vs strong 15 % |
| E5 | `docs/img/probe-2/README.md`: rounds 1–9 of the look; round 6 Rive cut-out rig (`7b0722e`) rejected, the overclaim corrected in `31c2705`; round 8 pixel cast picked by Elena (`d9fa9fd`, 10 Dec) |
| E6 | `AI_SHOWCASE.md` row 2026-12-12 "Fonts", `7727322`: no pixel fonts; 23 specimen sets; Elena picked set 21 (Bevan, Libre Franklin, Courier Prime) |
| E7 | `assets/sprites/`: 37 PNG files; `assets/audio/sfx/`: 17 effects; `assets/audio/music/`: one party loop in two mixes; sources in `assets/ASSETS.md` |
| E8 | `docs/qa-2026-12-13.md`: the QA pass; 246 → 257 test cases, 0 failures; 11 browser scenarios, 46 checks; WebKit as iPhone 15, iPad and desktop Safari; three expert reviews; 19 fixes; one fix reverted (the idle rule) |
| E9 | `3eabf35`: quick taps latched (none of 10 instant taps counted in Chromium before); contrast to WCAG AA on paper; phone field 533×300 → 610×343 CSS px on an iPhone 15 held sideways |
| E10 | `tools/soak.sh 1000`, 13 Dec, before and after the pass: `RESULT clean after 1000 runs`, orphans 0 |
| E11 | `docs/playtest.md`: the sheet for the 13 Dec playtest; its table is still empty at `7fbdd3f` |
| E12 | `851b0dd` T13: https://busycat.ontwrpn.com; the live build is `09d94ef` (before the QA fixes) until `tools/publish_web.sh` is run again |
| E13 | `c9-skys-the-limit/README.md`: deadline 12 Jan 2027, 20:00 CET; Category 3 in `README.md` |
| E14 | `README.md` line 27 and `AI_SHOWCASE.md` line 7: the booth shell is shared with Quack and Moo |

## Claims

| # | Claim in the case | Type | Source | Verified 13 Dec |
|---|---|---|---|---|
| 1 | Busy Cat is a two-player duel at the office: the cat taps to party, the bulldog boss holds to turn round and look; three catches and the cat is fired; at 18:00 the cat wins with 1650 FUN | shipped fact | `docs/design.md`, `scripts/core/run.gd`, `tuning.gd` | ✔ |
| 2 | Alone, a bot plays the other side, and one press takes it over | shipped fact | `booth_flow.gd` L79–82; `web_play takeover` | ✔ |
| 3 | A day lasts 60 seconds (45–90 in the operator menu) | shipped fact | `booth_config.gd` L9 | ✔ |
| 4 | The first version was a hold-and-release loop; I dropped it on 10 December because it was too close to my other entry, Moo, and chose the duel | decision | E2, E3 | ✔ |
| 5 | The quota of 1650 is where an average bot cat beats an average bot boss on 56 % of days | count | E4 | ✔ |
| 6 | A Rive cut-out rig was tried and rejected: a stiff paper puppet, the face a dark blob at game size; the agent had first reported the sunglasses as readable | decision, AI-collaboration | E5, `AI_SHOWCASE.md` row 2026-12-10 | ✔ |
| 7 | I picked the cast (a small black cat, a bulldog in braces) from concept rounds, drawn in PixelLab as pixel art | decision | E5 | ✔ |
| 8 | Fonts: no pixel fonts; I picked one of 23 specimen sets | decision | E6 | ✔ |
| 9 | 37 sprite files, 17 sound effects and one music loop in two mixes, made with PixelLab (two of the sprites painted by a script onto PixelLab frames) | count | E7, `assets/ASSETS.md` L36, L39 | ✔ |
| 10 | 63 commits from 8 to 13 December, all with Claude as co-author | count, AI-collaboration | E1 | ✔ |
| 11 | 257 automated tests pass | count | E8 | ✔ |
| 12 | 1000 booth cycles in a row, nothing left behind | count | E10 | ✔ |
| 13 | A QA pass on 13 Dec played every mode in the browser build by script (11 scenarios, 46 checks), booted it in Safari's engine as an iPhone and an iPad, and had three expert reviews (UX, graphic design, accessibility); 19 fixes | count | E8 | ✔ |
| 14 | The worst find: on a phone, a quick tap did not count; none of 10 instant taps registered | finding → fix | E9 | ✔ |
| 15 | One fix was reverted: letting only a person's button keep a day alive threw away a waiting player's win | decision | E8 §Decided | ✔ |
| 16 | The recorded checks are expert review and scripts; about five people played it on a laptop and on phones (told by Elena, 26 Dec 2026, no session notes); second monitor untried | open issue | E8 §Open, E11 | ✔ |
| 17 | Playable at busycat.ontwrpn.com; the fixes go live with the next publish | shipped fact | E12 | ✔ (live = `09d94ef`) |
| 18 | The booth shell (screens, boards, operator menu, soak) is shared with Quack | shipped fact | E14 | ✔ |
| 19 | Entry due 12 January 2027 | fact | E13 | ✔ |

## Not claimed

- Any number about fun, laughs or rematches: no playtest notes exist (E11).
- That the bots' balance holds for people: the bots are guesses until duels between people are counted (`cat_bot.gd` L8–9).

## Re-check 13 Dec 2026, evening

At `b05386e`: 65 commits from 8 to 13 Dec, all with Claude as co-author; 260 test cases, 0 failures (the speech-bubble geometry and typography tests added in `b05386e`); live build `b05386e`. The boss's speech bubble is drawn in code over his head with its tail on it (`Office.bubble_box`); the case shows it (`bc-bubble.webp`). Claims 10 and 11 above now read 65 commits and 260 tests on the site.

## Re-check 23 Dec 2026

The table above and the case on the site are true as of 13 Dec. Since then: 104 commits from 8 to 23 Dec, all with Claude as co-author; 337 test cases, 0 failures; the 1:00 day keeps its 1650 FUN and 56 %, and the other day lengths now have their own quota (`docs/design.md`). "How it differs from Moo" and the README line about the shared shell have moved: search for the words, not the line numbers of E2 and E14. Claims 10, 11 and 17 need the new numbers if the case is updated.

## Re-check 24 Dec 2026

424 test cases, 0 failures, at `58d4d55`; 134 commits from 8 to 24 Dec up to that one, all with Claude as co-author. Three rules were closed: nothing counts after 18:00 (`127481e`), a side taken over from a bot signs only for its own play (`4aa9309`), and the press that joins is no move (`ce45e45`); the bots' table was measured again and the 1650 FUN and 56 % stand. Claims 10, 11 and 17 need these numbers if the case is updated.

## Re-check 25 Dec 2026, just after midnight

477 test cases, 0 failures, at `8668965`; 197 commits from 8 to 25 Dec up to that one, all but one merge with Claude as co-author. No balance number changed: the 1650 FUN and 56 % stand. Claims 10, 11 and 17 need these numbers if the case is updated.
