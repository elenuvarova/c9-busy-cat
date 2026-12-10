# Probe 2 — 10 Dec 2026: what the game should look like

Probe 1 asked *who* the cat and the boss are; it came out as flat, ordinary pixel art. This probe asks how the whole game should *look*: style, light and camera together, at a quality fit for the booth. Concept frames for Elena to choose from, not game art. Nothing here goes into `assets/`, and the grey prototype for 13 December is untouched.

![All five directions](sheet.jpg)

## The test

Every direction draws the same room twice, because the game's main joke is the switch:

1. **Party** (`*-party.jpg`): the boss has his back turned; the cat, in sunglasses under a disco ball, blows a party horn. Confetti, coloured light.
2. **Boss looking** (`*-look.jpg`): one second later. The boss has turned round, the cat is stone-faced over a spreadsheet, the party is gone.

The second frame was made **from the first one as a reference image**. This also tests whether a style keeps the same characters in a new pose, which is the main production risk.

Characters as in probe 1: a ginger tabby intern with a badge, and a human boss in a white shirt and red tie. Who the boss really is is not decided here.

## Tools and cost

- **Higgsfield, Nano Banana Pro** (`nano_banana_2`), 16:9, 2k (2752×1536). 2 credits per image, not the 0.75 the plan assumed (that was GPT Image on 8 Dec). 11 images, **22 credits** (5238.5 → 5216.5). One "boss looking" request (D) failed in transit with no charge and was resent.
- **PixelLab `create_image_pro`**, 320×180, frame C as the style image, 32 colours max. 1 call, **10 generations**, first try kept.
- Originals in `evidence/probe-2/` (not in git); 960×540 JPEG copies here. `sheet.jpg` was put together by a throwaway headless Godot script (captions rendered with AppKit).

## Prompts

Every frame shares one scene text; only the style and camera lines change.

**Shared scene:**

> SCENE (same in every frame): a small cramped office at dusk. In the back of the room, near a tall window with blue evening light, a big BOSS stands at a filing cabinet with his BACK turned to the viewer: heavy-set middle-aged man, white short-sleeved shirt, bright red tie, bald spot, coffee mug in hand. In the foreground, at a messy desk with a laptop and a green-shaded desk lamp, sits the INTERN: a ginger tabby cat in a loose blue office shirt with a white ID badge on a lanyard. A potted plant, a water cooler, sticky notes on a corkboard, a wall clock reading 4:55. ACTION: the cat is secretly partying while the boss is not looking — wearing pixel-style sunglasses, one paw raised, mouth open in a grin, a tiny disco ball hanging from the desk lamp throwing coloured light spots across the walls, confetti in the air, a party horn. The laptop screen shows a spreadsheet nobody is looking at. Comedic, readable silhouettes, game key art for a cosy comedy game. No text, no letters, no logos, no UI, no watermark.

**"Boss looking" edit** (same text for all five, party frame attached as the image reference):

> Edit the reference image. Keep EXACTLY the same art style, same room, same furniture, same camera angle, same framing, same two characters with the same outfits and proportions. It is now one second later: the BOSS has turned around and stares straight at the cat with narrowed suspicious eyes and one raised eyebrow, coffee mug still in hand, his face and red tie now visible. The CAT sits stiffly upright, both paws on the laptop keyboard, NO sunglasses, a blank stone-faced expression, eyes fixed on the spreadsheet on the screen, one small bead of sweat on its forehead. Remove the disco ball, all confetti, the party horn and all coloured disco light spots; only the plain warm lamp light and the cold blue window light remain. No text, no letters, no UI.

**Style and camera lines** (placed before the scene text):

A. STYLE: hand-painted stylised 2.5D diorama, like premium indie game concept art. Chunky soft rounded "puffy" shapes, clay-like volumes, painterly brush texture. Warm orange lamp light against cold blue window light, visible light shafts with dust, deep purple shadows, rich saturated palette. CAMERA: three-quarter view looking down into the room at about 35 degrees, room cut open like a dollhouse, characters large in frame, the cat in the foreground taking about a third of the frame height.

B. STYLE: hand-painted stylised isometric diorama, premium indie game art, chunky soft rounded "puffy" shapes, painterly texture, warm orange lamp light vs cold blue window light, light shafts, deep purple shadows. CAMERA: true isometric projection (2:1), the whole room visible as a floating cut-away cube on a dark plain background, characters small, the entire office floor plan readable.

C. STYLE: rich high-end pixel art, low resolution with crisp visible pixels, limited 24-colour palette, dramatic lighting: warm lamp pool, cold blue window light, dithered light shafts, deep indigo shadows, coloured disco light spots on walls. Like a modern atmospheric pixel art adventure game, not flat. CAMERA: three-quarter view slightly from above into the room, characters medium-large.

D. STYLE: bold flat graphic poster illustration, thick black outlines of even weight, only 2-3 tones per colour, hard-edged cel shadow shapes, limited palette of cream, tomato red, teal and mustard, halftone dots in the shadows, mid-century screen-print feel. CAMERA: straight side view like a stage, flat staging, characters very large: the cat and its desk fill the right half, the boss fills the left background.

