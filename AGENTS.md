# AGENTS.md: Critter Raft

Read this whole file before you touch the project. It applies to every agent (Antigravity, Claude Code, Codex or any other).

## What this is

Critter Raft, a cozy 3D physics game: stack round little animals onto a log raft drifting down a river, lean against the waves, reach the picnic with the tallest tower you can. Xogot x Letta Corporation, video 2 of the 6 month agreement.

- **Engine: Xogot for Mac (Godot 4.8), Mobile renderer, macOS.** The project is stamped `4.8` Mobile. If Xogot asks to convert it on the first open, accept once and never change the stamp again. Never open this project in a desktop Godot.
- **Builder: Gemini 4 Neon through Google Antigravity, running INSIDE Xogot Chat as an external agent** (Xogot starts `agy acp` and talks to it over the Agent Client Protocol). Marco types the kickoff in Xogot's chat. You use the **Xogot editor tools** that Xogot exposes to you (scene, nodes, Play, screenshots) and, from your shell, Xogot's `xo` command line in **codemode**, following Xogot's skill file in `.agents/skills/xogot/SKILL.md` (installed from Xogot for Mac, Editor Settings, AI, External agents; ignored by Git). Use only Xogot's own tools: no other editor bridge, MCP server or plugin.
- **Xogot is already open: you run inside it.** If the editor tools stop answering, retry and diagnose with `xo doctor` and `xo list`. Never ask Marco to do a setup step.

## Read first, in this order

1. `skills/game-dev/SKILL.md` and the references it names (quick gameplay, xogot-xo, playtest QA gates, game optimization first). It is a local, private copy that is never committed (see Privacy). On the Mac: `git -C ~/Skills/game-dev pull` and `python3 ~/Skills/game-dev/install_to_project.py "<this project>"`.
2. `KICKOFF.md`: run order, stops, definition of done, final report.
3. `docs/Critter Raft - Build GDD.md`: the build contract. Where the GDD and the skill differ, the GDD wins.
4. `docs/ASSETS.md`: packs, critter scales, masses, colliders.
5. `.agents/skills/xogot/SKILL.md`: every `xo` command and the codemode workflow. For commands, it wins.
6. The three images in `Concepts/`, at full size.

They are the complete contract. Where a detail is open, choose the simplest option that fits the concepts, write the decision in `docs/records/BUILD_NOTES.md` and move on.

## Rules that decide success

1. **Assets: the four CC0 packs of `docs/ASSETS.md` and what you author in the project. No Kenney anywhere** (models, UI, audio, fonts). Fonts and audio you add must be CC0, CC BY or SIL OFL, each logged in `docs/records/AUDIO_LICENSES.md` and `THIRD_PARTY_NOTICES.md`. Scales and tints go on instances, never on the source files.
2. **Modular saved scenes.** Every game element (critter, raft, dock, rock, picnic, effect, UI panel) is its own saved scene with named, selectable nodes; levels compose instances. Never build the world in code at run time; runtime spawns instantiate saved scenes. Inspector edits must survive save, reopen and Play. HUD, menus and debug panels are hidden in saved scenes and shown by code at run time.
3. **Physics stability first** (GDD Section 5). A tower that collapses by itself or jitters at rest is a blocker; T1 to T3 pass before any dressing.
4. **Product ready is the minimum.** Juice, themed big UI, one OFL font, music and effects, the presenter panel (F1), no default Godot UI, no placeholders, no debug overlays left on.
5. **OBS performance budget** (GDD Section 17), measured with a screen capture running. Marco records while he plays.
6. **Keep the measurement log** from your first action to your last, from tools and files, never from memory, in `docs/records/MEASUREMENT_LOG.md`:
   1. Measured and attributable: build start and end (local time), wall clock, time to first playable (dock 1 with its four critters droppable), the time of each step of GDD Section 20, repair rounds.
   2. Exact tokens and plan usage: at the start, after each major step and at the end run `python3 tools/usage_snapshot.py "<label>" --since <build start as ISO local time>` (it reads this project's Antigravity conversations and appends to `docs/records/USAGE_LOG.md`; if it says the data is not readable, record that and continue). **Plan limits at the start and at the end are mandatory:** Antigravity does not expose them to you, so take the start reading from the screenshot Marco attaches to the kickoff; if there is none, STOP before building and ask Marco for a screenshot of his plan limits (five hour and weekly). At the end, make `PLAN LIMITS AT END: send me a screenshot now` the first line of your final report.
   3. Interventions: every human input during the build, with the time, or "none".
   4. Last, labelled as not what was paid: the API pricing equivalent with the official Gemini prices read that day (`--api-prices in,cache_write,cache_read,out`). Marco's plan is a flat subscription that runs all his projects.
7. **The contract is frozen.** Never edit the GDD, `docs/ASSETS.md`, this file, `CLAUDE.md`, `GEMINI.md`, `KICKOFF.md`, `README.md` or the concepts. Decisions go in `docs/records/BUILD_NOTES.md`.
8. **Commits:** one plain commit per step of GDD Section 20, the message says what the step was, no AI attribution lines. **No version tags, no version branches, never call a state "V1" or "version N":** Marco names versions himself. Push as you go. Never move the `setup-finished` tag.
9. **No exports** (no app, APK or EXE) unless Marco asks.
10. **Never stop until the definition of done** (`KICKOFF.md`). Verifying is something you do, not something you ask.

## What is already in the project (setup)

- `project.godot` (4.8 Mobile, 1920 x 1080 landscape, Jolt at 120 Hz, physics interpolation), no main scene yet.
- `Concepts/` (three concepts), `docs/` (GDD, asset manifest), `docs/records/MEASUREMENT_LOG.md`, `tools/usage_snapshot.py` (Antigravity edition).
- `assets/gobkit/` and `assets/tinytreats/` with the CC0 packs, imported on the Mac before the build (see `THIRD_PARTY_NOTICES.md` for the status of each).
- Everything else is built by you.

## Privacy (hard rule)

`skills/` holds a private skill. It is ignored by Git and must never be committed, pushed, exported or packaged. Also ignored: `.godot/`, `.agents/`, builds, logs and credentials. Before every commit run `git status` and confirm nothing under `skills/` or `.agents/` is staged.
