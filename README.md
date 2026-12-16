# BOLTIVOX: Screw Word Puzzle
Version 0.3.0 — ten-level mechanics prototype. Unity 6000.0.58f2, Android API 31+, ARM64, portrait.
Open in Unity Hub with Android Build Support (SDK/NDK/OpenJDK). Press Play in any scene: the runtime bootstrap creates the game. Use Boltivox/Build Android APK or CI.
GitHub Actions runs level validation on every push. Android CI is manual until the license is configured and requires a valid UNITY_LICENSE secret (and UNITY_EMAIL/UNITY_PASSWORD if required by the selected Unity license). No production signing or Firebase credentials are included.
This is a playable prototype, not a finished visual implementation of the approved illustrations. Google sign-in, cloud saves, global leaderboard, full booster catalog, and final art/audio remain to be implemented. No mock online player results.

Core gameplay, reserve recovery, magnet, life timers and rewards are checked by a separate .NET CI job without requiring Unity. The UI uses provisional procedural art and is not the approved final visual design.
