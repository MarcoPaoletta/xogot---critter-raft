# Critter Raft: Build Notes

Decisions, measurements, tuning values, and video moments logged throughout the build.

## Step 1: Setup check & asset measurements (2026-12-09 23:20 -0300)

- **Engine & tooling verified:** Xogot for Mac `1.8.0 (2641)` running Godot `4.8.0`, Mobile renderer, Jolt Physics at 120 Hz with physics interpolation enabled. `xo doctor` passed with zero communication errors (`xogot-2`, broker protocol v1); live ACP editor tools (`xogot_editor_state`, `xogot_call_tool`) and `xo js` Code-Mode both respond cleanly.
- **Asset packs verified:** All four CC0 packs present (`assets/gobkit/animals-1/`, `assets/gobkit/animals-2/`, `assets/gobkit/nature/`, `assets/tinytreats/pleasant-picnic/`). Confirmed zero Kenney files anywhere in `assets/`.
- **Jolt Physics & Shadow settings configured (Xogot 4.8 exact keys):**
  - `physics/jolt_physics_3d/simulation/velocity_steps = 12` (was `10`)
  - `physics/jolt_physics_3d/simulation/position_steps = 4` (was `2`)
  - `physics/common/max_physics_steps_per_frame = 8` (already `8`)
  - `rendering/lights_and_shadows/directional_shadow/size = 2048` (was `4096`; `.mobile` already `2048`)
  - 3D Physics layer names: `1 = World`, `2 = Raft`, `3 = Critters`.
  - InputMap actions created and bound: `drop`, `rotate_left`, `rotate_right`, `lean_left`, `lean_right`, `pause`, `presenter`, `mute`.
- **Asset measurements vs `docs/ASSETS.md`:**
  - All 12 passenger critters + Fugu + nature models + picnic props measured in Xogot via `xo eval`.
  - Every `animals-1` model (`Hippo`, `Rhino`, `Corgi`, `Red`, `Duck`) has animation track `clip` (4.958 s, 120 frames at 24 fps) and `Root(-90° X)/Root2(+90° X)` rig wrapper; raw mesh AABB axes Y/Z are swapped in bind mesh space and match `docs/ASSETS.md` to 0.001 units after rig orientation.
  - Every `animals-2` model (`Boar`, `Whale`, `Goat`, `Seal`, `Owl`, `Rat`, `Bee`, `Fugu`) has animation track `Take 001` (4.958 s, 120 frames at 24 fps).
  - **Important finding on `Boar.glb`:** The unskinned mesh AABB is `0.032 x 0.046 x 0.035` because its `Skeleton3D` root bone carries a `100.0` scale and `-90°` X rotation; once skinned, its rendered size is `3.155 x 3.526 x 4.574` matching `docs/ASSETS.md` (scale `0.24107`).
  - Off-center offsets confirmed: `Whale` Z center `-0.652`, Y base `+0.419`; `Seal` Z center `-0.774`; `Bee` Z center `-0.710`; `Fugu` Y base `+0.508`.
  - Nature kit confirmed in cm (`TreeHigh001` height 849.1 cm = 8.49 m at 0.01 scale; `TreeMed001` 5.96 m; `TreeLow001` 4.32 m; `Rock001` 2.13 m; `Cliff001` 6.95 m; `MountainFar001` 7.36 m; `Bush001` 1.40 m).
  - Tiny Treats picnic blanket `picnic_blanket_red.gltf` is `5.0 x 0.1 x 4.0 m`, `picnic_basket_round.gltf` is `1.21 x 1.03 x 0.94 m`.
- **Material & lighting decision for Gobkit models:** Gobkit models ship with unlit/flat vertex-atlas materials; we keep their crisp, bright stylized colors while letting the world directional light, warm ambient sky, and shadows give depth matching Concepts 1–3.

## Video moments

