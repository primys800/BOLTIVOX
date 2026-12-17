# BOLTIVOX: Screw Word Puzzle
Version 0.11.0 — Godot 4.5.2 migration, ten-level Android mechanics test.
Open the Godot project in godot/ or run its main scene. The previous Unity implementation is retained as legacy reference; no Unity license is required for the new Android workflow.
Level JSON files under Assets/Boltivox/Resources are copied unchanged to godot/levels. GitHub Actions imports the Godot project, runs GDScript mechanics tests and exports a signed debug APK using the official matching export templates. This is a test build, not production signing. The CI debug key is generated on each runner; uninstall an older differently signed test APK if Android rejects an update (local data will be lost).
Current graphics are procedural placeholders inspired by approved sketches, not finished artwork. Online authentication, cloud saves, leaderboard and remaining boosters are not connected. No fake online results. Android compatibility and physical playability require device testing.

Art v0.5: original SVG workshop, logo plaque, board, metal screw heads, six plate and frame palettes, letter tiles and tool icons. Five board-angle variants across ten levels; visual prototype, not the exact generated concept artwork. Android SDK installation added to CI.

The debug APK uses the standard Godot Android template SDK defaults (compatible with Android 12 on ARM64); explicit API 31+ restriction and target SDK selection are deferred to the Gradle release export.

Campaign revision 2: all ten levels redesigned as interleaved letter stacks with dependent plates and random-play difficulty checks. Previous campaign level archived in legacy_level, new campaign starts at level 1; coins, lives and purchases retained. Existing session invalidated. Original level layouts are retained in legacy Unity reference. Each new level has a validated solution with 2, 3 and 4 word frames. Random simulations are not human difficulty ratings.

Internal stage 0.7.0: eight extruded-style polygon plate designs, one to five screw heads per plate, 48 colored shape assets, polygon collisions and screw heads rendered on moving plates. Campaign revision 3 regenerates the ten levels; previous campaign archived and currencies retained if app data survives installation. Art is 2.5D, not the final 3D interface or approved logo. Do not deliver as full release.

Internal 0.8.0 stage: real orthographic 3D viewport with extruded polygon meshes, metal cylinders and extruded TextMesh letters, lights, RigidBody3D and PinJoint3D. Existing HUD, shop and menu controls still 2D; logo is preliminary extruded text and plaque, not approved final art. Hole recesses are surface geometry, not cut-through holes. Not a release.

Internal 0.9.0: replaces visible 2D controls with real 3D panel solids, brass rims, extruded text, 3D tool icons, screw-letter flight and logo screw O geometry. Canvas controls are transparent input targets only. The final concept match and device performance have not been visually verified; remaining boosters, audio and online features are still outstanding.

Internal 0.10.0: bounded solver-verified hint and shuffle, safe plate hammer using protected letters, journal-based last board action undo with captured rigid-body poses (does not refund purchases or previously consumed boosters), categorized 3D shop and expanded tools. Undo is invalidated by word/reserve upgrades, clear and rescue so permanent economy cannot be reverted. Additional on-device verification is required. Daily rewards, achievements, audio, settings and online services remain incomplete.

Internal 0.11.0: original synthesized audio, independent music/SFX volume, vibration, quality and reduced-motion settings, 7-day UTC bonus cycle, daily challenge using a deterministic variant of one of the ten validated campaign puzzles (not yet a separate daily content library), achievement rewards, local statistics and 3D route map. Offline time and records are not tamper-proof. Localization, account services, final visual verification and special screws beyond ice remain incomplete. No public release.
