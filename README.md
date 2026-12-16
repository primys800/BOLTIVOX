# BOLTIVOX: Screw Word Puzzle
Version 0.5.0 — Godot 4.5.2 migration, ten-level Android mechanics test.
Open the Godot project in godot/ or run its main scene. The previous Unity implementation is retained as legacy reference; no Unity license is required for the new Android workflow.
Level JSON files under Assets/Boltivox/Resources are copied unchanged to godot/levels. GitHub Actions imports the Godot project, runs GDScript mechanics tests and exports a signed debug APK using the official matching export templates. This is a test build, not production signing. The CI debug key is generated on each runner; uninstall an older differently signed test APK if Android rejects an update (local data will be lost).
Current graphics are procedural placeholders inspired by approved sketches, not finished artwork. Online authentication, cloud saves, leaderboard and remaining boosters are not connected. No fake online results. Android compatibility and physical playability require device testing.

Art v0.5: original SVG workshop, logo plaque, board, metal screw heads, six plate and frame palettes, letter tiles and tool icons. Five board-angle variants across ten levels; visual prototype, not the exact generated concept artwork. Android SDK installation added to CI.

The debug APK uses the standard Godot Android template SDK defaults (compatible with Android 12 on ARM64); explicit API 31+ restriction and target SDK selection are deferred to the Gradle release export.
