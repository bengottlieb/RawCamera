import SharedSettings
import SwiftUI

/// Full-screen live Bayer RAW view with stats, processing-stage stepper, mode picker, optional raw / processed compare wipe and shutter.
public struct CameraScreen: View {
	@State private var camera = CameraModel()
	@Setting(RenderModeKey.self) private var mode
	@Setting(CompareKey.self) private var isComparing
	@Setting(ProcessingStageKey.self) private var stage
	@Setting(WipeAxisKey.self) private var wipeAxis
	@State private var wipe = WipeGeometry.defaultPosition
	@Environment(\.scenePhase) private var scenePhase

	public init() {}

	public var body: some View {
		ZStack {
			Color.black.ignoresSafeArea()
			CameraContentView(camera: camera, mode: mode, isComparing: isComparing, wipe: $wipe, axis: $wipeAxis)
			VStack {
				CameraStatsView(framesPerSecond: camera.framesPerSecond, formatName: camera.formatName)
				Spacer()
				CameraControlsView(mode: $mode, stage: $stage, isComparing: $isComparing, isSaving: camera.isSaving) {
					Task { await camera.saveCurrentFrame(mode: mode, stage: stage) }
				}
			}
			.padding()
		}
		.preferredColorScheme(.dark)
		.onChange(of: isComparing, initial: true) { camera.setComparing(isComparing) }
		.onChange(of: stage, initial: true) { camera.setStage(stage) }
		.onChange(of: wipe, initial: true) { camera.setWipe(wipe) }
		.onChange(of: wipeAxis, initial: true) { camera.setWipeAxis(wipeAxis) }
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
	let isComparing: Bool
	@Binding var wipe: Double
	@Binding var axis: WipeAxis

	var body: some View {
		switch camera.state {
		case .running:
			#if os(iOS)
				if let renderer = camera.renderer {
					BayerMetalView(renderer: renderer, mode: mode).ignoresSafeArea()
				}
			#endif
			if isComparing {
				CompareWipeView(wipe: $wipe, axis: $axis)
			}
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
