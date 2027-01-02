<p align="center">
  <img src="store/en-US/feature.png" alt="ProgressBar: one bar, 100 ways to fill it" width="720">
</p>

<h1 align="center">ProgressBar</h1>

<p align="center">
  One bar, 100 ways to fill it. A small puzzle game for Android and iPhone, played with the whole phone.
</p>

<p align="center">
  <a href="https://play.google.com/store/apps/details?id=com.bastlast.progressbar"><img src="https://play.google.com/intl/en_us/badges/static/images/badges/en_badge_web_generic.png" alt="Get it on Google Play" height="60" align="middle"></a>
  <a href="https://apps.apple.com/app/id6853058383"><img src="https://developer.apple.com/assets/elements/badges/download-on-the-app-store.svg" alt="Download on the App Store" height="40" align="middle"></a>
  <a href="https://apps.obtainium.imranr.dev/redirect?r=obtainium://app/%7B%22id%22%3A%22com.bastlast.progressbar%22%2C%22url%22%3A%22https%3A%2F%2Fgithub.com%2FBastLast%2FProgressBar%22%2C%22author%22%3A%22BastLast%22%2C%22name%22%3A%22ProgressBar%22%2C%22additionalSettings%22%3A%22%7B%5C%22apkFilterRegEx%5C%22%3A%20%5C%22-foss%5C%5C%5C%5C.apk%24%5C%22%7D%22%7D"><img src="https://raw.githubusercontent.com/ImranR98/Obtainium/main/assets/graphics/badge_obtainium.png" alt="Get it on Obtainium" height="60" align="middle"></a>
</p>

<p align="center">
  <a href="https://progressbar.bastlast.com"><b>progressbar.bastlast.com</b></a> ·
  <a href="https://bastlast.itch.io/progressbar"><b>itch.io</b></a>
</p>

<p align="center">
  <a href="https://github.com/BastLast/ProgressBar/actions/workflows/ci.yml"><img src="https://github.com/BastLast/ProgressBar/actions/workflows/ci.yml/badge.svg?branch=master" alt="CI"></a>
  <a href="https://github.com/BastLast/ProgressBar/releases/latest"><img src="https://img.shields.io/github/v/release/BastLast/ProgressBar" alt="Latest release"></a>
</p>

<p align="center">
  <img src="store/en-US/screenshot-1.png" alt="Fill the bar" width="32%">
  <img src="store/en-US/screenshot-4.png" alt="Your phone is the controller" width="32%">
  <img src="store/en-US/screenshot-6.png" alt="Speedrun and HARDCORE" width="32%">
</p>

Press, of course. But also shake, tilt, turn over, plug in, knock… or do nothing at all. Nobody tells you how.

