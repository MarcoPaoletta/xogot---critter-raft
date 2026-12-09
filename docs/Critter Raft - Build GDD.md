# Critter Raft: Build GDD

Xogot x Letta Corporation, video 2 of the 6 month agreement (Xogot for Mac). Gemini 4 Neon, running through Google Antigravity as an external agent inside Xogot Chat (ACP), builds the whole game in Xogot for Mac with the Xogot editor tools and Xogot's `xo` command line in codemode, guided by Xogot's skill file for external agents.

> A cozy physics game: you stack round little animals onto a tiny log raft drifting down a river. Every dock adds new passengers with their own shape and weight, and the river rocks your wobbly tower, so each drop is a small balancing puzzle. Nobody gets hurt: a critter that tips over just paddles back, and the taller the tower that reaches the picnic at the end of the river, the bigger the feast.

## Quick gameplay (read this first, it decides everything else)

- **Signature mechanic:** hold a critter above the tower, aim it with the landing shadow, rotate it, drop it, and watch the tower wobble and settle. On screen within 5 seconds of pressing Play. The viewer must see in the first 10 seconds: a critter hovering over the raft, a soft round shadow on the tower, the drop, a squash on landing and a visible wobble that settles without collapsing.
- **Supporting mechanics (2):** (1) leaning the raft against the river's waves while sailing, read on the balance meter; (2) critters that fall off swim along and rejoin the queue at the next dock.
- **Levels:** one river, four short sections, each with its own look:

| # | Section | What it shows on camera | Target time |
| :-- | :-- | :-- | :-- |
| 1 | Sunny Meadow | Dock 1, first four critters, calm water, the tower learns to wobble | dock about 30 s, sail about 37 s |
| 2 | Pine Bend | Dock 2, three curves through a pine gorge, centrifugal lean, first real balancing | dock about 25 s, sail about 37 s |
| 3 | Whitewater Rapids | Dock 3 (the slippery Seal), boulders, foam, mist and five telegraphed rapid hits | dock about 25 s, sail about 28 s |
| 4 | Golden Hour | Dock 4 (the heavy round Whale on a tall tower), sunset, two slow swells, lanterns lead to the picnic | dock about 20 s, sail about 40 s |
| End | Picnic Meadow | The raft docks, critters hop onto the blankets, the feast scales with the tower, three stars | about 15 s |

- **Full run:** about 4 to 5 minutes for a competent player.
- **Not built:** no other rivers or levels, no shop, no unlocks, no save progress, no steering of the raft, no timer, no game over, no online, no character customization, no tutorial screens (the first dock teaches by doing, with one line of hint text).
- **Cut order if time runs short:** (1) picnic tiers reduced from three to two, (2) section 4 swells, (3) ambient river life (Fugu, butterflies, fireflies), (4) touch rotate buttons on desktop. Never cut: the drop feel, the physics stability, the balance meter, the four section looks, the OBS performance budget, the juice of landing and splashing.
- **Acceptance:** Play to the first drop in under 10 s; full run under 5 min; the four sections are distinct in a 320 px thumbnail; the drop mechanic passes the perceptual gate before section 2 is dressed.

## Hard rules for this build

1. **Xogot for Mac only.** You work inside Xogot Chat with Xogot's own tooling: the Xogot editor tools that Xogot exposes to you over ACP, and the `xo` command line in codemode, as documented by Xogot's skill file in `.agents/skills/xogot/SKILL.md`. No other editor bridge, MCP server or plugin. If the skill file and this GDD disagree about a command, the skill file wins for commands, this GDD wins for the game.
2. **Never change the engine stamp after Xogot converts the project once.** The project is stamped `4.8` Mobile. Never open it in a desktop Godot.
3. **No Kenney, anywhere:** no models, UI, audio or fonts from Kenney. Packs: the four CC0 packs in `docs/ASSETS.md`. Everything else is authored in this project from simple shapes and materials.
4. **Every game element is its own saved scene with named, editable nodes**, and levels compose instances (Section 15). Marco must be able to select a dock, a rock or a critter in the editor and move it while recording. Runtime spawns instantiate saved scenes.
5. **Build the whole game end to end without stopping or asking whether to continue.** Verifying is something you do, not something you ask. The only valid stop is a genuine external blocker after retrying (Xogot cannot be reached at all), plus the plan limits rule of `AGENTS.md`.
6. **Plain commits only.** One commit per step of Section 20, message says what the step was. No version tags, no version branches, no "V1" anywhere: Marco names versions himself.
7. **Cozy:** nobody gets hurt, nothing dies, no game over. The `dead` animation range of the packs is never used.

