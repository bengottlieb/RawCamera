import SwiftUI

/// Divider and handle for the compare wipe; a drag anywhere on the image moves it, a tap on the handle
/// switches between a vertical divider (raw left, processed right) and a horizontal one (raw above, processed below).
/// The drag keeps its default minimum distance so a tap on the handle reaches the handle's tap gesture.
struct CompareWipeView: View {
	@Binding var wipe: Double
	@Binding var axis: WipeAxis

	var body: some View {
		GeometryReader { proxy in
			let size = proxy.size
			ZStack {
				Color.clear.contentShape(.rect)
				WipeDividerView(axis: axis) { axis = axis.toggled }
					.position(axis == .vertical ? CGPoint(x: wipe * size.width, y: size.height / 2) : CGPoint(x: size.width / 2, y: wipe * size.height))
			}
			.gesture(DragGesture().onChanged { drag in
				wipe = axis == .vertical
					? WipeGeometry.position(touch: drag.location.x, length: size.width)
					: WipeGeometry.position(touch: drag.location.y, length: size.height)
			})
		}
		.ignoresSafeArea()
		.accessibilityElement()
		.accessibilityLabel("Compare divider")
		.accessibilityValue(Text(wipe, format: .percent.precision(.fractionLength(0))))
		.accessibilityAction(named: "Switch orientation") { axis = axis.toggled }
	}
}

struct WipeDividerView: View {
	let axis: WipeAxis
	let toggle: () -> Void

	var body: some View {
		ZStack {
			Rectangle()
				.fill(.white.opacity(0.8))
				.frame(width: axis == .vertical ? 2 : nil, height: axis == .horizontal ? 2 : nil)
			Image(systemName: axis == .vertical ? "chevron.left.chevron.right" : "chevron.up.chevron.down")
				.font(.caption.bold())
				.foregroundStyle(.black)
				.padding(12)
				.background(.white, in: .circle)
				.contentShape(.circle)
				.onTapGesture(perform: toggle)
		}
		.frame(maxWidth: axis == .horizontal ? .infinity : nil, maxHeight: axis == .vertical ? .infinity : nil)
	}
}
