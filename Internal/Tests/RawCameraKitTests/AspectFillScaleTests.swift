import CoreGraphics
import Testing
@testable import RawCameraKit

/// The on-screen quad covers the whole drawable: one axis is exactly 1, the other overflows by the aspect ratio.
struct AspectFillScaleTests {
	private let area = ActiveArea(x: 0, y: 0, width: 4032, height: 3024)	// rotated on screen: 3024 wide, 4032 tall

	@Test func tallViewOverflowsSideways() {
		let scale = BayerUniforms.aspectFillScale(area: area, drawable: CGSize(width: 1000, height: 2000))
		#expect(scale.y == 1)
		#expect(abs(scale.x - 1.5) < 1e-6)	// 0.75 image aspect over 0.5 view aspect
	}

	@Test func wideViewOverflowsVertically() {
		let scale = BayerUniforms.aspectFillScale(area: area, drawable: CGSize(width: 2000, height: 1000))
		#expect(scale.x == 1)
		#expect(abs(scale.y - 2 / 0.75) < 1e-6)
	}

	@Test func matchingAspectIsExact() {
		#expect(BayerUniforms.aspectFillScale(area: area, drawable: CGSize(width: 300, height: 400)) == .one)
	}

	@Test func emptyDrawableFallsBackToOne() {
		#expect(BayerUniforms.aspectFillScale(area: area, drawable: .zero) == .one)
	}
}
