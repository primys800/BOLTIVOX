# Account service — staging, not deployed
Server-side Firebase Auth ID-token verification, Google browser pairing with five-minute expiry and one-time redemption, private versioned save backups, and verified campaign ranking. The server accepts no client-supplied rank, coin total or highest level for ranking. All Firestore client writes are denied.
 
## Intentional limit
The initial ranking verifier only accepts a complete successful replay with the two default word frames, no boosters, revision 3. It validates legal screw order, dependencies, reserve loss, completion and sequential progression. It does not establish that a human played; replay automation and extraction of the known solution remain possible. A fully authoritative economy and boosted replay validation are not yet implemented. Private save backups are untrusted local game data and never become rank proof. No fabricated player rows.
 
## Owner configuration needed
1. Create/select a Firebase project and enable Google Authentication. Register a web app, enable Firestore and Hosting, and select a billing plan supporting Functions. Configure authorized Hosting domain and OAuth consent.
2. Install Firebase CLI and run `firebase login` as the project owner. Do not send passwords, service account keys or refresh tokens in chat or commit them. 
3. From repository root, `cd server/functions && npm install && npm test`, then `cd ../..` and `firebase deploy --project YOUR_PROJECT_ID --only functions,firestore,hosting`. Grant the runtime service identity only necessary Firestore/Auth permissions and service-account token signing permission as documented by Firebase.
4. Enable Firestore TTL policies on pairings.expiresAt and rateLimits.expiresAt; review billing caps/alerts and rate limits; verify login and conflicts in a staging project first.
5. Android still needs HTTPS client wiring, safe token handling and the actual Hosting URL. No live credentials, deployment or end-to-end account tests are claimed.
 
The CI server checks run without Firebase dependencies using Node's built-in test runner. Live/emulator endpoint security tests are still required.

Client integration 0.14: set repository Actions variables BOLTIVOX_BASE_URL (https://PROJECT.web.app) and BOLTIVOX_FIREBASE_API_KEY (public web API key, not a service-account credential). The Android workflow embeds these in online_config.json. Tokens are memory-only; sign in again after a full restart. Cloud backups are explicit and version-checked; backups do not grant rank. Unassisted local replay proofs may be submitted after login. Test pairing, backup conflicts, token expiry and real ranking against staging before release.
