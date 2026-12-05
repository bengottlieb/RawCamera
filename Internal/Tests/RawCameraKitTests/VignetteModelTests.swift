import Testing
@testable import RawCameraKit

struct VignetteModelTests {
	private let model = VignetteModel(values: DuoDNGFixture.vignette.map(Float.init))!
	private let width = 4032
	private let height = 3024

	@Test func gainIsOneAtTheOpticalCentre() {
		let center = model.pixelCenter(width: width, height: height)
		#expect(abs(model.gain(at: center, width: width, height: height) - 1) < 1e-6)
	}

	/// The top-left corner is farthest from a centre just right of and below the middle, so r = 1 there.
	@Test func gainAtFarthestCornerIsOnePlusAllCoefficients() {
		let expected = 1 + model.coefficients.reduce(0, +)
		#expect(abs(model.gain(at: .zero, width: width, height: height) - expected) < 1e-4)
		#expect(abs(expected - 3.997) < 1e-3)
	}

	@Test func gainAtHalfRadiusFollowsThePolynomial() {
		let center = model.pixelCenter(width: width, height: height)
		let point = center + (SIMD2<Float>.zero - center) * 0.5
		let k = model.coefficients
		let r2: Float = 0.25
		let expected = 1 + k[0] * r2 + k[1] * r2 * r2 + k[2] * r2 * r2 * r2 + k[3] * r2 * r2 * r2 * r2 + k[4] * r2 * r2 * r2 * r2 * r2
		#expect(abs(model.gain(at: point, width: width, height: height) - expected) < 1e-4)
	}

	@Test(arguments: [[], [1, 2, 3, 4, 5, 0.5], [1, 2, 3, 4, 5, 1.5, 0.5]] as [[Float]])
	func rejectsOtherShapes(values: [Float]) {
		#expect(VignetteModel(values: values) == nil)
	}
}