## 0. Engine, tools and inputs

| Piece | What |
| :-- | :-- |
| Engine | Xogot for Mac (Godot 4.8), Mobile renderer, landscape, 1920 x 1080 design size, `canvas_items` stretch with `expand`. Physics: Jolt Physics at 120 ticks per second with physics interpolation on (already in `project.godot`). If this Xogot build has no Jolt, switch to the default 3D physics, keep every rule of Section 5 and raise solver iterations to 16; log it. |
| You | Gemini 4 Neon through Google Antigravity, running as an external agent inside Xogot Chat, with the project open in Xogot for Mac. Start by reading the open scene with the Xogot editor tools, then check `xo doctor` and `xo list` and follow the codemode workflow of the Xogot skill file. |
| Game dev skill | `skills/game-dev/SKILL.md` and its references, especially `references/quick-gameplay/`, `references/xogot-xo/` (measured `xo` traps), `references/playtest-qa-gates/` and `references/game-optimization/`. It holds the quality bar. This GDD wins where they differ. |
| Concepts | `Concepts/Critter Raft - 1 Gameplay.png` (sailing with the HUD), `Concepts/Critter Raft - 2 Rapids on iPad.png` (rapids, touch controls), `Concepts/Critter Raft - 3 Picnic Ending.png` (docking at the picnic, stars). They are AI illustrations of the target, not renders: match their mood, palette, camera and HUD layout, never their exact models. |
| Assets | `docs/ASSETS.md`: the four packs, the 12 critters with scale, size, mass, collider and friction, the nature kit scale. |

## 1. Look and concept match

- Cozy, saturated, sunny low poly. Turquoise water with white foam, bright green banks, round critters with big eyes, warm wood, red and white picnic checks, pastel bunting.
- The camera of Concept 1: third person perspective, behind and above the raft, the river and the horizon ahead. Never isometric, never orthographic.
- **Concept match protocol** after every visual step: take a game screenshot with `xo` from the same kind of camera as the concept, put it side by side with the concept in `docs/records/evidence/`, list the three biggest differences (palette, light, density, scale, HUD) and fix them before moving on. Gobkit models are unlit style with one atlas: keep them unshaded or lightly shaded so they read like the concepts, and let the world carry the light.

## 2. World and scale

- 1 unit = 1 meter. Critters are 0.55 to 0.95 m tall (Section 4), so a tower of 9 to 12 critters reaches 5 to 7 m.
- The river is one `Path3D` (`RiverPath`) of about 470 m with the docks along it:

| Point on the path | Distance (m) | Width of the river (m) |
| :-- | --: | --: |
| Dock 1 (start, Sunny Meadow) | 0 | 14 |
| Dock 2 (Pine Bend) | 115 | 12 |
| Dock 3 (Whitewater Rapids) | 240 | 10 |
| Dock 4 (Golden Hour) | 355 | 12 |
| Picnic dock (end) | 475 | 16 (a wide calm pool) |

- Water surface at y = 0 everywhere. Banks rise 0.6 to 1.5 m above the water, then hills and cliffs. The whole river is visible as one continuous valley: from each dock you can see the next bend, and the picnic flags are visible from section 4.
- Docks always sit on the right bank (camera side of the concepts), so the queue reads in frame.

## 3. The raft and its flotation

### 3.1 The raft

- Five logs (cylinders, radius 0.24 m, length 3.2 m) running across the raft (along local X), side by side along local Z, so the deck is **3.2 m wide (X) by 2.4 m long (Z)**. Two rope bands (thin tori) near the ends, a small mast with a pennant flag at the back corner (decorative, no collider).
- Node: `Raft` is an `AnimatableBody3D` with `sync_to_physics` on, one `BoxShape3D` deck collider 3.2 x 0.30 x 2.4 m whose top face is the deck, physics material friction 1.0, rough on, bounce 0. Deck top at y = 0.25 above the water when empty.
- The raft follows `RiverPath` on its centerline (a `PathFollow3D` reference point). Position and yaw come from the path; heave, roll and pitch come from the floater below. Move it only in `_physics_process`, never teleport it, never parent critters to it.

### 3.2 Flotation model (deterministic spring and damper, not real buoyancy)

Real buoyancy with stacked rigid bodies jitters. The raft is kinematic and its tilt is a small simulation the designer can tune:

```
roll''  = -k_roll  * roll  - c_roll  * roll'  + wave_roll(t)  + load_roll  + lean + curve
pitch'' = -k_pitch * pitch - c_pitch * pitch' + wave_pitch(t) + load_pitch
heave'' = -k_heave * heave - c_heave * heave' + wave_heave(t) - sink
```

