# App Store listing

> **Draft for the owner's review.** Nothing has been filed or submitted. Facts about the app are what the code does
> today; Apple's rules were read on 12 December 2026, and the Kids, screenshot and SDK rules again on 24 December 2026.
> They change, so check them on the day. Lines marked
> **Owner decides** are choices, each with a recommendation. The steps are in
> [Submitting to the stores](submission.md); Google's page is [Google Play listing](google-play.md).

## Before this can be submitted

App Review Guideline 5.1.1(i) asks for the privacy policy in App Store Connect *and* in the app. The app has it:
For grown-ups, About writes out `iainchesworthlabs.com/snap-and-spell/privacy/` and the support page's address,
behind the grown-up gate.

The privacy and support pages are live since 2026-12-24.

## Names and text

| Field | Limit | Text |
| --- | --- | --- |
| Name | 30 | `Snap and Spell` (it was `ICL Snap and Spell` until 2026-12-24; App Store Connect accepted the short name) |
| Name under the icon | | `Snap and Spell` (set in the build) |
| Subtitle | 30 | `Shake the box, find words` |
| Promotional text | 170 | `Shake the box, find the hidden words and collect a jewel for each one. No adverts, no purchases, no accounts. Your child's data stays on the device.` |
| Keywords | 100 | `spelling,words,letters,reading,literacy,word search,early reader,puzzle,offline,learn` (entered without `phonics`, owner 2026-12-16) |

`phonics` was in the keywords from the time a grown-up could choose a phonics board in Settings. Since 2026-12-12 the
Settings do not offer it (free play was removed), and **on 2026-12-16 it was left out of the record**.

## What is entered in App Store Connect (checked 2026-12-24)

The record is **saved, not submitted**. It was filled in on 2026-12-16 and read back in full on 2026-12-24.
The build and the pictures were added on 2026-12-25:

- Name, subtitle, promotional text, description, keywords, URLs and App Review notes as on this page.
- Primary language English (Australia). Copyright `2026 Iain Chesworth`. Price free. Sign-in not required; the review
  contact is filled in.
