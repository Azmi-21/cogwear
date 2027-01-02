# dailyWear

Native iPhone app (project name Cogwear) that answers “what do I wear today?” in under 10 seconds.

Spin two wheels (tops and bottoms), get a random outfit, log it. Offline, no account, no ads.

## Requirements

- Xcode 15+ (developed with Xcode 27.2)
- iOS 17+
- No third-party dependencies

## Build

```bash
xcodegen generate
xcodebuild -scheme Cogwear -destination 'platform=iOS Simulator,name=iPhone 16' test
```

## Assumptions

- One wear entry per calendar day in the current timezone. Logging again replaces that day.
- Codes auto-increment per kind (`TP-01`, `BT-01`, …).
- First-launch samples are bundled garment cut-outs from `Cogwear/Resources/SampleGarments`. Remove them in Closet.
- Spin is uniform random among clean alternatives. The app never scores outfits.
- CloudKit sync is reserved in the SwiftData models only. Sync is not built.

## Device checks after each step

1. Closet shows sample tops and bottoms. Edit, dirty, archive, laundry done + undo.
2. Spin wheels, Hold, Dirty, Wear today. Swipe and tap neighbours on each wheel.
3. Camera and library import. Background cut-out, type, name, brand; successful add opens Closet.
4. Wear Map cells select outfits onto the wheels.
5. Haptics, silent switch, VoiceOver wheel adjustment, Reduce Motion.