| Parameter | Value | Notes |
| :-- | :-- | :-- |
| `k_roll` | 16 per s² | natural roll frequency about 0.64 Hz |
| `c_roll` (wobble damping, exported, the main feel knob) | 3.6 per s, range 1.5 to 8 | damping ratio about 0.45 |
| `k_pitch`, `c_pitch` | 20 per s², 4.0 per s | |
| `k_heave`, `c_heave` | 30 per s², 5.0 per s | |
| Roll and pitch clamp | 14 degrees | never more, even with every force added |
| Load tilt (static) | roll: 12 degrees per meter of sideways offset of the tower's center of mass, times tower mass / 20 kg, capped at 10 degrees; pitch: 9 degrees per meter forward or back, same factor | center of mass of every critter currently on the raft, relative to the deck center |
| Sink | 0.003 m per kg on board (12 critters, about 55 kg, sink about 0.16 m) | the deck never goes under the water |
| Lean (player) | up to 5 degrees of counter roll at full input, input smoothed at 6 per s | Section 8 |
| Curve lean | 0.8 x speed x yaw rate (rad/s), in degrees, capped at 3 degrees, toward the outside of the curve | section 2 mostly |
| Moored at a dock | waves at 0.2 x the Sunny Meadow values, raft held at the dock with a soft spring | the tower is built on calm water |

Every value is an exported property on the `RaftFloater` node or on each `RiverSection` node, so Marco can change it in the Inspector while recording.

## 4. The critters

- The 12 passengers, their files, scales, sizes, masses, colliders and friction are in `docs/ASSETS.md` (single source of truth). Weight classes: **heavy** Hippo, Rhino, Boar, Whale; **medium** Corgi, Red panda, Goat, Seal; **light** Owl, Duck, Rat, Bee.
- Personality through physics, so each drop is a different puzzle:
  - Flat backed boxes (Hippo, Rhino, Boar, Corgi, Red panda, Goat): good foundations.
  - Upright cylinders (Owl, Duck): stable standing, small footprint, wobble at height.
  - Lying capsules (Whale, Seal, Rat): roll sideways if dropped crooked; rotate them along the tower to make them sit.
  - Seal is slippery (friction 0.35): it slides off a tilted back.
  - Bee is a sphere and flutters: while falling it uses gravity scale 0.6 and its wings buzz, so it drifts; it nestles into gaps.
  - Whale is the heavy round finale (10 kg on a tall tower): the ghost whale moment of Concept 1.
- **Animation:** each Gobkit model has one baked track of 120 frames at 24 fps: idle 0 to 29, attack 30 to 59, dead 60 to 89, walk 90 to 119 (track `clip` in animals-1, `Take 001` in animals-2). Split it into `idle`, `cheer` (the attack range, used as a happy bounce) and `swim` (the walk range) either with the import slices of the advanced import settings or with a small range player on the critter that loops between the two times. Verify there is no pop at the loop point. `dead` is never used.
  - On the dock: `idle`. In the hand: `idle` plus a 2 Hz bob of 3 cm. On the tower: `idle`; when the meter is red, `cheer` at 0.6x speed as a worried wiggle. Swimming: `swim`. At the picnic: `cheer` while eating.
  - Idle loops start at a random offset per critter so a tower never breathes in sync.
- **Never a statue, never a T pose:** every critter on screen is animated at all times (QA gate 4 and 10).

## 5. Physics stability rules (against jitter)

1. Jolt at 120 Hz, at most 8 physics steps per frame, physics interpolation on. Raise the Jolt solver to 12 velocity steps and 4 position steps (check the exact setting names under Project Settings, Physics, Jolt in this Xogot build and log them).
2. **One primitive collider per critter** (box, upright cylinder, lying capsule or sphere, sizes in `docs/ASSETS.md`). Never a convex hull or trimesh of the mesh.
3. **Mass ratio between any two critters at most 10 to 1** (the table respects it: 10 kg over 1.2 kg).
4. Center of mass lowered by 10 percent of the critter's height (custom center of mass on the body).
5. Damping: linear 0.2, angular 1.2. **Settle assist:** for 0.5 s after a dropped critter first touches something, its angular damping is 5, then back to 1.2.
6. **Drop from low and still:** the held critter hovers 0.9 m above the landing point and is released with zero linear and angular velocity (impact speed about 4.2 m/s at most). No continuous collision detection needed at 120 Hz.
7. The raft is an `AnimatableBody3D` moved only in `_physics_process` (Section 3.1). Critters ride it by friction. Never teleport the raft, never reparent a critter to it, never set the transform of a critter that is resting on the tower.
8. Sleeping allowed (default thresholds). Do not wake bodies every frame; the moving raft wakes what touches it.
9. **Cosmetic wobble lives on the visual child, never on the body.** The landing squash, the worried wiggle and the breathing are scale and small rotation offsets (at most 4 degrees) of a `Visual` node under the body. The physics body stays clean.
10. Never apply impulses to critters, except the deliberate splash hop of a fallen critter (which is no longer a physics body, Section 9).
11. Collision layers: 1 static world and docks, 2 raft, 3 critters. Critters collide with 1, 2 and 3. River banks, rocks in the water and the picnic do not collide with critters (critters only end up on the raft, a dock or in the water).
12. **Stability acceptance tests (Section 18, T1 to T3) must pass before any section is dressed.** A tower that collapses by itself on calm water, or visible micro jitter on a resting tower, is a blocker.