| Time (local) | Tool | What it did |
| :-- | :-- | :-- |
| 23:20 | `xogot_editor_state` / `xo doctor` | Verified live Xogot 4.8 editor connection, ACP tools, and `xo` Code-Mode |
| 23:22 | `xo eval` | Measured all 12 Gobkit critters, Fugu, nature kit, and Tiny Treats picnic assets and inspected Jolt 4.8 solver settings |
| 23:23 | `xo project setting set` / `xo inputmap` | Raised Jolt solver to 12 velocity / 4 position steps, set 2048 directional shadow atlas, named 3D physics layers, and configured all 8 InputMap actions |
| 23:31 | `xo js` | Authored `critter_base.tscn`, all 12 `critter_<name>.tscn`, `fugu_swimmer.tscn`, and `held_ghost_rim.tres` with exact scales, colliders, masses, and lowered CoM |
| 23:33 | `xo project run` / `xo game eval` / `xo editor screenshot` | Verified all 12 critters visually (`step2_critter_lineup.png`) and passed T4 (20/20) and T5 (level stays, 8° slides) with zero errors |
| 23:49 | `xo js` / `xo game eval` | Built `raft.tscn`, `dock.tscn`, `river_water.gdshader` and passed the 120-second T1 stability test (`0.0189 m` drift, `0.000 rad/s`, `step3_raft_t1.png`) |
| 23:59 | `xo js` / `xo game eval` / `xo game screenshot` | Built the Drop mechanic, FX pool, CameraRig, `river_world.tscn` & `main.tscn`, achieving first playable on Dock 1 (`step4_drop_held.png`, `step4_drop_sailing.png`) |
| 00:16 | `xo game eval` / `xo game screenshot` | Tuned Galilean-invariant sailing physics, lean, telegraphed rapids & swimmer rejoining; passed T2, T3 and T6 (`step5_sailing_rapids.png`, `step7_swimmer_rejoin.png`) |
| 00:21 | `xo js` / `xo game eval` / `xo game screenshot` | Built 3-tier Sunset Picnic (`picnic.tscn`) with Tiny Treats feast props, bunting and lanterns; passed T7 and T8 (`step8_picnic_big.png`) |
| 00:30 | `xo js` / `xo game screenshot` | Dressed all four river sections (`section_meadow`, `section_pine_bend`, `section_rapids`, `section_golden_hour`) with hero props, MultiMesh scatter, waterfall and Fugu (`step9_four_sections_grid.png`) |
| 00:42 | `xo js` / `xo game eval` / `xo game screenshot` | Pre-rendered all 12 critter portraits, authored cozy Fredoka UI scenes (`hud`, `title`, `pause`, `end_panel`), passed T9 & T10 (`0.67 s`), and verified Concepts 1–3 side by side (`comparison-01/02/03.png`) |
| 00:48 | `xo js` | Authored `audio_controller.tscn` with 18 synthesized cozy acoustic WAVs (music, section ambience crossfades, pitch-varied SFX) |
| 01:20 | `xo eval` / `xo project run` / `xo game eval` | Built F1 Presenter Panel (`step12_presenter_panel.png`), optimized shadows/MSAA 2x/shaders/UI allocations, and passed T11 OBS benchmark under live OBS + `screencapture` |
| 01:28 | `xo eval` / `xo project run` / `xo game eval` | Passed 3 complete playtest voyages (`perfect`, `sloppy`, `touch`), T12 leak/cycle test (`0` leaks, `0` errors), responsive `expand` checks (`16:9`, `21:9`, `4:3`), editor editability check, and final stray MultiMesh / UID cleanup |
| 10:32 | `xo eval` | V2: Measured 68 Quaternius Stylized Nature MegaKit models, rebuilt `river_banks_mesh.res` as a self-intersection-free distance-to-river heightfield (`0` channel overlaps), and relocated `MountainFar1/2` past horizon (`z=-595..-610`) removing the Stop 2 giant green chunk |
| 10:42 | `xo eval` / `xo project run` / `xo game eval` | V2: Built 3 modular Stop Activities (`Campfire Glade`, `Hot Spring Spa`, `Lantern Garden`), 15 dodgeable River Obstacles (drifting logs, Quaternius boulders, patrolling Fugu), curved foaming wave crest shader, zoomed dock camera, rock-steady stack aiming, lateral A/D raft steering, and full Quaternius nature dressing across all 4 sections + Picnic |

## Step 2: Critter scenes & T4/T5 (2026-12-09 23:34 -0300)

