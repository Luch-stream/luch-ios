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

The history up to this repository's start is that of `ios/` in luch-mac.