## 6. The drop (signature mechanic)

### 6.1 Flow at a dock

1. The raft glides into the dock and stops in 2 s (ease out). The dock's queue of critters stands in a row on the planks, each on `idle`.
2. The front critter hops (0.4 s arc) from the dock into **the hand**: it hovers over the raft, translucent at 70 percent with a soft glow ring under its belly, the landing shadow on whatever is below.
3. The player aims, rotates and drops. The critter falls, lands with a squash, the tower wobbles, settles.
4. 0.5 s after the drop, the next critter hops into the hand. The next three are always shown in the preview bubbles.
5. When the queue is empty and every critter on the raft has been still for 1.0 s (or 4 s have passed), a bell rings, the rope unties and the raft casts off, accelerating over 1.5 s.

### 6.2 Controls

| Action | Mouse and keyboard (Mac) | Touch (iPad) |
| :-- | :-- | :-- |
| Aim the held critter | move the mouse: the critter follows the cursor projected on a horizontal plane 0.9 m above the landing point, clamped to the deck plus 0.3 m | drag a finger: the critter stays 120 px above the finger so the finger never hides it |
| Rotate | Q and E, or the mouse wheel: 45 degree steps, 0.12 s tween | the two round rotate buttons, bottom right (Concept 2) |
| Drop | left click or Space | lift the finger |
| Lean while sailing | A and D or the arrow keys; or move the mouse left and right of the screen center (no click) | drag left or right anywhere, or press and hold the left or right edge of the screen |
| Pause | Esc | pause button top center |
| Presenter panel | F1 | three finger tap |
| Mute | M | in the pause menu |

Input actions (create them in the InputMap): `drop`, `rotate_left`, `rotate_right`, `lean_left`, `lean_right`, `pause`, `presenter`, `mute`.

### 6.3 Landing shadow and aim feedback

- A soft round shadow disc (unshaded quad with a radial gradient) under the held critter, from a ray cast straight down, placed 1 cm above the hit, sized to the critter's footprint.
- Green tint when the hit surface faces up within 20 degrees (a good spot), orange when steeper (it will slide or roll).
- A small glowing dot on the deck shows the tower's current center of mass (on by default at dock 1 and 2, then only in the presenter panel), so the balancing is readable.

### 6.4 Feel targets (judge by eye, with captured frames)

- Landing: squash of the `Visual` to 1.15 wide and 0.82 tall, back to 1.0 in 0.18 s with an elastic ease; a puff of wood dust or fur fluff; a thump whose pitch depends on the weight class (heavy low, light high) with plus or minus 8 percent random pitch; a short happy squeak.
- Tower reaction: every critter touched by the impact does a 0.15 s visual wiggle; cartoon wiggle marks (the little parentheses of the concepts) appear beside critters when the meter is yellow or red.
- The tower must visibly tremble but not fall by itself. When it does fall, it is the player's fault and it reads clearly (the critter tips, slides, splashes).

## 7. The river sections

Each `RiverSection` node holds its own exported values. Speeds are along the path.

