import Testing
@testable import RawCameraKit

struct WipeGeometryTests {
	@Test(arguments: [(-40.0, 0.0), (0.0, 0.0), (100.0, 0.25), (400.0, 1.0), (900.0, 1.0)])
	func touchPositionIsClamped(x: Double, expected: Double) {
		#expect(WipeGeometry.position(touchX: x, width: 400) == expected)
	}

	@Test func zeroWidthFallsBackToCentre() {
		#expect(WipeGeometry.position(touchX: 10, width: 0) == WipeGeometry.defaultPosition)
	}

	@Test func fullWidthImageKeepsPosition() {
		#expect(WipeGeometry.imagePosition(viewPosition: 0.3, scaleX: 1) == 0.3)
	}

	@Test func pillarboxedImageMapsViewToImageSpace() {
		// Image covers the middle half of the view: view 0.25...0.75 maps to image 0...1.
		#expect(WipeGeometry.imagePosition(viewPosition: 0.25, scaleX: 0.5) == 0)
		#expect(WipeGeometry.imagePosition(viewPosition: 0.5, scaleX: 0.5) == 0.5)
		#expect(WipeGeometry.imagePosition(viewPosition: 0.75, scaleX: 0.5) == 1)
	}
}
