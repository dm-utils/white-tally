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
