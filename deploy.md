# Deploy / Run Guide

Flutter app (`volleyball_stats`), Android package id: `com.volleystats.volleyball_stats`.
All commands are run from the project root

## 0. One-time setup

```powershell
flutter doctor          # verify Flutter SDK + Android toolchain are OK
flutter pub get         # fetch dependencies
```

If `flutter doctor` complains about Android licenses: `flutter doctor --android-licenses`.

### Firebase configuration (one time per checkout)

Copy `.env.example.json` to `.env.json` and fill in the Firebase Web and Android
API keys. The Web key is in Firebase Console > Project settings > General >
Your apps > Web app config. The Android key is the `current_key` in
`google-services.json`. `.env.json` is ignored by Git.
Download `google-services.json` from Firebase Console > Project settings >
General > Your apps > Android app and save it as
`android/app/google-services.json`; that file is required by the Android build
and is also ignored by Git.

Pass the local Dart defines file to every run/build command that initializes
Firebase, for example:

```powershell
flutter run --dart-define-from-file=.env.json
flutter build apk --release --dart-define-from-file=.env.json
flutter build web --dart-define-from-file=.env.json
```

Firebase client API keys are identifiers, not credentials that can be kept
secret in a Flutter app: Dart define values are included in the compiled app,
and Android's Google services configuration is needed by the native Firebase
SDK. Restrict each key in Google Cloud Console to the APIs and app types it
needs. Do not put service-account keys or other server credentials in this app.

## 1. Quick checks before building

```powershell
flutter analyze
flutter test
```

## 2. Option A - Build an APK, copy it to the phone, install

### Build

```powershell
flutter build apk --release --dart-define-from-file=.env.json
```

Output file:

```
build\app\outputs\flutter-apk\app-release.apk
```

Smaller, phone-specific APK (most modern phones are `arm64-v8a`):

```powershell
flutter build apk --release --split-per-abi --dart-define-from-file=.env.json
# -> build\app\outputs\flutter-apk\app-arm64-v8a-release.apk
```

> Release builds are currently signed with the debug key (see
> [android/app/build.gradle.kts](android/app/build.gradle.kts)). Fine for
> personal sideloading; not suitable for Google Play.

### Copy to the phone

Any of these works:

- USB cable: connect phone, pick **File transfer** mode, copy the APK to `Download`.
- Upload to Google Drive / OneDrive / email it to yourself and download on the phone.
- With ADB (see section 3): `adb push build\app\outputs\flutter-apk\app-release.apk /sdcard/Download/`

### Install on the phone

1. Open the APK from the phone's **Files / Downloads** app.
2. When prompted, allow **Install unknown apps** for that app (Files / Chrome / Drive).
3. Tap **Install**. If Play Protect warns, choose **Install anyway**.

### Updating

Bump `version` in [pubspec.yaml](pubspec.yaml) (e.g. `1.0.0+1` -> `1.0.1+2`), rebuild, install over the old one.
Data is kept as long as the signing key stays the same. If install fails with
"App not installed" / signature conflict, uninstall the old version first (this deletes app data).

## 3. Option B - Run directly on the phone (USB debugging)

### Enable developer mode on the phone (one time)

1. **Settings > About phone** -> tap **Build number** 7 times.
2. **Settings > System > Developer options** -> enable **USB debugging**.
3. Connect the phone by USB, accept the **Allow USB debugging?** prompt (tick "Always allow").

On Windows you may need the OEM USB driver (Samsung, Xiaomi, etc.) or the
Google USB Driver (Android Studio > SDK Manager > SDK Tools).

### Check the phone is visible

```powershell
flutter devices
# or
adb devices
```

### Run

```powershell
flutter run --dart-define-from-file=.env.json                 # debug mode, hot reload: press r, hot restart: R, quit: q
flutter run --release --dart-define-from-file=.env.json       # fast, real performance, no hot reload
flutter run -d <device-id> --dart-define-from-file=.env.json  # if more than one device is connected
```

The app stays installed on the phone after you disconnect.

### Install a built APK via USB (no copying)

