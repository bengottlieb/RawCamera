import SwiftUI

/// Divider and handle for the compare wipe; a drag anywhere on the image moves it.
/// Raw is left of the divider, the ISP-processed feed right of it.
struct CompareWipeView: View {
	@Binding var wipe: Double

	var body: some View {
		GeometryReader { proxy in
			ZStack {
				Color.clear.contentShape(.rect)
				WipeDividerView()
					.position(x: wipe * proxy.size.width, y: proxy.size.height / 2)
			}
			.gesture(DragGesture(minimumDistance: 0).onChanged { drag in
				wipe = WipeGeometry.position(touchX: drag.location.x, width: proxy.size.width)
			})
		}
		.ignoresSafeArea()
		.accessibilityElement()
		.accessibilityLabel("Compare divider")
		.accessibilityValue(Text(wipe, format: .percent.precision(.fractionLength(0))))
	}
}

struct WipeDividerView: View {
	var body: some View {
		ZStack {
			Rectangle()
				.fill(.white.opacity(0.8))
				.frame(width: 2)
			Image(systemName: "chevron.left.chevron.right")
				.font(.caption.bold())
				.foregroundStyle(.black)
				.padding(12)
				.background(.white, in: .circle)
		}
		.frame(maxHeight: .infinity)
	}
}
