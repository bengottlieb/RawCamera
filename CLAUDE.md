# RawCamera

iOS app that shows the rear camera's undemosaiced Bayer RAW sensor data on screen, continuously, and saves the current frame as a JPEG to the Photos library. Nothing from the ISP's processed pipeline is shown: the on-screen image is rendered by our own Metal shader straight from the Bayer `CVPixelBuffer` that `AVCapturePhotoOutput` returns.

## Architecture

- `RawCamera/` — thin app target: `RawCameraApp.swift` and the root screen only.
- `Internal/` — local SPM package, single library target `RawCameraKit`, holding everything else: capture session, Bayer rendering, JPEG export, screens.
- `project.yml` — xcodegen spec. `RawCamera.xcodeproj` is generated; regenerate with `xcodegen generate` after adding targets, packages or entitlements. Adding Swift files needs no regeneration.
- `Version.xcconfig` — `MARKETING_VERSION` and `CURRENT_PROJECT_VERSION`; bump there, never in the project.

Capture path: `AVCaptureSession` → rear wide `AVCaptureDevice` → `AVCapturePhotoOutput` with a Bayer format from `availableRawPhotoPixelFormatTypes`, captures fired back to back (`photoQualityPrioritization = .speed`). There is no raw video API on iOS, so "live" means a loop of RAW stills at a few frames per second. ProRAW is never used: it is demosaiced and computationally processed.

## Build & Run

The camera does not exist on the simulator. Build, run and verify on a physical device.

- Scheme: `RawCamera`, bundle `com.standalone.RawCamera`, team `YY6CWUX533`, automatic signing.
- Device: Ben's iPhone 17 Pro — `00008150-000951113447801C`. Others on this Mac: iPhone 18 Pro `00008160-0015052610034036`, iPhone Duo `00008160-001A216A2250000A`. Refresh with `xcrun xctrace list devices`.

```bash
xcodebuild -project RawCamera.xcodeproj -scheme RawCamera -destination 'id=00008150-000951113447801C' -derivedDataPath build build > /tmp/rawcamera-build.log 2>&1; grep -E "error:|BUILD SUCCEEDED|BUILD FAILED" /tmp/rawcamera-build.log | head -30
xcrun devicectl device install app --device 00008150-000951113447801C build/Build/Products/Debug-iphoneos/RawCamera.app
xcrun devicectl device process launch --device 00008150-000951113447801C com.standalone.RawCamera
```

Run long builds in the background; never sleep-poll. Use the `device-interaction` skill for screenshots and taps on the device (the first launch shows camera and Photos permission prompts that must be accepted).

## Conventions

- Swift 6, strict concurrency, async/await only; no Combine or GCD.
- `@Observable`, never `ObservableObject`.
- SwiftUI only; no UIKit views except what AVFoundation and Metal require. Subviews are types, not computed properties. Full-screen views are `*Screen`, subviews `*View`.
- Keep files near 100 lines; split by functionality.
- Ben's frameworks first: Achtung for toasts and alerts, SharedSettings for any persisted preference, Suite for utilities.
- Tests use Swift Testing.
