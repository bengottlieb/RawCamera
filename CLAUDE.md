# RawCamera

iOS app that shows the rear camera's undemosaiced Bayer RAW sensor data on screen, continuously, and saves the current frame as a JPEG to the Photos library. Nothing from the ISP's processed pipeline is shown: the on-screen image is rendered by our own Metal shader straight from the Bayer `CVPixelBuffer` that `AVCapturePhotoOutput` returns.

## Architecture

- `RawCamera/` — thin app target: `RawCameraApp.swift` and the root screen only.
- `Internal/` — local SPM package, single library target `RawCameraKit`, holding everything else: capture session, Bayer rendering, JPEG export, screens.
- `project.yml` — xcodegen spec. `RawCamera.xcodeproj` is generated; regenerate with `xcodegen generate` after adding targets, packages or entitlements. Adding Swift files needs no regeneration.
- `Version.xcconfig` — `MARKETING_VERSION` and `CURRENT_PROJECT_VERSION`; bump there, never in the project.

Capture path: `AVCaptureSession` → rear wide `AVCaptureDevice` → `AVCapturePhotoOutput` with a Bayer format from `availableRawPhotoPixelFormatTypes`, captures fired back to back (`photoQualityPrioritization = .speed`). There is no raw video API on iOS, so "live" means a loop of RAW stills at a few frames per second. ProRAW is never used: it is demosaiced and computationally processed.

