# Critter Raft: asset manifest

What the game uses, where it lives and how it is scaled. Measurements of the Gobkit packs come from a full measurement of the same files done on 2026-09-17 (trimesh plus raw glTF, bind pose, file units). Re measure inside Xogot with `xo` once the packs are imported and log any difference in `docs/records/BUILD_NOTES.md`.

**No Kenney anywhere in this game** (Xogot rule): no models, no UI, no audio, no fonts from Kenney.

## Packs and where they go

| Folder | Pack | Download (itch.io) | File | What the game takes |
| :-- | :-- | :-- | :-- | :-- |
| `assets/gobkit/animals-1/` | Gobkit Free Animal Pack | https://gobkit.itch.io/gobkit-free-animal-pack | `gobkit-animal-pack.zip` (252 kB) | Hippo, Rhino, Corgi, Red (red panda), Duck. The rest stays in the folder unused (a pack is a bank, not a checklist). |
| `assets/gobkit/animals-2/` | Gobkit Free Animal Pack Vol. 2 | https://gobkit.itch.io/gobkit-free-animal-pack-vol-2 | `gobkit-animalB-pack.zip` (479 kB) | Boar, Whale, Goat, Seal, Owl, Rat, Bee, and Fugu as river life. |
| `assets/gobkit/nature/` | Gobkit Free Low Poly Nature Kit | https://gobkit.itch.io/gobkit-free-low-poly-nature-kit-41-cc0-environment-assets-glb | `gobkit-nature-kit.zip` (545 kB) | Trees, bushes, rocks, cliffs, hills, far mountains, reeds, grass, clouds. |
| `assets/quaternius/nature/` | Quaternius Stylized Nature MegaKit (free Standard version) | https://quaternius.itch.io/stylized-nature-megakit | `Stylized Nature MegaKit[Standard].zip` (104 MB, only the glTF folder imported, 49 MB) | **All scenery from V2 on:** trees (CommonTree, Pine, TwistedTree, DeadTree), Bush_Common and Bush_Common_Flowers, grass (Grass_Common, Grass_Wispy), Clover, Fern, flowers (Flower_3, Flower_4, Petal), Plant_1, Plant_7, mushrooms, Rock_Medium, pebbles and path rocks. |
| `assets/tinytreats/pleasant-picnic/` | Tiny Treats Pleasant Picnic | https://tinytreats.itch.io/pleasant-picnic | the free download labelled "Free" (3.4 MB zip) | Blankets, baskets, trays and food for the picnic ending. Only the glTF folder and the texture atlas are imported; FBX and OBJ are left out. |

## The 12 critters

All Gobkit animals are rigged, unlit style, one texture atlas per pack (`Texture001.png`). Their animation is ONE baked track of 120 frames at 24 fps (4.958 s): **idle 0 to 29, attack 30 to 59, dead 60 to 89, walk 90 to 119**. The track is named `clip` in animals-1 and `Take 001` in animals-2.

Unit traps (measured): animals-1 is in centimeters (a raw Corgi is 404 units tall), animals-2 uses "a character is about 3.5 units". So every critter gets its own scale, below, chosen to hit the target height. Scales go on the instance root of each critter scene, never on the source file.

| # | Critter | File | Raw size x, y, z | Scale | Size in game x, y, z (m) | Mass (kg) | Collider | Friction | Class |
|--:|:--|:--|:--|--:|:--|--:|:--|--:|:--|
| 1 | Hippo | `assets/gobkit/animals-1/Hippo.glb` | 346.41, 374.744, 424.997 | 0.00254 | 0.88, 0.95, 1.08 | 9 | Box 0.74 x 0.76 x 0.84 | 0.9 | heavy |
| 2 | Rhino | `assets/gobkit/animals-1/Rhino.glb` | 367.042, 385.06, 498.358 | 0.00247 | 0.91, 0.95, 1.23 | 8 | Box 0.76 x 0.76 x 0.96 | 0.9 | heavy |
| 3 | Boar | `assets/gobkit/animals-2/Boar.glb` | 3.155, 3.526, 4.574 | 0.24107 | 0.76, 0.85, 1.10 | 6 | Box 0.64 x 0.68 x 0.86 | 0.9 | heavy |
| 4 | Whale | `assets/gobkit/animals-2/Whale.glb` | 4.227, 3.107, 5.682 | 0.25748 | 1.09, 0.80, 1.46 | 10 | Capsule along Z, radius 0.34, height 1.26 | 0.6 | heavy |
| 5 | Corgi | `assets/gobkit/animals-1/Corgi.glb` | 346.41, 404.373, 441.356 | 0.00198 | 0.69, 0.80, 0.87 | 4 | Box 0.58 x 0.64 x 0.68 | 0.9 | medium |
| 6 | Red panda | `assets/gobkit/animals-1/Red.glb` | 404.427, 374.744, 467.706 | 0.00208 | 0.84, 0.78, 0.97 | 3.5 | Box 0.71 x 0.62 x 0.76 | 0.9 | medium |
| 7 | Goat | `assets/gobkit/animals-2/Goat.glb` | 4.606, 4.586, 5.026 | 0.18535 | 0.85, 0.85, 0.93 | 4.5 | Box 0.72 x 0.68 x 0.73 | 0.9 | medium |
| 8 | Seal | `assets/gobkit/animals-2/Seal.glb` | 3.813, 3.126, 5.455 | 0.22393 | 0.85, 0.70, 1.22 | 4 | Capsule along Z, radius 0.29, height 1.05 | 0.35 | medium |
| 9 | Owl | `assets/gobkit/animals-2/Owl.glb` | 3.779, 3.653, 3.907 | 0.16972 | 0.64, 0.62, 0.66 | 2 | Cylinder upright, radius 0.26, height 0.51 | 0.9 | light |
| 10 | Duck | `assets/gobkit/animals-1/Duck.glb` | 363.991, 436.575, 468.678 | 0.00142 | 0.52, 0.62, 0.67 | 1.6 | Cylinder upright, radius 0.21, height 0.51 | 0.9 | light |
| 11 | Rat | `assets/gobkit/animals-2/Rat.glb` | 4.053, 3.666, 5.758 | 0.15003 | 0.61, 0.55, 0.86 | 1.2 | Capsule along Z, radius 0.23, height 0.74 | 0.9 | light |
| 12 | Bee | `assets/gobkit/animals-2/Bee.glb` | 6.604, 3.863, 4.641 | 0.14238 | 0.94, 0.55, 0.66 | 1.2 | Sphere radius 0.24 | 0.9 | light |

