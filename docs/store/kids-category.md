# Kids Category audit

> **Draft for the owner's review.** Nothing has been filed or submitted. The rules were fetched and read on
> 12 December 2026: Apple's App Review Guidelines (page dated 16 October 2026) and Apple's Kids pages, and Google
> Play's Families policy, Target audience and content, User Data and Self-Certified Ads SDK pages (none carries a
> date). The pages were read through a summarising fetch, not as raw text, so the **numbering of some Apple
> rules may be off**; quote the live page in App Store Connect and Play Console, and read the Kids age-band part of
> Apple's age-ratings page, which was not reached. Neither store's rules stay still: check them again on the day.

**Decision (owner, 2026-12-12):** the app enters the App Store's Kids Category, age band "Ages 5 and Under", and
Google's Families programme (Play age groups "Ages 5 and under" and "Ages 6-8"). Apple's rules go on binding
later updates even if the category is dropped. Listing and questionnaire answers are in
[App Store listing](app-store.md) and [Google Play listing](google-play.md).

## What the app is, for these rules

- It has no network code of its own and asks for no network permission. The Android manifest asks for the camera
  and nothing else, and `verify_apk.sh` fails the build on any other permission. A scan of the first-party
  sources fails on network classes (`privacy.sources`).
- It has no accounts, no purchases, no advertising, no analytics, no crash reporting and no links out. A child's
  play is kept in a small file in the app's own folder (`docs/design/application.md`, "Privacy, built in and
  checked"). Android backup is off (`allowBackup="false"`).
- The one thing it asks of the device is the camera, for the board scanner. A frame is read in memory and dropped:
  no image is written, kept or sent.
- It speaks words with the device's own text-to-speech voice, and plays its own sounds.

## Apple: Kids Category and children's data

