# Critter Raft: kickoff

Two prompts, both pasted by Marco on the Mac, in this order. Prompt A prepares the Mac (Claude Code). Prompt B is the recorded build (Gemini 4 Neon through Google Antigravity, running inside Xogot Chat as an external agent). After the prompts comes the run order the builder follows.

## Prompt A: Claude Code on the Mac (setup, no build)

Paste in Claude Code opened in `~/Games/Xogot` (create the folder if it does not exist).

```text
Set up the Critter Raft project on this Mac for a Xogot for Mac build. Do not build the game and do not create or edit scenes or scripts.

1. Clone: mkdir -p ~/Games/Xogot, then gh repo clone MarcoPaoletta/xogot---critter-raft ~/Games/Xogot/xogot---critter-raft (if the folder already exists, git pull it instead).
2. Game dev skill: git -C ~/Skills/game-dev pull, then python3 ~/Skills/game-dev/install_to_project.py ~/Games/Xogot/xogot---critter-raft. Check that git check-ignore -v skills/game-dev/SKILL.md prints a rule and git ls-files skills prints nothing. skills/ is never committed.
3. Asset packs, all CC0, never Kenney. docs/ASSETS.md lists the four packs and where each goes. For each one, look in ~/Downloads for its zip or an extracted folder: gobkit-animal-pack.zip, gobkit-animalB-pack.zip, gobkit-nature-kit.zip, and the Tiny Treats Pleasant Picnic free zip (any name containing Pleasant_Picnic or pleasant-picnic). Extract each in its own new temp folder (mktemp -d /private/tmp/critter.XXXXXX), confirm its license says CC0, and copy into the project: assets/gobkit/animals-1/, assets/gobkit/animals-2/, assets/gobkit/nature/ (every GLB, Texture001.png, LICENSE.txt, README.txt) and assets/tinytreats/pleasant-picnic/ (only the glTF folder, the texture atlas and the license; if the zip has no license file, write LICENSE.txt with the CC0 1.0 line of https://tinytreats.itch.io/pleasant-picnic). If one of the three Gobkit packs is not in ~/Downloads, take that pack from my own private repo MarcoPaoletta/ziva-thunder-shepherd (vendor/gobkit_animals_1, vendor/gobkit_animals_2, vendor/gobkit_nature; sparse clone into a temp folder). Do not download anything from itch.io or any other website. Update the Status column of THIRD_PARTY_NOTICES.md. If at least one pack was added: commit "Import CC0 asset packs", move the tag to it (git tag -fa setup-finished -m "Empty project with docs, concepts and CC0 packs"), git push origin main and git push --force origin refs/tags/setup-finished.
4. Xogot for Mac: confirm the app is installed and xo works (which xo, xo --version, xo doctor). Open the project in Xogot for Mac from the command line (xo launch --editor ~/Games/Xogot/xogot---critter-raft, or the launch command xo --help shows; open -a Xogot <folder> only as a last resort), accept the one time project conversion if Xogot asks, and poll xo list until an editor instance shows this project path. Wait until Xogot finishes importing the packs.
5. Antigravity as an external agent in Xogot Chat (the build runs INSIDE Xogot's chat through ACP, not in the Antigravity app). Check which agy, agy --version and agy acp --help (the acp command must exist; if it does not, update the Antigravity CLI from its official docs and tell me). Check that agy is signed in with my Google account; if it is not, run agy acp --login and tell me if it needs my browser. You cannot click inside Xogot, so read Xogot's settings only to see whether an agent with command agy and argument acp already exists, and then give me the exact clicks: Xogot for Mac, Editor Settings, AI, External agents, Agents in Xogot Chat, Browse Agents... (Add Antigravity if it is listed) or Add Agent... with Name Antigravity, Command agy (the full path from which agy if Xogot does not find it), Arguments acp, Expose Xogot Editor Tools on; then the ... menu of the agent, Test Connection, every step green.
6. Xogot skill file: in the same External agents page, the Skills for Terminal Agents section installs Xogot's skill file (the version with xo codemode, Xogot blog 2026-12-08). It must end up in .agents/skills/xogot/SKILL.md at project scope. If xo has a command for it, run it; otherwise check the file exists and mentions codemode and, if it is missing or old, tell me the clicks. .agents/ is never committed.
7. Verify xo connects in codemode exactly as that skill file describes: one read only call (the open scene tree or the project settings) and one editor screenshot saved to /private/tmp. Change nothing in the project.
8. git status must be clean apart from ignored files. Report to me in Spanish: project path, last commit and where setup-finished points, which packs are in and which are missing (with the itch.io link), Xogot, xo and agy versions, whether agy acp exists and is signed in, whether the Antigravity agent already exists in Xogot (and the clicks if not), whether the skill file is installed with codemode, whether xo connected, and anything I must do before pasting the Neon prompt in Xogot Chat.
```

