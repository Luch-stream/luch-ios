# Luch for iPhone and iPad

[Luch](https://luch-stream.github.io/) as an app for iPhone and iPad. It is not in the App Store yet; until then it is
built from here.

- **receiver**: announces itself as `_luch._tcp`, decodes with VideoToolbox, plays Opus or raw PCM, lays itself out
  for wide screens and foldables (a split view on iPad, the two halves on either side of a fold);
- the receiver drives the sender: the hand in the stream's toolbar turns control on; then fingers are multitouch, the
  Apple Pencil a pen (pressure, tilt, roll on the Pencil Pro, hover height on iPad Pro M2 and later, squeeze and
  double-tap), a hardware keyboard, a mouse or trackpad and gamepads go to the sender;
- the receiver pairs as the Mac's does (a TLS port, the code shown in a card, sealed media, Allow and Deny);
- **sender**: a broadcast extension (ReplayKit) sends the screen to a Luch receiver; the codec is chosen by scoring
  both sides, and the extension stays inside its memory cap (1280 wide, 30 fps);
- a decoder bench of its own, so its welcome prefers the codec it really decodes fastest.

The shared code (the protocol, the receiver, the playout, the gallery, the screen sending) is the Swift package of
[luch-mac](https://github.com/Luch-stream/luch-mac), taken by URL from its `main`. `Sources/OpusCodec.swift` is a
copy of luch-mac's `Sources/LuchAudio/OpusCodec.swift`: change both.

## Build

```sh
./scripts/build-opus.sh                   # libopus as Frameworks/opus.xcframework (not committed)
cp Local.xcconfig.example Local.xcconfig  # your team and profile ids (not committed)
xcodegen generate
open LuchiOS.xcodeproj
```

Without signing, for a check: `xcodebuild -project LuchiOS.xcodeproj -scheme LuchiOS -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO build`.

## Words

The app's and the broadcast extension's words are in `Sources/SendCore/<lang>.lproj/Localizable.strings`, one file
per language: Russian (`ru.lproj`, the source) and Ukrainian (`uk.lproj`); the permission prompts are in
`Sources/<lang>.lproj/InfoPlist.strings`. A phone that has Ukrainian before Russian among its languages gets
Ukrainian, every other phone Russian; a word missing in Ukrainian is shown in Russian. The code asks by key,
`tr("tvs.show-on", name)`, `%@` taking the values in order (`Sources/SendCore/Words.swift`).

`python3 scripts/check-words.py` (also run before every build) checks that each language has the source's keys with
the same `%@`, and that every `tr("key", …)` of the code is in the source with as many values. A new language takes
its `.lproj` and the language rule (`ScreenSender.prefersUkrainian` in luch-mac's LuchScreenSend, which the shared
package's own words follow too).

The history up to this repository's start is that of `ios/` in luch-mac.
