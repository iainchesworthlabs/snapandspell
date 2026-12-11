# App Store listing

> **Draft for the owner's review.** Nothing has been filed or submitted. Facts about the app are what the code does
> today; Apple's rules were read on 12 December 2026 and change, so check them on the day. Lines marked
> **Owner decides** are choices, each with a recommendation. The steps are in
> [Submitting to the stores](submission.md); Google's page is [Google Play listing](google-play.md).

## Before this can be submitted

Two things in the app itself, not in this listing:

1. **A privacy policy link inside the app.** App Review Guideline 5.1.1(i) asks for it in App Store Connect *and*
   in the app. For grown-ups, About describes what is kept but gives no address of the policy. It needs
   `iainchesworthlabs.com/snap-and-spell/privacy/` on that screen, which is behind the grown-up gate.
2. **The privacy and support pages must be live.** The website publishes on the first final release
   ([Releasing](../releasing.md#the-website)).

## Names and text

| Field | Limit | Text |
| --- | --- | --- |
| Name | 30 | `ICL Snap and Spell` |
| Name under the icon | | `Snap and Spell` (set in the build) |
| Subtitle | 30 | `Shake the box, find words` |
| Promotional text | 170 | `Shake the box, find the hidden words and collect a jewel for each one. No adverts, nothing to buy, no accounts, and nothing your child does leaves the device.` |
| Keywords | 100 | `spelling,words,letters,reading,literacy,word search,early reader,puzzle,offline,phonics,learn` |

`phonics` is in the keywords because a grown-up can choose a phonics board in Settings. **Check that on the
TestFlight build** (Settings, Board): if the build says the phonics data is not in it, remove the word.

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
• Three levels: Starter (three-letter words), Explorer (four and five letters) and Open (any word in the dictionary)
• Other real words count too, as bonus words
• A hint shows where a word begins
• Found words are sorted into families such as animals, food and colours

NOTHING TO LOSE
There is no game over, no buzzer and no score that goes down. There is no clock unless you switch one on.

FOR GROWN-UPS
Press and hold to open the parent area. There you can choose the level, the size of the board and how much help your child can ask for, see which words and sounds they have been finding, make the text larger, and turn sound and movement down.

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
| Primary language | **Owner decides.** English (UK) recommended: the interface's wording is British ("Colours") |
| Price | **Owner decides.** Free is assumed everywhere here |
| Sign-in required | No. No demo account |

## Category

| | Recommendation | Why |
| --- | --- | --- |
| Primary | **Education** | What a parent looks under for a spelling game, and less crowded than Games |
| Secondary | **Games** (Word) | It is a word game; the build's property list says `public.app-category.word-games` |

**Owner decides.** Swapping the two is reasonable.

## Kids Category

**Owner decides. Recommendation: enter it, age band "Ages 5 and Under"**, once the privacy link is in the app and
the question about rude words below is settled. The app already has no adverts, no analytics, no purchases, no
links out and sends nothing, which is most of what the category asks.

What entering it means:

- **It is hard to undo.** Apple: once customers expect it, later updates must keep meeting the Kids Category rules,
  even if the category is deselected.
- No link out of the app, no purchase and no distraction unless it is behind a parental gate. The app has no link
  or purchase today. Any link added later (the privacy page, a web site, "rate us") goes behind the gate.
- The gate today is press and hold for two seconds. A five-year-old can do that. Apple's reviewers expect a gate a
  young child cannot pass, such as a sum or an instruction to read, **if** it guards a link or a purchase. If the
  privacy address is shown as plain text, nothing needs the gate; if it is a tappable link, expect to strengthen it.
- No third-party analytics or advertising, ever, in practice.
- The privacy policy is required, in the listing and in the app.
- Stricter review of the content, including every word the app can show.

What staying out means: the listing may not say "for kids" or "for children", the app does not appear in the Kids
section, and the rules above are not binding. The children's privacy laws apply either way.

### Rude words (settle before submitting)

At **Starter** (the default) and **Explorer**, no board contains a word on the block list
(`data/lexicon/blocked.txt`) and none is accepted. At **Open**, and on a real board, any word in the 172,823-word
dictionary is accepted, shown and can be read aloud, including rude ones. The
[support page](https://iainchesworthlabs.com/snap-and-spell/support/#can-my-child-find-a-rude-word) says so. A reviewer of a Kids app could refuse it for
this. **Owner decides** (it changes the game's behaviour): recommendation, apply the block list at Open and on real
boards too.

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
| Mature Themes | Profanity or Crude Humor | None. The app never offers a rude word; see "Rude words" above. **Owner decides** whether to answer this before or after that change |
| | Horror or Fear Themes | None |
| | Alcohol, Tobacco, or Drug Use or References | None |
| | Dating and Relationships | None |
| Medical or Wellness | Medical or Treatment Information; Health or Wellness Topics | None; No |
| Sexuality or Nudity | All | None |
| Violence | All, including Guns or Other Weapons | None |
| Chance-Based Activities | Gambling, Simulated Gambling, Contests, Loot Boxes | None. The dice are shaken to make a board; nothing is staked or won |

If App Store Connect offers "Made for Kids" here, that is the Kids Category choice above.

## App Privacy ("nutrition label")

**Data Not Collected.** Tracking: **No**.

Apple counts data as collected only when it is sent off the device. The app has no network code, and its tests and
package checks hold it to that. The saved progress and the camera's picture stay on the device (the picture is not
saved at all). A device backup such as iCloud Backup may include the saved file; that is the user's backup, not
collection by the developer. The privacy manifest (`PrivacyInfo.xcprivacy`) in the build says the same: no tracking,
no tracking domains, no collected data.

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

To play: tap Play on my own, shake the box, then slide a finger across touching letters to spell a word.

Parent area: tap For grown-ups, then press and hold the button for two seconds. Settings, the progress dashboard, About and the licences are there.

Camera: only on the "Set up a real board" screen in the parent area, to read the letters of a physical letter-dice game. The picture is processed on the device and not saved. If the camera does not read the board, the letters can be typed in instead, so no physical game is needed to review the app.

The app is open source: https://github.com/iainchesworthlabs/snapandspell
```

## Screenshots

[Store screenshots](screenshots.md) says how to make them and where they land.