```powershell
flutter build apk --release --dart-define-from-file=.env.json
flutter install             # installs the last built APK on the connected device
# or
adb install -r build\app\outputs\flutter-apk\app-release.apk
```

### Wireless debugging (Android 11+, same Wi-Fi network)

1. **Developer options > Wireless debugging** -> enable -> **Pair device with pairing code**.
2. On PC:
   ```powershell
   adb pair <phone-ip>:<pairing-port>     # enter the 6-digit code
   adb connect <phone-ip>:<debug-port>    # port shown on the Wireless debugging screen
   flutter run --dart-define-from-file=.env.json
   ```

## 4. Other targets

```powershell
flutter run -d chrome --dart-define-from-file=.env.json  # web, in the browser
flutter run -d windows      # Windows desktop (if enabled)
flutter build web --dart-define-from-file=.env.json       # -> build\web
```

## 5. Regenerating assets (only when branding changes)

Source icon must exist at `assets/branding/icon.png` (square PNG, ideally 1024x1024).

```powershell
dart run flutter_launcher_icons            # app icon from assets/branding/icon.png
dart run flutter_native_splash:create      # native splash screen
```

After regenerating the icon, rebuild the APK and **uninstall the old app** before
installing the new one - Android launchers cache icons, so installing over the top
often keeps showing the old one.

## 6. Premium

| Free version              | Premium                    |
| ------------------------- | -------------------------- |
| Up to 2 teams             | Unlimited teams            |
| Up to 14 players per team | Unlimited players per team |
| No voice commands         | Voice commands (Android)   |

Users who already have more teams or players keep them; they just can't add more.
Users can't switch Premium on in the app; Settings > Premium only shows what it includes and whether it's active.
An account has Premium when **any** of these is true:

| Source               | Used for                | How                                                                                                                      |
| -------------------- | ----------------------- | ------------------------------------------------------------------------------------------------------------------------ |
| Google Play purchase | Production              | Owner's one-time `premium` purchase is verified by a Firebase Function and enables all clubs owned by that account |
| Firestore grant      | Testers, gifts, support | Firebase console > Firestore > collection `entitlements` > document id = user's UID > field `premium` (boolean) = `true`; owned clubs inherit it |
| Test build           | Testing Premium         | Build with `--dart-define=FAKE_BILLING=true`: Premium is always on                                                       |

Club members get Premium from the owner's club entitlement and do not need to
buy it. Since `premium` is a non-consumable one-time Play product, one purchase
covers every club that Firebase account owns. The server verifies purchase
tokens with the Google Play Developer API and stores only a hash to prevent a
purchase from being claimed by another account. Clients cannot write club
Premium or purchase-claim records.

```powershell
firebase.cmd deploy --only functions,firestore:rules --project volleyballstatistics-526bc
```

The user's UID is in Firebase console > Authentication > Users.

### Test build (Premium always on)

```powershell
flutter build apk --release --dart-define-from-file=.env.json --dart-define=FAKE_BILLING=true
adb install -r build\app\outputs\flutter-apk\app-release.apk
```

Settings > Premium shows "Active" and "Test build: Premium is always on". A normal build (without the flag)
shows the free version unless Premium is bought or granted.
**Never upload a build made with `FAKE_BILLING` to Google Play.**

### Production (Google Play)

1. Create an upload key and sign release builds with it (the project still signs with the debug key, see
   [android/app/build.gradle.kts](android/app/build.gradle.kts)).
2. Play Console: create the app with package `com.volleystats.volleyball_stats`, upload an `.aab`
   (`flutter build appbundle --release --dart-define-from-file=.env.json`) to the **Internal testing** track.
3. Play Console > Monetize > In-app products: create `premium`, set a price, activate it.
4. Play Console > Settings > License testing: add your Google account, so test purchases aren't charged.
5. After configuring server-side verification below, the owner buys Premium
   from **Settings > Premium**. A confirmed purchase enables it for the owner's
   clubs and their members.

### Configure server-side purchase verification

The Firebase Functions backend needs a Blaze billing plan and permission to
verify purchases. Functions call Google to verify the Play purchase; no
service-account key is placed in the Flutter app.

