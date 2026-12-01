import SwiftUI

/// Bottom controls: render-mode picker above a circular shutter button.
struct CameraControlsView: View {
	@Binding var mode: RenderMode
	let isSaving: Bool
	let onShutter: () -> Void

	var body: some View {
		VStack {
			Picker("Render mode", selection: $mode) {
				ForEach(RenderMode.allCases) { mode in
					Text(mode.title).tag(mode)
				}
			}
			.pickerStyle(.segmented)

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