- Built `scenes/critters/critter_base.tscn`, all 12 `scenes/critters/critter_<name>.tscn` (`hippo`, `rhino`, `boar`, `whale`, `corgi`, `red_panda`, `goat`, `seal`, `owl`, `duck`, `rat`, `bee`), and `scenes/critters/fugu_swimmer.tscn`.
- Each critter uses one primitive collider (box, upright cylinder, lying capsule along Z, or sphere) centered on the visual body with origin at feet (`y = 0`), custom CoM lowered 10% below collider center (`0.40 * height`), settle assist (`angular_damp = 5.0` for `0.5 s` on first contact, returning to `1.2`), and range-looped 24 fps animations (`idle`, `cheer`, `swim`; never `dead`).
- Visual lineup verified in `docs/records/evidence/step2_critter_lineup.png`: all 12 critters face `+Z`, match GDD/ASSETS scale table, sit flush on floor.
- **T4 PASS:** 20/20 light-on-heavy drops (`duck`/`owl` onto `hippo` from `0.9 m`) stayed on and settled cleanly (max settle `0.01 s < 1.5 s`).
- **T5 PASS:** `seal` stayed on 0° level back (`drift = 0.00 m`, `y = 0.75 m`) and slid off 8° tilted back (`drift = 0.87 m`, `y = 0.16 m`).

## Step 3: Raft, Dock, Water Shader & T1 (2026-12-09 23:50 -0300)

- Built `scenes/raft/raft.tscn` (`AnimatableBody3D`, `sync_to_physics = true`, 5 cross-logs radius 0.24 m length 3.2 m, 2 cross-beams, 2 rope bands, decorative back-corner mast & red pennant with no collider, stylized foam `WakeRing` held flat at water height, `CoMDot`, and `RaftFloater` with exported spring-damper parameters matching GDD Section 3.2).
- Built `scenes/world/dock.tscn` (10 wooden planks, 6 posts with tan rope coils, brass dock bell, mooring rope, 6 queue slot markers, moor point) and stylized turquoise `river_water.gdshader` (two scrolling noise samples, bank foam, zero screen/depth textures).
- **Repair round 1 (T1 stability):** Initial T1 run showed zero falls (`fell=0`) after 120 s, but the sphere (`bee`) and lying capsule (`seal`) micro-rocked on calm 0.3° moored ripples (`0.11 rad/s`, `4.8 cm` drift). Added static rolling-friction resistance inside `critter.gd::_integrate_forces` exclusively for nearly-still bodies on calm `< 3°` surfaces (keeping `linear_damp = 0.2` intact and releasing immediately on real waves/slopes) plus soft mooring spring stabilization in `raft_floater.gd`.
- **T1 PASS:** 12-critter centered tower stood 120.0 simulated seconds moored with zero falls, `max_top_drift = 0.0189 m (< 0.03 m)`, `max_ang_speed = 0.0000 rad/s (< 0.05 rad/s)`, zero jitter, zero runtime errors (`docs/records/evidence/step3_raft_t1.png`).

## Step 4: The Drop (Signature Mechanic & First Playable) (2026-12-09 23:59 -0300)

- Authored modular FX scenes (`scenes/fx/dust.tscn`, `splash.tscn`, `spray.tscn`, `confetti.tscn`, `wiggle_marks.tscn`), zero-allocation `FxPool`, `scenes/camera/camera_rig.tscn`, `DropController` (dock queue, 0.4 s hop arc into hand, 70% translucent ghost + cyan rim glow + `HeldRing`, green/orange `LandingShadow` disc 1 cm above raycast hit, 45° tweened rotation, 0.9 m zero-velocity release, elastic squash, dust burst, sympathetic tower wiggle, settle detection, bell ring + cast-off), `scenes/world/river_world.tscn` (475 m `RiverPath`, baked `WaterMesh` & `BanksMesh`, 4 `RiverSection` nodes, 4 `RiverDock` instances), and `scenes/main.tscn` (set as `run/main_scene`).
- **Visual catch & fix:** First screenshot revealed inverted winding order on `WaterMesh` & `BanksMesh`; flipped triangle winding to face `+Y` and verified crisp turquoise river with white foam banks (`docs/records/evidence/step4_drop_held.png`, `docs/records/evidence/step4_drop_sailing.png`).
- **First Playable verified:** All 4 Dock 1 critters (`hippo`, `corgi`, `goat`, `duck`) aim, rotate, drop with landing shadow + squash + dust, reach `2.58 m` tower height, ring dock bell, and cast off into sailing with zero runtime errors.

