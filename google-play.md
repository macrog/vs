# Publishing the app on Google Play

Reference notes for putting Volleyball Statistics on the Google Play Store, using the Play developer account you already have on your other Google account. Nothing here is done yet.

## Short answer

1. **Prepare the app:** a real release signing key, a version number, an **App Bundle** (`.aab`) instead of an APK, and a build targeting **Android 16 / API 36 or higher**. This target is required for new apps and updates submitted from August 31, 2026.
2. **Fill in the Play Console:** store listing, privacy policy, data safety, content rating and so on.
3. **Test first:** upload to **Internal testing**. Newer personal accounts must also run a closed test before going public.
4. **Fix Google sign-in for the Play version:** add Google Play's signing fingerprints to Firebase.
5. **Publish:** send the release to **Production** and wait for Google's review, which usually takes from a few hours to a few days.

This is a checklist, not a guarantee of approval. Play Console's current Dashboard and policy forms are authoritative. In particular, finish the account-deletion web flow and make the data disclosures accurate. Premium is planned as a one-time Google Play purchase, with manual Firestore grants available for selected users.

Using a different Google account for Play than for Firebase is fine. The two don't need to match.

---

## 1. Your developer account

1. Go to play.google.com/console and sign in with **the Google account that has the licence**.
2. If it asks you to finish **identity verification** or update your contact details, do that first. Publishing is blocked until it's done.
3. **Check whether you need a closed test.** Personal accounts created after **November 13, 2023** must run a closed test with **at least 12 testers for 14 days in a row** before they can apply for Production access. The Dashboard tells you which applies once you create the app.
4. Optional: to manage the app from your main Google account too, go to **Users and permissions › Invite new users** and add it.

---

## 2. Prepare the app (in the project)

### 2.1 A release signing key (required)
Release builds are currently signed with the **debug key**, and Google Play rejects those. You need your own **upload key**:

