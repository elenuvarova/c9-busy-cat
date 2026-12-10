# Assets

Code in this repository is MIT-licensed (see `/LICENSE`). Art and audio in `assets/` are listed here with their source and licence.

Some sprites start as sketches generated with PixelLab and are redrawn by hand. PixelLab's terms allow distributing outputs but forbid using them to train AI models.

| File | Source | Licence |
|---|---|---|
| `assets/fonts/monogram.ttf` | datagoblin, https://datagoblin.itch.io/monogram (v1.1.0, downloaded from the author's page 8 Dec 2026) | CC0 1.0 (public domain), as stated on the author's page |
| `assets/fonts/PressStart2P-Regular.ttf` | CodeMan38, Press Start 2P (file from google/fonts `ofl/pressstart2p`) | SIL OFL 1.1, Reserved Font Name "Press Start 2P"; licence in `assets/fonts/PressStart2P-OFL.txt` |
| `assets/sprites/cat_party.png` | PixelLab `create_image_pro` (key pose, references: Elena's picked cat and the round 8 scene), then `animate_image` (8 frames, first and last frame pinned); packed with `tools/pack_sprites.gd`. Probe notes: `docs/img/probe-2/README.md`, round 9 | PixelLab output, distributed under PixelLab's terms (no use for AI training) |
| `assets/sprites/cat_work.png` | PixelLab `create_image_pro` key pose, `animate_image`; the first 2 of 4 frames kept (frames 3–4 closed the eyes); moved onto the party loop's floor row | same |
| `assets/sprites/boss_back.png` | PixelLab `create_image_pro` (bulldog from behind, references: Elena's picked bulldog and the round 8 scene), `animate_image` breathing loop, 4 frames | same |
| `assets/sprites/boss_turn.png` | PixelLab `animate_image`, 6 frames from the back pose to the round 8 front view (`dog-0`), plus the start frame | same |
| `assets/sprites/boss_look.png` | last frame of `boss_turn.png` | same |
| `assets/sprites/boss_angry.png` | PixelLab round 8 bulldog (`dog-3`, pointing and shouting), mirrored and moved onto the boss's floor row | same |
| `assets/sprites/desk.png` | PixelLab `create_image_pro`, 1 of 4 candidates | same |
| `assets/sprites/room.png` | PixelLab `create_image_pro`, 320×180, the round 8 scene as reference | same |