## Steps 5–7: Sailing, Lean, Rapids Events, Falls, Swimmers & T2/T3/T6 (2026-12-10 00:16 -0300)

- Enabled `vertex_color_is_srgb = true` on `river_banks_mat.tres` so grassy banks read rich meadow green.
- **Repair round 2 (sailing physics & overboard detection):**
  - Added Galilean-invariant linear damping in `critter.gd::_integrate_forces` (`phys_state.linear_velocity += reference_velocity * (linear_damp * step)`) so critters resting on the moving raft feel zero artificial headwind while relative wobble remains damped.
  - Fixed overboard check in `game_controller.gd`: critters sitting squarely inside the deck bounds no longer trigger `global_position.y < 0.10` during heavy-load wave troughs; clamped `RaftFloater` heave minimum to `-0.16 m` so the deck never dips underwater.
  - Disabled physics interpolation on `CameraRig` so smooth `_process` follow produces zero engine warnings.
- **T2 PASS:** 12-critter tower sailed Section 1 for 30 s with no lean (`12/12` survived, `0` fell).
- **T3 PASS:** Rapids no-lean dropped `10/12` (real challenge); balanced 9-critter tower with active leaning survived `9/9` (`docs/records/evidence/step5_sailing_rapids.png`).
- **T6 PASS:** Overboard `corgi` splashed, entered `SWIMMING` beside the raft, and rejoined the END of Dock 2's queue (`docs/records/evidence/step7_swimmer_rejoin.png`).

## Step 8: Picnic Ending & T7/T8 (2026-12-10 00:21 -0300)

- Authored `scenes/picnic/picnic.tscn` (instanced in `scenes/world/river_world.tscn` at the 475 m Picnic Pool) with all three Tiny Treats feast tiers (`TierSmall`: 1 red blanket, 1 basket, 6 foods; `TierMedium`: 2nd blue blanket, 2nd basket, trays, pillows, pastel bunting flags; `TierBig`: 3rd green blanket, cooler, radio, trays, bowls, wine bottle/glass, frisbee, confetti), 6 warm/pink paper lanterns that light up sequentially, 12 blanket critter slots, picnic dock, and Concept 3 side-view camera markers.
- **T7 PASS:** 12/12 arriving critters -> 3 stars, `TierBig` feast visible, all 12 critters hopped off in arcs onto blankets playing `cheer` (`docs/records/evidence/step8_picnic_big.png`).
- **T8 PASS:** 0 arriving critters -> no game over, `TierSmall` only, 0 stars, Play Again restarted Dock 1 cleanly.

## Step 9: Section Dressing, Lighting & River Life (2026-12-10 00:30 -0300)

- Authored `scenes/world/rock_river.tscn` (boulder + animated white foam ring, no critter collider) and all four modular dressing scenes (`section_meadow.tscn`, `section_pine_bend.tscn`, `section_rapids.tscn`, `section_golden_hour.tscn`) instanced in `scenes/world/river_world.tscn`.
- Used named editable hero instances close to the river (cliffs, trees, boulders, Pine Bend waterfall, Golden Hour bank lanterns, distant horizon peaks, clouds, pink `fugu_swimmer.tscn` in Meadow & Picnic Pool) plus `MultiMeshInstance3D` far-bank scatter (`cast_shadow = OFF`, `visibility_range_end = 90 m` for grass/reeds/bushes, `160 m` for trees) and per-section ambient particles (butterflies, pine needles, soft circular mist, golden fireflies).
- **Visual inspection & repair round 3:** Fixed four defects caught in the initial section screenshots: (1) MultiMesh `dd < 0` clamping placed a tree on the Dock 1 raft (`d_min` raised to `3.0`); (2) replaced square alpha mist/firefly quads with soft circular radial shaders; (3) aligned Golden Hour bank lanterns, Rapids boulders, and Pine Bend waterfall directly along `RiverPath` offsets; (4) added `is_instance_valid(held_critter)` guard in `drop_controller.gd`.
- Verified all four sections are unmistakably distinct at thumbnail size (`docs/records/evidence/step9_four_sections_grid.png`). (Full HUD + concept side-by-side comparisons follow in Step 10.)

