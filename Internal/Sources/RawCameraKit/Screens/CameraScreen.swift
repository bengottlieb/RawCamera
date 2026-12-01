import SharedSettings
import SwiftUI

/// Full-screen live Bayer RAW view with stats, mode picker and shutter.
public struct CameraScreen: View {
	@State private var camera = CameraModel()
	@Setting(RenderModeKey.self) private var mode
	@Environment(\.scenePhase) private var scenePhase

	public init() {}

	public var body: some View {
		ZStack {
			Color.black.ignoresSafeArea()
			CameraContentView(camera: camera, mode: mode)
			VStack {
				CameraStatsView(framesPerSecond: camera.framesPerSecond, formatName: camera.formatName)
				Spacer()
				CameraControlsView(mode: $mode, isSaving: camera.isSaving) {
					Task { await camera.saveCurrentFrame(mode: mode) }
				}
			}
			.padding()
		}
		.preferredColorScheme(.dark)
		// Restarts whenever the app returns from the background; cancellation stops the loop.
		.task(id: scenePhase == .background) {
			guard scenePhase != .background else { return }
			await camera.run()
		}
	}
}

/// The Metal view once capture is running, otherwise a plain message.
struct CameraContentView: View {
	let camera: CameraModel
	let mode: RenderMode

	var body: some View {
		switch camera.state {
		case .running:
			#if os(iOS)
				if let renderer = camera.renderer {
					BayerMetalView(renderer: renderer, mode: mode).ignoresSafeArea()
				}
			#endif
		case .starting:
			CameraMessageView(text: "Starting camera…")
		case .unauthorized:
			CameraMessageView(text: "RawCamera needs camera access to show sensor data. Allow it in Settings › Privacy › Camera.")
		case .unavailable(let reason):
			CameraMessageView(text: reason)
		}
	}
}

struct CameraMessageView: View {
	let text: String

	var body: some View {
		Text(text)
			.font(.callout)
			.foregroundStyle(.secondary)
			.multilineTextAlignment(.center)
			.padding()
	}
}
