import SwiftUI

/// Bottom controls: processing-stage stepper, render-mode picker and compare toggle above a circular shutter button.
struct CameraControlsView: View {
	@Binding var mode: RenderMode
	@Binding var stage: ProcessingStage
	@Binding var isComparing: Bool
	let isSaving: Bool
	let onShutter: () -> Void

	var body: some View {
		VStack {
			ProcessingStageView(stage: $stage)

			HStack {
				Picker("Render mode", selection: $mode) {
					ForEach(RenderMode.allCases) { mode in
						Text(mode.title).tag(mode)
					}
				}
				.pickerStyle(.segmented)
				.disabled(!stage.isMosaic)

				Toggle("Compare", isOn: $isComparing)
					.toggleStyle(.button)
			}

			ShutterButton(isBusy: isSaving, action: onShutter)
		}
	}
}

struct ShutterButton: View {
	let isBusy: Bool
	let action: () -> Void
	private let diameter: CGFloat = 76

	var body: some View {
		Button(action: action) {
			Circle()
				.fill(.white)
				.padding(6)
				.overlay(Circle().stroke(.white, lineWidth: 4))
				.frame(width: diameter, height: diameter)
				.opacity(isBusy ? 0.4 : 1)
		}
		.buttonStyle(.plain)
		.disabled(isBusy)
		.accessibilityLabel("Save RAW frame to Photos")
	}
}
