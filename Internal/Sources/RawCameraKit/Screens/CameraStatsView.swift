import SwiftUI

/// Thin top overlay: capture rate and Bayer pixel format.
struct CameraStatsView: View {
	let framesPerSecond: Double
	let formatName: String?

	var body: some View {
		HStack {
			Text("\(framesPerSecond, format: .number.precision(.fractionLength(1))) fps")
				.monospacedDigit()
			Spacer()
			if let formatName { Text(formatName) }
		}
		.font(.caption.monospaced())
		.foregroundStyle(.white)
		.padding(.horizontal)
		.padding(.vertical, 6)
		.background(.black.opacity(0.5), in: .capsule)
	}
}