E. STYLE: handmade toy miniature diorama photographed with a macro lens: characters sculpted from plasticine/clay with fingerprints visible, furniture made from cardboard, felt and painted wood, tiny real LED lamp. Soft warm practical light, cool blue fill from the window, shallow depth of field with blurred foreground and background edges, tilt-shift look. CAMERA: three-quarter view down into an open-front miniature set, characters large.

For E, the first party frame had the boss facing the camera, which breaks the joke. v2 changed the boss's phrase to "seen strictly FROM BEHIND, we see only the back of his bald head and his back, his face is NOT visible, he looks out of the window".

**PixelLab C′:** the shared scene rewritten for one 320×180 canvas: back-left window and the boss with his back turned at a filing cabinet, foreground-right cat at the desk with sunglasses and a party horn, disco ball from a green banker's lamp, "warm lamp pool, cold blue window light shaft, deep indigo shadows".

## What came out

| | Direction | Tries | What came out |
|---|---|---|---|
| A | Painted diorama, angled cut-away room | 1 + 1 | The strongest frame. Thick, soft shapes, a warm lamp against a blue window, a purple shadow. The boss's turn reads at once: a scowl, a mug, the tie now in front. The cat's switch to "sweaty, blank, paws on the keys" is very clear. The pair is the same room down to the sticky notes. |
| B | Painted isometric, the whole room | 1 + 1 | Same look as A, but the characters are about a quarter of the frame's height. The joke still reads at full size, and is already weak on the sheet. A third of the frame is empty dark background. The party horn stayed on the desk in the "look" frame. |
| C | Lit pixel art (concept) | 1 + 1 | Atmospheric and not flat: a dithered light shaft, an indigo room. The boss turns his head over his shoulder, a good "caught" pose. It is a painting *of* pixel art (pixels of uneven size), so it shows the mood, not something that can be built. |
| C′ | Real PixelLab frame, 320×180 | 1 | It works on the actual canvas. The boss's back, the cat in sunglasses with a horn and badge, confetti, a lamp and a window all read. About 50 px of the cat shows above the desk, a bit less than the 64 px in the plan. Lighting is flatter than C: no light shaft. |
| D | Flat graphic poster, side view | 1 + 1 (+1 resend) | The boldest and most legible from a distance: huge cat, strong red/teal/mustard, halftone. The switch reads at thumbnail size. The boss is small and the room flat; less "cosy". In the party frame the clock shows a digital "4:55", which counts as text. |
| E | Toy miniature, clay and cardboard | 2 + 1 | Charming and the most "real": fingerprints, cardboard edges, a tilt-shift blur. v2 fixed the boss's turn. The boss's look of disbelief is funny. It is the hardest to turn into a 2D game: every pose is a sculpt or a 3D render. |

All five keep the same characters between the two frames (outfit, badge, tie, room). So drawing the second pose from a reference works with this model, for every style.

## What the whole game would cost in each style

The art list in `docs/plan.md` (Phase 3) needs about **22 cat frames** (four fun tiers ×4, two "working" poses ×2, caught, smear) and about **24 boss frames** (back turned, ear, turn ×3, look ×2, lean ×2, sneeze and yawn ×3, angry ×2, leave and enter ×4), plus room, props and interface.

| | Canvas | Character frames | Holds one character? | Readable at 3 m? |
|---|---|---|---|---|
| A | Must change: painted art needs at least 960×540 (or 1920×1080 with `canvas_items` scaling). Pixel-perfect integer scaling goes. | ~46 painted frames. AI keeps the look for single key poses, but not across 4-frame loops; tiers would become 1–2 key poses with tweens (squash, bob). | Yes for single poses (this probe). Animation frames are untested. | Yes: big characters, clear faces |
| B | Must change, same as A, and the characters would need about 2× more pixels to read | Same as A | Yes | **No.** The cat and boss are too small at booth distance |
| C / C′ | **Stays 320×180** | ~46 pixel frames; PixelLab already has character and animation tools for this. Cheapest route | C′ is one frame; holding the cat across poses is untested in this style (probe 1's tiers held well in flat pixel art) | Yes for the silhouette; at about 50 px above the desk the poses need exaggeration |
| D | Must change (vector-like flat art at 960×540+), or redraw by hand as clean flat shapes, which is easy to do by hand or as SVG | ~46 frames, but flat shapes are the easiest to redraw consistently and to animate with cut-out parts (arm, head, glasses) | Yes | **Best of all five.** Huge shapes, 2–3 tones |
| E | Must change (photo-like frames at 1920×1080) | Each pose is a new render. To animate, it would need real 3D (Blender clay shader) or stop-motion. Most expensive by far | Yes for stills | Yes |

**My reading for Elena:** A is the "wow" frame. D is the most practical for a booth (it reads from 3 m, and the cut-out animation is cheap). C′ is the only one that ships on the current canvas without changes. A mix worth trying is **A's light and soft shapes with D's side view and big characters**. Elena decides.

## Next

Elena picks a direction (or a mix). For the winner: one real in-game frame with the interface, and a short plan for canvas, scene layout and pose list. The 13 December playtest runs on the grey prototype in any case.
