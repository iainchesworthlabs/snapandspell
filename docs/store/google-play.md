# Google Play listing

> **Draft for the owner's review.** Nothing has been filed or submitted. Google's rules were read on 12 December
> 2026 and change, so check them in Play Console. Lines marked **Owner decides** are choices, each with a
> recommendation. The steps are in [Submitting to the stores](submission.md); the reasoning shared with Apple is in
> [App Store listing](app-store.md).

## Main store listing

| Field | Limit | Text |
| --- | --- | --- |
| App name | 30 | `ICL Snap and Spell` — **Owner decides**: Play does not need the "ICL" that makes the name unique on Apple's store; `Snap and Spell` if it is free to use |
| Short description | 80 | `Shake the box, find words, collect jewels. No adverts, accounts or purchases.` |
| Full description | 4,000 | The description in the [App Store listing](app-store.md#description), unchanged |
| App icon | 512 x 512 PNG | `assets/store/play-icon-512.png` |
| Feature graphic | 1024 x 500 PNG, no alpha | `assets/store/play-feature-graphic.png` |
| Phone and tablet screenshots | 2 to 8 each | [Store screenshots](screenshots.md) |

## Store settings

| Field | Value |
| --- | --- |
| App or game | **Game** |
| Category | **Educational** (decided 2026-12-12 by the owner; Word was the alternative) |
| Tags | Up to five from Play's list: pick the ones for words, spelling and learning |
| Email (shown publicly) | `support@iainchesworthlabs.com` |
| Website | `https://iainchesworthlabs.com/snap-and-spell/` |
| Privacy policy | `https://iainchesworthlabs.com/snap-and-spell/privacy/` |
| Price | **Free** (decided 2026-12-12 by the owner). A free app cannot later become paid |
| Package name | `com.iainchesworthlabs.snapandspell` (permanent once uploaded) |

## App content declarations

| Declaration | Answer |
| --- | --- |
| Privacy policy | The URL above |
| Ads | No, the app has no ads |
| App access | All functionality is available without special access |
| Target audience and content | See below |
| News app | No |
| Government app | No |
| Financial features | None |
| Health | No health features |
| Advertising ID | No. The app does not use it and does not request `AD_ID` |

## Target audience and Families

**Age groups: "Ages 5 and under" and "Ages 6-8"** (decided 2026-12-12 by the owner; the app also enters Google's Families
programme). The game is for five- and six-year-olds, so both apply: declaring only older ages for an app that is
plainly for young children gets it rejected. "Ages 9-12" is not added. The rules and how the app meets each are in
[Kids Category audit](kids-category.md).

An audience under 13 puts the app under the **Families policy**. What it asks and where the app stands:

| Requirement | The app |
| --- | --- |
| Content suitable for children | Yes. A block list of rude words applies at every level. See [Rude words](app-store.md#rude-words) |
| A privacy policy | Yes. Put the address in the app too |
| No advertising ID, device identifiers or location | None requested or read |
| Only SDKs approved for child-directed use | No SDK: Qt is a UI toolkit and sends nothing |
| Ads rules | No ads |
| Accurate Data safety and rating answers | Below |
| COPPA and GDPR | No personal data is collected |

## Content rating (IARC questionnaire)

Category: **Game**. Answer **No** to violence, fear, sexuality, language, controlled substances, gambling, user
interaction or content sharing, location sharing, digital purchases and web browsing. For "language", see
[Rude words](app-store.md#rude-words). Expected: **Everyone / PEGI 3**. The email for the
certificate is the owner's.

## Data safety

| Question | Answer |
| --- | --- |
| Does your app collect or share any of the required user data types? | **No** |
| Privacy policy | The URL above |

With "No", Play asks nothing about encryption in transit or deletion. Data processed only on the device is not
collected. The form is not needed while the app is only on the internal testing track.

## Permissions

One: `android.permission.CAMERA`, asked for only on the real-board screen. The camera is declared optional, so a
device without one can install the app. There is no network, microphone, storage or location permission;
`libs/platforms/android/packaging/verify_apk.sh` fails a package that has one. Android backup is off.

## Export laws

Play Console asks you to accept that the app complies with US export laws. The app uses no encryption of its own.