```
keytool -genkey -v -keystore C:\path\outside\the\repository\upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

- Replace the example path with a location outside the repository. It asks for a password and your name. **Write the password down.**
- **Back up `upload-keystore.jks` and its password** somewhere safe, for example a password manager and a USB stick. Losing them makes updates painful: Google can reset the key, but it takes days.
- **Never commit the key or its password to git.**

Then set up the Android build to use it: `android/key.properties` with the passwords (already excluded by `android/.gitignore`) and a `release` signing config in `android/app/build.gradle.kts`. The project currently signs release builds with the debug key, so this code change is still required.

### 2.2 Package name (check once, can't change later)
The app ID is `com.volleystats.volleyball_stats`. Once uploaded to Play, it's **permanent**. Firebase is already registered with it, so keep it unless you want a different one. Changing it later means a new app.

### 2.3 Version number
In `pubspec.yaml`: `version: 1.0.0+1`.
- `1.0.0` is what users see.
- `+1` is the build number. **Every upload to Play needs a higher one** (`+2`, `+3` and so on), even for test releases.

### 2.4 Build the App Bundle
Play needs an `.aab`, not an `.apk`. This project also needs its local Firebase Dart defines when building:
```
flutter build appbundle --release --dart-define-from-file=.env.json
```
The file is `build\app\outputs\bundle\release\app-release.aab`.

The Android Gradle file currently uses Flutter's `flutter.targetSdkVersion` default. Verify the **effective target SDK in the built bundle/Play Console** is API 36 or higher; update Flutter/Android build configuration if it is not. Current [Google Play target API requirements](https://developer.android.com/google/play/requirements/target-sdk) took effect for new apps and updates on August 31, 2026.

### 2.5 Premium purchase and manual grants

Premium is planned as a **fixed-price, one-time purchase** using the Google Play product ID `premium`. Create it in Play Console as a one-time in-app product and set its price there. Google Play handles the checkout and payment, but the app must show the product and start the purchase flow.

The app also supports a separate **manual Premium grant per Firebase account**. In Firestore, create `entitlements/{uid}` (document ID is the Firebase Authentication UID) with a boolean field `premium: true`. The app listens to this document; client writes are blocked by `firestore.rules`, so grant it through Firebase Console or a trusted server.

**Current implementation status:** Settings > Premium now queries and displays the Play product's localized price and offers a purchase button on supported Android builds. It handles purchase, pending, failure and restore updates. The benefits are rendered from a list in the settings card; adding a benefit requires adding its localized description to that list and implementing its Premium gate.

Google Play does **not** automatically write a purchase into `entitlements/{uid}`. With the current device-side approach, the app can unlock Premium from the Play purchase and restore it from the buyer's Play account, but it does not save that purchase to the Firebase entitlement document. To grant it automatically to the signed-in Firebase account, add a trusted backend that verifies the Play purchase token and then writes `entitlements/{uid}`; optionally process Play purchase notifications to handle refunds/revocations. Never let the app write this protected document directly.

**Simplest no-backend launch:** keep the two paths separate. Buyers unlock through their Google Play account and can restore on another device using that same Play account; selected complimentary users get a manual Firestore grant by Firebase UID. There is no need to mirror every Play purchase into Firestore unless you specifically want Firebase to be the central entitlement record.

Before selling it, create and activate the product in Play Console, then test the purchase and restore flows using a Play-installed build and a license tester. The app can use the Play Billing result without your own backend; server verification is an optional hardening step, not a prerequisite for this simple setup. Do not upload a `FAKE_BILLING` build.

---

## 3. Create the app in the Play Console

1. **Home › Create app.**
2. **App name:** "Volleyball Statistics" (30 characters max).
3. **Default language:** Spanish (Spain). You can add English later.
4. **App or game:** App. **Free or paid:** Free download (you can still sell in-app products later). A free app can't later be changed to a paid download.
5. Accept the declarations and click **Create app**.

The **Dashboard** then shows a "Set up your app" checklist. Work through it:

| Task | What to answer for this app |
|---|---|
| **Privacy policy** | A web address (URL) for your privacy policy. **Required**, because the app stores the user's email. See section 4. |
| **App access** | "All or some functionality is restricted": the app needs sign-in. **Give the reviewers a test email and password** (create a test account in the app with email sign-in). Without it, Google can't review the app and rejects it. |
| **Ads** | No ads. |
| **Content rating** | Complete the questionnaire accurately; don't assume a rating in advance. |
| **Target audience** | Declare the intended users accurately. If the app is for adult parents/coaches, state that, but don't choose an age group just to avoid a policy. The app stores youth players' names, birth years and stats, so review applicable privacy and child-data obligations as well. |
| **News app** | No. |
| **Data safety** | See section 5. |
| **Government app / Financial features / Health** | No / None / None. |
| **App category** | Sports. Add a contact email (shown publicly). |
| **Store listing** | See section 6. |

---

## 4. Privacy policy and account deletion page

Google needs **two web pages** (they can be the same page):
1. **Privacy policy:** explain the data collected (including account email/ID and user-entered player names, birth years, teams and match stats), purposes, processors/services, retention, security, user rights and contact details. Verify the actual Firebase/Firestore location in Firebase Console before making any data-residency claim; it is not established by the app source.
2. **Account deletion:** the in-app path is **Settings › Account › Delete account**. Because users can create accounts in the app, also publish a working web page where a user who no longer has the app can request account and associated-data deletion. Link to it in Play Console's Data safety deletion section. An email address alone is not a substitute for a usable deletion-request web resource.

Check that deletion removes all account-associated data. The current in-app deletion removes the user's Firestore data and Firebase Auth account, but does **not** remove `entitlements/{uid}`; arrange a trusted cleanup for those grant records and include it in the deletion process before launch.

**Free ways to publish them:**
- **Google Sites** (sites.google.com): easiest. Make a page, publish it, copy the link.
- **Firebase Hosting** on your existing project: free, gives `volleyballstatistics-526bc.web.app/privacy`.

*I can write the privacy policy and deletion page text in Spanish and English for you.*

---

## 5. Data safety form (what to investigate and declare)

The following is an inventory to verify, **not a pre-filled answer key**. Google requires accurate declarations for the app and its SDKs. Review the current SDK behavior and Google's definitions in Play Console; do not assume that using a Google/Firebase service means the app can answer “not shared.”

| Question | Answer |
|---|---|
| Does the app collect or share user data? | Account and club data are stored in Firebase. Assess collection and sharing for Firebase, Google sign-in, Play Billing (if enabled), and the speech-recognition SDK against Play's definitions. |
| Encrypted in transit? | Verify the practices of all services in use before answering. Firebase network traffic uses HTTPS. |
| Can users ask to delete their data? | The in-app deletion exists; provide and test the external deletion-request page too. |
| Account information | Email address and Firebase user ID are used for sign-in/account management. Confirm the applicable Play data types and purposes. |
| Player/team/match data | The app stores player names, birth years, teams, match events and statistics. Identify the applicable user-generated-content/personal-information categories and purposes. |
| Audio | Voice recognition is on-device by default. If the optional online-recognition setting is enabled, audio is sent to Google's speech recognizer. Verify SDK handling and retention, then answer the relevant audio questions accurately; don't guess or default to “ephemeral.” |
| Other types | Confirm each answer against the actual release build and SDK behavior; don't mark a type “not collected” solely because the app doesn't ask for it in a form. |

---

## 6. Store listing

**Grow users › Store presence › Main store listing:**
- **Short description** (80 characters). For example: "Live volleyball stats for youth clubs: points, receptions, attacks and subs."
- **Full description** (up to 4000 characters): what it does, offline recording, categories, Spanish and English.
- **App icon:** 512 × 512 PNG. Make it from `assets/branding/icon.png`.
- **Feature graphic:** 1024 × 500 PNG or JPG. Can use the navy splash artwork with the logo.
- **Phone screenshots:** at least 2, ideally 4–8. Take them on the phone: Home, live match, statistics, team.
- Add an **English translation** under **Store listings › Manage translations**.

*I can draft the short and full descriptions in both languages.*

---

## 7. Upload and test

1. **Test and release › Testing › Internal testing › Create new release.**
2. The first time it asks about **Play App Signing**. Accept the default ("Google manages the app signing key"). Your upload key signs what you upload; Google re-signs it for users.
3. Upload `app-release.aab`, add short release notes, then **Save › Review release › Start rollout**.
4. **Testers** tab: create an email list (yourself, other coaches), then copy the **join link** and open it on the phone.

### Fix Google sign-in for the Play version (important)
Apps installed from Play are signed with **Google's key**, not yours, so Google sign-in fails ("canceled" or "error 10") until Firebase knows that key too:
1. Play Console › **Test and release › Setup › App signing** (called **App integrity** in some consoles).
2. Copy the **SHA-1** and **SHA-256** of the **App signing key certificate**.
3. Firebase › **Project settings › Your apps › Android app › Add fingerprint**. Add the Play App Signing fingerprints. Add the upload-key fingerprints only if you also install/test builds signed with that key.
4. Follow Firebase's instructions to refresh the Android app configuration if needed, then rebuild with a new build number and test Google sign-in from a Play-installed build.

Keep the debug fingerprint in Firebase for local debug builds.

### Moving from the sideloaded app to the Play version
The Play version is signed differently, so **it can't install over the APK you sideloaded**. You'll have to uninstall the old app first, and **uninstalling deletes data that only exists on the phone**. Before uninstalling:
1. Open the app with internet on and wait a moment.
2. **Settings › Sign out.** If it refuses with "Some changes haven't been uploaded yet", stay online and try again. Once it signs out, everything is in your account.
3. Uninstall, install from Play, sign in. Your data comes back from the account.

### Closed test (if your account needs it)
**Testing › Closed testing › Create track**, add at least 12 testers' emails (club coaches, parents), upload the `.aab`, and run the test for **14 continuous days**. Testers must opt in through the link; at least 12 must remain opted in for the preceding 14 days when you apply. After the test, apply for production access in the Dashboard and answer Google's questions; access is not unlocked automatically. See [Google's current testing requirements](https://support.google.com/googleplay/android-developer/answer/14151465).

---

## 8. Publish to Production

1. **Test and release › Production › Create new release.**
2. Choose the same `.aab` from the library (or a newer build), add release notes (Spanish and English), then **Review release**.
3. **Countries/regions:** Spain at least, or all countries.
4. **Send for review**, or **Start rollout to Production**.
5. Review usually takes from a few hours to a few days. You get an email when it's live.

---

## 9. Every update after that
1. Raise the build number in `pubspec.yaml` (e.g. `1.0.1+2`).
2. `flutter build appbundle --release --dart-define-from-file=.env.json`
3. Play Console › **Production** (or a testing track) › **Create new release** › upload › roll out.

---

## 10. Things to update here afterwards
- [PRODUCT.md](PRODUCT.md) (in the project): record the actual Play release status, signing setup, and Premium model.
- Replace this checklist's remaining TODOs with the actual Play Console status and published privacy/deletion URLs. (There is no `users.md` in the project.)

### Suggested order
1. Choose the initial Premium model and finish the purchase flow if charging at launch.
2. Create the upload key and configure release signing; verify the effective target SDK is API 36+.
3. Publish the privacy policy and working account-deletion request page; review youth-player data handling and complete the data disclosures accurately.
4. Create the Play Console app and complete its Dashboard checklist; deploy and verify the production Firebase rules/configuration.
5. Internal test → add Play App Signing fingerprints to Firebase → test sign-in, sync, account deletion, and any billing from a Play-installed build.
6. Closed test if required → apply for production access → submit the Production release.