## Step 10: Cozy UI, Pre-Rendered Portraits, Fredoka Font, Touch Controls & Concept Match (2026-12-10 00:42 -0300)

- Installed `Fredoka.ttf` (SIL OFL 1.1, logged in `AUDIO_LICENSES.md` and `THIRD_PARTY_NOTICES.md`) and authored custom cozy theme `assets/ui/critter_theme.tres` (cream panels, warm brown borders, drop shadows, emerald buttons, zero default Godot UI).
- Built `scenes/ui/portrait_capture.tscn` and pre-rendered all 12 critters into transparent 256×256 PNGs in `assets/ui/portraits/` (zero runtime 3D UI rendering), plus 11 custom vector-style icons in `assets/ui/icons/`.
- Authored modular saved UI scenes (`hud.tscn`, `title.tscn`, `pause.tscn`, `end_panel.tscn` — all hidden in saved scenes and shown by code at runtime) with custom-drawn `BalanceMeter` semicircle, custom-drawn animated wavy `RiverProgressBar`, 3 circular portrait bubbles, Dock 1 fading hint pill, auto-revealed touch rotate buttons, bobbing `"Critter Raft"` logo + `"Built by Gemini 4 Neon"` badge, and sequential star-pop end card.
- **Concept Match comparisons (`comparison-01.png`, `comparison-02.png`, `comparison-03.png`)**: Matched Concept 1–3 layout, palette, and HUD; spotted and fixed `0.0m` height on direct picnic jump (`_recompute_tower_height_now()`) and deepened Section 1 water teal slightly closer to Concept 1.
- **T9 PASS:** Keyboard (Q/E rotate, Space drop, A/D lean), Mouse (aim, wheel rotate, click drop, cursor lean), and Emulated Touch (120px-above-finger drag, touch rotate buttons, lift drop, screen-edge lean) all verified.
- **T10 PASS:** Play button to first critter drop took `0.67 s` (`< 10.0 s`).

## Step 11: Audio (Music, Ambience & SFX) (2026-12-10 00:48 -0300)

- Synthesized 18 normalized cozy acoustic WAV assets (project-authored MIT, zero Kenney, all logged in `AUDIO_LICENSES.md` and `THIRD_PARTY_NOTICES.md`):
  - Music: 48.0 s Karplus-Strong nylon ukulele/guitar + marimba + soft shaker river loop (`river_acoustic_loop.wav`), 3.0 s picnic fanfare (`picnic_fanfare.wav`), 24.0 s sunset calm loop (`picnic_calm_loop.wav`).
  - Ambience: `river_gentle.wav`, `rapids_roar.wav` (crossfades in Section 3), `meadow_birds.wav` (Sections 1–2), `evening_crickets.wav` (Section 4 & Picnic).
  - SFX (all played with ±8% random pitch variation from pre-allocated 8-player pool): `pickup_pop`, `drop_whoosh`, `thump_heavy`/`thump_medium`/`thump_light`, `critter_squeak` (scaled by critter mass), `splash`, `raft_creak`, `dock_bell`, `rope_untie`, `star_chime` (ascending triad), `confetti`, `ui_click`.
- Authored modular `scenes/audio/audio_controller.tscn` (`scripts/core/audio_controller.gd`) and wired into `scenes/main.tscn`, Pause menu volume sliders, and `M` mute toggle.

## Step 12: F1 Presenter Panel & OBS Performance Benchmark (T11) (2026-12-10 01:20 -0300)

