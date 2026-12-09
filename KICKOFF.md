# Critter Raft: kickoff

Two prompts, both pasted by Marco on the Mac, in this order. Prompt A prepares the Mac (Claude Code). Prompt B is the recorded build (Gemini 4 Neon in Google Antigravity). After the prompts comes the run order the builder follows.

## Prompt A: Claude Code on the Mac (setup, no build)

Paste in Claude Code opened in `~/Games/Xogot` (create the folder if it does not exist).

```text
Set up the Critter Raft project on this Mac for a Xogot for Mac build. Do not build the game and do not create or edit scenes or scripts.

1. Clone: mkdir -p ~/Games/Xogot, then gh repo clone MarcoPaoletta/xogot---critter-raft ~/Games/Xogot/xogot---critter-raft (if the folder already exists, git pull it instead).
2. Game dev skill: git -C ~/Skills/game-dev pull, then python3 ~/Skills/game-dev/install_to_project.py ~/Games/Xogot/xogot---critter-raft. Check that git check-ignore -v skills/game-dev/SKILL.md prints a rule and git ls-files skills prints nothing. skills/ is never committed.
3. Asset packs, all CC0, never Kenney. docs/ASSETS.md lists the four packs and where each goes. For each one, look in ~/Downloads for its zip or an extracted folder: gobkit-animal-pack.zip, gobkit-animalB-pack.zip, gobkit-nature-kit.zip, and the Tiny Treats Pleasant Picnic free zip (any name containing Pleasant_Picnic or pleasant-picnic). Extract each in its own new temp folder (mktemp -d /private/tmp/critter.XXXXXX), confirm its license says CC0, and copy into the project: assets/gobkit/animals-1/, assets/gobkit/animals-2/, assets/gobkit/nature/ (every GLB, Texture001.png, LICENSE.txt, README.txt) and assets/tinytreats/pleasant-picnic/ (only the glTF folder, the texture atlas and the license; if the zip has no license file, write LICENSE.txt with the CC0 1.0 line of https://tinytreats.itch.io/pleasant-picnic). If one of the three Gobkit packs is not in ~/Downloads, take that pack from my own private repo MarcoPaoletta/ziva-thunder-shepherd (vendor/gobkit_animals_1, vendor/gobkit_animals_2, vendor/gobkit_nature; sparse clone into a temp folder). Do not download anything from itch.io or any other website. Update the Status column of THIRD_PARTY_NOTICES.md. If at least one pack was added: commit "Import CC0 asset packs", move the tag to it (git tag -fa setup-finished -m "Empty project with docs, concepts and CC0 packs"), git push origin main and git push --force origin refs/tags/setup-finished.
4. Xogot for Mac: confirm the app is installed and xo works (which xo, xo --version, xo doctor). Open the project in Xogot for Mac from the command line (xo launch --editor ~/Games/Xogot/xogot---critter-raft, or the launch command xo --help shows; open -a Xogot <folder> only as a last resort), accept the one time project conversion if Xogot asks, and poll xo list until an editor instance shows this project path. Wait until Xogot finishes importing the packs.
5. Xogot skill file for the external agent: the builder is Google Antigravity, so .agents/skills/xogot/SKILL.md must hold Xogot's current skill file, the version that enables xo codemode (Xogot blog, 2026-12-08). If xo has a command to install or update that skill for Antigravity at project scope, run it. Otherwise check that the file exists and mentions codemode; if it is missing or old, tell me the exact clicks: Xogot for Mac, Settings, AI, External Agents, Antigravity, project scope, install or update the skill. .agents/ is never committed.
6. Verify xo connects in codemode exactly as that skill file describes: one read only call (the open scene tree or the project settings) and one editor screenshot saved to /private/tmp. Change nothing in the project.
7. Check that Google Antigravity is installed.
8. git status must be clean apart from ignored files. Report to me in Spanish: project path, last commit and where setup-finished points, which packs are in and which are missing (with the itch.io link), Xogot and xo versions, whether the skill file is installed with codemode, whether xo connected, and anything I must do before pasting the Neon prompt.
```

## Prompt B: Gemini 4 Neon in Google Antigravity (the recorded build, no stop)

Antigravity opened on `~/Games/Xogot/xogot---critter-raft`, model Gemini 4 Neon at its maximum effort, Xogot for Mac open on the project. Before pasting, take a screenshot of the plan limits (five hour and weekly) and attach it to the message.

```text
Let's build Critter Raft, a cozy raft stacking game, in Xogot for Mac.

Read AGENTS.md, KICKOFF.md, skills/game-dev/SKILL.md, the Xogot skill file in .agents/skills/xogot/SKILL.md and docs/Critter Raft - Build GDD.md, and look at the three images in Concepts/. Then build the complete game end to end in Xogot for Mac through xo in codemode, without stopping and without asking me anything. Play it fully, fix everything you find, meet the OBS performance budget, commit with plain messages only (no version tags or branches), and give me one report at the end. You are the Gemini 4 Neon build. My plan limits at the start are in the attached screenshot.
```

## Run order (for the builder)

Marco's prompt plus `AGENTS.md`, this file and `docs/` are your complete instructions.

1. Read everything `AGENTS.md` lists. Run `xo doctor` and `xo list`; if this project has no editor instance, launch it yourself. Confirm codemode works as the skill file says.
2. Write the build start (local time), the model and the plan limits from Marco's screenshot in `docs/records/MEASUREMENT_LOG.md`, and run `python3 tools/usage_snapshot.py "start" --since <build start>`.
3. Follow the steps of GDD Section 20 in order. The drop (step 4) is polished before the river is dressed. Log the time of each step, take a usage snapshot after each major one, one plain commit per step, push.
4. Concept match after every visual step, evidence in `docs/records/evidence/`.
5. Performance: the benchmark of GDD Section 17 with a screen capture running, numbers in `docs/records/PERFORMANCE.md`.
6. Full playtests (at least three complete runs, one by touch) and fixes until every test of GDD Section 18 passes.

## Stops

Build without stopping, in this one session, until the definition of done. Do not stop, pause, summarize or ask for approval after a step, a test or a playtest: a finished step is the start of the next one. Resolve ordinary choices yourself and log them. The only valid stops: Xogot cannot be reached at all after you relaunched it twice, and the plan limits rule of `AGENTS.md`.

## Definition of done

GDD Section 19, all of it: the full run playable by mouse, keyboard and touch; tests T1 to T12 passing with evidence; concept match for the three concepts; the playtest QA gates of the game dev skill checked; no placeholders, default UI or Kenney; records filled (`MEASUREMENT_LOG.md`, `USAGE_LOG.md`, `BUILD_NOTES.md`, `BUILD_STATUS.md`, `PERFORMANCE.md`, `AUDIO_LICENSES.md`); clean editor output; everything committed with plain messages and pushed, no tags.

## Final report

First line: `PLAN LIMITS AT END: send me a screenshot now (five hour and weekly)`. Then: start and end time, wall clock, time to first playable, the time of each step, the test results (T1 to T12) with evidence paths, the benchmark numbers against the budget, the QA gates, what you could not resolve, your exact tokens from `USAGE_LOG.md`, interventions, and last the API pricing equivalent, labelled as not what was paid. A passing suite is not a playtest: ask Marco to play it.