1. In Google Cloud Console for `volleyballstatistics-526bc`, enable the **Google
   Play Android Developer API**.
2. Ensure the Firebase project is on the Blaze plan so Cloud Functions can be
   deployed.
3. Deploy the Functions as described in **Shared clubs and workspace
   invitations > Firebase setup** below.
4. In Google Cloud Console, open the deployed `activateClubPremium` function
   and find its runtime service account.
5. In Play Console, add that service account under **Users and permissions**
   for this app. Grant only the app/read and order/purchase permissions needed
   to verify one-time product purchases; it does not need Play Console admin
   access.
6. Make a Play internal-testing purchase with a license-tester Google account.
   The signed-in Firebase account must own the club. The app verifies the
   purchase and applies Premium to every club that Firebase account owns.

## 7. Shared clubs and workspace invitations

Signed-in users can keep using their personal workspace or create/join a shared
club from **Settings > Workspaces**. Club records live separately from personal
records in Firestore. Club members can add and edit shared teams, players, and
matches; the owner manages invitations, membership, and ownership transfer.
Changes sync automatically. Have one member record a given live match at a
time; simultaneous edits to the same match can conflict.
Shared invitation messages put the one-time code on the first line for easy
copying and include a Google Play install link. The recipient installs the app,
copies that first line, then joins from **Settings > Workspaces > Join a club
with a code**. The store link works when the app is available to that user in
Google Play.
An account that only has member access cannot create another club; the create
action is hidden unless the account is new or owns a club. Age-category setup
and season reassignment are owner-only. Members can still view and use the
existing categories when working with player and team records.

### Firebase setup

The current Firebase project and Authentication providers are reused. No new
email provider or manually created Firestore collection is required.
Invitation codes are one-time codes shared through the device's share sheet;
Firebase does not email them automatically. Club Premium uses the Firebase
Functions code in `functions/`.

1. Back up the Firestore database before the first production rollout.
2. Enable the Google Play Android Developer API and configure the Functions
   runtime service account as described above. Cloud Functions deployment
   requires the Firebase project to use the Blaze plan.
3. From the project root, install the Functions dependencies and deploy both
   the rules and Functions:

   ```powershell
   npm --prefix functions ci
   firebase.cmd deploy --only functions,firestore:rules --project volleyballstatistics-526bc
   ```

   The rules preserve access to existing `users/{uid}` personal data, add
   member-scoped access to `clubs/{clubId}`, and prevent clients from writing
   Premium claims. Deploy before installing a build that supports clubs.
4. Keep the existing Firebase Authentication providers enabled. Each invitee
   must create/sign in to their own account in this same Firebase project.

### Moving existing data

When a user creates a club from their personal workspace, the app offers to
start empty or move the current players, teams, categories, and matches into the
club. Moving requires an internet connection. The app verifies the records are
on the server before clearing those records from the personal workspace;
account settings remain personal. If upload or verification fails, the personal
records are kept.

### Recommended two-account check

1. Sign in as the owner, create a club, and share an invitation code.
2. Sign in as a second test account, choose **Settings > Workspaces > Join a
   club with a code**, and enter the code.
3. Add a player/team as each account and confirm both see the shared changes.
   Also confirm personal-workspace data remains separate.
4. As owner, revoke a pending code, remove a member, and test ownership transfer.
5. Test sign-out/sign-in and offline changes syncing after reconnecting.

An owner's verified one-time Premium purchase covers all clubs they own, and
members receive Premium while they belong to those clubs. Personal-workspace
data remains separate. If an owner deletes their account, they must first
transfer ownership; members can leave without deleting the club's records.

## 8. Troubleshooting

| Problem                               | Fix                                                                                               |
| ------------------------------------- | ------------------------------------------------------------------------------------------------- |
| Weird build errors after changes      | `flutter clean; flutter pub get` then rebuild                                                     |
| Phone not listed in `flutter devices` | Re-plug cable, use a data cable, accept USB debugging prompt, `adb kill-server; adb start-server` |
| "App not installed"                   | Uninstall the old version (signature/version conflict)                                            |
| Gradle/JDK errors                     | `flutter doctor -v`; project needs JDK 17                                                         |
