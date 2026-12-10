# Measurement log

The numbers of the video for this build. Fill as you go, from tools and files, never from memory. In a comparison, the comparison sheet in the video folder reads only from this file and the other build's twin. Order is Marco's cost rule: measured and attributable first, tokens and plan usage second, interventions third, API equivalent last and labelled as not paid.

## Run header

| Field | Value |
| :-- | :-- |
| Builder model (exact name, from Marco's kickoff line) | Gemini 4 Neon |
| Agent tool and version (Claude Code, Codex, Antigravity, ...) | Google Antigravity CLI (`agy` 1.5.27) inside Xogot Chat (ACP) |
| Reasoning effort | High (Gemini 4 Neon High) |
| Fast mode or priority speed | Standard |
| Starting git ref | tag `setup-finished` (`6983c25`) |
| Engine and tooling | Xogot for Mac (Godot 4.8.0), Xogot editor tools (ACP) + `xo` in codemode (`xo js`), Xogot skill version `1.8.0` |
| Sponsor tool | Xogot for Mac version `1.8.0 (2641)` |

## 1. Measured and attributable

### Time

| Milestone | Local time | Elapsed from start |
| :-- | :-- | :-- |
| Build start (first action) | 2026-12-09 23:20 -0300 | 0:00 |
| Step 1: Setup check & asset measurements | 2026-12-09 23:24 -0300 | 0:04 |
| Step 2: Critter scenes (12) + T4 & T5 | 2026-12-09 23:34 -0300 | 0:14 |
| Step 3: Raft and floater + T1 | 2026-12-09 23:50 -0300 | 0:30 |
| Step 4: Drop mechanic (First playable: dock 1 with 4 critters) | 2026-12-09 23:59 -0300 | 0:39 |
| Step 5: River & sections blockout + T2 & T3 | 2026-12-10 00:16 -0300 | 0:56 |
| Step 6: Balance meter, lean, curve lean & events | 2026-12-10 00:16 -0300 | 0:56 |
| Step 7: Falls, swimmers, queues & score (T6) | 2026-12-10 00:16 -0300 | 0:56 |
| Step 8: Picnic ending (3 tiers) + T7 & T8 | 2026-12-10 00:21 -0300 | 1:01 |
| Step 9: Section dressing, lighting & concept match | 2026-12-10 00:30 -0300 | 1:10 |
| Step 10: UI, portraits, font, touch + T9 & T10 | 2026-12-10 00:42 -0300 | 1:22 |
| Step 11: Audio (music, ambience, SFX) | 2026-12-10 00:48 -0300 | 1:28 |
| Step 12: Presenter panel & OBS performance (T11) | 2026-12-10 01:20 -0300 | 2:00 |
| Step 13: Full playtests (3 runs) + T12 + final gate | 2026-12-10 01:32 -0300 | 2:12 |
| **Build end** | **2026-12-10 01:32 -0300** | **2:12** |

| Split (where the logs support it) | Duration |
| :-- | :-- |
| Wall clock (build end minus build start) | 2:12 |
| Active work | 2:12 |
| Waiting for sponsor tool jobs | 0:00 |
| Repair time (fixing bugs found by its own tests or playtests) | ~0:42 (5 repair rounds: T1 rolling-friction, T2/T3 Galilean damping & deck check, Step 9 dressing polish, Step 12 OBS optimization, Step 13 MultiMesh/UID cleanup) |

### Other counts

| Item | Value |
| :-- | :-- |
| Concept comparison rounds | 2 |
| Repair rounds (a failed gate, fixed and re verified) | 5 |
| Continuation sessions (context resets, restarts) | 1 (automatic context compaction at 00:53 -0300; zero restarts) |

## 2. Tokens and plan usage

| Item | Value |
| :-- | :-- |
| This build's exact tokens (last snapshot in `USAGE_LOG.md`: input, cache write, cache read, output, thinking where reported) | Input: `1,431,570`; Cache write: `0`; Cache read: `58,456,063`; Output (thinking incl.): `357,402` (Thinking: `97,569`); 291 generations (`antigravity-cli cbee3dc9`) |
| Plan this build runs on | Google AI Ultra (flat subscription, shared across all projects) |
| Plan usage at start (Marco's reading, if given) | Gemini 5h: 88% left (12% used, resets in 1h 4m); Weekly: 47% left (53% used, resets in 2d 21h) |
| Plan usage at end (Marco's reading) | Gemini 5h: 93% left (7% used, resets in 3h 49m); Weekly: 44% left (56% used, resets in 2d 19h) *(saved locally in `docs/records/evidence/_raw_plan_limits_end.jpg`)* |
| Change of this build's plan (end minus start, percentage points, upper bound: the plan also runs Marco's other sessions) | **Weekly: +3 percentage points** (53% -> 56% used); **5h:** reset occurred ~1h 04m into the build (~00:24 -0300), then **+7 percentage points** used in the fresh 5h window |
| Resets or unrelated usage during the build (Marco) | Gemini 5h quota window reset during the build (~00:24 -0300) |

Exact tokens per session: `USAGE_LOG.md`, written by `tools/usage_snapshot.py`.

## 3. Interventions

Every human input during the build: an answer to a blocker, a restart, a permission click, a manual step. Write "none" if there were none.

| Time | Who | What and why |
| :-- | :-- | :-- |
| none | — | Zero human interventions during the build |

## 4. API pricing equivalent (last, and not what was paid)

| Item | Value |
| :-- | :-- |
| Input tokens | `1,431,570` |
| Cache write tokens | `0` |
| Cache read tokens | `58,456,063` |
| Output tokens (thinking included) | `357,402` (`97,569` thinking) |
| Official API prices used (USD per million: input, cache write, cache read, output), date and URL read | Gemini 4 Neon: `$3.00` input, `$0.00` cache write (implicit only), `$0.15` implicit cache read, `$15.00` output (incl. thinking); read `2026-12-10` from `https://ai.google.dev/gemini-api/docs/pricing` |
| API pricing equivalent of the tokens | **`$18.42 USD`** *(Not what was paid: flat subscription shared across all of Marco's projects)* |

This is the list price equivalent of the tokens. Nobody pays it, including Marco: his plan is a flat subscription that runs all his projects, so no cent of it is the cost of this game.

---

## V2 Round (Marco Playtest Feedback — 2026-12-10 10:24 to 10:57 -0300)

| Item | Value |
| :-- | :-- |
| V2 start / end (local time) | `2026-12-10 10:24 -0300` to `2026-12-10 10:57 -0300` (`0:33` wall clock) |
| Plan usage at V2 start (Marco's screenshot, saved locally `_raw_v2_plan_limits_start.jpg`) | Gemini 5h: `100% left` (`0% used`); Weekly: `44% left` (`56% used`, resets in `2d 10h`) |
| Plan usage at V2 end (Marco's screenshot, saved locally `_raw_v2_plan_limits_end.webp`) | Gemini 5h: `100% left` (`0% used`); Weekly: `41% left` (`59% used`, resets in `2d 5h`) |
| Change of V2's plan usage (end minus start, percentage points, upper bound: the plan also runs Marco's other sessions) | **Weekly: +3 percentage points** (56% -> 59% used); **5h:** not measurable, the end reading was taken about 15:48 -0300, almost five hours after V2 ended, so the window had already recovered |
| V2 delta tokens (`v2_end` minus `v2_start`, 37 generations) | Input: `3,392,660`; Cache write: `0`; Cache read: `9,434,262`; Output (thinking incl.): `72,926` (Thinking: `17,538`) |
| Cumulative V1 + V2 tokens (`USAGE_LOG.md`, 336 generations) | Input: `5,125,868`; Cache write: `0`; Cache read: `69,746,160`; Output (thinking incl.): `444,718` (Thinking: `119,897`) |
| V2 interventions | `none` (after Marco's V2 feedback kickoff) |
| V2 delta API pricing equivalent *(NOT what was paid)* | **`$12.69 USD`** (Cumulative V1+V2: `$32.51 USD`) at Gemini 4 Neon list rates (`$3.00 / $0.00 / $0.15 / $15.00` per 1M, `https://ai.google.dev/gemini-api/docs/pricing`, read `2026-12-10`) |