Compare view: the same session also carries an `AVCaptureVideoDataOutput` (32BGRA, `alwaysDiscardsLateVideoFrames`, connection `videoRotationAngle = 0` so it is landscape-native like the Bayer buffer). Its delegate (`VideoFrameReceiver`, on the app's only dispatch queue, which AVFoundation requires) forwards frames into an `AsyncStream` only while Compare is on; the renderer wraps them as `bgra8Unorm` through the same texture cache and the fragment shader shows them right of the wipe, sampled at the same rotated sensor UV. Compare is persisted (`CompareKey`), and so is the divider orientation (`WipeAxisKey`: `vertical` = raw left / processed right, `horizontal` = raw above / processed below; tapping the divider handle toggles it); the wipe position is not. The shutter always saves the raw-only render.

Preview layout: the on-screen quad aspect-fills the drawable (`BayerUniforms.aspectFillScale`; the overflowing axis is clipped), while the JPEG export renders the full uncropped active area. `WipeGeometry.imagePosition` maps the view-space wipe into the overflowing quad so the SwiftUI divider sits on the shader's boundary.

Processing stages: `ProcessingStage` (1…7, persisted with `ProcessingStageKey`) tells the fragment shader how far to run the pipeline, cumulatively: Sensor (black level and normalise only), Lens shading (`FixVignetteRadial`), White balance (`AsShotNeutral`), Demosaic (bilinear, 3×3), Colour matrix (`ColorMatrix2`, else 1, dcraw-style camera → sRGB computed in `ColorTransform`), Exposure (2^`BaselineExposure`), Tone curve (sRGB transfer function). `ColorMetadata` parses the `{DNG}` values per frame; anything missing leaves its stage at identity. Mono / CFA tinted applies to stages 1–3 only. The shutter saves the selected stage. `BayerUniforms` must match the shader's `Uniforms` byte for byte (160 bytes; `BayerUniformsLayoutTests` pins the offsets). `StageRenderTests` render a synthetic mosaic through the real pipeline on the Mac host.

## Build & Run

The camera does not exist on the simulator. Build, run and verify on a physical device.

- Scheme: `RawCamera`, bundle `com.standalone.RawCamera`, team `YY6CWUX533`, automatic signing.
- Device: Ben's iPhone 17 Pro — `00008150-000951113447801C`. Others on this Mac: iPhone 18 Pro `00008160-0015052610034036`, iPhone Duo `00008160-001A216A2250000A`. Refresh with `xcrun xctrace list devices`.

```bash
xcodebuild -project RawCamera.xcodeproj -scheme RawCamera -destination 'id=00008150-000951113447801C' -derivedDataPath build build > /tmp/rawcamera-build.log 2>&1; grep -E "error:|BUILD SUCCEEDED|BUILD FAILED" /tmp/rawcamera-build.log | head -30
xcrun devicectl device install app --device 00008150-000951113447801C build/Build/Products/Debug-iphoneos/RawCamera.app
xcrun devicectl device process launch --device 00008150-000951113447801C com.standalone.RawCamera
```

If the device is offline (`xcodebuild` reports "Unable to find a destination matching … id:…"), compile-check with `-destination 'generic/platform=iOS'` instead; it builds and signs but cannot be installed. The iPhone Duo was registered with the team via `-allowProvisioningUpdates` (approved by Ben for that device) and builds, installs and runs with the same commands and its UDID. `devicectl … process launch` fails with "Locked" while the phone is locked; it must be unlocked (and permission prompts accepted by hand) before anything shows. Screenshots: `xcrun devicectl device capture screenshot --device <udid> --destination <path>.png`. On the iPhone Duo this captures the small outer display by default, which is black when the phone is unfolded; pass `--display-unique-id` of the display marked `(active)` in `xcrun devicectl device info displays --device <udid>` (the inner display was `123-456-789`, the outer `987-654-321`; capture whichever is active, since folding switches it).

Settings can be chosen for one run without tapping: SharedSettings stores in `UserDefaults.standard` under the key's type name, so `xcrun devicectl device process launch --device <udid> com.standalone.RawCamera -- -ProcessingStageKey 7 -CompareKey YES` overrides them for that launch only (the `--` is required). Use this to screenshot each stage.

Diagnostics go through Suite's `AppLogger` (os.Logger, subsystem `com.standalone.RawCamera`), prefixed `RawCamera:`: available RAW formats at session setup, the first photo's metadata keys / `{DNG}` dictionary / buffer attachments, a frame line every 10 frames (size, fps, black/white levels and their source), and each Photos save with its asset identifier. To see them: `xcrun devicectl device process launch --console --environment-variables '{"OS_ACTIVITY_DT_MODE":"1"}' --device <udid> com.standalone.RawCamera`, or `log stream --device` filtered on `RawCamera:`. Capture and save failures are also recorded with Chronicle.

Tests: `swift test --package-path Internal` runs on the Mac host. The package declares macOS only for this; the few RAW APIs AVFoundation marks unavailable on macOS (`availableRawPhotoPixelFormatTypes`, `isBayerRAWPixelFormat`, `AVCapturePhotoSettings(rawPixelFormatType:)`, `AVCapturePhoto.metadata`) and the `UIViewRepresentable` are behind `#if os(iOS)`. Keep new iOS-only API calls fenced the same way so the host tests keep building.

Run long builds in the background; never sleep-poll. Screenshots of the physical device: `xcrun devicectl device capture screenshot --device <udid> --destination <out.png>`. The first launch shows camera and Photos permission prompts that must be accepted on the phone; there is no tap tool for physical devices here, so ask Ben to tap them.

## Conventions

- Swift 6, strict concurrency, async/await only; no Combine or GCD.
- `@Observable`, never `ObservableObject`.
- SwiftUI only; no UIKit views except what AVFoundation and Metal require. Subviews are types, not computed properties. Full-screen views are `*Screen`, subviews `*View`.
- Keep files near 100 lines; split by functionality.
- Ben's frameworks first (github.com/ios-tooling): Suite for utilities, SharedSettings for any persisted preference (never UserDefaults), Achtung for toasts and alerts, Chronicle for logging and error reporting. No Convey, JohnnyCache or CrossPlatformKit unless a need appears.
- Tests use Swift Testing.

## RAW capture notes

- Bayer formats handled: the four 14-bit `kCVPixelFormatType_14Bayer_*` constants (`rgg4`, `grb4`, `gbr4`, `bgg4`); CFA layout comes from the constant (`BayerFormat`). `CaptureEngine+Format` tries the `.photo` preset first, then walks the device's formats largest-first until `availableRawPhotoPixelFormatTypes` contains one.
- Black/white levels: read from `AVCapturePhoto.metadata["{DNG}"]` `BlackLevel` / `WhiteLevel` when present, else black 0 / white 16383. The per-frame log line (every 10 frames) says which source was used.
- Session interruptions (`wasInterrupted` / `interruptionEnded` notifications, observed in `CaptureEngine+Interruption`) pause the capture loop: `CameraModel` logs `RawCamera: capture interrupted: <reason>` and records one Chronicle `capture interrupted` event, then awaits `waitWhileInterrupted()` (also released by task cancellation or the last `stop()`) and logs `RawCamera: capture resumed`, instead of retrying every 250 ms.
- Shaders live in a Swift string (`BayerShaderSource`) compiled with `makeLibrary(source:)`, not a `.metal` resource.
- Observed on the iPhone Duo (iPhone19,4, iOS 27.3), rear wide camera, first run 2026-11-30:
  - `.photo` preset offers exactly one RAW format, `bgg4` (14-bit BGGR), and it is Bayer; no device-format walk needed.
  - Buffer: 4224×3024 `bgg4`, bytesPerRow 8448, IOSurface-backed (the `r16Uint` `CVMetalTextureCache` wrap works, no copy).
  - `AVCapturePhoto.metadata` keys: DPIHeight, DPIWidth, Orientation, `{DNG}`, `{Exif}`, `{MakerApple}`, `{TIFF}`. `{DNG}` has `BlackLevel = 2112`, `WhiteLevel = 16383`, plus ActiveArea (0,0,3024,4032), DefaultCropSize 4032×3024, AsShotNeutral, ColorMatrix1/2, BaselineExposure, NoiseProfile, FixVignetteRadial, UniqueCameraModel "iPhone19,4 back camera". Levels therefore come from metadata.
  - The buffer is 192 columns wider than ActiveArea (4224 vs 4032). `ActiveArea` (DNG order top, left, bottom, right) is parsed into `RawFrame.activeArea` and applied in the shader (crop origin/size uniforms; CFA parity uses the absolute buffer coordinate), in the aspect fit and in the export size. Confirmed on device 2026-12-01: frame lines read `active=4032x3024@0,0` and the on-screen letterbox is 88 px per side on the 2007×2853 inner display, exactly the 0.75 cropped aspect (uncropped would be ~25 px). The JPEG should be 3024×4032; the save path logs `RawCamera: encoded JPEG WxH` but no save has been made with this build yet.
  - Pixel buffer attachments: only `CVImageBufferChromaLocationTopField`.
  - Rate depends on light (exposure time): 11–15 captures per second in normal light (frames 1→100 in 9.0 s on 2026-11-30; a steady 15 fps on 2026-12-01), dropping to about 1.6–2 fps in a dark room. The first meter averaged 1/interval and over-reported ~30 fps because delivery is bursty; it now smooths the interval and matches log timestamps.
  - A few consecutive `capture failed` errors appeared while the Photos add-only prompt was up; capture resumed on its own.
  - Compare view (2026-12-01): with the `AVCaptureVideoDataOutput` added, `.photo` still offers `bgg4` (Bayer RAW unaffected). Video frames are 1864×1398 `BGRA`, rotation 0 (landscape-native, 4:3 like the 4032×3024 active area). With the video output attached and Compare off, raw stills arrived at 25–28 per second by log timestamps (overlay ~30), versus 15 per second without it earlier the same morning in similar light: the streaming video pipeline appears to speed up RAW delivery rather than slow it. Not yet measured with Compare on, and raw/processed alignment across the wipe has not been observed yet: two on-device runs (05:51 and 06:00) never had Compare switched on. Toggling logs `RawCamera: compare on` / `compare off`, so the next run's log shows it.
  - Colour metadata (2026-12-01): all `{DNG}` colour values are `NSNumber`s (arrays of them for `AsShotNeutral`, `ColorMatrix1/2`, `FixVignetteRadial`). `AsShotNeutral` and `BaselineExposure` change per frame (neutral about 0.52 / 1 / 0.37, so gains about 1.9 / 1 / 2.7; exposure about 1.0 stop). CalibrationIlluminant1 = 17 (A), 2 = 21 (D65). `FixVignetteRadial` has 7 values, k0…k4 = 2.989, −2.517, 9.305, −14.429, 7.649 then cx, cy = 0.5006, 0.5066: about 4× gain at the corners. All seven stages render at 25–30 fps (capture is the limit, not the GPU), and at stage 7 our render lines up with the ISP feed across the compare wipe. Not yet checked on device: a shutter save at a stage above 1, and stepping by tap.
  - Backgrounding mid-capture can log one `AVFoundationErrorDomain -11803 "Cannot Record"` followed by a few `notRunning` before the loop stops; harmless.

