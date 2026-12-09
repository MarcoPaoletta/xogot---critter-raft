# CLAUDE.md: Critter Raft

Read `AGENTS.md` first and follow it whole: it is the complete contract, including the read order.

- Engine: **Xogot for Mac (Godot 4.8)**, Mobile renderer. Stamp `4.8`; never change it, never open the project in a desktop Godot.
- Builder: Gemini 4 Neon through Google Antigravity, running inside Xogot Chat as an external agent (ACP), with the Xogot editor tools and `xo` in codemode through Xogot's skill file in `.agents/skills/xogot/SKILL.md`. Only Xogot's own tools.
- Read first: `skills/game-dev/SKILL.md` (local private copy, never committed), `KICKOFF.md`, `docs/Critter Raft - Build GDD.md`, `docs/ASSETS.md`.
- No Kenney anywhere. Plain commits, no version tags or branches. `skills/` and `.agents/` are never committed. Commits carry only the change description.
