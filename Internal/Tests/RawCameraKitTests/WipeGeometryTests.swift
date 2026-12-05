import CoreGraphics
import Testing
@testable import RawCameraKit

struct WipeGeometryTests {
	@Test(arguments: [(-40.0, 0.0), (0.0, 0.0), (100.0, 0.25), (400.0, 1.0), (900.0, 1.0)])
	func touchPositionIsClamped(touch: Double, expected: Double) {
		#expect(WipeGeometry.position(touch: touch, length: 400) == expected)
	}

	@Test func zeroLengthFallsBackToCentre() {
		#expect(WipeGeometry.position(touch: 10, length: 0) == WipeGeometry.defaultPosition)
	}

	@Test func fullWidthImageKeepsPosition() {
		#expect(WipeGeometry.imagePosition(viewPosition: 0.3, scale: 1) == 0.3)
	}

	@Test func pillarboxedImageMapsViewToImageSpace() {
		// Image covers the middle half of the view: view 0.25...0.75 maps to image 0...1.
		#expect(WipeGeometry.imagePosition(viewPosition: 0.25, scale: 0.5) == 0)
		#expect(WipeGeometry.imagePosition(viewPosition: 0.5, scale: 0.5) == 0.5)
		#expect(WipeGeometry.imagePosition(viewPosition: 0.75, scale: 0.5) == 1)
	}

	/// Aspect fill: the image is twice the view along the axis, so the view shows image 0.25...0.75.
	@Test func overflowingImageMapsViewToItsVisibleMiddle() {
		#expect(WipeGeometry.imagePosition(viewPosition: 0, scale: 2) == 0.25)
		#expect(WipeGeometry.imagePosition(viewPosition: 0.5, scale: 2) == 0.5)
		#expect(WipeGeometry.imagePosition(viewPosition: 1, scale: 2) == 0.75)
	}

	/// A 3:4 image filling a 9:19.5 phone overflows sideways, so a vertical divider maps through scale.x and a
	/// horizontal one through scale.y (exactly 1). Mapping back through the quad lands on the view position.
	@Test(arguments: [WipeAxis.vertical, .horizontal], [0.1, 0.5, 0.8])
	func fillMappingRoundTripsOnEachAxis(axis: WipeAxis, view: Double) {
		let scale = BayerUniforms.aspectFillScale(area: ActiveArea(x: 0, y: 0, width: 4032, height: 3024), drawable: CGSize(width: 1179, height: 2556))
		let axisScale = Double(axis == .vertical ? scale.x : scale.y)
		let image = WipeGeometry.imagePosition(viewPosition: view, scale: axisScale)
		#expect(abs(image * axisScale + (1 - axisScale) / 2 - view) < 1e-9)
		if axis == .horizontal { #expect(image == view) }
	}

	@Test func toggledSwitchesAxis() {
		#expect(WipeAxis.vertical.toggled == .horizontal)
		#expect(WipeAxis.horizontal.toggled == .vertical)
	}
}
