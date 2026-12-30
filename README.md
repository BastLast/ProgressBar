<p align="center">
  <img src="store/en-US/feature.png" alt="ProgressBar: one bar, 100 ways to fill it" width="720">
</p>

<h1 align="center">ProgressBar</h1>

<p align="center">
  One bar, 100 ways to fill it. A small puzzle game for Android and iPhone, played with the whole phone.
</p>

<p align="center">
  <a href="https://play.google.com/store/apps/details?id=com.bastlast.progressbar"><b>Google Play</b></a> ·
  <a href="https://apps.apple.com/app/id6853058383"><b>App Store</b></a> ·
  <a href="https://progressbar.bastlast.com"><b>progressbar.bastlast.com</b></a>
</p>

<p align="center">
  <a href="https://github.com/BastLast/ProgressBar/actions/workflows/ci.yml"><img src="https://github.com/BastLast/ProgressBar/actions/workflows/ci.yml/badge.svg?branch=master" alt="CI"></a>
  <a href="https://github.com/BastLast/ProgressBar/releases/latest"><img src="https://img.shields.io/github/v/release/BastLast/ProgressBar" alt="Latest release"></a>
</p>

<p align="center">
  <img src="store/en-US/screenshot-2.png" alt="A level to shake" width="32%">
  <img src="store/en-US/screenshot-6.png" alt="A cat to negotiate with" width="32%">
  <img src="store/en-US/screenshot-7.png" alt="A basket to score" width="32%">
</p>

Press, of course. But also shake, tilt, turn over, plug in, knock… or do nothing at all. Nobody tells you how.

- **100 levels**, each with an idea of its own, and hints when you are stuck
- A **speedrun** of them all once the game is finished, with a world ranking
- 14 languages, three looks, sounds made for the game
- No account, no ad network, no permission to grant. Nothing is sent unless you turn on Google Play Games or Game Center
- A level whose sensor is missing on your phone is skipped

Started in 2019 to learn Kotlin, finished seven years later.

> [!WARNING]
> The code, the tests and the notes for the stores give every solution away.

## What is where

| Folder | What it holds |
|---|---|
| [`app/`](app) | The Android game, in Kotlin |
| [`ios/`](ios) | The iPhone and iPad game, in Swift and UIKit, with [its own README](ios/README.md) |
| [`sound/`](sound) | The sounds of both games, and [when each is heard](sound/README.md) |
| [`store/`](store) | The listings of both stores, their images and the [achievements](store/succes/README.md); `store/fdroid` makes [`fastlane/`](fastlane/metadata/android), the listing F-Droid reads, out of them |
| [`scripts/`](scripts) | Players that move an emulator for the levels with sensors |

The texts of both games are those of `app/src/main/res/values*`: `python3 ios/scripts/strings.py` turns them into those of the iPhone.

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

On its very first launch, Android covers the game with a “Full screen” bubble: dismiss it before running the tests.

For the iPhone game, open `ios/ProgressBar.xcodeproj` in Xcode.

Every push runs all of it on GitHub ([CI](.github/workflows/ci.yml)): the 234 tests of Android on four emulators, the levels with sensors, the tests of the iPhone, the texts, the listings, and the builds players get, that of F-Droid included.

## Release

1. The version, the same for both games: `versionName` in `app/build.gradle` and `MARKETING_VERSION` in the Xcode project. Each has its own build number, `versionCode` and `CURRENT_PROJECT_VERSION`, which goes up every time.
2. What is new: `CHANGELOG.md`, which TestFlight and GitHub show, `store/*/nouveautes.txt` for Google Play and `store/appstore/*/whatsnew.txt` for the App Store. `python3 scripts/release.py check` tells what is missing. Then `python3 store/fdroid/make.py` carries it over to F-Droid, which builds the game by itself from each tag `v*`.
3. Merge into `master`. Once the CI is green, the version that has no tag yet waits for an approval on GitHub, then goes to its store, and gets its tag and [its release](https://github.com/BastLast/ProgressBar/releases) ([how](.github/workflows/release.yml)).

| New | Goes to | Tag |
|---|---|---|
| Android version | Google Play, for everyone | `v2.4.0` |
| iPhone version or build | TestFlight, then the App Store after a second approval | `ios-v2.4.0-12` |

On iPhone, try the build on TestFlight before the second approval: it sends the build to Apple for review, with the texts of `store/appstore`. Leave it out for a build that is only for the testers. Once Apple says yes, release the version by hand in App Store Connect. If Apple refuses it, or is still busy with another version, settle that there and run the job “App Store” again. New pictures, a new name or subtitle are changed there too.

No tag is made by hand. A push without a new version sends nothing. Started by hand, the workflow builds, signs and asks both stores whether they would let it in, without sending.

The keys are secrets of the two environments of the repository, `google-play` and `app-store`, set by `scripts/set-release-secrets.sh`. They never go into the repository.

## Add a level

A good level is understood by trying, takes less than ten seconds once understood, and looks like no other.

1. A class `LevelN` in `levels/`, which extends `Level`, `SensorLevel` or `SwipeLevel`. `N` is the number it is born with and keeps for ever, wherever it is played: the save goes by it. `filled` fills the bar, 100 wins, `fail()` empties it with a shake.
2. What goes under the bar: a layout (`controls`), a symbol (`sign`), or a drawing (`Scene`), described for screen readers in `scenes.xml`.
3. Its line in `AndroidManifest.xml`, its place in `LEVELS` and, if it cannot do without them, its sensors in `NEEDED_SENSORS`.
4. Two clues in `hints.xml`, in each language.
5. No colour of its own: `?attr/fill`, `?attr/ink`, `?attr/ground`… are painted by each look and each level.
6. The same level on iPhone, and tests on both sides: one that wins, one that makes the most likely mistake.

## Licence

Copyright © 2019-2026 BastLast. ProgressBar is free software: you can redistribute it and/or modify it under the terms of the [GNU General Public License](LICENSE), version 3 or, at your option, any later version. This holds for everything here unless stated otherwise.

- The font is [Inter](https://github.com/rsms/inter), copyright The Inter Project Authors, under the [SIL Open Font License 1.1](app/src/main/inter-OFL.txt).
- The sounds are made by [`sound/make.py`](sound/make.py), and nothing in them is recorded or downloaded.

## Thanks

By the maker of [Crownicles](https://crownicles.com/en/), a medieval adventure game. Privacy: [PRIVACY.md](PRIVACY.md). Help: [SUPPORT.md](SUPPORT.md).