| Section | Length (m) | Speed (m/s) | Roll wave | Pitch wave | Heave | Events | Mood |
| :-- | --: | --: | :-- | :-- | :-- | :-- | :-- |
| 1 Sunny Meadow | 115 | 3.0 | 1.5 deg at 0.30 Hz | 1.0 deg at 0.25 Hz | 0.04 m | none | noon sun, soft green hills, low round trees, bushes, butterflies, Fugu hopping in the shallows |
| 2 Pine Bend | 125 | 3.2 | 2.5 deg at 0.40 Hz | 1.5 deg at 0.32 Hz | 0.06 m | three curves (yaw up to 10 deg/s), curve lean | cooler light, tall pines (TreeHigh, TreeMed), cliff walls, dappled light, a small waterfall on the left bank |
| 3 Whitewater Rapids | 115 | 4.0 | 3.5 deg at 0.55 Hz | 2.5 deg at 0.45 Hz | 0.12 m | five rapid hits, 4.5 s apart | boulders in the water, white foam, mist, darker teal water, rocky cliffs |
| 4 Golden Hour | 120 | 3.0 | 2.0 deg at 0.30 Hz | 1.5 deg at 0.25 Hz | 0.06 m | two slow swells | sunset orange and pink sky, long shadows, fireflies, paper lanterns along the bank leading to the picnic |

- Every wave is a sine plus a second sine at 1.7 times the frequency and 0.4 times the amplitude, so it never feels mechanical. A per section `wave_scale` (0 to 2, default 1) multiplies everything.
- **Rapid hit:** a kick of 25 to 40 degrees per second added to the roll rate (alternating sides, sometimes pitch), producing a 4 to 6 degree lurch. Telegraphed 1.2 s before by a whitewater patch and a splash of spray ahead of the raft, so a good player leans into it.
- **Swell:** a slow roll offset of 5 degrees in and out over 2.5 s, telegraphed by a visible long wave crossing the river 2 s before.
- Section changes crossfade the light (sun angle and color, sky colors, fog color and distance, ambient) over 4 s, plus the water flow speed and foam amount.

## 8. Balance meter and lean

- The meter (Concept 1, bottom left) is a half dial red, yellow, green, yellow, red with a needle. The needle shows the raft roll: plus or minus 12 degrees maps to the full dial. Green under 4 degrees, yellow 4 to 8, red 8 or more.
- Leaning counters the roll (Section 3.2, up to 5 degrees). It is the verb while sailing: watch the meter, lean into the waves and the rapid hits, keep the needle green.
- In red for more than 0.6 s: the raft creaks, the wiggle marks pulse, critters play the worried wiggle. Nothing is forced to fall: the physics decides.

## 9. Falling off and swimming back

- A critter is **overboard** when its body is more than 0.3 m below the deck top and outside the deck rectangle plus 0.2 m, or touches the water level (y below 0.1).
- On overboard: a splash (droplets, ring ripple, splash sound), its body leaves the physics simulation (freeze and remove from the collision layers), it pops up on the water and swims (`swim` range) beside the raft, 2.5 m to the side and 1.5 m behind, bobbing on the waves, with a small blue "Splash!" label for 1 s.
- At the next dock it climbs onto the dock and joins the END of that dock's queue. At the picnic, swimmers paddle to the bank and join the feast (they do not count for the stars).
- No game over, no lives. Losing a critter only costs points and height.

## 10. Docks, queue and score

| Dock | Queue (in order) | What it teaches |
| :-- | :-- | :-- |
| 1 Sunny Meadow | Hippo, Corgi, Goat, Duck | big flat bases first, then a small one on top |
| 2 Pine Bend | Rhino, Red panda, Owl | building up, a cylinder at height |
| 3 Whitewater Rapids | Boar, Seal, Rat | the slippery Seal, a rolling capsule |
| 4 Golden Hour | Whale, Bee | the heavy round Whale on a tall tower, the floaty Bee on top |

Plus any swimmers rejoining at the end of the queue.

- **Score at each dock arrival:** 10 points per critter on the raft plus 5 points per full meter of tower height. Shown as a pop (`+10 x 7`, `+25 height`) over the raft.
- **Tower height:** the highest point of any critter on the raft above the deck top, in meters with one decimal.
- **Stars at the picnic:** 1 star for at least 1 critter arriving on the raft, 2 stars for at least 7, 3 stars for at least 10 (of 12).
- The counter top left (Concept 1) always shows the number of critters on the raft.

## 11. The picnic ending

- A wide calm pool at sunset with a short dock, a grassy clearing, bunting between posts, paper lanterns and the Tiny Treats picnic.
- **The feast scales with the number of critters that arrive on the raft:**

| Critters arriving | Feast tier | What is visible |
| :-- | :-- | :-- |
| 0 to 4 | Small | one blanket, one basket, about 6 food items |
| 5 to 8 | Medium | two blankets, two baskets, trays, about 16 food items, bunting |
| 9 to 12 | Big | three blankets, everything in the pack laid out, bunting, lanterns lit, confetti |

