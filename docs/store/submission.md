# Submitting to the stores

Every step to the first TestFlight build and the first Google Play internal test, in order. The listings are
[App Store](app-store.md) and [Google Play](google-play.md).

## Done in the repository

| What | Where |
| --- | --- |
| Bundle ID and package name `com.iainchesworthlabs.snapandspell` | `libs/platforms/ios/platform.cmake`, `libs/platforms/android/platform.cmake` |
| Icons for every platform, from vector masters | `assets/icon/*.svg`, `python tools/package/make_icons.py` |
| Play's 512 icon and feature graphic | `assets/store/` |
| Apple privacy manifest | `libs/platforms/ios/packaging/PrivacyInfo.xcprivacy`, checked by `verify_ipa.sh` |
| Export compliance key | `ITSAppUsesNonExemptEncryption` in `Info.plist.in` |
| Camera usage text | `NSCameraUsageDescription` |
| TestFlight build and upload | `release.yml`, behind the variable `SIGN_IOS_UPLOAD` |
| Signed Android APK and AAB | `release.yml`, job `Build the signed Android packages`, when the four secrets are set |
| Android: target API 36, camera the only permission, backup off, a version code that differs for each run | `libs/platforms/android/` |
| Privacy and support pages | `docs/privacy.md`, `docs/support.md`; their addresses are written out in About |
| Listing text and questionnaire answers | `docs/store/` |
| Screenshots | [Store screenshots](screenshots.md) |

The signed iOS job has run with real secrets: three runs of `release.yml` on 2026-12-11 and 12 (from
`feature/lagoon-finish`) uploaded TestFlight builds 20 to 32 of version 0.1.0, and the owner's testers have installed
them. The signed Android job has not run (so far as this page knows), and what was seen on a device is not recorded
here. The App Store record for 1.0 needs a build whose marketing version is 1.0.x; `CMakeLists.txt` and `vcpkg.json`
say 0.1.0 until the release pull request ([Releasing](../releasing.md)) is merged.

## The owner does: first TestFlight build

1. **Legal advice** on shipping a GPL program with statically linked Qt through the App Store ([Licensing](../licensing.md#app-stores)).
   Decided 2026-12-12 by the owner: internal TestFlight goes ahead; advice is taken before external testing or any public
   release. The legal question itself is still the owner's and is open. Internal TestFlight is limited to your own team.
2. Apple Developer portal, Identifiers: register `com.iainchesworthlabs.snapandspell` (Explicit, no capabilities).
3. Portal, Profiles: make an **App Store Connect** distribution profile for it named `Snap and Spell App Store`,
   with the `Apple Distribution` certificate.
4. App Store Connect, Apps: **New App**, iOS, name `ICL Snap and Spell`, bundle ID as above, SKU `snapandspell`.
5. App Store Connect, the app, TestFlight: make an **Internal Testing** group and add yourself.
6. Let the organisation secrets reach this repository: `IOS_DIST_CERT_P12_BASE64`, `IOS_DIST_CERT_PASSWORD`,
   `APPSTORE_API_KEY_ID`, `APPSTORE_API_ISSUER_ID`, `APPSTORE_API_PRIVATE_KEY`.
7. Set the repository secret and the variable:

    ```sh
    base64 -w0 Snap_and_Spell_App_Store.mobileprovision | gh secret set IOS_PROVISIONING_PROFILE_BASE64 -R iainchesworthlabs/snapandspell
    ```

    ```sh
    gh variable set SIGN_IOS_UPLOAD --body true -R iainchesworthlabs/snapandspell
    ```

8. Validate without uploading, and read the log for `VERIFY SUCCEEDED with no errors`:

    ```sh
    gh workflow run release.yml --ref develop -f desktop=false -f android=false
    ```

9. Upload:

    ```sh
    gh workflow run release.yml --ref develop -f desktop=false -f android=false -f upload_testflight=true
    ```

10. Wait for Apple to process the build; read any email about the privacy manifest (`ITMS-91053` names a missing
    category). Install from TestFlight and play on an iPhone and an iPad: shake, trace, sound, speech, the parent
    area, the camera, rotation, and Settings.

## The owner does: first Google Play internal test

1. Have a **Google Play developer account**. A personal account created after 13 November 2023 must later run a
   closed test with at least **12 testers for 14 days in a row** before it can publish to production; an
   organisation account does not. Internal testing has no such rule and does not count towards it.
2. Make the upload key **on your own machine**, and keep it in a password manager:

    ```sh
    tools/release/new_android_keystore.sh
    ```

3. Run the `gh secret set` commands the script prints. They set `ANDROID_KEYSTORE_BASE64`,
   `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS` and `ANDROID_KEY_PASSWORD`.
4. Build:

    ```sh
    gh workflow run release.yml --ref develop -f desktop=false -f ios=false
    ```

5. Download the run's `package-android` artifact. It holds `SnapAndSpell-<version>-android-arm64.aab`.
6. Play Console: **Create app** (name as in the [listing](google-play.md), Game, Free).
7. Testing, **Internal testing**: create a release, accept **Play App Signing**, upload the `.aab`, add testers by
   email, and roll out. Open the opt-in link on an Android device and play.

## The owner does: before either store shows it to the public

1. Rude words: decided 2026-12-12, the block list applies at every level and on real boards (nothing to do;
   [what it says](app-store.md#rude-words)).
2. Kids Category: decided 2026-12-12, the app enters it ([consequences](app-store.md#kids-category), [audit](kids-category.md)).
   Answer the age rating, Kids age band and Data safety to match the audit.
3. Cut the first final release, which publishes the website, and check that the privacy and support addresses open.
4. Make the screenshots from the version being submitted ([how](screenshots.md)).
5. App Store Connect: paste the [listing](app-store.md), answer the age rating, App Privacy and content rights,
   set the price and EU trader status, add the review notes, choose the build, submit.
6. Play Console: complete the store listing and every **App content** declaration, run the closed test if the
   account needs it, apply for production, submit.

## What cannot be checked from this repository

- Anything needing a Mac and Xcode: that the build contains the privacy manifest and the icon, Xcode's privacy
  report, and Apple's validation.
- Anything in App Store Connect or Play Console: whether the name is free, the questionnaires' exact wording, and
  review.
- The app on a real phone or tablet.