## Prompt B: Gemini 4 Neon through Antigravity, inside Xogot Chat (the recorded build, no stop)

This is the setup Joseph asked for (mail of 2026-12-09): Xogot for Mac with Google Antigravity as an external agent in Xogot Chat, over ACP. The prompt is typed in Xogot's chat, not in the Antigravity app.

1. Xogot for Mac open on `~/Games/Xogot/xogot---critter-raft`.
2. File, New, New Conversation With, **Antigravity**. The name of the agent shows at the top of the conversation.
3. Controls below the message field (they come from Antigravity): model **Gemini 4 Neon**, the highest reasoning effort, and the most autonomous mode so it does not ask before each command.
4. **Xogot Editor Tools: Allow all** (Xogot asks to confirm it once). This is what lets it build without stopping.
5. Attach the screenshot of the plan limits (five hour and weekly) with the attachment button, paste the prompt and send. The agent starts with the first message (status: Starting, then Ready). If it shows Sign-in necessary, Open in Terminal, sign in, I've Signed In.

```text
Let's build Critter Raft, a cozy raft stacking game, right here in Xogot for Mac.

Read AGENTS.md, KICKOFF.md, skills/game-dev/SKILL.md, the Xogot skill file in .agents/skills/xogot/SKILL.md and docs/Critter Raft - Build GDD.md, and look at the three images in Concepts/. You run inside Xogot Chat as an external agent: use the Xogot editor tools Xogot gives you, and xo codemode from your shell where the skill file says it is the better tool. Build the complete game end to end without stopping and without asking me anything. Play it fully, fix everything you find, meet the OBS performance budget, commit with plain messages only (no version tags or branches), and give me one report at the end. You are the Gemini 4 Neon build. My plan limits at the start are in the attached screenshot.
```

## Run order (for the builder)

Marco's prompt plus `AGENTS.md`, this file and `docs/` are your complete instructions.

1. Read everything `AGENTS.md` lists. You are running inside Xogot Chat (ACP), so the editor is already open on this project. Confirm the Xogot editor tools answer (read the open scene tree) and that `xo doctor`, `xo list` and codemode work from your shell as the skill file says.
2. Write the build start (local time), the model and the plan limits from Marco's screenshot in `docs/records/MEASUREMENT_LOG.md`, and run `python3 tools/usage_snapshot.py "start" --since <build start>`.
3. Follow the steps of GDD Section 20 in order. The drop (step 4) is polished before the river is dressed. Log the time of each step, take a usage snapshot after each major one, one plain commit per step, push.
4. Concept match after every visual step, evidence in `docs/records/evidence/`.
4b. Video moments: this video shows building a game with an external agent inside Xogot Chat. Every time you use a Xogot editor tool (ACP) or xo codemode for something visible on screen (building a scene, editing nodes, running the game, an editor or game screenshot), add one line to a `## Video moments` section of `docs/records/BUILD_NOTES.md`: the time, the tool and what it did. Marco calls them out in the video.
5. Performance: the benchmark of GDD Section 17 with a screen capture running, numbers in `docs/records/PERFORMANCE.md`.
6. Full playtests (at least three complete runs, one by touch) and fixes until every test of GDD Section 18 passes.

## Stops

Build without stopping, in this one session, until the definition of done. Do not stop, pause, summarize or ask for approval after a step, a test or a playtest: a finished step is the start of the next one. Resolve ordinary choices yourself and log them. The only valid stops: both the Xogot editor tools and `xo` fail after two retries (log the error), and the plan limits rule of `AGENTS.md`.

## Definition of done

GDD Section 19, all of it: the full run playable by mouse, keyboard and touch; tests T1 to T12 passing with evidence; concept match for the three concepts; the playtest QA gates of the game dev skill checked; no placeholders, default UI or Kenney; records filled (`MEASUREMENT_LOG.md`, `USAGE_LOG.md`, `BUILD_NOTES.md`, `BUILD_STATUS.md`, `PERFORMANCE.md`, `AUDIO_LICENSES.md`); clean editor output; everything committed with plain messages and pushed, no tags.

## After the build (Marco, on camera)

The video ends with the game published on games.xogot.com (agreed with Joseph, 2026-12-09). Marco publishes it himself from Xogot for Mac on camera, and the link goes in the description. The builder does not publish, export or share anything.

## Final report

First line: `PLAN LIMITS AT END: send me a screenshot now (five hour and weekly)`. Then: start and end time, wall clock, time to first playable, the time of each step, the test results (T1 to T12) with evidence paths, the benchmark numbers against the budget, the QA gates, what you could not resolve, your exact tokens from `USAGE_LOG.md`, interventions, and last the API pricing equivalent, labelled as not what was paid. A passing suite is not a playtest: ask Marco to play it.