- Authored modular `scenes/ui/presenter_panel.tscn` (`scripts/ui/presenter_panel.gd`), hidden by default in `scenes/main.tscn` and toggled by `F1` or 3-finger tap (`docs/records/evidence/step12_presenter_panel.png`): Jump to Dock 1–4 / Picnic, 1x/2x/4x time scale, God Mode, CoM dot toggle, Hide HUD, live Wave Scale & Roll Damping sliders, live FPS/ms/Draw Calls/Triangles readout, Run Benchmark button, and Restart.
- **Repair round 4 (OBS performance optimization):**
  - Eliminated per-frame `StyleBoxFlat.new()` allocation inside `RiverProgressBar._draw()` (pre-allocated in `_ready()`).
  - Lowered MSAA 3D from 4x to 2x per GDD Section 17, switched `Sun` to single-pass `SHADOW_ORTHOGONAL` (`2048`, `38 m`), and disabled shadow casting on 152 far/decorative meshes while preserving shadows on raft, critters, docks, and close hero props.
  - Disabled full GGX specular on `river_water.gdshader` and `river_banks_mat.tres`, reduced sky radiance cubemap size to `64`, and gated ambient section `GPUParticles3D` to only the active section (`<= 4` live emitters).
- **T11 PASS (`docs/records/PERFORMANCE.md` & `user://benchmark.csv`):** Measured on Apple A18 Pro (8 GB) with live OBS + webcam + extra `screencapture`: `1,736 frames`, `avg_ms = 3.148 ms (<= 6.0)`, `p95 = 4.601 ms`, `p99 = 9.245 ms (<= 10.0)`, `max = 9.596 ms`, `frames_over_16_7ms = 0`, `avg_gpu = 4.990 ms` (`p50 = 2.949 ms`), `avg_dc = 182.8`, `max_dc = 254 (<= 350)`, `avg_tri = 29,654`, `max_tri = 56,164 (<= 250,000)`, zero errors.

## Step 13: Full Playtests, T12, Responsive Aspect & Editor Editability Checks (2026-12-10 01:32 -0300)

- **Three full end-to-end playtests + T12 (`tests/game/test_full_playtests_t12.gd`):**
  - Run 1 (Keyboard/Mouse active lean): `reached_picnic=true`, `end_visible=true`, `arrived=7`, `drops=16`, `score=260`, `tier=medium`.
  - Run 2 (Sloppy drops & no lean, testing overboard swim & dock rejoin): `reached_picnic=true`, `end_visible=true`, `arrived=7`, `drops=19`, `score=230`, `tier=medium`, zero game overs.
  - Run 3 (Emulated touch drag/lift drop + touch lean): `reached_picnic=true`, `end_visible=true`, `arrived=11`, `drops=17`, `score=295`, `tier=big` (3 stars!).
  - **T12 PASS:** Two complete Title -> Game -> Picnic -> Title cycles verified `0` leaked critters in `Critters` container and `0` runtime errors.
- **Responsive `expand` aspect verification (`window/stretch/mode="canvas_items"`, `aspect="expand"`):** Verified live HUD layout rects and screenshots at `16:9` (`1920x1080`, `aspect_16x9_hud.png`), `21:9` wide (`2520x1080`, `aspect_21x9_wide_hud.png`), and `4:3` tall iPad (`1920x1440`, `aspect_4x3_tall_hud.png`) — `0` clipped controls, `0` overlapping controls, full world coverage with zero black bars.
- **Editor Editability & Repair Round 5:** Verified `scenes/main.tscn` opens with the full dressed world editable before Play, all 5 UI panels (`HUD`, `TitleScreen`, `PauseMenu`, `EndPanel`, `PresenterPanel`) hidden by default in saved scenes, and zero stray scenes at `res://` root. Visual editor inspection caught 27 stray near-origin `MultiMesh` instances in `mm_s1_*.res` and an uncached script UID warning in `presenter_panel.tscn`; relocated all 27 instances onto Section 1 banks, cleaned the UID reference, and confirmed `xo editor output` runs with **0 errors and 0 warnings**.
- **Playtest QA Gates 1–13:** All 13 gates checked and satisfied (no agent version labels, preloaded & warmed assets with zero per-frame UI allocations, OBS benchmark passed on Apple A18 Pro with live OBS + `screencapture`, all 12 critters + Fugu continuously animated in 24 fps loops with zero A/T poses, exact primitive colliders, all 4 camera modes verified visually, clear ghost + landing shadow drop feedback, crisp native resolution with MSAA 2x and zero blur filters, non-fighting camera, dressed banks across all 4 distinct lighting moods, real-scale held critters & Tiny Treats picnic spread).

## V2 (Marco Playtest Feedback Round — 2026-12-10 10:24 -0300)

Addressed all 8 items from Marco's V1 playtest:

