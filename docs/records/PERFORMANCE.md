# Critter Raft: Performance Benchmark

Target OBS recording budget (1920 x 1080 on macOS, Mobile renderer):
- Average frame time: <= 6.0 ms
- p99 frame time: <= 10.0 ms
- Frames over 16.7 ms: 0
- Draw calls: <= 350
- Visible triangles: <= 250,000
- Shadow lights: 1 directional light, 2 splits, max distance 45 m, atlas 2048
- Particles: <= 6 live emitters, <= 64 particles each, pooled

*(Benchmark results with and without screen capture running will be recorded in Step 12 from `user://benchmark.csv`.)*
