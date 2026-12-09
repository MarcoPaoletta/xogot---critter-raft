# Critter Raft

A cozy 3D physics game built for Xogot (Xogot x Letta Corporation, video 2 of the 6 month agreement). Stack round little animals onto a tiny log raft drifting down a river: every dock adds new passengers with their own shape and weight, the waves rock your wobbly tower, and the taller the tower that reaches the picnic at the end of the river, the bigger the feast. Nobody gets hurt: a critter that tips over just paddles back.

- **Engine:** [Xogot for Mac](https://xogot.com/mac) (Godot 4.8), Mobile renderer, landscape, mouse and touch.
- **Builder:** Gemini 4 Neon through Google Antigravity, running as an external agent inside Xogot Chat (ACP), with the Xogot editor tools and Xogot's `xo` command line in codemode.
- **Art:** free CC0 packs by Gobkit (animals and nature) and Tiny Treats (picnic). The raft, docks, river and water are made in the project.

## State

The commit tagged `setup-finished` is the starting point: empty project, concepts, GDD and CC0 packs. No gameplay yet. The game is built on top of it, one commit per step of the GDD build order.

## Controls (from the GDD)

Move the mouse to aim the critter you hold, Q and E (or the wheel) to rotate it, click or Space to drop it. While sailing, A and D (or the mouse left and right) lean the raft. Touch: drag and lift to drop, rotate buttons, drag sideways to lean. Esc pauses, M mutes, F1 opens the presenter panel.

## How the GDD was created

The full spec is `docs/Critter Raft - Build GDD.md` (asset manifest in `docs/ASSETS.md`, concepts in `Concepts/`). It was written by Letta Corporation before the build:

1. Start from what exists: the packs are measured first, so every critter in the GDD is a real file with a real size, scale, mass and collider.
2. Behaviour with numbers, never code.
3. An acceptance test per pillar and per non-trivial mechanic.
4. Scope written down: what is not built, a cut order, and a numbered build order where each step ends with a run, a screenshot check and a commit.
5. Versioned after each round of play by adding a superseding section; the first build is one prompt (`KICKOFF.md`).
6. Iterate with screenshots, and the agent takes its own through `xo` before reporting back.

## Repo layout

`Concepts/` concept images; `assets/gobkit/`, `assets/tinytreats/` third-party CC0 packs; `scenes/`, `scripts/`, `tests/` (built in the game); `docs/` GDD, asset manifest and build records; `tools/` build metrics.

## License

Code and project-authored content: MIT (`LICENSE`). Third-party assets keep their own licenses: see `THIRD_PARTY_NOTICES.md`.

## Credits

Gobkit and Tiny Treats (CC0 models), Xogot by Xibbon, made by [Letta Corporation](https://www.youtube.com/@lettacorporation).
