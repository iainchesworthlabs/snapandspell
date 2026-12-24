# App Store listing

> **Draft for the owner's review.** Nothing has been filed or submitted. Facts about the app are what the code does
> today; Apple's rules were read on 12 December 2026 and change, so check them on the day. Lines marked
> **Owner decides** are choices, each with a recommendation. The steps are in
> [Submitting to the stores](submission.md); Google's page is [Google Play listing](google-play.md).

## Before this can be submitted

App Review Guideline 5.1.1(i) asks for the privacy policy in App Store Connect *and* in the app. The app has it:
For grown-ups, About writes out `iainchesworthlabs.com/snap-and-spell/privacy/` and the support page's address,
behind the grown-up gate.

One thing outside this listing:

1. **The privacy and support pages must be live.** The website publishes on the first final release
   ([Releasing](../releasing.md#the-website)).

## Names and text

| Field | Limit | Text |
| --- | --- | --- |
| Name | 30 | `ICL Snap and Spell` |
| Name under the icon | | `Snap and Spell` (set in the build) |
| Subtitle | 30 | `Shake the box, find words` |
| Promotional text | 170 | `Shake the box, find the hidden words and collect a jewel for each one. No adverts, nothing to buy, no accounts, and nothing your child does leaves the device.` |
| Keywords | 100 | `spelling,words,letters,reading,literacy,word search,early reader,puzzle,offline,learn` (entered without `phonics`, owner 2026-12-16) |

`phonics` was in the keywords from the time a grown-up could choose a phonics board in Settings. Since 2026-12-12 the
Settings do not offer it (free play was removed), and **on 2026-12-16 it was left out of the record**.

## What is entered in App Store Connect (2026-12-16)

The record is filled in and **saved, not submitted** (entered by the owner with the cleanup session in App Store
Connect). Where the live record and the rest of this page differ, the record is what was entered, and this list says so:

- Name, subtitle, promotional text, description and URLs as on this page, except the keywords (no `phonics`) and the
  description's level line, which reads "Starter (short words), Explorer (longer words)" because the letter counts went
  stale after #150 (the level rule is one table, `target_length` in `libs/core/include/sns/level.hpp`).
- Primary language English (Australia). Copyright `2026 Iain Chesworth`. Price free.
- Categories Education and Games (Word). Content rights: Yes, held. Age rating 4+ and Made for Kids, age band
  "Ages 5 and under".
- Privacy policy URL set and the App Privacy answer "Data Not Collected" saved (**not yet published**: the privacy page
  must be live first).
- App Review notes as on this page. EU trader status: the developer is shown as a non-trader and the owner says it is fine.
- **Release: manual** (the owner presses the button after approval).
- **Availability: 173 countries and regions. China mainland and Vietnam were removed** (the owner agreed on 2026-12-16):
  no security assessment, ICP filing or game licence can be supplied for them.
- Screenshots and the product page header are made by the repository ([Store screenshots](screenshots.md)); the build
  is not chosen yet, because it must be a 1.0.x build.

## Description

The description speaks to the parent and names an age. Apple reserves the words "For Kids" and "For Children" in
metadata for the Kids Category (guideline 2.3.8). It assumes the recommendation below (enter the category). If the
owner stays out, replace the first line with "A calm word game for early readers." and remove "your child" from the
promotional text.

```text
A calm word game for children aged 5 to 6.

Shake the box and the letters tumble into a new board. A few words are hiding in it. Slide a finger from letter to letter to spell one, and it turns into a jewel for the collection. Pip, a small pink jewel with a big smile, cheers along.

HOW IT PLAYS
• Each board has a few words to find, shown as empty spaces to fill
• Three levels: Starter (short words), Explorer (longer words) and Open (any real word that is not on a short block list)
• Other real words count too, as bonus words
• A hint shows where a word begins
• Found words are sorted into families such as animals, food and colours

NOTHING TO LOSE
There is no game over, no buzzer and no score that goes down. There is no clock.

FOR GROWN-UPS
Press and hold to open the parent area. There you can choose the level, the size of the board and how much help your child can ask for, see which words they have been finding, make the text larger, and turn sound and movement down.

PRIVATE BY DESIGN
• No adverts
• No purchases
• No accounts
• No analytics
• The game has no network code: what your child does stays on your device

The words to find are English.

Snap and Spell is free, open source software from Iain Chesworth Labs.
```

The description says nothing about the camera. The app has a way to read a real board with it, but it does not
yet read real boards reliably; it stays out of the listing until it does.

## What's New (first version)

`The first version.`

## URLs and other fields

| Field | Value |
| --- | --- |
| Support URL | `https://iainchesworthlabs.com/snap-and-spell/support/` |
| Marketing URL | `https://iainchesworthlabs.com/snap-and-spell/` |
| Privacy Policy URL | `https://iainchesworthlabs.com/snap-and-spell/privacy/` |
| Copyright | `2026 Iain Chesworth` — **Owner decides** the legal name; the app's own property list says "Iain Chesworth and contributors" |
| SKU | Any; `snapandspell` |
| Bundle ID | `com.iainchesworthlabs.snapandspell` |
| Primary language | **Decided 2026-12-16 by the owner: English (Australia), `en-AU`** (the record was first drafted as English (UK) on 2026-12-12). The app's own spelling ("Colours") is unaffected |
| Price | **Decided 2026-12-12 by the owner:** free |
| Sign-in required | No. No demo account |

## Category

| | Recommendation | Why |
| --- | --- | --- |
| Primary | **Education** | What a parent looks under for a spelling game, and less crowded than Games |
| Secondary | **Games** (Word) | It is a word game; the build's property list says `public.app-category.word-games` |

**Decided 2026-12-12 by the owner:** as recommended, Education primary and Games (Word) secondary.

## Kids Category

**Decided 2026-12-12 by the owner: the app enters the Kids Category, age band "Ages 5 and Under".** The rules and
how the app meets each are in [Kids Category audit](kids-category.md). The app already has no adverts, no analytics, no purchases, no
links out and sends nothing, which is most of what the category asks.

What entering it means:

- **It is hard to undo.** Apple: once customers expect it, later updates must keep meeting the Kids Category rules,
  even if the category is deselected.
- No link out of the app, no purchase and no distraction unless it is behind a parental gate. The app has no link
  or purchase today. Any link added later (the privacy page, a web site, "rate us") goes behind the gate.
- The gate is press and hold for two seconds, then a times-table question with four answers to choose from, which a
  child of five or six cannot answer (added 2026-12-12; [audit](kids-category.md)). One button
  behind it leaves the app: *Open settings*, which opens the device's own settings when the camera was refused. The
  privacy address is plain text, not a link.
- No third-party analytics or advertising, ever, in practice.
- The privacy policy is required, in the listing and in the app.
- Stricter review of the content, including every word the app can show.

What staying out means: the listing may not say "for kids" or "for children", the app does not appear in the Kids
section, and the rules above are not binding. The children's privacy laws apply either way.

### Rude words

**Decided 2026-12-12 by the owner: the block list applies at every level, Open included, and on real boards.** A word
on the block list (`data/lexicon/blocked.txt`) is never accepted as a target or a bonus word, never read aloud, saved
or rewarded, and no board the game makes spells one. The list is short and matches whole words, so the listing and
the [support page](https://iainchesworthlabs.com/snap-and-spell/support/#can-my-child-find-a-rude-word) say it cannot
promise to catch everything.

## Age rating questionnaire

Expected result: **4+**.

| Section | Question | Answer |
| --- | --- | --- |
| In-App Controls | Parental Controls | No. The gate guards the app's own settings; it does not restrict content |
| | Age Assurance | No |
| Capabilities | Unrestricted Web Access | No |
| | User-Generated Content | No |
| | Social Media | No |
| | Messaging and Chat | No |
| | Shared Location | No |
| | Advertising | No |
| Mature Themes | Profanity or Crude Humor | None. A block list of rude words applies at every level; see "Rude words" above |
| | Horror or Fear Themes | None |
| | Alcohol, Tobacco, or Drug Use or References | None |
| | Dating and Relationships | None |
| Medical or Wellness | Medical or Treatment Information; Health or Wellness Topics | None; No |
| Sexuality or Nudity | All | None |
| Violence | All, including Guns or Other Weapons | None |
| Chance-Based Activities | Gambling, Simulated Gambling, Contests, Loot Boxes | None. The dice are shaken to make a board; nothing is staked or won |

If App Store Connect offers "Made for Kids" here, that is the Kids Category choice above.

## App Privacy ("nutrition label")

*Answers to type into App Store Connect, from what the build does (2026-12-16):* "Do you or your third-party partners
collect data from this app?" **No**; the result is "Data Not Collected"; tracking **No**.

**Data Not Collected.** Tracking: **No**.

Apple counts data as collected only when it is sent off the device. The app has no network code, and its tests and
package checks hold it to that. The saved progress and the camera's picture stay on the device (the picture is not
saved at all). A device backup such as iCloud Backup may include the saved file; that is the user's backup, not
collection by the developer. The privacy manifest (`PrivacyInfo.xcprivacy`) in the build says the same: no tracking,
no tracking domains, no collected data.

## App Accessibility

App Store Connect's "App Accessibility" section (the accessibility nutrition labels) is voluntary today. What can be
declared is worked out, with the evidence and the checks still to be done on a device, in
[Accessibility](../accessibility.md#what-to-answer-in-app-store-connect). In short: **Sufficient Contrast, Dark
Interface and Differentiate Without Color Alone: yes. Reduced Motion: yes after a two-minute device check. VoiceOver and
Voice Control: after the device passes. Larger Text: no (150% at most; the owner decides on 200%). Captions and Audio
Descriptions: leave unchecked (no video).** Do not tick a box the page does not say yes to. Apple asks for each device
type the app runs on (iPhone and iPad).

## Export compliance

The app uses no encryption of its own. `ITSAppUsesNonExemptEncryption` is `false` in `Info.plist`, so App Store
Connect does not ask for each build. If it asks: **no non-exempt encryption**.

## Content rights

"Does your app contain, show, or access third-party content?" **Yes, and the rights are held**: the ENABLE word
list (public domain), the Andika, Fredoka and Noto typefaces (SIL Open Font License) and Qt (LGPL-3.0). The notices
are in the app under Licences. The art, the sounds and the mascot are the project's own.

Distributing a GPL program through the App Store has open questions that are the owner's:
[Licensing](../licensing.md#app-stores).

## EU trader status

**Owner decides.** App Store Connect asks whether you are a trader under the EU Digital Services Act, and shows a
trader's contact details publicly. A free app from a person with no commercial activity is usually declared as not
a trader; this is a legal statement, not an engineering one.

## Notes for App Review

```text
Snap and Spell needs no account and makes no network requests.

To play: tap Play, choose a board size and a level if you like, shake the box (the Shake button does it on a simulator), then slide a finger across touching letters to spell a word and tap Done.

Grown-ups area: tap For grown-ups, press and hold the button for two seconds, then answer the times-table question (for example 7 x 8 = 56). Settings, the progress dashboard, About and the licences are there.

Camera: only on the real-board set-up in the grown-ups area, to read the letters of a physical letter-dice game. The picture is processed on the device and not saved or sent. If the camera does not read the board, the letters can be typed in instead, so no physical game is needed to review the app.

The app is open source: https://github.com/iainchesworthlabs/snapandspell
```

## Screenshots

[Store screenshots](screenshots.md) says how to make them and where they land.
