# Store screenshots

The pictures for the App Store and Google Play listings are taken from the application's own screens, drawn
by the offscreen platform. They are generated, not committed.

## Taking them

With a build of the window (`SNS_BUILD_APP=ON`) and Python with Pillow (`pip install pillow`):

```sh
cmake --build --preset <preset> --target sns_store_screenshots
```

They are written to `build/<preset>/store-screenshots/<set>/`, seven PNG files a set, without an alpha
channel. `tools/store/screenshots.py` fails if a picture is not at its set's size.

## The sets

| Directory | Store slot | Pixels (portrait) | Required |
| --- | --- | --- | --- |
| `iphone-6.9` | iPhone with Dynamic Island, large display | 1320 x 2868 | No: if it is left out, App Store Connect scales another size |
| `iphone-6.3` | iPhone with Dynamic Island, medium display | 1206 x 2622 | Yes |
| `ipad-13` | iPad 13" display | 2064 x 2752 | Yes, the app runs on iPad |
| `play-phone` | Google Play, phone | 1080 x 1920 | Yes, at least 2 (at most 8) |
| `play-tablet` | Google Play, 7-inch and 10-inch tablet (the same files in both) | 1440 x 2560 | At least 4 for large screens |

Sizes read on 2026-12-12:

- Apple, [Screenshot specifications](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications):
  1 to 10 a device size, PNG or JPEG, no alpha channel.
- Google, [Add preview assets](https://support.google.com/googleplay/android-developer/answer/9866151):
  phone screenshots 2 to 8, PNG or JPEG up to 8 MB, each side 320 to 3,840 px; large screens at least 4,
  each side 1,080 to 7,680 px; 16:9 or 9:16.

Apple's page also lists an iPhone Duo size, required from April 2027 for an app built with the iOS 27.1 SDK or
later. This script does not make it.

## The pictures

| File | Screen | Suggested caption or alt text |
| --- | --- | --- |
| `1-tracing.png` | A word being traced across the letters | Slide a finger across the letters to spell a word. |
| `2-word-found.png` | The moment a word is found | Each hidden word found becomes a jewel. |
| `3-help.png` | Help, showing where a word starts | Stuck? Pip gives a clue. |
| `4-board-cleared.png` | The board cleared | All the words found. |
| `5-my-jewels.png` | The collection | A collection of jewels to fill. |
| `6-home.png` | Home | Pip is ready to play. |
| `7-grown-ups.png` | The dashboard in the grown-ups area | Grown-ups can see the words their child has found. |

Upload them in this order: the first ones are what a shopper sees, and they are the playing. Home comes late
because its "Play with a real board" card would make the camera the story.

The words in `5-my-jewels.png` and `7-grown-ups.png` are made-up play from the test data, not a child's.

The screens are `apps/app/ui-tests/store_screens.qml`. They are plain: no caption band and no device frame.
The pictures have no status bar, and they are drawn on a computer, not on a device, so compare them with the
app on an iPhone and an iPad before the first submission.

## The product page header

App Store Connect takes one header picture for the product page and the search results, 3840 x 1646 or
5244 x 2950 pixels. `sns_store_screenshots` makes both, `header-3840x1646/header.png` and
`header-5244x2950/header.png` (RGB, no alpha), from `apps/app/ui-tests/store_header.qml`: Pip, the box and a few loose
dice on the water, no device and no text (so nothing to translate). The page crops it differently for each place it
is shown, so Pip and the box stand in the middle half of the width and the dice are only company at the sides. The
camera is not in it. Drawn on a computer like the screenshots, and not looked at on a device.
