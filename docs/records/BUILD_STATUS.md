# Critter Raft: Build Status

| Step | Name | Status | Tests / Evidence |
| --: | :-- | :-- | :-- |
| 1 | Setup check & asset measurements | Done | Packs verified, zero Kenney, Jolt 12/4 + InputMap set |
| 2 | Critter scenes (12) + Fugu | Done | T4 PASS (20/20), T5 PASS, `step2_critter_lineup.png` |
| 3 | Raft & floater | Done | T1 PASS (120s, 0 falls, 0.0189m drift, 0.000 rad/s), `step3_raft_t1.png` |
| 4 | The drop (signature, first playable) | Done | First playable PASS (Dock 1 4 critters + cast-off), `step4_drop_held.png`, `step4_drop_sailing.png` |
| 5 | River & sections blockout | Done | T2 PASS (12/12), T3 PASS (10/12 no-lean, 9/9 with lean), `step5_sailing_rapids.png` |
| 6 | Balance meter & lean | Done | Lean + curve lean + rapids/swell telegraphs verified in T3 (HUD dial in Step 10) |
| 7 | Falls, swimmers, queues & score | Done | T6 PASS (`corgi` rejoined END of Dock 2 queue), `step7_swimmer_rejoin.png` |
| 8 | Picnic ending (3 tiers) | Done | T7 PASS (3 stars, Big tier, 12 cheering), T8 PASS (Small tier, restart), `step8_picnic_big.png` |
| 9 | Section dressing & lighting | Done | 4 dressed sections + `rock_river.tscn`, `step9_four_sections_grid.png` |
| 10 | UI, portraits, font & touch | Done | T9 PASS, T10 PASS (`0.67s`), `step10_title.png`, `comparison-01/02/03.png` |
| 11 | Audio (music, ambience, SFX) | Done | 18 acoustic WAVs (48s river loop, fanfare, 4 ambiences, 11 SFX) + `AudioController` |
| 12 | Presenter panel & OBS benchmark | Done | F1 Presenter Panel (`step12_presenter_panel.png`), T11 PASS (`3.148 ms` avg, `9.245 ms` p99, `0` >16.7ms, `254` max DC, `56,164` max tri under live OBS + `screencapture`) |
| 13 | Full playtests & fixes | Done | 3 full runs (`perfect`, `sloppy`, `touch`) + T12 PASS (2 cycles, 0 leaks, 0 errors), responsive 16:9/21:9/4:3 PASS (`aspect_*_hud.png`), editor editability PASS, clean editor output |