Notes:

- Collider sizes are about 80 percent of the scaled bounding box so neighbours touch body to body, never ear to ear. Center each collider on the measured bounding box center of its model: Bee, Seal and Whale are off center in Z by about -0.71, -0.77 and -0.65 raw units (-0.10, -0.17 and -0.17 m after scale). Godot capsule height includes the caps.
- Feet: animals-1 walkers sit 4.75 raw cm below zero (under 1 cm after scale, ignore). Whale and Fugu float above zero on purpose (+0.42 and +0.51 raw): put the collider on the mesh, not on the origin.
- Fugu (`assets/gobkit/animals-2/Fugu.glb`, scale 0.17, about 0.5 m) is decorative river life, never a passenger.
- Not used: Anglerfish, Shark, Jellyfish (not cozy), Bat, Platypus, Blue, Marmot (kept for the presenter panel only if the builder wants spares).

## Scenery from V2 on: Quaternius Stylized Nature MegaKit (Marco, 2026-12-10)

**No scenery from primitives and no Gobkit nature models for vegetation or rocks.** The Gobkit nature kit (3 to 70 triangles per model) reads as cones and cylinders on camera, so V2 swaps every tree, bush, grass, reed tuft, flower, plant and rock to `assets/quaternius/nature/`, MultiMesh scatter included. Decorations that were built from primitives (picnic poles and balloons, lantern posts if they read as primitives) get a pack model or a cleaner authored scene. The raft and the docks stay as they are. Gobkit clouds, cliffs, hills and far mountains may stay if they read fine next to the new vegetation; judge it in the real scene with the real light.

Raw heights in file units (measured from the glTF bounds, 2026-12-10), before any scale: CommonTree 7.0 to 9.4, Pine 7.3 to 10.2, TwistedTree 15.7 to 19.0, DeadTree 9.5 to 16.4, Bush_Common 1.6, Fern 2.7, Grass_Common 1.3 to 1.9, Grass_Wispy 1.1 to 1.7, Clover 1.1 to 1.3, Flower_3 2.1, Flower_4 2.4 to 2.5, Plant_1 3.8, Plant_1_Big and Plant_7 0.25 to 1.0, Rock_Medium 1.9 to 2.3, mushrooms 0.5 to 0.8, pebbles and path rocks 0.1 to 0.2. Grass, flowers and clover come oversized for these critters (0.5 to 1 m tall): pick scales against the critters and the river in the real scene, log them here and in `docs/records/BUILD_NOTES.md`. Materials use alpha scissor leaves (double sided); keep them, they are the look of the pack.

## Gobkit nature kit scale (V1)

The Gobkit nature kit is in centimeters. Base scale **0.01** gives meters (TreeHigh 8.5 m, TreeMed 6 to 10 m, TreeLow 4 to 5.8 m, Rock 2.1 m, Cliff 4.5 to 10 m, Mountain 2.3 to 5.9 m, Bush 1.4 to 1.7 m). Rocks in the river use 0.004 to 0.008 (0.8 to 1.7 m boulders). Far mountains (MountainFar, 3 to 7 m at 0.01) are used at 0.08 to 0.15 on the horizon. Triangle counts are tiny (3 to 70 per model), so the cost is draw calls, not triangles: scatter with MultiMeshInstance3D.

## Built in the project (no pack has them)

Raft (5 logs and 2 rope bands), the 4 docks (planks, posts, rope coils), river surface and banks, water shader, bunting flags, paper lanterns, the held critter ring and landing shadow, UI panels and icons. Simple shapes and materials authored as saved scenes, in the palette of the concepts.
