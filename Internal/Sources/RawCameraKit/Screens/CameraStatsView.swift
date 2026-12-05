import SharedSettings
import SwiftUI

/// Thin top overlay: capture rate and Bayer pixel format. Tapping collapses it to a bullet at its leading edge and back.
struct CameraStatsView: View {
	let framesPerSecond: Double
	let formatName: String?
	@Setting(StatsCollapsedKey.self) private var isCollapsed

	var body: some View {
		Button { isCollapsed.toggle() } label: {
			HStack {
				if isCollapsed {
					Image(systemName: "circle.fill")
						.font(.caption2)
						.transition(.opacity)
				} else {
					CameraStatsTextView(framesPerSecond: framesPerSecond, formatName: formatName)
						.transition(.opacity)
				}
			}
			.font(.caption.monospaced())
			.foregroundStyle(.white)
			.padding(.horizontal, isCollapsed ? 6 : nil)
			.padding(.vertical, 6)
			.background(.black.opacity(0.5), in: .capsule)
			.clipShape(.capsule)
			.contentShape(.rect.inset(by: -12))
		}
		.buttonStyle(.plain)
		.frame(maxWidth: .infinity, alignment: .leading)
		.animation(.snappy, value: isCollapsed)
		.accessibilityLabel(isCollapsed ? "Show stats" : "Hide stats")
	}
}

/// The fps and format line inside the expanded stats bar.
struct CameraStatsTextView: View {
	let framesPerSecond: Double
	let formatName: String?

	var body: some View {
		HStack {
			Text("\(framesPerSecond, format: .number.precision(.fractionLength(1))) fps")
				.monospacedDigit()
			Spacer()
			if let formatName { Text(formatName) }
		}
	}
}
