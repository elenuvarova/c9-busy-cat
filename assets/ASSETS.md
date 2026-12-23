# Assets

Code in this repository is MIT-licensed (see `/LICENSE`). Art and audio in `assets/` are listed here with their source and licence.

The sprites are PixelLab output; two are painted by a script onto PixelLab frames, as noted below. PixelLab's terms allow distributing outputs but forbid using them to train AI models.

| File | Source | Licence |
|---|---|---|
| `assets/fonts/Bevan-Regular.ttf` | Vernon Adams, Bevan (file from Google Fonts, 12 Dec 2026) | SIL OFL 1.1; licence in `assets/fonts/Bevan-OFL.txt` |
| `assets/fonts/LibreFranklin-Medium.ttf` | Impallari Type, Libre Franklin (file from Google Fonts, 12 Dec 2026) | SIL OFL 1.1; licence in `assets/fonts/LibreFranklin-OFL.txt` |
| `assets/fonts/CourierPrime-Bold.ttf` | Alan Dague-Greene, Courier Prime (file from Google Fonts, 12 Dec 2026) | SIL OFL 1.1; licence in `assets/fonts/CourierPrime-OFL.txt` |
| `assets/sprites/cat_party.png` | PixelLab `create_image_pro` (key pose, references: Elena's picked cat and the round 8 scene), then `animate_image` (8 frames, first and last frame pinned); packed with `tools/pack_sprites.gd`. Probe notes: `docs/img/probe-2/README.md`, round 9 | PixelLab output, distributed under PixelLab's terms (no use for AI training) |
| `assets/sprites/cat_work.png` | PixelLab `create_image_pro` key pose, `animate_image`; the first 2 of 4 frames kept (frames 3–4 closed the eyes); moved onto the party loop's floor row | same |
| `assets/sprites/boss_back.png` | PixelLab `create_image_pro` (bulldog from behind, references: Elena's picked bulldog and the round 8 scene), `animate_image` breathing loop, 4 frames | same |
| `assets/sprites/boss_turn.png` | PixelLab `animate_image`, 6 frames from the back pose to the round 8 front view (`dog-0`), plus the start frame | same |
| `assets/sprites/boss_look.png` | last frame of `boss_turn.png` as the key, then PixelLab `animate_image` (4 frames: he squints and glances aside, feet fixed) | same |
| `assets/sprites/boss_angry.png` | PixelLab round 8 bulldog (`dog-3`, pointing and shouting), mirrored and moved onto the boss's floor row, then PixelLab `animate_image` (4 frames: the mouth opens and shuts, the finger jabs at the cat) | same |
| `assets/sprites/cat_phone.png`, `cat_joystick.png`, `cat_zone.png` | PixelLab `create_image_pro` key pose (references: Elena's picked cat and the work pose), 1 of 4 candidates each, then `animate_image` (4 frames, key pinned as first and last); moved onto the party loop's floor row | same |
| `assets/sprites/cat_mug.png`, `cat_papers.png` | PixelLab `create_image_pro` (reference and style: the `cat_work` frame), 1 of 4 candidates each, then `animate_image` (4 frames, key pinned as first and last); moved onto the work pose's floor row | same |
| `assets/sprites/cat_caught.png` | PixelLab `create_image_pro` (references: the cat and the party pose), 1 of 4 candidates | same |
| `assets/sprites/boss_ear.png` | PixelLab `animate_image` from the back pose, first 3 of 4 frames (the ears go up) | same |
| `assets/sprites/boss_stretch.png`, `boss_sneeze.png` | PixelLab `animate_image` from the back pose, 6 frames each with the back pose pinned at both ends; the sneeze is the second try | same |
| `assets/sprites/disco_ball.png` | PixelLab `create_image_pro` (32×32, 1 of 64 candidates, style from `room.png`), `animate_image` 4 frames, cropped to 19×28 | same |
| `assets/sprites/screen_work.png`, `screen_game.png` | PixelLab `create_image_pro` (16×16, 1 of 64 candidates each), cropped to the monitor glass, 12×13 | same |
| `assets/sprites/hud_cup.png` | PixelLab `create_image_pro` (16×16, 1 of 64 candidates), steam cropped off, 11×10 | same |
| `assets/sprites/light_spot.png` | PixelLab `create_image_pro` (24×24, 1 of 64 candidates, style from `room.png`), turned into a white glow (brightness → alpha) so the game can tint it | same |
| `assets/sprites/confetti.png` | PixelLab `create_image_pro` (16×16), 4 of 64 candidates of one paper piece at different tilts, used as tumble frames and tinted per piece | same |
| `assets/sprites/poof.png` | PixelLab `create_image_pro` (64×64, 1 of 16 candidates); the second frame is the same puff with a pixel dissolve | same |
| `assets/sprites/hud_warning.png`, `hud_quota.png` | PixelLab `create_image_pro` (16×16, 1 of 64 candidates each, style from `room.png`), cropped to 10×10 and 10×12 | same |
| `assets/sprites/bubble.png`, `note.png`, `stamp.png` | PixelLab `create_image_pro` (32×32 or 32×16, 1 of 64 candidates each), cropped; `note.png` and `stamp.png` are drawn as nine-slice frames that stretch round the text; the speech bubble is now drawn in code and `bubble.png` is not shown | same |
| `assets/sprites/timesheet.png` | PixelLab `create_image_pro` (32×32, 1 of 64 candidates), cropped to 21×24; its printed rules were wiped so the game draws one line per row of text; a nine-slice frame | same |
| `assets/sprites/desk.png` | PixelLab `create_image_pro`, 1 of 4 candidates | same |
| `assets/sprites/room.png` | PixelLab `create_image_pro`, 320×180, the round 8 scene as reference | same |
| | The wall clock's painted hands were removed by `tools/draw_extra_poses.py`; the game draws them by the time of day | |
| `assets/audio/sfx/*.wav` (17 effects: tap, tier_up, bank, phew, hm, sneeze, yawn, turn, look, scratch, stamp, grumble, quota, day_over, fired, win, confirm) | PixelLab `create_sound_effect`, 12 Dec 2026, one take each; silence trimmed, loudness evened (ffmpeg `loudnorm`), mono 22.05 kHz 16-bit; the tap cut to 0.15 s and the coins raised 12 dB by hand | PixelLab output, distributed under PixelLab's terms (no use for AI training) |
| `assets/audio/music/party.mp3`, `party_muffled.mp3` | PixelLab `create_music` "Busy Cat party loop" take 1 of 2 (song 3175d74e), made seamless with `make_music_loop` (song 98940634, loop 46.788–120.032 s); only the loop section kept (73.2 s), so Godot loops the whole file. The muffled mix is the same cut through two 450 Hz low-pass filters | same |
| `assets/sprites/sign_here.png`, `rosette.png` | PixelLab `create_image_pro` (32×16 and 16×16, style from `note.png`), 1 of 64 candidates each | PixelLab output, distributed under PixelLab's terms (no use for AI training) |
| `assets/sprites/cat_fish.png`, `cat_sleep.png` | PixelLab `create_image_pro` (reference and style: the `cat_work` frame), 1 of 4 candidates each, then `animate_image` (4 frames, the key pinned at both ends); packed onto the work pose's floor row | same |
| `assets/sprites/cat_call.png`, `cat_box.png` | Painted by `tools/draw_extra_poses.py` onto the `cat_work` frames: a red handset with a nod, and a box with a cactus and the goldfish with a shuffling walk. No generations | same |
| `assets/sprites/fishbowl.png` | PixelLab `create_image_pro` (24×24, style from `room.png`), candidate 54 of 64 picked by Elena on 12 Dec 2026, cropped to the bowl | PixelLab output, as the other sprites |
| `assets/icon.png` | Made in this repo from frame 0 of `cat_party.png` (head crop on the wall colour, scaled ×6), approved by Elena on 12 Dec 2026 | as `cat_party.png` |