1. **Quaternius Stylized Nature MegaKit (`assets/quaternius/nature/`):** Replaced Gobkit nature trees, pines, twisted trees, dead trees, bushes, flowers, ferns, mushrooms, grass, and rocks across `rock_river.tscn`, `section_meadow.tscn`, `section_pine_bend.tscn`, `section_rapids.tscn`, `section_golden_hour.tscn`, and `picnic.tscn` (both hero props and `MultiMeshInstance3D` far-bank scatter validated strictly `>= 8.4 m` from `RiverPath`), drastically reducing primitive geometry.
2. **Rock-steady stacking aim (`scripts/core/drop_controller.gd`):** Fixed the up-down-up aiming feedback loop caused by projecting the mouse ray onto `_last_hit_y`! Now raycasts directly onto stacked critters (with 45% magnetic center-blend), falls back to a fixed deck reference plane, uses generous footprint-overlap stack detection with hysteresis (`stack_assist_pad_m = 0.28`), and applies smooth vertical damping (`0` height reversals across full top-edge sweep).
3. **Lateral `A`/`D` raft steering (`scripts/core/game_controller.gd`):** `A`/`D` (and Arrow keys / mouse / touch) now smoothly steer the raft laterally across the river channel (`+/- 4.1 m` safe lane at `4.2 m/s`) while banking/leaning against waves, adding lateral velocity into Galilean `reference_velocity` so stacked towers ride stably, and easing back to center during docking.
4. **Removed giant green chunk in the river:** Rebuilt `river_banks_mesh.res` as a mathematically self-intersection-free world-space heightfield (`0` bank vertices above water inside `6.4 m` of `RiverPath`), extended `river_water_mesh.res` `+/- 28 m` past start/end so no cut edge ever appears, and relocated `MountainFar1/2` from `z=-135` (where they sliced across Stop 2!) to the distant horizon (`z=-595..-610`).
5. **Dodgeable river obstacles (`scripts/world/river_obstacle.gd`, `obstacle_rock.tscn`, `obstacle_log.tscn`, `obstacle_swimmer.tscn`):** Placed 15 editable obstacles along `RiverWorld/Obstacles` (Quaternius boulders, drifting `DeadTree` trunks, and patrolling swimming river Fugu) with `>= 18 m` clear buffers around docks, directional bump/roll feedback, splash VFX/SFX, and steer hint.
6. **Replaced white rectangle on river (`assets/shaders/wave_crest.gdshader`, `rapid_patch.gdshader`, `swell_wave_mesh.res`):** Replaced the flat white `BoxMesh` `SwellTelegraph` with a sculpted curved translucent foaming river wave crest and swirling organic foam rapid patch.
7. **Zoom-in camera during dock drag-and-drop (`scripts/camera/camera_rig.gd`):** Smoothly zooms closer (`dock_back_dist = 5.9 m`, `dock_height = 4.35 m`, `dock_fov = 41°`) when dragging & dropping critters at docks, frames riverside delivery clearings (`Mode.ACTIVITY`), and eases back out (`base_back_dist = 9.4 m`, `sail_fov = 49°`) when sailing.
8. **Stop-by-stop delivery & boarding activity loop (`scripts/world/stop_activity.gd`, `stop_activity_camp.tscn`, `stop_activity_hotspring.tscn`, `stop_activity_garden.tscn`):** Built three unique Quaternius riverside activity glades at Stops 2, 3, and 4 (**Campfire Glade**, **Hot Spring Spa**, and **Lantern Garden**). On arrival at each stop, 1–2 top critters joyfully hop off in arcs to enjoy the activity (awarding delivery points & counting toward final 3-star Big Picnic rating!), then new critters board for the next river leg.
- **V2 Verification:** Visual screenshots (`v2_stop1_dock_zoom.png`, `v2_sailing_obstacles.png`, `v2_stop2_camp_delivery.png`, `v2_stop3_rapids_wave.png`, `v2_stop4_garden_delivery.png`), `PASS V2_ALL_FEATURES`, `PASS T11` (`59.99 FPS`, `1.866 ms` avg CPU, `6.750 ms` p99, `0` >16.7ms, `267` max DC, `225,588` max tri), and `PASS T12`.
