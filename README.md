# Miles

A really simple running stats app for iPhone. It shows your distance, elevation and pace from Apple Health, and how they compare to last month or last year. There are widgets too.

<img src="Docs/screenshot.png" width="300" alt="Miles showing distance, elevation and pace for 2026, compared with 2025">

It's 100% local. No network, no analytics, no dependencies, and it never writes to Health.

## Running it

Open `Miles.xcodeproj` in Xcode 27 and hit Run. It needs iOS 27. In the simulator, add the launch argument `-demo` to get some made-up runs.

To put it on your own iPhone, copy `Config/Signing.example.xcconfig` to `Config/Signing.xcconfig`, add your team ID, and change the bundle IDs to your own.

[MIT license](LICENSE)
