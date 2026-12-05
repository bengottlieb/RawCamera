import SwiftUI

/// Bottom controls: processing-stage stepper above a row of render-mode picker (lower left), centred shutter and compare toggle (lower right).
struct CameraControlsView: View {
	@Binding var mode: RenderMode
	@Binding var stage: ProcessingStage
	@Binding var isComparing: Bool
	let isSaving: Bool
	let onShutter: () -> Void

	var body: some View {
		VStack {
			ProcessingStageView(stage: $stage)

			ZStack {
				HStack {
					Picker("Render mode", selection: $mode) {
						ForEach(RenderMode.allCases) { mode in
							Text(mode.title).tag(mode)
						}
					}
					.pickerStyle(.segmented)
					.fixedSize()
					.disabled(!stage.isMosaic)

					Spacer()

					CompareToggle(isOn: $isComparing)
				}
				.controlSize(.small)

				ShutterButton(isBusy: isSaving, action: onShutter)
			}
		}
	}
}

/// Icon-only compare toggle: outlined split when off, filled and tinted when on.
struct CompareToggle: View {
	@Binding var isOn: Bool

	var body: some View {
		Toggle(isOn: $isOn) {
			Image(systemName: isOn ? "rectangle.split.2x1.fill" : "rectangle.split.2x1")
				.font(.title2)
				.foregroundStyle(isOn ? AnyShapeStyle(.tint) : AnyShapeStyle(.white))
				.contentShape(.rect.inset(by: -12))
		}
		.toggleStyle(.button)
		.buttonStyle(.plain)
		.accessibilityLabel("Compare")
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