- **100 levels**, each with an idea of its own, and hints when you are stuck
- A **speedrun** of them all once the game is finished, with a world ranking
- A **HARDCORE** mode: the same 100 levels, each with one cruel rule, for the fewest broken bars
- A **workshop** to make levels of your own, play them in a row and share them with a code
- 14 languages, three looks, sounds made for the game
- No account, no ad network, no permission to grant. Nothing is sent unless you turn on Google Play Games or Game Center, share a level or type a code ([what is sent](PRIVACY.md#english))
- A level whose sensor is missing on your phone is skipped

Started in 2019 to learn Kotlin, finished seven years later.

> [!WARNING]
> The code, the tests and the notes for the stores give every solution away.

## Which APK

Each [release](https://github.com/BastLast/ProgressBar/releases/latest) has two, with the same levels. [Obtainium](https://github.com/ImranR98/Obtainium) keeps either up to date, straight from here:

| | `-play.apk` | `-foss.apk` |
|---|---|---|
| Google | Play Games: achievements and world ranking | Nothing of Google; achievements inside the game, no ranking, and no codes to swap levels yet |
| Signed by | Google, as on Google Play | BastLast |
| Obtainium | [Add the Play version](https://apps.obtainium.imranr.dev/redirect?r=obtainium://app/%7B%22id%22%3A%22com.bastlast.progressbar%22%2C%22url%22%3A%22https%3A%2F%2Fgithub.com%2FBastLast%2FProgressBar%22%2C%22author%22%3A%22BastLast%22%2C%22name%22%3A%22ProgressBar%22%2C%22additionalSettings%22%3A%22%7B%5C%22apkFilterRegEx%5C%22%3A%20%5C%22%5E%28%3F%21.%2A-foss%29.%2A%5C%5C%5C%5C.apk%24%5C%22%7D%22%7D) | [Add the FOSS version](https://apps.obtainium.imranr.dev/redirect?r=obtainium://app/%7B%22id%22%3A%22com.bastlast.progressbar%22%2C%22url%22%3A%22https%3A%2F%2Fgithub.com%2FBastLast%2FProgressBar%22%2C%22author%22%3A%22BastLast%22%2C%22name%22%3A%22ProgressBar%22%2C%22additionalSettings%22%3A%22%7B%5C%22apkFilterRegEx%5C%22%3A%20%5C%22-foss%5C%5C%5C%5C.apk%24%5C%22%7D%22%7D) |

To check one with [AppVerifier](https://github.com/soupslurpr/AppVerifier), the package is `com.bastlast.progressbar` and the SHA-256 of its certificate:

```text
play  AC:6D:50:E1:74:86:FA:E3:BB:C6:D9:AA:FC:D0:0B:09:06:6B:84:49:AE:D8:19:A3:2E:BC:9E:6C:FB:10:1F:7C
foss  3B:E9:20:81:D3:8F:DD:FC:B9:E9:0D:F1:1F:A8:51:8F:F1:57:5A:C0:1B:9A:BC:FE:80:44:0A:B8:F0:AB:F8:99
```

F-Droid builds the FOSS version by itself and signs it with its own key. Android does not update a game with one signed by another key: going from one version to another takes an uninstall, which erases the progress.

## What is where

| Folder | What it holds |
|---|---|
| [`app/`](app) | The Android game, in Kotlin |
| [`ios/`](ios) | The iPhone and iPad game, in Swift and UIKit, with [its own README](ios/README.md) |
| [`sound/`](sound) | The sounds of both games, and [when each is heard](sound/README.md) |
| [`store/`](store) | The listings of both stores, their images and the [achievements](store/succes/README.md); `store/fdroid` makes [`fastlane/`](fastlane/metadata/android), the listing F-Droid reads, out of them |
| [`scripts/`](scripts) | Players that move an emulator for the levels with sensors |

The texts of both games are those of `app/src/main/res/values*`: `python3 ios/scripts/strings.py` turns them into those of the iPhone. Those of the workshop go the other way: `python3 scripts/workshop-texts.py` brings them from `ios/scripts/texts.json`.

## Build and test

Android needs JDK 17 and the Android SDK 36:

```bash
./gradlew assemblePlayDebug
```

The game comes in two variants, `play` and `fdroid`. What only one of them has is in its folder: `app/src/play` holds all that is Google's (Play Games, the world ranking, the stars), `app/src/fdroid` the list of achievements inside the game. Both answer to the same small interface, `Shop`. `scripts/check-fdroid.sh` checks that nothing of Google is left in the second.

```bash
./gradlew connectedPlayDebugAndroidTest
```

The levels with sensors are played on an emulator with a “Google APIs” image:

```bash
./gradlew installPlayDebug && scripts/play-sensors.sh emulator-5554
```

`play-sensors.sh` has the levels won by one move, `play-sensors-*.sh` those that take more. The tests of Android and iPhone are sorted by the way a level is won: pressing, timing, dragging, strokes, or the phone itself.

On its very first launch, Android covers the game with a “Full screen” bubble: dismiss it before running the tests.

For the iPhone game, open `ios/ProgressBar.xcodeproj` in Xcode.

Every push runs all of it on GitHub ([CI](.github/workflows/ci.yml)): the tests of Android on four emulators, the levels with sensors, the tests of the iPhone, the texts, the listings, and the builds players get, that of F-Droid included.

## Release

1. The version, the same for both games: `versionName` in `app/build.gradle` and `MARKETING_VERSION` in the Xcode project. Each has its own build number, `versionCode` and `CURRENT_PROJECT_VERSION`, which goes up every time.
2. What is new: `CHANGELOG.md`, which TestFlight and GitHub show, `store/*/nouveautes.txt` for Google Play and `store/appstore/*/whatsnew.txt` for the App Store. `python3 scripts/release.py check` tells what is missing. Then `python3 store/fdroid/make.py` carries it over to F-Droid, which builds the game by itself from each tag `v*`.
3. Merge into `master`, which sends nothing by itself.
4. Make the tag on GitHub, from `master`: that is the release. The CI runs once more, each store waits for an approval, then the game goes there and [its release](https://github.com/BastLast/ProgressBar/releases) gets its notes and both APKs, which go to [itch.io](https://bastlast.itch.io/progressbar) too ([how](.github/workflows/release.yml)).

| Tag | Sends |
|---|---|
| `v2.5.0` | Android to Google Play, for everyone; the iPhone build to TestFlight as well, if it is new |
| `ios-v2.5.0-26` | This iPhone build alone, to TestFlight; the App Store is then up to App Store Connect |

A tag that is not the version in the code, or not on `master`, is refused, and the keys of the stores open to these tags only. Started by hand on one of them, the workflow builds, signs and asks both stores whether they would let it in, without sending.

The keys are secrets of the two environments of the repository, `google-play` and `app-store`, set by `scripts/set-release-secrets.sh`; that of itch.io, `BUTLER_API_KEY`, by `gh secret set BUTLER_API_KEY --env google-play`. They never go into the repository.

## The workshop

Where players make levels of their own, and swap them for codes. On both games it has the same parts, under the same names: `Recipe` (the format, for ever), `Machine` (what makes it live), `Words`, `Shelf`, `Templates`, then the screens.

- A level made on one has to be won on the other: any change to `Recipe` or `Machine` is made twice. The hundred levels made again in `ios/ProgressBarTests/Remakes` are played by both, and `./gradlew testPlayDebugUnitTest` compares the names of the two formats.
- On Android, all that is not a screen is plain Kotlin, without Android, and tested without a phone.
- The game of Google Play asks [the server](https://levels.bastlast.com) itself. That of F-Droid may not use the internet: it goes through the browser, by a page [still to be made](app/src/fdroid/SHARING.md). Until then it has no codes.

## Add a level

A good level is understood by trying, takes less than ten seconds once understood, and looks like no other.

1. A class in `levels/`, named after its idea, which extends `Level`, `SensorLevel` or `SwipeLevel`. `filled` fills the bar, 100 wins, `fail()` empties it with a shake.
2. What goes under the bar: a layout (`controls`), a symbol (`sign`), or a drawing (`Scene`), described for screen readers in `scenes.xml`.
3. Its line in `AndroidManifest.xml`, its line in `Levels.kt`, where it is to be played: the next free id, the class and its clues. The id is for ever: the save, `hints_<id>` and `scene<id>` go by it, and it is not the number the player sees. And, if it cannot do without them, its sensors in `NEEDED_SENSORS`.
4. Two clues, `hints_<id>` in `hints.xml`, in each language: where to look, then what to do. Then `python3 ios/scripts/strings.py`.
5. No colour of its own: `?attr/fill`, `?attr/ink`, `?attr/ground`… are painted by each look and each level.
6. The same level on iPhone, and tests on both sides, in the file of the way it is won: one that wins, one that makes the most likely mistake.

## Licence

Copyright © 2019-2026 BastLast. ProgressBar is free software: you can redistribute it and/or modify it under the terms of the [GNU General Public License](LICENSE), version 3 or, at your option, any later version. This holds for everything here unless stated otherwise.

- The font is [Inter](https://github.com/rsms/inter), copyright The Inter Project Authors, under the [SIL Open Font License 1.1](app/src/main/inter-OFL.txt).
- The sounds are made by [`sound/make.py`](sound/make.py), and nothing in them is recorded or downloaded, but for the purr of the cat (`level_97_purr_*.wav`): it comes from [Cat purr & meow](https://opengameart.org/content/cat-purr-meow), in the public domain under [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/).

## Thanks

By the maker of [Crownicles](https://crownicles.com/en/), a medieval adventure game. Privacy: [PRIVACY.md](PRIVACY.md). Help: [SUPPORT.md](SUPPORT.md).
