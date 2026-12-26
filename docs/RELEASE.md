# Releasing Mizan

What the repository already handles, and what only the publisher can do. Nothing here has been submitted to a store.

The version is 1.0.0. It is set in two places that must change together: `version` in `pubspec.yaml` (name and build number) and `const version` in `lib/ui/shell.dart`, which the About page shows.

## Already in the project

- Android: adaptive and themed launcher icon, branded splash, notification icon, AppCompat theme for the biometric prompt, boot receivers for reminders, and backup rules that keep the encrypted journal out of cloud backup and device transfer.
- Android permissions: internet access (the optional ECB rate), biometrics (the app lock) and start at boot (reminders) in the app manifest, plus notifications and vibration from the notification plugin. Reminders use inexact alarms, so no exact-alarm permission is requested.
- Android release signing reads `android/key.properties` when it exists. Without it, release builds use debug keys so they still run locally. Such a build cannot be uploaded to Play.
- iOS: branded launch screen, Face ID usage text in all four languages, complete icon set, notification delegate.
- In the app, Settings → Privacy policy gives a short policy that matches [PRIVACY.md](PRIVACY.md) and prints its GitHub address. Settings → About Mizan shows the version, the "estimate, not a ruling" notice and the open-source licences.
- A recovery screen when the journal cannot be opened, for example after a phone move without a backup.

## Publisher steps

### Both stores

1. **Privacy policy URL.** Both stores require a public link. `https://github.com/ghassenbrg/mizan/blob/main/docs/PRIVACY.md` works, or host the same text on your own site. The in-app policy page prints the GitHub address. Change it in `lib/ui/settings.dart` if you host the policy elsewhere.
2. **Scholarly review.** The school presets, translations and examples have not been reviewed by a scholar. They are simplified estimates built from the sources listed in [RULES.md](RULES.md). A review is recommended before relying on them. Until one is recorded, do not describe the app as reviewed, certified or endorsed. In the listing and in the store review notes, say that Mizan gives estimates, not rulings, and moves no money.
3. **Listing answers.** These follow from what the code does. Check them against each store's current forms. Category Finance. Age rating 4+ (Apple) and Everyone (Play). Apple privacy label "Data Not Collected". Play Data safety: no data collected or shared. Play Financial features declaration: none.
4. **Store listings.** The descriptions, keywords, screenshots and support contact are the publisher's. Use only the fictional demo for screenshots.
5. **Name and identifier.** Confirm that the name "Mizan" and the identifier `app.mizan.mizan` are available. The identifier is permanent after the first upload.

### Google Play

1. Create an upload keystore and enrol in Play App Signing:

   ```sh
   keytool -genkey -v -keystore ~/mizan-upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
   ```

2. Create `android/key.properties`. It is ignored by git. Never commit it or the keystore.

   ```properties
   storeFile=/absolute/path/to/mizan-upload.jks
   storePassword=...
   keyAlias=upload
   keyPassword=...
   ```

   A relative `storeFile` is resolved from the `android/` folder.

3. Build with `flutter build appbundle --release`.
4. A personal developer account created after 13 November 2023 must run a closed test with 12 testers for 14 days before production access. Check the current requirement in the Play Console and start early.

### App Store

1. Join the Apple Developer Program, register the bundle identifier and select your team in Xcode (Runner → Signing & Capabilities).
2. **Export compliance.** Mizan encrypts the journal and backups with AES-256-GCM, and derives backup keys with PBKDF2, both implemented in Dart, not with Apple's built-in encryption. It also makes one HTTPS request, to the ECB. Decide how to declare this before uploading, and set `ITSAppUsesNonExemptEncryption` in `ios/Runner/Info.plist` to match. The key is not set today, so App Store Connect asks at each upload. Apple's [export compliance overview](https://developer.apple.com/help/app-store-connect/reference/app-information/export-compliance-documentation-for-encryption) lists the cases, including the declaration needed for distribution in France. This is a legal determination for the publisher.
3. iPad is enabled. Either provide iPad screenshots and test rotation there, or set the target to iPhone only for the first release.
4. Build with `flutter build ipa --release`.

## Test on physical devices before each release

The automated tests cover the calculation and the main journey on a simulator and an emulator. They do not cover:

- a reminder arriving on time, and again after a reboot
- Face ID, Touch ID and fingerprint unlock, including cancelling, and the app lock after the phone's passcode is removed
- an encrypted backup saved to Files or Drive and restored on another phone from the first setup screen
- the recovery screen on a phone that received the database without its key
- fetching an ECB rate on a real connection, and the message when offline
- VoiceOver and TalkBack, and the largest text sizes
- the Android release build (R8 shrinking) on a real phone
