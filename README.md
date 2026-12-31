# Miles

A simple iPhone app that shows your running distance, elevation and pace from Apple Health, in miles and feet.

<img src="Docs/screenshot.png" width="300" alt="Miles showing distance, elevation and pace for 2026, compared with 2025">

- See a month, a year or the past 12 months, compared with the one before. Tap the date under the title for earlier months and years.
- Drag across a chart to see the value for a day or month.
- Share your stats as an image.
- Add a widget for each stat to your Home Screen, in small or medium.

Everything stays on your iPhone. Miles only reads from Health, never uses the network, and saves nothing to disk. Your stats leave the app only when you share them.

## Running it

Open `Miles.xcodeproj` in Xcode 27 and run the **Miles** scheme. It needs iOS 27 and has no dependencies. The simulator has no runs of its own, so add the launch argument `-demo` to see made-up ones.

To run it on an iPhone, copy `Config/Signing.example.xcconfig` to `Config/Signing.xcconfig` and add your Apple developer team ID. You'll also need to change the bundle identifiers to your own.

## Tests

```sh
xcodebuild test -project Miles.xcodeproj -scheme Miles \
  -destination 'platform=iOS Simulator,name=iPhone 18 Pro' -derivedDataPath .build
```

## License

[MIT](LICENSE)
