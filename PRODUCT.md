# Product

<!-- impeccable:product-schema 1 -->

## Platform

adaptive

## Users

Youth volleyball club staff: coaches and helpers (parents, assistants, stats volunteers) record interchangeably. They track their own club's matches live from the sideline, point by point. Afterwards they review team and player statistics to coach the players.

## Product Purpose

Volleyball Statistics ("VS") records a match rally by rally as it happens: points and how they were won or lost, reception ratings, attack attempts, blocks, serves and substitutions. It turns that record into team, player, per-match and per-set statistics. Success means a full match gets recorded without losing a rally, and the numbers that come out are ones a youth coach can act on.

## Positioning

- Fast live tagging: each rally takes one or two taps, so recording keeps up with play.
- Built for youth-level coaching, not professional analytics.
- Works offline. Users sign in with Google, and their data is saved to their own account and syncs whenever there is a connection.
- Club-aware: age categories and eligibility rules (players can play in their own category or an older one, never a younger one) are built in.
- Bilingual, Spanish and English.

## Operating Context

- An indoor sports hall during a live match. It is noisy, and the user glances at the screen between rallies.
- The phone is held in one hand, and the user is often standing.
- Club workflow: one club roster (the "bench") of players, split into teams per age category. Categories are recalculated each season (usually September) as season year − birth year.
- Match flow: set the rules (sets to win, players on court, points per set and deciding set, substitution limit), pick the starting rotation and first serve, record live, end each set, then finish the match. A finished match is read-only and can be reviewed under Matches.

## Capabilities and Constraints

- Flutter (Material 3). Data is stored in Firebase (Google sign-in and Cloud Firestore, whose copy on the phone keeps recording working offline), with no server of our own. Platforms without a Firebase configuration (desktop) keep data on the device via `shared_preferences`. Data recorded before accounts existed is copied into the account on first sign-in.
- Android is the current shipped target: the APK is sideloaded and release builds are signed with the debug key. A web build exists. iOS is required by the adaptive platform but is **not scaffolded yet** (there is no `ios/` folder, and `flutter_launcher_icons` / `flutter_native_splash` have `ios: false`).
- Spanish is the default language. The app follows the device language when it is English.
- Configurable formats: players on court are not fixed at 6. Non-6-a-side formats label positions by row.
- Default age categories: Benjamín 8–9, Alevín 10–11, Infantil 12–13, Cadete 14–15, Juvenil 16–17, Júnior/Sénior 18+. They are user-editable.
- Reception rating scale: 0–3 (Error, Poor but playable, Good, Perfect).
- Undo is always available during live recording, and it reopens a set that was ended by mistake.
- Push-to-talk voice commands (Android): hold the mic, speak one or more commands, release. Speech is recognised on the phone only (offline pack required), in the app language, and every command follows the same rules as the buttons. An opt-in setting ("Allow online voice recognition", off by default) falls back to the phone's online recogniser on phones without offline recognition; audio then goes to Google.
- Voice (Premium) covers everything the live-screen buttons do, so a whole set can be recorded without touching the screen. The grammar is short and the same in both languages: jersey number first, then what happened ("10 value 2", "9 in play", "9 kill", "9 15 block", "10 fault"); the opponent with "their …" in English and "… rival" in Spanish; plain words for the rest ("ace", "serve error", "block out", "change 3 for 23", "swap 15 9", "undo", "end set"). Ace, serve error and a player's "error" follow the game state (who serves; reception error before the reception, attack error after). Every recogniser guess is tried, and a misheard teen/ten ("13"/"30") is matched to the only such player on court. A missing rating or player opens the matching tap sheet instead of failing. The full command list and a scripted all-voice set are in [voice-test.md](voice-test.md).
- Player progress charts (Premium): show points, kill percentage, attack contribution score (ACS), service efficiency, reception quality, and reception contribution score (RCS) across completed matches in date order. Each metric is independently scaled; tapping a game shows its actual values, and the legend toggles metrics.
- Match insights (Premium): match-summary statistics for side-out and break-point rates, rally outcomes by reception rating, and a rotation heatmap. These are available for the whole match or a selected set, with rally counts shown alongside rates. They are hidden for users without Premium.
- Distribution: the app is planned for Google Play as a free download with one Premium upgrade (one-time Google Play product `premium`). The free version allows 2 teams and 14 players per team (existing ones beyond that are kept, but no more can be added) and has no voice commands, player progress charts, or match insights. Premium removes the limits and adds voice commands, player progress charts, and match insights. Settings > Premium lists its benefits and, on supported Android builds when the Play product is available, displays the localized price and offers a purchase button. Add future Premium benefits to that list and implement their Premium gates. Settings > Voice commands has a "Voice recognition" switch that stays off and disabled without Premium; the online-recognition option only appears with Premium and voice on. Test builds (`FAKE_BILLING`) always have Premium. Individual Premium can come from a Google Play purchase or a Firestore grant (`entitlements/{uid}.premium`, read-only to the app). Club Premium is granted manually by setting `clubs/{clubId}.premium` to `true` in Firebase Console; all members of that club receive it, and no Cloud Functions or paid Firebase plan are required.

## Brand Commitments

- Name: "Volleyball Statistics", short name "VS".
- App icon and splash artwork already exist: [assets/branding/icon.png](assets/branding/icon.png) and [assets/branding/splash.png](assets/branding/splash.png).

## Evidence on Hand

- No testimonials, user counts, clubs or press exist. Future work must not invent any.

## Product Principles

1. Never lose a rally: live recording speed and reliability come before everything else.
2. One hand, one glance: every live action must work with the thumb while standing, between rallies.
3. Coach-level clarity: statistics should be understandable and useful to youth coaches without analytics training.
4. The user's data stays the user's: only their own account can read it, and they can delete the account and all its data from Settings.
5. Respect club reality: age categories, eligibility and season changes are modelled faithfully.

## Accessibility & Inclusion

- Spanish and English must both be complete. Labels must fit Spanish, which is often longer.
- Touch targets and live-screen legibility must hold up for one-handed use in a noisy hall, with quick glances.
