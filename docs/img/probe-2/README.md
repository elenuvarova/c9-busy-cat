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

## Round 2 — same day: Elena's references and more styles

Elena asked for three looks by name (Ruiner, Disco Elysium, Into the Spider-Verse, then Arcane), then said: look for more styles and experiment, up to 300 credits, and can it be 2.5D pixel?

The prompts never name a game or a studio. Each describes the *traits* of a look (palette, line, light, camera), so the result is a style in that spirit, not a copy of anyone's characters, interface or art. The cat and boss stay ours.

![Elena's references](sheet-2.jpg)

![More styles](sheet-3.jpg)

Same test as round 1: the same scene text (`scene.txt` above), and the "boss looking" frame edited from the party frame. Where the boss came out with his tie on his back (the model's habit when someone faces away; it showed up in F, G, H, I, L and R), later prompts used a scene line saying the tie hangs in front of his chest. In F, G and J the party effects were adapted to the look (cyan and magenta laser dots, painted graffiti).

| | Look | Tries (party + look) | What came out |
|---|---|---|---|
| F | Dystopian neon, high camera (after Ruiner) | 2 + 1 | Black and blood-red smoke, hazard stripes, rain on the window. In the look frame the boss's gaze is a **red scan beam** onto the cat, which is a gameplay idea in itself: the player sees what the boss sees. From the steep camera the boss's face is small. v1 had the camera too low and the tie on the back. |
| G | Dystopian neon, close camera | 1 + 1 | The same world with big characters. The scan beam reads best here. Some confetti is left on the floor in the look frame. |
| H | Expressionist oil painting (after Disco Elysium) | 1 + 1 | Loose brushwork, a muted teal and ochre palette, edges fading into bare canvas. A grown-up, melancholy take on the joke. The boss's angry face is very good. The tie flies over his shoulder in the party frame. |
| I | Living comic book (after Into the Spider-Verse) | 2 + 2 | Hot pink and cyan, halftone, a starburst behind the dancing cat. The look frame adds a **close-up inset of the boss's face**, a real comic device, but the boss is then in the frame twice. The first look try added a caption box with text and was dropped. Little of the CMYK colour offset came through. |
| J | Painterly 3D (after Arcane) | 1 + 1 | The most cinematic cat of the whole probe: brush-textured fur, amber lamp light against teal haze. The party frame has graffiti with letter-like marks and a stray red tie floating; the look frame removed both. |
| K | **HD-2D (2.5D pixel)** | 2 + 1 | v2 is the real thing: outlined pixel sprites standing in a softly lit 3D room, with bloom, a window light shaft and tilt-shift. v1 had no pixels at all. |
| L | **3D pixel** | 1 + 1 | Low-poly 3D at low resolution with toon light and a 1-px outline. Clean and very readable. |
| M | 1930s rubber hose | 1 + 1 | Pie-cut eyes, white gloves, film grain and a vignette. The cat is the funniest in this style. |
| N | 1960s title graphics | 1 + 1 | Mustard, olive and teal cut-paper shapes. Stylish; close to D but warmer. |
| O | Symmetrical pastel diorama | 1 + 1 | A dead-centre frontal camera, boss and cat in two pastel rooms side by side. The deadpan fits the "boss looking" beat well. |
| P | Red-black graphic RPG | 1 + 1 | Red slashes and halftone frame the scene; loud and cool. The slashes would compete with the game's interface. |
| Q | Papercraft | 1 + 1 | Came out closer to soft 3D toys than to paper; the paper look is weak. |
| R | Inked mythic-comic | 1 + 1 | Thick ink and chunky shadows, isometric from above. Solid, but less distinctive than A or J. |
| S | Minimal pastel 3D | 2 + 1 | The plainest look, and funny because of it. v1 came back as a 2×2 comic strip instead of one frame. |
| T | Retro-futurist corporate | 1 + 1 | A green carpet, ceiling light panels, a beige terminal, cold light. The most "office" of all and eerie, but the characters are small and the frame is dark. |

### Can it be 2.5D pixel? Yes, three ways in Godot

1. **HD-2D (K).** 2D pixel sprites on billboards in a 3D room with real lights, shadows, bloom and depth of field. The characters stay drawn by hand (or by PixelLab); the room is 3D. It needs the Forward+ or Mobile renderer for good bloom and depth of field. **The project uses Compatibility for the web build**, which supports only a little glow and no depth of field, so the web build would lose most of the look.
2. **3D pixel (L).** The whole scene in low-poly 3D, rendered into a 320×180 viewport and scaled up by whole numbers. Poses become animation of one rigged model, so the ~46 hand-drawn frames turn into one cat model and one boss model with clips. It keeps the current canvas, and it works in Compatibility (toon shading and outline are simple shaders).
3. **Lit 2D pixel.** Ordinary pixel sprites plus normal maps (PixelLab `create_normal_map`) and `Light2D`. The desk lamp, the disco ball and the window then really light the cat and the boss. This is the cheapest step from C′, and it works in Compatibility and on the web.

None of these was tested in the engine in this probe; they are concept frames. The next step for a 2.5D winner is a small scene in Godot, checked in the web build.

### Cost of round 2

Higgsfield Nano Banana Pro, 2 credits an image: **72 credits** (5216.5 → 5144.5), 36 images including retries. Probe 2 in total: **94 credits** of the 300 allowed. One request (I, first try) waited about 15 minutes in Higgsfield's queue and then arrived; it is the party frame used.


## Round 3 — same day: who the characters are, and new shots

Elena wasn't sold on round 2 ("dunno"). The likely reason: all 25 pairs were the same shot, so the styles blurred together. Round 3 changes the **characters** and the **shot** instead of only the paint.

![Twelve characters in three styles](sheet-4.jpg)

![Five new shots](sheet-5.jpg)

### Character lineups (`r3-cats-*`, `r3-boss-*`)

Six cat interns and six bosses, each set drawn in painterly 3D (J), 1930s rubber hose (M) and 3D pixel (L), one image per set. Each character has its own silhouette so it reads at 3 m.

- **Cats:** a round ginger tabby, a lanky black cat with yellow eyes, a nervous sphynx in a cardigan, a tiny grey kitten in glasses with a huge badge, a grumpy white Persian in a tie, a Siamese in a hoodie with headphones.
- **Bosses**, each with a red tie, and the animals each "turn round" in their own way: the human manager; an **owl** (turns its head 180° and keeps its body still); a **chameleon** (two eyes looking separately, so the boss can watch two places at once); a bulldog; a tall **crow** (a sharp beak to point with); a hippo.
- The model kept the same twelve across all three styles. The 3D-pixel row already looks like game sprites. One flaw: the painted human boss's mug says "BOSS".

### Five new shots (party → boss looking)

| | Shot | Style, characters | What came out |
|---|---|---|---|
| U | Owl boss in the foreground, back to us | oil painting (H), owl + ginger cat | The **owl's head turns a full 180° while the body stays put**. The strongest "turn" of the whole probe, and an animal joke in itself. |
| V | Stealth-game floor plan from straight above | minimal pastel 3D (S), chameleon + ginger cat | Each eye casts a yellow vision cone; in the look frame one cone turns **red** and lands on the cat's desk. Reads as a game at once; the cat is small. |
| W | Over the boss's shoulder | rubber hose (M), bulldog + ginger cat | The bulldog fills the foreground with his newspaper, the cat dances on its desk far away. In the look frame he squints over his shoulder. We see the room as the boss does. |
| X | Split screen | 1960s graphics (N), crow + black cat | Two panels with a black bar between them. In the look frame the crow leans its beak over the bar. Very stylish, and the bar could carry the timer. |
| Y | Noir with one colour | black and white with red, human silhouette + Siamese | The weakest. The party frame has "MANAGER" on the door; in the look frame the shadow doesn't reach the cat, and the cat is hard to see in the dark. |

All five pairs again kept the same room and characters from the party frame to the look frame, with no retries. Round 3: Higgsfield **32 credits**, 16 images (5144.5 → 5112.5). Probe 2 in total: **126 credits** of 300.

## Round 4 — same day: Elena's pick

Elena picked two characters from the rubber-hose lineup: **the lanky black cat** and **the bulldog boss**, and asked for **a smaller cat**. Both were cropped from `r3-cats-M` / `r3-boss-M` and given to every request as image references (`evidence/probe-2/r4-*-ref.png`).

![Elena's pick](sheet-6.jpg)

| File | What | What came out |
|---|---|---|
| `r4-scale.jpg` | size comparison | The cat is now short with a bigger head, reaching the middle of the bulldog's chest. Big square boss, small skinny intern: the silhouettes cannot be confused. |
| `r4-catposes.jpg` | six cat poses | Phone, joystick, headphones and chips, full party, working, caught (fur on end). The same cat in every pose. The model added an extra bulldog at the left and split "working" into two drawings. |
| `r4-dogposes.jpg` | six boss poses | From behind, ear twitch with a "?" puff, mid-turn, the stare, red-faced fury with steam, the sneeze. All six match the game's boss moves. The "?" is punctuation, not a word. |
| `r4-scene-party.jpg`, `r4-scene-look.jpg` | the scene pair | Warm watercolour office, a typewriter and an old monitor. The bulldog turns, the cat sits bolt upright with a bead of sweat. |
| `r4-at-320x180.png` | **the scene pair shrunk to the game's 320×180 canvas** and shown ×3 | **It reads.** Both characters, the turn, the sunglasses and the sweat survive, thanks to the thick ink line. Edges are softer than true pixel art. To keep the line crisp, a 640×360 canvas would be the safe choice. |

The originals were drawn as one-off pictures. For the game, each pose would still need to be redrawn as clean frames on a transparent background, and loops of 2–4 frames are still untested.

Round 4: Higgsfield **12 credits**, 6 images, one of them a wasted try. The first size comparison only received the cat reference because the script sent one reference image; it was fixed to send several. Probe 2 in total: **138 credits** of 300.

## Round 5 — same day: does the cat hold up as an animation loop?

The question: AI keeps one character across single poses, but does it hold across the frames of a loop? Test pose: "full party", 4 frames, the small black cat from round 4.

| File | Method | What came out |
|---|---|---|
| `r5-sheet.jpg` | Nano Banana Pro draws the 4 frames as one sprite sheet, cat reference attached | **Failed.** The poses are fine, but the cat lost his shirt, badge and gloves, and his height changes from frame to frame. |
| `r5-sheet-v2.jpg`, `r5-sheet-4frames.gif` | same, plus the clean pose as a second reference and a line that the shirt, badge and gloves must stay | The outfit holds now. The height still jumps (frame 1 short, frames 2–4 long-legged, no longer "small"), and the horn disappears in frame 4. It works as key poses, but not as a loop. |
| `r5-pose.jpg` | one clean party pose on a plain background | On model: shirt, badge, gloves, sunglasses, horn. Used as the video's first frame. |
| `r5-dance-video.gif` (from `evidence/probe-2/r5-dance.mp4`) | **Kling 3.0** image-to-video, 5 s, from `r5-pose`, static camera | **Holds.** The same cat in every frame, with a bouncy rubber-hose dance (kicks, waving gloves, dust puffs). The very last frame of the clip is smeared and was dropped. |
| `r5-dance-4frames.gif` | 4 frames picked from the video (0.50, 1.00, 1.25, 1.75 s), played at 4 fps | A usable party loop: kick, kick, down, kick. All four frames are the same character. |
| `r5-dance-4frames-game-size.gif` | the same loop with the cat about 72 px tall (his size on a 320×180 canvas), shown ×3 | The silhouette and the kick read. **The sunglasses and the badge turn to mush**, and sunglasses are the main sign of "party". At 320×180 the props need to be drawn larger than life, or the canvas raised to 640×360. |

**Conclusion:** for this style, **video first, then pick frames** is the route that keeps the character consistent. Drawing a sheet in one go does not. To use the frames in the game they still need the grey background removed and a clean-up pass (lines, size, ground line). That clean-up is untested.

Round 5: Higgsfield **12.25 credits** (3 images at 2, one Kling 3.0 clip at 6.25). Probe 2 in total: **150.25 credits** of 300.

## Round 6 — same day: the cat as a Rive cut-out rig

Elena asked to try Rive. Rive has **no Godot runtime** (its docs and CLI never mention Godot), so Rive is used here as the **animation tool**, and its frames are baked into PNG sprites for Godot. Nothing was published or pushed to a Rive account. The CLI is not signed in, so no `.riv` was written. Every check below used the local `--verify`, `inspect` and `--screenshot`. Because nothing is published, the Free plan's splash does not apply.

**1. Parts.** Nano Banana Pro drew the cat as a cut-out puppet parts sheet on chroma green (`r6-catparts.jpg`, 2 credits). It came back as a 5×3 grid instead of 3×3, with two copies of some parts and some empty cells. A throwaway Godot script keyed out the green, cleaned the green fringe and trimmed each part: head, grinning head, shirt with badge, arm, glove, leg, tail, sunglasses, party horn. The arm's own sleeve was cut off so the arm comes out of the shirt's cuff.

**2. Rig** (`r6-rive-rig/scene.rml`, written by hand in RML; the part PNGs sit beside it). A node per joint (hips, neck, shoulders, hands, legs, tail), each part an `Image` on its node, the arms behind the shirt.

- Two animations: **Work** (48 frames: a slow breath and small typing twitches, hands at the hem) and **Party** (30 frames at 60 fps: two bounces with squash and stretch on the shirt, arms up and waving, alternate kicks, head tilting, sunglasses, horn and the grinning head on).
- A state machine driven by one view-model boolean, `party`, switches between them **instantly**, the same way the game's switch works.
- `rive . --verify` and `rive inspect . --summary` report 0 errors and an empty problems list.

**3. Baked** with `--screenshot --advance=N` (with `--data=party=true` for the dance) on a green backdrop, then keyed to alpha with ffmpeg:

| File | What |
|---|---|
| `r6-rive-poses.jpg` | work, then two party frames, as rendered by Rive |
| `r6-rive-party.gif` | the party loop, 10 frames at 20 fps |
| `r6-rive-switch.gif` | work → party → work, cut instantly as in the game |
| `r6-rive-party-game-size.gif` | the cat about 72 px tall, ×3: the face (grin, sunglasses, black head) **merges into one dark blob**. An earlier version of this README said the sunglasses still read; that was wrong |
| `r6-rive-party-sheet.png` | 10 transparent frames in a row, ready for a Godot `SpriteFrames` |

**Elena's verdict: bad.** Looking again, she is right:
- It reads as a paper puppet, not a cartoon cat. The limbs are straight sticks turning at a joint, with no knees or elbows. The shirt hangs as if on a hanger and never moves, there is no neck, and the head sits on top.
- The AI-drawn parts were never meant to join: there is no overlap at the joints.
- The loop is choppy: 10 frames, and the first two are the same.

A cut-out rig from AI-generated parts is a dead end. A Rive rig only looks alive with parts drawn **for** rigging by a person, with overlapping joints and bending limbs, and that is an animator's weeks, not an evening. The round 5 video route looked far more alive.

**Compared with the video route (round 5), in principle:** the rig gives a character that **cannot drift**, because it is the same drawings every frame. It also gives exact timing, a clean transparent background and an instant switch, and every new pose is a few keyframes rather than a new generation. It costs stiffness: rigid parts rotating at joints, with no bending noodle limbs yet (Rive can do that with image meshes and skinning, untested here), and no secondary motion. The feel was set by numbers, not judged in motion by a person.

**What is not done:** the bulldog rig (his turn needs a back, a side and a front head, so it is image swaps plus rotation), bending limbs, the cat seated at a desk, and loading the sheet into the game.

Round 6: Higgsfield **2 credits**. Probe 2 in total: **152.25 credits** of 300.

## Round 7 — 10 December: the cat as a Rive rubber-hose rig, rebuilt

Round 6 failed because of how it was built, not because of Rive: rigid PNG limbs turning at one joint, legs hanging under the hips with no IK, every part keyed on the same frames with the same curve, a shirt that only squashed, poses set from numbers, and a 10-frame loop whose first and last frames were the same. Round 7 rebuilds the rig with those six faults in mind. Rive is still only the animation tool (it has no Godot runtime), and everything stayed local: no login, no push, no `.riv` on disk, no Higgsfield credits.

**Step 0, one arm** (`r7-arm-probe.png`, project in `r7-rive-rig/step0-arm/`). Two bones, an `IKConstraint`, and a vector path with only two points, shoulder and wrist. Each point's bezier handle is skinned to its own bone, so when the joint bends, the handles turn with the bones and the line draws an **arc, not an elbow**. Five target positions all gave a smooth hose. The side the arm bends to is `invertDirection`, which can be keyed per animation.

**Step 1, the rig** (`r7-rive-rig/scene.rml`, written by hand, about 700 objects):

| Part | How |
|---|---|
| Arms, legs | skinned two-point hoses (outline stroke + fill stroke), two bones each, IK to a hand or foot target |
| Feet | vector paws on the leg targets, planted on the floor while the hips move |
| Tail | one path over a chain of five bones; each joint vertex has its handles on the bones either side |
| Sleeves | the arm's own path again, trimmed (`TrimPath` 0–0.46) and stroked in shirt colours, with a rolled cuff, so the sleeve bends with the arm |
| Shirt | the round-6 PNG with its hanging sleeves clipped off along the armholes (`ClippingShape`), on a chest node that leans and squashes |
| Head | round-6 PNGs in a `Solo`: the plain face (with vector eyelids for a blink) or the grin with sunglasses and horn |

A skinned path ignores its shape's transform, so the hose shapes sit wherever the draw order needs them (arms over the shirt, legs and tail under it), with bind poses in artboard space. `rive . --verify` and `rive inspect . --summary`: 0 errors, empty problems list. All 152 `cubic` keys carry an ease curve.

**Step 2, two animations, keyed by hand:**
- **Party**, 1 s, posed against the round-5 Kling clip: crouch, push, top with a side kick of one leg, landing with squash. The hips lead; the chest follows 2 frames later, hands 3–4, the head 4 and leans against the body, each tail joint 3 more frames than the one before. After a first pass looked too upright next to the clip, the crouch, lean, head tilt and kick height were exaggerated.
- **Work**, 2 s: hands bobbing alternately, a breath, small nods, one blink, a slow tail sway.
- The `party` boolean switches them instantly, as before.

Baked at 12 fps (every 5th frame of 60 fps keys): 12 Party frames, 24 Work frames.

| File | What |
|---|---|
| `r7-arm-probe.png` | step 0: one hose arm at five IK targets |
| `r7-rive-party.gif`, `r7-rive-work.gif` | the two loops at real tempo |
| `r7-rive-vs-kling.gif` | the Kling clip and the rig side by side at 12 fps |
| `r7-rive-party-game-size.gif` | the cat 432 px tall: 72 game units at ×6 on a 1080p screen, *if* the game draws the larger texture at that scale (not yet checked in a web build) |
| `r7-rive-sheet.jpg` | all 36 frames |

**Measured:** loop seams match (frame 0 against the frame one loop later: PSNR about 60 dB, the same picture up to anti-aliasing); no two consecutive frames are identical; the standing paw's pixels do not change across the Party loop; no frame touches the artboard edge.

**Still weaker than the video:** flat front view only (no three-quarter head turn), legs bend in one arc rather than the clip's zigzag, the shirt does not flap, no smears, dust puffs or motion lines. Typing reads as bobbing hands without a desk in front. Timing and liveliness were set without anyone watching them move.

**Elena's verdict:** not given on its own; the same evening she picked the round 8 pixel cast instead, so this rig is not carried forward.

## Round 8 — 10 December: Elena's cast as pixel art

Elena asked to see the black cat and the bulldog in pixel art. PixelLab `create_image_pro`, with the round 4 references (`r4-cat-ref`, `r4-dog-ref`, `r4-scale`, `r4-scene-party`) passed as labelled reference images. Every preview here is ×4 nearest-neighbour. The native-size originals are in `evidence/probe-2/r8-pixel/` (not in git).

| File | Canvas | What came out |
|---|---|---|
| `r8-pixel-cat.png` | 96×96, 4 candidates | All four are clearly the same cat: big head, yellow eyes, shirt, badge, gloves, curled tail. The model added poses on its own: a wave, a clipboard, a raised finger. |
| `r8-pixel-dog.png` | 128×128, 4 candidates | On model in all four: jowls, braces, red tie, gloves, brown shoes. Three of the four already work as game poses: standing, shaking a fist, pointing and shouting. |
| `r8-pixel-duo.png` | 128×128, 4 candidates | The two side by side at roughly game size. The size difference holds, with the cat's head at the bulldog's chest. The bulldog crossing his arms (4th) is a ready-made "boss looking" pose. |
| `r8-pixel-scene.png` | **320×180, the game's canvas**, 1 image | The whole party frame on the real canvas. It reads: the bulldog's back with gloves clasped behind him, the cat in sunglasses with the horn and both arms up, a disco ball, confetti, a lamp, a window. The pixels are clean and even, unlike concept C. |

Cost: 40 PixelLab generations (4 calls × 10), no Higgsfield credits. These are single images, not frames yet: the next test is whether `animate_*` or a cut from these keeps the cat on model across a 4-frame loop.

**Elena's verdict (10 December):** "we take them". The pixel cat and bulldog are the game's cast, on the current 320×180 canvas.

## Round 9 — 10 December: does the pixel cast hold up as animation?

Round 8 gave single images. Round 9 asks whether PixelLab keeps the cat and the bulldog on model across the frames of a loop, which is the main production risk.

**1. Two missing key poses**, `create_image_pro` with the round 8 originals as labelled references (`cat-0` and `dog-0` for the character, the round 8 scene for the pose):

| File | What came out |
|---|---|
| `r9-cat-party-keys.png` | The cat standing in the party pose, 96×96, 4 candidates: sunglasses, horn, arms up, one knee lifted. All four on model. No. 2 (symmetric) was kept. |
| `r9-dog-back-keys.png` | The bulldog from behind, 128×128, 4 candidates: back of the head, braces crossing in a Y, gloves clasped behind. All four on model. No. 1 was kept: same height and stance as `dog-0` from the front. |

**2. Animation**, `animate_image` with the key pose as the first frame. For the cat the same pose is also the last frame, so the loop closes; for the bulldog the last frame is `dog-0`, his front view.

| File | Frames | What came out |
|---|---|---|
| `r9-cat-party-8f.gif`, `r9-cat-party-8f-strip.png` | 8 | **Holds.** Shirt, badge, gloves, sunglasses and horn are there in every frame and the height does not jump. Arms wave, knees kick in turn, the tail swings. The loop closes smoothly. |
| `r9-cat-party-4f.gif` | 4 | Also on model, but the four poses differ less: it reads as a bob more than a dance. |
| `r9-dog-turn-6f.gif`, `r9-dog-turn-6f-strip.png` | 6 | **A real turn.** Back → hands come apart and the shoulders shift → three-quarter back → profile with the tie swinging out → three-quarter front with a scowl → full front. Frames 1–2 are exactly the "shoulders turning" tell the game needs before the look. The GIF holds the stare and cuts back. |
| `r9-dog-turn-4f.gif`, `r9-dog-turn-4f-strip.png` | 4 | **Fails.** With too few frames the model morphs instead of turning: a face shows through the back of the head, the braces jump from back to front. |
| `r9-cat-party-3m.gif`, `r9-dog-turn-3m.gif` | — | Both at 1.5× native, which is roughly what a 1080p booth screen at ×6 looks like from 3 m. The sunglasses, the horn and the bulldog's profile with his tie still read. |

**Conclusion:** the round 5 problem (the cat losing his outfit or his height between frames) does not appear here. Text-driven animation from a pinned first and last frame works for this cast, provided the clip has enough frames: 8 for a loop, 6 or more for a turn. No hand-drawn fallback is needed for these two.

Cost: 20 PixelLab generations for the keys, 6 for the four animations. Originals in `evidence/probe-2/r9-anim/` (not in git).

## Next

One real in-game frame in the web build: room, desk, cat and boss as sprites, with the interface, built so the grey shapes stay as a fallback for any pose without a sprite. The old solo loop is kept under the tag `solo-loop`; the 13 December playtest runs the duel.
