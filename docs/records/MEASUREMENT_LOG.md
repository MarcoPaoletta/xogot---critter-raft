# Measurement log

The numbers of the video for this build. Fill as you go, from tools and files, never from memory. In a comparison, the comparison sheet in the video folder reads only from this file and the other build's twin. Order is Marco's cost rule: measured and attributable first, tokens and plan usage second, interventions third, API equivalent last and labelled as not paid.

## Run header

| Field | Value |
| :-- | :-- |
| Builder model (exact name, from Marco's kickoff line) | |
| Agent tool and version (Claude Code, Codex, Antigravity, ...) | |
| Reasoning effort | |
| Fast mode or priority speed | |
| Starting git ref | tag `setup-finished` |
| Engine and tooling | Xogot for Mac (Godot 4.8), xo in codemode, Xogot skill file version: |
| Sponsor tool | Xogot for Mac version: |

## 1. Measured and attributable

### Time

| Milestone | Local time | Elapsed from start |
| :-- | :-- | :-- |
| Build start (first action) | | 0:00 |
| Credit plan written (if the build spends tool credits) | | |
| <milestone from BUILD_ORDER.md> | | |
| First playable (<the GDD's definition of first playable>) | | |
| <milestone from BUILD_ORDER.md> | | |
| Exports done | | |
| Final gate passed (build end) | | |

| Split (where the logs support it) | Duration |
| :-- | :-- |
| Wall clock (build end minus build start) | |
| Active work | |
| Waiting for sponsor tool jobs | |
| Repair time (fixing bugs found by its own tests or playtests) | |

### Sponsor tool credits (delete this block if the build spends none)

| Item | Value |
| :-- | :-- |
| Balance at start | |
| Balance at end | |
| Balance difference (context only; in a parallel comparison it includes the other build) | |
| Spent by this build's ledger sum (`CREDITS_LEDGER.md`, the number of record) | |
| Against the target and the cap of the GDD | |
| By group | |
| Jobs by type, accepted and rejected | |

### Other counts

| Item | Value |
| :-- | :-- |
| Concept comparison rounds | |
| Repair rounds (a failed gate, fixed and re verified) | |
| Continuation sessions (context resets, restarts) | |

## 2. Tokens and plan usage

| Item | Value |
| :-- | :-- |
| This build's exact tokens (last snapshot in `USAGE_LOG.md`: input, cache write, cache read, output, thinking where reported) | |
| Plan this build runs on | |
| Plan usage at start (Marco's reading, if given) | |
| Plan usage at end (Marco's reading) | |
| Change of this build's plan (end minus start, percentage points, upper bound: the plan also runs Marco's other sessions) | |
| Resets or unrelated usage during the build (Marco) | |

Exact tokens per session: `USAGE_LOG.md`, written by `tools/usage_snapshot.py`.

## 3. Interventions

Every human input during the build: an answer to a blocker, a restart, a permission click, a manual step. Write "none" if there were none.

| Time | Who | What and why |
| :-- | :-- | :-- |
| | | |

## 4. API pricing equivalent (last, and not what was paid)

| Item | Value |
| :-- | :-- |
| Input tokens | |
| Cache write tokens | |
| Cache read tokens | |
| Output tokens (thinking included) | |
| Official API prices used (USD per million: input, cache write, cache read, output), date and URL read | |
| API pricing equivalent of the tokens | |

This is the list price equivalent of the tokens. Nobody pays it, including Marco: his plan is a flat subscription that runs all his projects, so no cent of it is the cost of this game.