- Sequence: the raft docks (2 s ease), the camera dollies to a side view of the clearing (Concept 3), critters hop off the top of the tower one by one in arcs (0.5 s each, 0.25 s apart) onto the blankets, each lands with a squeak and starts `cheer`; the lanterns light up one by one; then the end panel: three stars popping in one after another with a scale overshoot and a chime each, critters count and tower height (the coin stack and ruler icons of Concept 3), the score, and a big Play Again button. Fanfare stinger, then a calm loop.
- All three tiers are child nodes of the saved `picnic.tscn`, visible in the editor, shown by the game at the end.

## 12. Camera

- `CameraRig` follows the raft's path position and yaw, never its roll or pitch.
- Offset in the raft's yaw frame: 9.0 m back, 6.5 m up; look at the raft center plus (0, 1.6 + 0.55 x tower height, 3.5 m forward). Pitch lands between 35 and 42 degrees. FOV 52.
- As the tower grows: back distance plus 0.6 m and height plus 0.5 m per meter of tower, capped at plus 4 m.
- Smoothing: position 3.5 per s, yaw 2.0 per s (exponential). No snaps.
- At a dock: the rig slides 3 m toward the dock side so the queue is in frame (Concept 1 layout).
- Rapid hits: camera shake of 0.05 m for 0.25 s, trauma based, never more.
- Picnic: a 3 s dolly to the side view of Concept 3, then holds.
- Never isometric, never orthographic, never rolled.

## 13. UI

Big and legible (Marco records and watches on a laptop and an iPad). One rounded OFL font (Fredoka or Baloo 2), white panels with soft shadows and rounded corners like the concepts.

| Element | Where | Size at 1920 x 1080 |
| :-- | :-- | :-- |
| Critter counter (coin stack icon and number) | top left | panel 260 x 120, number 72 px |
| River progress bar (water, raft icon, dock ticks, checkered flag) | top right | 660 x 90 |
| Balance meter | bottom left | 320 x 180 |
| Next three critters (round portrait bubbles) | bottom center | 150 px each |
| Rotate buttons (touch, or after any touch input) | bottom right | 140 px each |
| Hint line at dock 1 only ("Drop critters on the raft. Q and E rotate.") | above the bubbles | 40 px, fades after the third drop |
| Score pops | over the raft | 56 px |