- Categories Education and Games (Word). Content rights: Yes, held. Age rating 4+, Made for Kids, age band
  "Ages 5 and under"; every questionnaire answer matches [the table below](#age-rating-questionnaire).
- Privacy policy URL set, and "Data Not Collected" **published on 2026-12-25** with the owner's approval.
- EU trader status: non-trader (the owner says it is fine).
- **Release: manual** (the owner presses the button after approval). On 2026-12-24 the record was found set to
  automatic and was put back to manual.
- **Availability: 173 countries and regions. China mainland and Vietnam were removed** (the owner agreed on 2026-12-16):
  no security assessment, ICP filing or game licence can be supplied for them.
- Not offered on Apple silicon Macs or Apple Vision Pro (turned off on 2026-12-24): the app has not been tried on
  either. Turn each box on in Pricing and Availability after a test.
- Build 43, version 1.0.0, made from commit `933d059`. Apple accepted it with no errors and one warning: from April
  2027 an upload must be built with the iOS 27 SDK (Xcode 27).
- Seven screenshots each for iPhone (medium display) and iPad 13", and the product page header, all made from the same
  commit ([Store screenshots](screenshots.md)).

Still to do before "Add for Review":

1. **Device check.** Try build 43 from TestFlight on an iPhone and an iPad, and compare the screens with the pictures.
2. **Accessibility.** Nothing is entered. It is voluntary ([App Accessibility](#app-accessibility)).

## Description

The description speaks to the parent and names an age. Apple reserves the words "For Kids" and "For Children" in
metadata for the Kids Category (guideline 2.3.8). It assumes the recommendation below (enter the category). If the
owner stays out, replace the first line with "A calm word game for early readers." and remove "your child" from the
promotional text.

```text
A calm word game for children aged 5 to 6.

Shake the box and the letters fall to make a new board. The board hides a few words. Slide a finger from letter to letter to spell a word. Each hidden word becomes a jewel for the collection. Pip, a small pink jewel with a big smile, tells your child what to do. Pip speaks each sentence aloud, for children who cannot read yet.

HOW TO PLAY
• Each board has a few words to find, with an empty space for each word
• There are three levels: Starter has short words, Explorer has longer words, and Open accepts each real word that is not on the block list
• Other real words are bonus words
• A hint shows where a word starts
• The game puts the words into families, such as animals, food and colours
• The game keeps an unfinished board until your child plays again

NOTHING TO LOSE
The game never tells your child that they lost. There is no score and no clock.

FOR GROWN-UPS
Press and hold the button, then answer a question to open the parent area. There you can:
• choose the level, the size of the board and the quantity of help
• see the words that your child found
• get ideas for things to do together
• make the text larger
• decrease the sound and the movement

PRIVATE
• No adverts
• No purchases
• No accounts
• No analytics
• The game has no network code. Your child's data stays on your device.

The words to find are English.

Snap and Spell is free, open source software from Iain Chesworth Labs.
```

The description says nothing about the camera. The app has a way to read a real board with it, but it does not
yet read real boards reliably; it stays out of the listing until it does.

## What's New (first version)

`This is the first version.` (App Store Connect does not ask for this text for version 1.0.)

## URLs and other fields

| Field | Value |
| --- | --- |
| Support URL | `https://iainchesworthlabs.com/snap-and-spell/support/` |
| Marketing URL | `https://iainchesworthlabs.com/snap-and-spell/` |
| Privacy Policy URL | `https://iainchesworthlabs.com/snap-and-spell/privacy/` |
| Copyright | `2026 Iain Chesworth` — **Owner decides** the legal name; the app's own property list says "Iain Chesworth and contributors" |
| SKU | `com.iainchesworthlabs.snapandspell` (as entered; it cannot be changed) |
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
or rewarded, and no board the game makes spells one. The list has about 600 words and matches whole words, so the listing and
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
Voice Control: after the device passes. Larger Text: after a device check at the 200% size. Captions and Audio
Descriptions: leave unchecked (no video).** Do not tick a box the page does not say yes to. Apple asks for each device
type the app runs on (iPhone and iPad).

## Export compliance

The app uses no encryption of its own. `ITSAppUsesNonExemptEncryption` is `false` in `Info.plist`, so App Store
Connect does not ask for each build. If it asks: **no non-exempt encryption**.

## Content rights

"Does your app contain, show, or access third-party content?" **Yes, and the rights are held**: the ENABLE word
list (public domain), the Andika, Fredoka and Noto typefaces (SIL Open Font License) and Qt (LGPL-3.0). The notices
are in the app under Licences. The art, the sounds and the mascot are the project's own.

The owner checked the GPL and Qt for the App Store on 2026-12-24: [Licensing](../licensing.md#app-stores).

## EU trader status

**Owner decides.** App Store Connect asks whether you are a trader under the EU Digital Services Act, and shows a
trader's contact details publicly. A free app from a person with no commercial activity is usually declared as not
a trader; this is a legal statement, not an engineering one.

## Notes for App Review

```text
Snap and Spell does not use an account and makes no network requests.

To play:
1. Tap Play.
2. Choose a board size and a level.
3. Shake the device or tap the Shake button. On a simulator, use the button.
4. Slide a finger across letters that touch to spell a word.
5. Tap Done.

To open the parent area:
1. Tap For grown-ups.
2. Press and hold the button for two seconds.
3. Answer the times-table question (for example, 7 x 8 = 56).
The parent area has the settings, the progress dashboard, the About page and the licences.

Camera: the app uses the camera only on the screen that sets up a real board, in the parent area. It reads the letters of a physical letter-dice game. The app processes the picture on the device, and does not save it or send it. If the camera does not read the board, you can type in the letters. You do not need a physical game to review the app.

Open settings button: this is the only button that leaves the app. It shows on the camera screen, after the parental gate, when camera access is refused. It opens the page of this app in the Settings app.

Pip speaks with the voice of the device. The app does not send the text anywhere.

The app is open source: https://github.com/iainchesworthlabs/snapandspell
```

## Screenshots

[Store screenshots](screenshots.md) says how to make them and where they land.