| Rule (paraphrased) | How the app meets it | Evidence |
| --- | --- | --- |
| **1.3** No links out of the app, purchase opportunities or other distractions unless in a designated area behind a parental gate | There is no link out, no purchase and no ad. The grown-up area writes the privacy and support addresses as plain text; nothing opens a browser. One button leaves the app: *Open settings*, for a refused camera, opens the device's own settings, and is shown only to a grown-up who came through the parental gate | No use of `openUrlExternally` or `QDesktopServices` in `apps/` or `libs/`, and no URL but the settings page of `camera_settings_ios.mm` and `camera_settings_macos.mm`; `test_theSettingsAreNotOfferedToAChildOrForAnotherProblem`; the first-party source scan; `LagoonParentAbout.qml` (text only); the gate below |
| **1.3 / 5.1.4** No personal data or device information to third parties; no third-party analytics or advertising (narrow exceptions) | None collected, none sent, no third-party SDK of any kind. Qt is linked into the program and talks to nobody | `docs/privacy.md`; `PrivacyInfo.xcprivacy` declares no tracking, no tracking domains and no collected data; Tracy (the profiler, which listens on a port) is off in the release presets and `check_package` refuses a package that has it |
| **5.1.4** Take care with children's data; a parental gate is not parental consent; a privacy policy is required | No data is collected, so no consent is needed. The policy is in the listing and is written out in About | `docs/privacy.md` (not changed by this task); About screen; App Store Connect field in [listing](app-store.md) |
| **5.1.1(i)** Privacy policy in App Store Connect and in the app | Both | As above |
| **5.1.1(ii)-(iii)** Consent before collecting; ask only for what the function needs; purpose strings say what the data is for | The camera is the only permission. The usage text now says what it is for and that the pictures are not kept or sent | `Info.plist.in`, `NSCameraUsageDescription`, and its translations in `assets/apple` |
| **5.1.1(iv)** Do not trick people into consent; offer another way if access is declined | If the camera is refused or there is none, the scan screen says so in plain words and offers the typed board, the same game | `ScanWording.cameraRefused` / `cameraAbsent`; `LagoonScanScreen` "no camera" stage; `tst_lagoon_scan.qml` |
| **5.1.2** No camera data for marketing, advertising or data mining; do not require a system feature to use the app | Camera frames are read for letters and dropped. The camera is optional | Source scan finds no file or network output in the scanner; typed board |
| **2.5.14** Explicit consent and a clear indicator when the camera is recording | The system asks first. While the camera is on, its live picture fills the frame on the screen, so it is plain that it is on. Nothing is recorded | `CameraPreview` in `LagoonScanScreen.qml`; `camera_backend.cpp` has no `QImageCapture` or `QMediaRecorder` |
| **2.3.x / metadata** "For kids" wording belongs to the Kids Category; metadata must suit 4+ | The app is in the category, so the listing may say it is for young children. The age rating is expected to be 4+ | [Age rating questionnaire](app-store.md#age-rating-questionnaire) |
| Content suited to children | Every word the game can show comes from the children's lists, or is a bonus word from a large dictionary minus a block list of swear words, slurs, sexual and crude words, which applies at every level and on real boards (decided 2026-12-12). The list is short and matches whole words, so it cannot promise to catch everything | `data/lexicon/blocked.txt`; `goal_board.cpp`; `game_session.cpp` (`SessionData::counted`); tests tagged `[block]` |
| 5.1.1 Loot boxes, chance, user content, chat | None. The dice are shaken to make a board; nothing is staked or won; there is no user-written text shown to anyone | [Age rating](app-store.md#age-rating-questionnaire) |

### The parental gate

Apple's Kids page says a gate is an adult-level task, with a sum or a question as its examples (and a spoken
instruction to fetch a parent for children who cannot read). The Play pages have no gate rule of their own; they
accept an "adult action" to guard sharing and data features.

**What it guards.** The grown-up area: the settings, the progress and the level, and the board scanner's *Open
settings* button, the one thing that leaves the app (for the device's own settings). There is no link to a page
and no purchase. The gate also matters because a child should not change the level or reset the progress by accident.

**What it was.** Hold for two seconds. A five-year-old can do that, and can learn it by watching: it is a hold, not
a task only an adult can do. For a gate that Apple's reviewers might test, that is too weak.

**What it is now (added 2026-12-12).** The hold is kept, and after it comes a question a child of five or six
cannot answer: a times-table product of two numbers from 6 to 9 ("What is 7 × 8?"), with four answers to press.
A wrong answer asks a new question, so the answer cannot be had by pressing each in turn. The question is plain
text, so a screen reader reads it, and a keyboard user reaches the answers with Tab.

- It is built in the Lagoon parent gate (`LagoonParentGate.qml`), behind the existing interface:
  `ParentController` keeps `unlocked`, `lock()` and the hold's calls, and adds `gateAsking`, `gateQuestion`
  and `answerGateQuestion()`. The questions are made by `sns::make_gate_question` (`parent_gate.hpp`), a pure
  function of a seed with the same answer on every compiler.
- The gate's own logic (two touches, two seconds, the accessibility action) is unchanged. The accessibility
  action now skips only the hold; the question still has to be answered.
- It is on in the program (`main.cpp`); `useGateQuestion(false)` is the default so that tests of other screens
  open the gate with the hold alone.
- The parent area locks again when the app goes to the background (`Qt::ApplicationHidden` or `Suspended`), so a
  grown-up who puts the device down with the area open does not hand it to the child.
- It is **not security**, and no store asks it to be. A numerate older child will pass it. It has not been tried
  with children (`docs/design/dashboard.md`).

Evidence: `parent_gate_test.cpp` (the questions), `parent_controller_test.cpp` ("with the question on, the hold is
only the first half", the assistive-technology case, "the area shuts when the app goes to the background").

## Google Play: Families policy

| Rule (paraphrased) | How the app meets it | Evidence |
| --- | --- | --- |
| Declare the target age groups before publishing; keep the Target audience, Data safety and IARC answers accurate | Decided: "Ages 5 and under" and "Ages 6-8". The answers are in the listing page; Play Console is the owner's | [Google Play listing](google-play.md) |
| Child-only apps send no advertising ID, SIM or build serial, BSSID, MAC, SSID, IMEI or IMSI; no `AD_ID` permission; no location; no phone number | The manifest asks for the camera only, so none of these is requested or read | `AndroidManifest.xml`; `verify_apk.sh`; `check_android.cmake` |
| Only SDKs approved for child-directed use | There is no SDK. Qt is a UI toolkit that sends nothing | No third-party service code; `NOTICES.txt` |
| Disclose personal and sensitive data from children, SDKs included (the camera is a sensitive sensor) | The camera is used on the device and its frames are not collected or shared. **Our reading** is that a frame read in memory and dropped is not "collected" for the Data safety form; the Play Console help for the form was not reached, so the owner confirms it there | `docs/privacy.md`; scanner design |
| Ads only from self-certified SDKs, no interest-based ads | No ads | No ad code |
| COPPA, GDPR and other laws apply | No data is collected, so the duties that start with collection do not arise. Legal advice on the licence (not on privacy) is a separate open matter | [Licensing](../licensing.md#app-stores) |
| A privacy policy, linked in Play Console and in the app, even when nothing is collected | Both | [listing](google-play.md) |
| Prominent in-app disclosure before a sensitive permission when it is not expected | The scan screen says what the camera is for before the system asks, and the Android system dialog follows. The manifest has no rationale text of its own: Android's permission dialog has none | `ScanWording.readyHint`, the "Place" step |
| An AR safety warning if the app has AR | It is not AR: the camera reads letters on a real board and shows no virtual objects | n/a |
| Store art and metadata honest about the audience | Children are declared, so child-appealing art is allowed | [Store screenshots](screenshots.md) |

## Text-to-speech

The words are said by the device's own voice (the platform speech service on iOS, macOS and Android; the browser's
on the web). The app sends no text to any service of its own. On **Android** the speech engine is a separate
app (Google's by default) and a device may be set to use a network voice; that is the engine's behaviour and the
device's setting, not the app's, and it is the one place where a word the child hears could be handled by a
service the app does not control. The owner should look at it in Play Console's Data safety and decide whether to
say so on the privacy page, which this task did not touch.

## Findings and what is still the owner's

Fixed in the repository by this task:

1. The block list now applies at every level, free play (since removed) and the scan assist included (before, Open and real boards
   counted every word of the dictionary).
2. The gate gained the question; the parent area locks when the app goes to the background.
3. The iOS and macOS camera usage text says why the camera is used and that pictures are not kept or sent. (The
   Android permission has no developer-written text; the scan screen carries the explanation.)
4. The camera-refused message says that a grown-up can allow it and that pictures are never kept or sent.

The owner still has to:

- Answer the Data safety form and the App Privacy questions to match this page, and confirm the camera reading
  above in Play Console.
- Decide whether the privacy page should mention Android's speech engine (the page is the owner's; it was not
  edited).
- Try the gate with children, and the whole app with a child in the age band, before the store shows it
  ([design](../design/dashboard.md)).
- Take legal advice on the licence before external testing or public release (decided 2026-12-12; the question
  itself is open: [Licensing](../licensing.md#app-stores)).
- Check these rules again on the day of submission. Apple says later updates must keep meeting them.

What this audit could not check: anything inside App Store Connect or Play Console, Apple's validation of the
build, Apple's Kids age-band list, and the camera and TTS on a real device.
