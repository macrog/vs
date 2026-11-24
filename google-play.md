# Publish Volleyball Statistics on Google Play

Follow this guide from Section 1 to the end. Run the PowerShell commands from
the repository root (currently `C:\Users\macie\Desktop\vs`) unless a step says
otherwise.
Play Console labels can change; when a label differs, use the app's Dashboard
and the linked Google documentation.

## What this guide is for

- The app is a **free download** with an optional, fixed-price, one-time Premium
  upgrade. The Play product ID in the app is `premium`.
- Selected accounts can also receive Premium through a manual Firestore grant.
  Purchases are verified by a Firebase Function; owners' Premium applies to
  their clubs and members.
- The Android application ID is `com.volleystats.volleyball_stats`. Choose
  carefully: Google Play does not let you change the application ID after the
  app is created.
- The app currently uses Firebase Authentication and Cloud Firestore.
- The Premium purchase button is implemented in Settings. A real purchase
  requires an active `premium` product in Play Console and an app installed
  through a Play testing or production track.
- The current release build still uses the **debug signing key**. Release
  signing must be configured before uploading to Play.
- New apps and updates must target Android 16 / API 36 or higher, as of
  August 31, 2026. See [Google's target API requirements](https://developer.android.com/google/play/requirements/target-sdk).

## 1. Prepare your Google Play developer account

1. Open [Google Play Console](https://play.google.com/console) and sign in with
   the Google account that owns the developer account.
2. Complete any requested developer identity, address, phone, and contact
   verification.
3. Check your account type and creation date. Personal accounts created after
   November 13, 2023 must complete a closed test with at least 12 testers opted
   in continuously for 14 days, then apply for production access. The Dashboard
   will show whether this applies to your account. See
   [Google's testing requirements](https://support.google.com/googleplay/android-developer/answer/14151465).
4. If you want another Google account to manage the app, invite it under
   **Users and permissions**. The Play Console account and Firebase account do
   not have to be the same.

## 2. Prepare Flutter and Firebase

### 2.1 Check the development tools

In the VS Code terminal, with the project root as the current directory, run:

```powershell
flutter doctor -v
```

Resolve any Flutter or Android toolchain errors. If Android licenses are
reported as unaccepted, run:

```powershell
flutter doctor --android-licenses
```

Then fetch the project's packages and run the existing checks:

```powershell
flutter pub get
flutter analyze
flutter test
```

### 2.2 Configure this checkout for Firebase

The Firebase project configured for this app is `volleyballstatistics-526bc`.
Use that project when following these steps.

1. In Firebase Console, confirm that **Authentication** has Google and Email /
   Password sign-in enabled.
2. Confirm that a **Cloud Firestore** database exists. Check its actual
   location and use that location in the privacy policy; the app source does
   not establish the Firestore region.
3. Create the local Dart-defines file if it is not already present:

   ```powershell
   if (-not (Test-Path .env.json)) {
       Copy-Item .env.example.json .env.json
   }
   notepad .env.json
   ```

   Replace the example values:
   - `FIREBASE_ANDROID_API_KEY`: `current_key` in
     `android\app\google-services.json`.
   - `FIREBASE_WEB_API_KEY`: `apiKey` in Firebase Console under
     **Project settings > General > Your apps > Web app**.

   Save `.env.json`. It is local configuration and is ignored by Git. Firebase
   client API keys are included in the app; do not put service-account keys or
   other server credentials here.
4. In Firebase Console, under **Project settings > General > Your apps**, make
   sure there is an Android app registered with this exact application ID:
   `com.volleystats.volleyball_stats`. Download its `google-services.json` and
   save it as `android\app\google-services.json`.
5. Deploy the Firestore rules from this repository. If the Firebase CLI is not
   installed, install it once:

   ```powershell
   npm install --global firebase-tools
   ```

   If `npm` is not recognized, install Node.js LTS, reopen the VS Code terminal,
   and then run the install command.

   Then sign in and deploy the rules to the explicitly named project:

   ```powershell
   firebase login
   firebase deploy --only firestore:rules --project volleyballstatistics-526bc
   ```

   Check the project ID shown by Firebase before confirming the deploy. The
   rules let each signed-in user read and write only their own app data; users
   can read their own Premium grant but cannot grant Premium to themselves.

### 2.3 Create the Play upload key

Google Play App Signing uses two keys:

- The **upload key** signs the bundle you upload.
- Google Play's **app signing key** signs the app delivered to users.

Create and back up your upload key before building the release. In PowerShell:

```powershell
keytool -genkeypair -v -keystore "$env:USERPROFILE\upload-keystore.jks" -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

Enter and safely store the requested passwords. Back up
`upload-keystore.jks` and its passwords in a password manager and another safe
location. Do not put the key or passwords in the repository or send them to
anyone.

If PowerShell says `keytool` is not recognized, use the `keytool.exe` in the
JDK that Android Studio/Flutter uses. `flutter doctor -v` shows the Java
installation Flutter is using.

Create `android\key.properties`:

```powershell
notepad android\key.properties
```

Enter these values, replacing the placeholders with the passwords and your
Windows username. In this Java properties file, use doubled backslashes in
`storeFile` exactly as shown:

```properties
storePassword=YOUR_STORE_PASSWORD
keyPassword=YOUR_KEY_PASSWORD
keyAlias=upload
storeFile=C:\\Users\\YOUR_WINDOWS_USERNAME\\upload-keystore.jks
```

`android\.gitignore` already excludes `key.properties` and `.jks` files. Verify
the local properties file is ignored:

```powershell
git check-ignore android\key.properties
```

Now edit `android\app\build.gradle.kts`:

1. Add these imports at the very top of the file, before `plugins {}`:

   ```kotlin
   import java.io.FileInputStream
   import java.util.Properties
   ```

2. Immediately after the closing brace of `plugins {}`, load the properties:

   ```kotlin
   val keystoreProperties = Properties()
   val keystorePropertiesFile = rootProject.file("key.properties")
   keystoreProperties.load(FileInputStream(keystorePropertiesFile))
   ```

3. Inside `android {}`, before `buildTypes {}`, add:

   ```kotlin
   signingConfigs {
       create("release") {
           keyAlias = keystoreProperties["keyAlias"] as String
           keyPassword = keystoreProperties["keyPassword"] as String
           storeFile = file(keystoreProperties["storeFile"] as String)
           storePassword = keystoreProperties["storePassword"] as String
       }
   }
   ```

4. In the existing `buildTypes { release { ... } }`, replace the debug signing
   line with:

   ```kotlin
   signingConfig = signingConfigs.getByName("release")
   ```

Do not upload a release still signed with the debug key.

### 2.4 Confirm the Android target and app version

The project currently sets `targetSdk = flutter.targetSdkVersion`. Confirm the
effective target is **API 36 or higher**. An AAB below the required target may
be rejected on upload; after an accepted upload, confirm the target in Play
Console's **App bundle explorer**. If it is lower or the upload is rejected,
set `targetSdk = 36` in `android\app\build.gradle.kts`, make sure `compileSdk`
is at least 36, install Android SDK Platform 36 or newer in Android Studio's
SDK Manager, then rebuild with a higher version code and upload the new AAB.

The application ID is already registered with Firebase. Do not change
`applicationId` in `android\app\build.gradle.kts`.

The current version in `pubspec.yaml` is `1.0.0+1`:

- `1.0.0` is the user-visible version.
- `+1` is the Android version code. Increase the number after `+` for every
  **new** bundle uploaded to any Play track. You can promote the same uploaded
  bundle from internal testing to production without rebuilding it.

### 2.5 Build the release App Bundle

Run the checks, then build an App Bundle. Google Play needs an `.aab`; an APK
is for local installation, not a Play release.

```powershell
flutter analyze
flutter test
flutter build appbundle --release --dart-define-from-file=.env.json
Test-Path build\app\outputs\bundle\release\app-release.aab
```

The last command should return `True`. Do not add
`--dart-define=FAKE_BILLING=true` to a Play build. If you change code or the
version after this build, rebuild and upload the new AAB.

## 3. Create the app in Play Console

1. In Play Console, choose **Create app**.
2. Enter:
   - **App name:** `Volleyball Statistics`
   - **Default language:** Spanish (Spain)
   - **App or game:** App
   - **Free or paid:** Free
3. Complete the declarations and create the app.

This makes installation free. Premium will be an optional in-app purchase; it
does not make the app itself paid. A free download cannot later be changed to a
paid download.

## 4. Set up the Premium product

The Settings screen already fetches the Play product's localized price and
starts a one-time purchase. It uses the product ID `premium` exactly.

1. In Play Console, open the app's **Monetize with Play > Products >
   One-time products** area (menu labels can vary) and create a **one-time
   product**.
2. Set the product ID to **`premium`** (IDs must match exactly and cannot be
   changed later). Configure it as a permanent, non-consumable unlock.
3. Add a user-visible name and description, set the price, and activate the
   product. Google Play handles payment and presents the purchase sheet.
4. In Play Console's **License testing** settings, add the Google account you
   will use for purchase tests. License testers can test without being charged.

The price shown in the app comes from Google Play, including its localized
currency/format. If the product is not active or cannot be found, the button
will be disabled and Settings will show an error and retry option.

**Manual grants are separate.** To give one Firebase account Premium without a
Play purchase:

1. In Firebase Console, open **Authentication > Users** and copy that user's
   UID.
2. In **Firestore Database > Data**, create a collection named `entitlements`
   if needed.
3. Create a document whose ID is the UID, with a boolean field
   `premium: true`.

The app listens to this document. Never change the rules to let the app write
entitlements. When a club owner has this grant, a Firebase Function enables
Premium for clubs they own. Play purchases are verified by a Firebase
Function; see [deploy.md](deploy.md#configure-server-side-purchase-verification)
for the Google Play API and service-account setup. The owner purchase is
verified using its purchase token, while Firestore stores only a hash to prevent
the same purchase from being linked to another Firebase account.

## 5. Complete privacy, account deletion, and app-content declarations

Complete the Play Console's **App content** forms accurately. Do not use
assumptions in this guide as a substitute for checking the actual app and SDKs.

### 5.1 Publish a privacy policy and deletion-request page

Create and publish public web pages before filling in their Play Console URLs.
Google Sites or another public website host can be used; the pages must not
require sign-in.

For Google Sites, open [Google Sites](https://sites.google.com), create a site,
add a Privacy Policy page and an Account Deletion page, publish the site, and
make sure both pages are publicly viewable. Copy each public URL for the
matching Play Console field.

The privacy policy should explain, in Spanish and English:

- Email address and Firebase user ID used for account sign-in.
- Player names, birth years, teams, match events and statistics entered by
  users.
- Firebase Authentication and Firestore as service providers, the actual
  Firestore data location, purposes, retention, security, user rights and a
  contact email.
- Google Play purchase tokens are sent to Firebase Functions and the Google
  Play Developer API for purchase verification. The app does not store raw
  tokens in Firestore; Firebase stores a hash of the token and a hash of the
  Firebase account ID to prevent the purchase being claimed by another
  account. Explain the retention period for these replay-prevention records.
- Voice recognition is on-device by default. If a user enables the optional
  online recognition setting, audio is sent to Google's speech recognizer.
- How users can delete their account and associated data.

Do not say that data is never shared or that it is stored in the EU unless
you've verified those statements against the services and Firebase project
settings. Player data can concern minors even if only adult coaches or parents
are intended to use the app; review the applicable privacy obligations.

Because users can create accounts in the app, provide a separate public
deletion-request page/URL in Play Console. Explain how a former user can
request deletion without the app and how you verify and complete that request.
For manual requests, keep a process to remove the Firebase Authentication
account and all associated Firestore data, including `entitlements/{uid}`.

**Release blocker to fix:** the current in-app delete-account flow does not
delete `entitlements/{uid}`. Before production, update and test the deletion
flow so it removes that document too. A no-backend option is to allow a
signed-in user to delete only their own entitlement document (never create or
update it), then delete that document in `FirestoreBackend.deleteAll` before
deleting the Firebase Auth account. For example, change the existing
entitlement rule in `firestore.rules` to:

```text
match /entitlements/{uid} {
  allow read: if request.auth != null && request.auth.uid == uid;
  allow delete: if request.auth != null && request.auth.uid == uid;
  allow create, update: if false;
}
```

In `FirestoreBackend.deleteAll`, add this before `_user.delete()`:

```dart
await _user.firestore.collection('entitlements').doc(_user.id).delete();
```

Then deploy the updated rule using the Firebase CLI command in Section 2.2
and test account deletion with a test user who has a grant. Do not make
entitlement creation or updates writable by app clients.

### 5.2 Complete the App content forms

In Play Console, open the app Dashboard's **Set up your app / App content**
tasks and complete each applicable form:

- **Privacy policy:** paste the published policy URL.
- **App access:** indicate that sign-in is required. Create a reviewer test
  account using email/password sign-in, populate it with synthetic data, and
  provide the credentials and clear sign-in instructions to Google reviewers.
  Do not use your personal or club account.
- **Ads:** declare no ads if the release contains none.
- **Content rating:** complete the questionnaire based on the app's actual
  features and content; don't guess the rating.
- **Target audience:** declare the intended app users accurately. If the app is
  for adult coaches and parents, say so only if that is true. Do not select
  adults merely to avoid child-related policies.
- **Data safety:** inventory the release and all its SDKs. Consider account
  email/ID, user-entered player/team/match data, Play Billing, and optional
  online voice audio. Confirm the right categories, purposes, sharing, security
  and deletion answers using Play's definitions. Do not guess or default audio
  to “ephemeral.”
- **Account deletion:** enter the public deletion-request URL and confirm that
  the in-app and web deletion paths both work.
- **App category:** Sports. Add a monitored public support email.
- **Government, financial, health, news and other declarations:** answer each
  according to the actual app.

See [Google's Data safety guidance](https://support.google.com/googleplay/android-developer/answer/10787469) and
[account deletion requirements](https://support.google.com/googleplay/android-developer/answer/13327111).

## 6. Complete the store listing

In Play Console, open **Store presence > Main store listing** and fill in:

1. App name: `Volleyball Statistics`.
2. Short description (up to 80 characters) and full description (up to 4,000
   characters). Describe the real features, free limits, Premium benefits,
   offline use, supported languages and account requirement. Do not promise
   features that are not in the release.
3. Public contact email and any requested website/contact details.
4. Graphics:
   - App icon: 512 × 512 PNG.
   - Feature graphic: 1024 × 500 PNG or JPG.
   - At least two phone screenshots; 4–8 clear screenshots are preferable.
     Use the home screen, live match, statistics and teams screens. Avoid
     publishing real children's names or personal match data.
5. Add English under **Manage translations** and complete the translated
   listing. Keep Spanish as the default language.

Complete the listing preview and fix text or image warnings before testing.

## 7. Upload to Internal testing and connect Play signing to Firebase

### 7.1 Create the first internal release

1. In Play Console, open **Testing > Internal testing** and create a track.
2. Create a tester email list and add your test Google account and other
   trusted testers.
3. Create a release and upload
   `build\app\outputs\bundle\release\app-release.aab`.
4. When prompted, enroll in **Play App Signing** and accept Google's managed
   app-signing key. Google signs delivered installs; your upload key signs the
   uploaded AAB.
5. Save/review the release and start the internal rollout.
6. Open the tester opt-in link on the test phone using the tester's Google
   account, opt in, and install the app from Google Play. Use the same tester
   account for License testing when testing Premium.

### 7.2 Add the Play app-signing fingerprints to Firebase

After Play App Signing is set up:

1. In Play Console, open **App integrity / App signing** and copy the
   **SHA-1** and **SHA-256** from the **App signing key certificate**.
2. In Firebase Console, open **Project settings > General > Your apps >
   Android app** and add both fingerprints.
3. Download the updated `google-services.json` and replace
   `android\app\google-services.json`.
4. Keep `.env.json` configured. Run:

   ```powershell
   flutter build appbundle --release --dart-define-from-file=.env.json
   ```

   Increase the version code in `pubspec.yaml` before uploading this new AAB.
   Upload it to the internal track and test Google sign-in from the Play
   install. Add the upload-key fingerprint only if you also need Google
   sign-in on an APK installed directly with that key. Keep your debug
   fingerprint for local debug builds.

### 7.3 Test the app and Premium

Use the Play-installed internal build, not only an APK built on your computer.
Test:

- Create/sign in with the reviewer test account and verify account data syncs.
- Start a match, record data, reconnect after offline use, and confirm the data
  syncs.
- Check the Premium feature list and localized price.
- Buy Premium as a license tester. Confirm the Google Play purchase sheet
  opens, canceling leaves the free version active, and a successful test
  purchase activates Premium for the owner's clubs.
- Invite a second Firebase account to one of the owner's clubs and confirm
  Premium is active for that member without a purchase button or payment.
- Confirm another club owned by the same account also receives Premium, and
  that a club owned by a different account does not.
- Close and reopen the app and confirm the purchase restores from the same
  Play account.
- Confirm a Firestore grant still works for a separate test Firebase UID.
- Test account deletion, including removal of its entitlement document.
- Check the app on supported Android versions/devices and verify there are no
  crashes or blocked flows.

If upgrading from the sideloaded build, first open it online and sign in so
local data has synced to Firebase. Sign out only after sync completes. The
Play-signed app may not install over a sideloaded APK with a different
signature; uninstalling the old app deletes data that exists only on that
phone.

## 8. Complete a closed test if your account requires it

If the Dashboard says the new-personal-account requirement applies:

1. Open **Testing > Closed testing** and create a track.
2. Add at least 12 testers, ideally coaches/parents who represent actual users.
3. Upload the current AAB and roll out the closed test.
4. Send testers the opt-in link. They must opt in and remain opted in
   continuously for 14 days. Ask them to actively use the app and send you
   feedback; fix important issues and upload a new version if needed.
5. When the requirement is met, use the Dashboard to **Apply for production
   access** and answer Google's questions about the test and app. Production
   access is not automatic.

If the requirement does not apply to your account, still use internal testing
to verify the release before production.

## 9. Submit the production release

Before creating the production release, confirm all of the following are true:
release signing is configured, the AAB targets API 36+, the public privacy and
deletion URLs work, the App content forms are complete, reviewer credentials
work, the deletion issue is fixed, and the internal/required closed testing
passed.

1. In Play Console, open **Testing and release > Production** and create a
   release.
2. Select the already-tested AAB from the artifact library, or upload a newer
   AAB with a higher version code.
3. Add release notes in Spanish and English.
4. Choose the countries/regions (start with Spain if that is the intended
   launch market).
5. Review the release warnings, submit it for review, and start the rollout
   when Play Console allows it.
6. Wait for review and check the Play Console/email for the result. Once live,
   install the public version and verify sign-in, Premium price/purchase and
   account deletion again.

## 10. Publish an update after launch

For each new version:

1. Update `version` in `pubspec.yaml`, increasing the number after `+`.
2. From the project root, run:

   ```powershell
   flutter analyze
   flutter test
   flutter build appbundle --release --dart-define-from-file=.env.json
   ```

3. Upload the resulting AAB to internal testing first; test it, then promote or
   upload it to production. Keep the same application ID, upload key, and
   Play App Signing setup.

## 11. Google Play update for the current changes

Use this checklist to package the current app changes as an update to the
existing Play app (`com.volleystats.volleyball_stats`). Do not create a second
Play app or change its application ID.

### 11.1 Prepare the release build

1. Fetch/pull the latest changes and run the release command from the
   repository's default branch. The command checks that your local branch is
   synced with `origin` and that the working tree is clean.
2. In Play Console, check the highest version code already uploaded to any
   track. `npm run build:play` increments both the patch version and the build
   number in `pubspec.yaml` (for example, `1.0.0+1` becomes `1.0.1+2`).
   Confirm the resulting build number will be higher than every code uploaded
   to Play. If it will not, commit a higher version code in `pubspec.yaml`
   before running the build command.
3. Apply the `gradle official build ready` stash once and commit the
   `android\app\build.gradle.kts` release-signing configuration. The build
   command does not apply stashes. It requires `.env.json`,
   `android\app\google-services.json`, and `android\key.properties`. Keep the
   keystore and key properties private.
4. Before building, run the checks from the project root:

   ```powershell
   flutter analyze
   flutter test
   npm run test:changelog
   ```

### 11.1.1 Changelog generation

Use [Conventional Commit 1.0.0](https://www.conventionalcommits.org/en/v1.0.0/)
subjects on squash-merged PRs, for example
`feat(guide): add in-app guide`, `fix(stats): handle empty sets`, or
`refactor(table): simplify sorting`. `build:`, `chore:`, `ci:`, `docs:`, and
`test:` commits are omitted from the user-facing changelog.

`npm run build:play` reads first-parent commits on the synced default branch
since the most recent commit that changed `CHANGELOG.md`. On the first release,
before a changelog exists, it uses the repository's initial commit as the
baseline so the initial release includes the app's existing Conventional
Commits. It creates or updates the root `CHANGELOG.md`, grouping entries under
Added, Changed, Fixed, or Breaking changes. No Git tag is required; each
successful build's changelog commit becomes the next baseline.

### 11.2 Build the Android App Bundle

From the project root, run:

```powershell
npm run build:play
```

This command refuses to proceed if the working tree is dirty, the current
branch is not the synced default branch, the release signing is not configured,
the changelog history contains malformed subjects or no user-facing changes,
or required local Firebase/signing files are missing. Commit the
release-signing change before running it. After the AAB builds successfully,
it creates the version's changelog entry and commits only `pubspec.yaml` and
`CHANGELOG.md` with `chore: build version update`; unrelated staged changes
are not included. If the build fails, the script restores the previous
`pubspec.yaml` and does not update or commit the changelog. If Git cannot
create the commit after a successful build, the AAB remains built and the
version/changelog files are left for you to commit. The script does not enable
fake billing.

The resulting bundle is:

```text
build\app\outputs\bundle\release\app-release.aab
```

If Flutter reports a build failure, the script restores the previous
`pubspec.yaml` and leaves `CHANGELOG.md` unchanged. Fix the issue and rerun
`npm run build:play`.

If you change the app, version, Firebase configuration, or signing setup after
building, produce a fresh AAB before uploading.

### 11.3 Upload and test on Internal testing

1. In Play Console, open **Testing > Internal testing** and create a new
   release for the existing app.
2. Upload `build\app\outputs\bundle\release\app-release.aab`. If Play Console
   offers the already-tested artifact for a later track, use that same artifact
   instead of rebuilding it.
3. Add release notes in each language you support; a draft for this update is
   below. Review the release and start the internal rollout.
4. Install the update from the tester opt-in link using the tester's Google
   account. Verify sign-in and sync, match recording, the guide, player
   statistics (including Reliability), PDF export, and Premium behavior. Check
   that existing user data remains available.
5. Fix any issues and repeat with a higher version code and a new AAB. Do not
   promote a build that has not passed testing.

### 11.4 Promote the tested update to Production

1. In Play Console, open **Testing and release > Production** and create a
   release.
2. Select the exact AAB that passed Internal testing, or upload a newer,
   separately tested AAB with a higher version code.
3. Add the release notes, review Play Console's warnings, and submit the
   release for review. Choose the rollout percentage or countries as intended.
4. After approval, monitor the release status, crashes and user feedback in
   Play Console. Confirm the public Play listing installs and launches the
   released version.

Use the new version's entries from `CHANGELOG.md` as the basis for release
notes in Play Console. Translate the highlights for each store-listing language.
