import simd
import Testing
@testable import RawCameraKit

struct ColorTransformTests {
	private let cameraToSRGB = ColorMetadata(metadata: DuoDNGFixture.metadata).cameraToSRGB

	@Test func whiteBalancedCameraWhiteIsSRGBWhite() {
		let rgb = cameraToSRGB * SIMD3<Float>(1, 1, 1)
		#expect(simd_length(rgb - .one) < 1e-4)
	}

	/// An sRGB colour seen by the camera under D65 (XYZ → camera with the DNG matrix), white balanced by
	/// the camera's response to sRGB white, comes back as the same sRGB colour.
	@Test func roundTripsAnSRGBColourThroughTheCamera() {
		let xyzToCamera = ColorMetadata(metadata: DuoDNGFixture.metadata).colorMatrix!
		let srgbToXYZ = simd_float3x3(rows: (0..<3).map { SIMD3<Float>(ColorTransform.srgbToXYZ.transpose[$0]) })
		let srgbToCamera = xyzToCamera * srgbToXYZ
		let colour = SIMD3<Float>(0.8, 0.3, 0.1)
		let balanced = (srgbToCamera * colour) / (srgbToCamera * SIMD3<Float>.one)
		#expect(simd_length(cameraToSRGB * balanced - colour) < 1e-4)
	}

	/// A sensor's channels overlap, so the matrix boosts the diagonal and subtracts the rest.
	@Test func matrixSaturates() {
		for index in 0..<3 {
			#expect(cameraToSRGB[index][index] > 1)
		}
	}

	@Test func singularMatrixFallsBackToIdentity() {
		let color = ColorMetadata(colorMatrix: simd_float3x3(0))
		#expect(color.cameraToSRGB == matrix_identity_float3x3)
	}
}
