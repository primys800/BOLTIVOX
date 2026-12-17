# BOLTIVOX hybrid art
The first hybrid milestone uses separate pre-rendered decorative hero artwork and individual button/icon sprites extracted from the approved home reference. All variable text, counters, input, progression and navigation are live Godot UI. Gameplay remains the existing physical 3D scene.
 
Place the original prepared `home_atlas.webp` (944 × 1788 pixels) in this folder. Godot imports it automatically. The fixed atlas region mapping is in game.gd. Do not resize the source atlas or replace it with a flattened menu screenshot.

If the atlas is missing, the old 3D home is a compatibility fallback, not an accepted hybrid build. A successful CI run without the atlas does NOT indicate that the new graphics are present. Check actual rendered `01-home.png` and `18-home-uk.png` before delivering an APK. The scene test checks the hybrid hierarchy and live timer when the atlas is installed.

Visual gate: compare home against the approved art, ensure text stays localized, balances and progress are live, and each visible control navigates correctly. Validate Android rendering separately. No changes to figure physics or word logic in this milestone.