- Critter portraits: render each critter once into a 256 px image at build time (a small capture scene) and save them as PNGs in `assets/ui/portraits/`; never render them live.
- **Title screen:** the live river at dock 1 behind, slow camera drift; the "Critter Raft" logo with letters that bob; under it `Built by Gemini 4 Neon` (the model named in Marco's kickoff line); a big Play button (380 x 120), a settings gear. Fade 0.35 s into the game.
- **Pause menu:** Resume, Restart, Settings (music and effects volume, mute), Title.
- No default Godot theme or font anywhere. HUD, menus and debug panels are hidden in the saved scenes and shown by code at run time.

## 14. Juice and audio

- **Particles (pooled, pre instanced, at most 6 emitters live, at most 64 particles each):** landing dust or fluff, splash droplets and ring, whitewater spray at the raft corners in the rapids, mist in the rapids, butterflies (section 1), falling pine needles (section 2), fireflies (section 4), confetti (picnic).
- **Tweens:** hop arcs, squash, score pops, star pops, panel slides, global fades (0.35 s).
- **Water:** stylized shader: shallow color `#5FD6D2`, deep color `#2AA8B8`, foam white, flow along the path's UV, foam bands along the banks (0.6 m) and around rocks, foam amount and flow speed driven per section. Cheap: two scrolling samples of one noise texture, no screen or depth texture.
- **Audio (CC0 or CC BY only, never Kenney, every file logged in `docs/records/AUDIO_LICENSES.md` and `THIRD_PARTY_NOTICES.md`):**
  - Music: one warm acoustic loop of at least 45 s for the river (ukulele, guitar, light percussion; no chiptune, no 8 bit), a short fanfare stinger and a calm loop for the picnic.
  - Ambience: gentle river, rapids roar (crossfades in section 3), birds in the meadow, evening crickets in section 4.
  - Effects: pick up pop, drop whoosh, landing thumps by weight class, one squeak per critter (pitch by mass), splash, paddling, raft creak at high tilt, dock bell, rope, star chimes, confetti, UI click and hover.
  - Sources: OpenGameArt (CC0 filter) or Freesound (CC0 only), or effects synthesized by a script of yours (then they are ours). Volumes normalized, every effect with plus or minus 8 percent pitch variation.

## 15. Scene structure (modular, saved, editable)

```
scenes/main.tscn                 Main: world, camera rig, game controller, audio, UI (no gameplay autoloads)
scenes/world/river_world.tscn    RiverPath, water surface, banks, the four RiverSection nodes, WorldEnvironment, sun
scenes/world/section_meadow.tscn, section_pine_bend.tscn, section_rapids.tscn, section_golden_hour.tscn   dressing per section
scenes/world/dock.tscn           one dock (planks, posts, rope, queue slots); four instances in river_world
scenes/world/rock_river.tscn     a river boulder with its foam ring
scenes/raft/raft.tscn            Raft (AnimatableBody3D), logs, ropes, pennant, RaftFloater
scenes/critters/critter_base.tscn and critter_<name>.tscn   one per critter (12) plus fugu_swimmer.tscn
scenes/picnic/picnic.tscn        clearing, bunting, lanterns, the three feast tiers
scenes/camera/camera_rig.tscn
scenes/fx/dust.tscn, splash.tscn, spray.tscn, confetti.tscn, wiggle_marks.tscn
scenes/ui/hud.tscn, title.tscn, pause.tscn, end_panel.tscn, presenter_panel.tscn, portrait_capture.tscn
scripts/  tests/  assets/ui/  assets/audio/  assets/fonts/
```

- The river banks and water may start as `CSGPolygon3D` nodes in path mode following `RiverPath`; once the layout is final, bake them to `MeshInstance3D` for performance and keep the CSG version hidden in the scene for edits. Log what you did.
- Riverside dressing (trees, bushes, reeds, grass, rocks) is placed as named instances near the river (what the camera sees up close) and as `MultiMeshInstance3D` scatter, one per model per section, for the far banks.
- Create every folder before saving into it (`references/xogot-xo/` section 1: a save into a missing folder writes nothing or writes to `res://`). After each step, `git status` for stray files at `res://` root.

## 16. Presenter panel (F1, three finger tap on iPad)

Shipped in the game, hidden by default: jump to dock 1, 2, 3, 4 or the picnic (with a pre built tower of the right size), time scale 1x, 2x, 4x, god mode (critters cannot fall: waves to zero and every resting critter frozen), wave scale slider 0 to 2, wobble damping slider 1.5 to 8, show the center of mass dot, hide the HUD (clean shots), benchmark run (Section 17), restart the run.

## 17. Performance budget (Marco records with OBS while playing)

Marco plays and records on the same machine, and the capture takes a real share of the GPU and CPU. "It runs" is not the bar; a wide margin is.

| Metric | Target, measured in the running game at 1920 x 1080 on the Mac, with a screen capture running |
| :-- | :-- |
| Average frame time | 6.0 ms or less (about 165 fps uncapped) |
| p99 frame time | 10 ms or less |
| Frames over 16.7 ms | 0 across the benchmark run |
| Draw calls | 350 or less |
| Visible triangles | 250,000 or less |
| Lights with shadows | 1 directional light, 2 splits, max distance 45 m, shadow atlas 2048 |
| Shadow casters | critters, raft, docks and trees within 30 m of the river; far dressing has shadows off |
| Particles | at most 6 emitters live, 64 particles each, pooled |

- **Benchmark run** (presenter panel button): god mode on, a 12 critter tower, plays from dock 3 through the whole rapids section twice with the normal camera, then the picnic sequence, and writes average, p95, p99, max frame time, frames over 16.7 ms, draw calls and triangles to `user://benchmark.csv`. Copy the numbers into `docs/records/PERFORMANCE.md`, with and without a capture running.
- **No hitches:** a loading fade at start instances every critter, effect and material once off screen (one warm up frame) and preloads all audio. Dropping, landing, splashing, docking and the picnic allocate nothing new. Any frame over 50 ms during play is a bug.
- `visibility_range_end`: grass, reeds and bushes 90 m, trees 160 m. Fog from 60 m hides the cut. No SSR, no volumetric fog, glow only at low quality if the Mobile renderer allows it.
- Read `skills/game-dev/references/game-optimization/game-optimization.md` and apply its Godot items.

## 18. Acceptance tests

Run them yourself, by playing and with scripts through `xo` (behaviour tests run in the running game, `references/xogot-xo/` section 7). Save evidence in `docs/records/evidence/`.

| # | Test | Pass |
| :-- | :-- | :-- |
| T1 | 12 critters stacked centered, moored, no input, 120 s | no critter falls; the top critter drifts less than 3 cm; resting critters' angular speed under 0.05 rad/s after settling (no jitter) |
| T2 | the same tower sailing section 1 with no lean, 30 s | no critter falls |
| T3 | the same tower through the rapids with no lean | at least one critter falls (the river is a real challenge); with good leaning, a 9 critter tower survives |
| T4 | drop a light critter from the hold height onto a heavy one, 20 times | never bounces off; settles in under 1.5 s |
| T5 | Seal dropped on a back tilted 8 degrees | slides off; on a level back it stays |
| T6 | a critter overboard | splash, swims along, rejoins the next dock's queue at the end |
| T7 | the full run with all 12 critters arriving | 3 stars, big feast tier, every critter on a blanket playing `cheer` |
| T8 | the full run with every critter lost | no game over, small feast tier, 1 or 0 stars, Play Again works |
| T9 | mouse, keyboard and touch (emulated touch events) | aim, rotate, drop and lean work with each |
| T10 | Play to the first drop | under 10 s |
| T11 | performance benchmark (Section 17) | every number within budget |
| T12 | title to game to picnic to title, twice | no leaks, no errors in the editor output |

## 19. Definition of done

1. The whole run is playable from the title to the picnic and back, by mouse and keyboard and by touch.
2. T1 to T12 pass, with evidence.
3. Concept match done for the three concepts, with side by side images, and the four sections are distinct in a thumbnail.
4. The playtest QA gates of the game dev skill (`references/playtest-qa-gates/`) checked one by one, with evidence: no hitches, OBS budget, no statues or T poses, collisions, readable pickups (here: readable critters and shadow), sharp image, camera never fighting the player, set dressing with no empty banks, a distinct light per section.
5. No placeholders, no default Godot UI or font, no debug overlays left on, no dead inputs, no mute game, no Kenney.
6. `docs/records/` filled: `MEASUREMENT_LOG.md`, `USAGE_LOG.md`, `BUILD_NOTES.md`, `BUILD_STATUS.md`, `PERFORMANCE.md`, `AUDIO_LICENSES.md`, evidence; `THIRD_PARTY_NOTICES.md` updated.
7. Editor output and runtime errors clean (filter the known harmless `xo` noise).
8. Everything committed with plain messages and pushed. No tags, no version branches.

## 20. Build steps (each ends with a run, a screenshot check and a plain commit)

1. **Setup check.** Confirm the packs are in `assets/` as `docs/ASSETS.md` says; measure the 12 critters and the nature models in the editor with `xo` and compare with the manifest; write differences in `BUILD_NOTES.md`.
2. **Critter scenes.** `critter_base.tscn` and the 12 `critter_<name>.tscn` (body, collider, mass, material, `Visual` child, model with scale, animation ranges). Run T4 and T5 on a flat test floor.
3. **Raft and floater.** `raft.tscn` with the flotation model, a test pond with the dock. Run T1.
4. **The drop (signature).** Hand, aim, shadow, rotate, drop, settle assist, squash, dust, sounds, next critter. Polish it until it passes the perceptual gate. First playable: dock 1 with its four critters.
5. **River and sections blockout.** `RiverPath`, water, banks, four docks, sailing with waves, cast off and docking, camera rig. Run T2 and T3.
6. **Balance meter and lean.** Dial, lean input on every device, curve lean, rapid hits and swells with telegraphs.
7. **Falls, swimmers, queues and score.** T6.
8. **Picnic ending.** Three tiers, hop off sequence, stars, end panel. T7 and T8.
9. **Section dressing and light.** Meadow, Pine Bend, Rapids, Golden Hour, picnic clearing; light crossfades; river life; concept match for each.
10. **UI.** HUD, title, pause, end panel, portraits, touch controls, font. T9 and T10.
11. **Audio.** Music, ambience, effects, mixing.
12. **Presenter panel and performance.** F1 panel, benchmark, optimization until T11 passes.
13. **Full playtests and fixes.** At least three complete runs (one perfect, one sloppy, one by touch); fix everything found; run T12; fill the records; final commit and push.

## 21. Master prompt (the game in one paragraph)

Build Critter Raft, a cozy 3D physics game in Xogot for Mac: a tiny log raft drifts down a turquoise river through four short, distinct sections (sunny meadow, pine bend, whitewater rapids, golden hour) to a sunset picnic. At four docks the player drops round Gobkit animals one by one onto the raft, aiming with a soft landing shadow and rotating them, building a wobbly tower; while sailing the player leans the raft against the waves and the telegraphed rapid hits, reading a balance meter. Critters that fall swim along and rejoin at the next dock; nobody gets hurt and there is no game over. The taller the tower that reaches the picnic, the bigger the feast and the more stars. The drop and the wobble are the star: stable physics that trembles but never collapses by itself, big juicy landings, readable big UI, a performance margin wide enough to record with OBS, and everything authored as editable saved scenes.
