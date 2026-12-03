# White Tally

A daily puzzle: swap tiles numbered 2, 3 and 4; a group vanishes only when its size equals its number.

Play: https://play.white-tally.steefbeest.nl

## iOS

TestFlight builds come from the separate `ios-release` repository (`apps/white-tally`): Godot exports the Xcode project
on Linux, a Mac archives, signs and uploads it. The preset is `iOS` in `export_presets.cfg`; bundle id
`nl.steefbeest.whitetally`.

Regenerate the app icons after a change to `icon.svg`:

```bash
godot --headless --path . -s res://tools/ios_icons.gd
```

## Android

Play builds come from the same `ios-release` repository (Android route, `apps/white-tally`): Godot exports an
unsigned AAB with the preset `Android`, package `nl.steefbeest.whitetally`; the release job fills in version name and
code and signs outside this repository. No permissions: the game uses no network.

Android test app: CI builds `nl.steefbeest.whitetally.debug`, label `White Tally test`, as the artifact `android-debug`;
from `develop` it is downloadable at https://play.white-tally.steefbeest.nl/android.apk. It installs next to the Play
app; its local progress stays its own.

Regenerate the launcher icons after a change to `icon.svg`:

```bash
godot --headless --path . -s res://tools/android_icons.gd
```
