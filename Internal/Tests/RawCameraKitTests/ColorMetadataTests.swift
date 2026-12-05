import simd
import Testing
@testable import RawCameraKit

struct ColorMetadataTests {
	@Test(arguments: [false, true])
	func parsesDuoValues(asStrings: Bool) throws {
		let color = ColorMetadata(metadata: asStrings ? DuoDNGFixture.stringMetadata : DuoDNGFixture.metadata)
		let neutral = try #require(color.neutral)
		#expect(abs(neutral.x - 0.53201717) < 1e-6 && neutral.y == 1 && abs(neutral.z - 0.36470485) < 1e-6)
		#expect(color.colorMatrixSource == "ColorMatrix2")
		let matrix = try #require(color.colorMatrix)
		#expect(abs(matrix[0][0] - 0.81171191) < 1e-6)	// row 0, column 0
		#expect(abs(matrix[1][0] - -0.28003451) < 1e-6)	// row 0, column 1 (columns are the first index)
		#expect(abs(matrix[0][1] - -0.38837146) < 1e-6)	// row 1, column 0
		#expect(abs(try #require(color.baselineExposure) - 1.0055382) < 1e-6)
		let vignette = try #require(color.vignette)
		#expect(vignette.coefficients.count == 5 && abs(vignette.coefficients[4] - 7.6492848) < 1e-5)
		#expect(abs(vignette.center.x - 0.50057905) < 1e-6 && abs(vignette.center.y - 0.50659544) < 1e-6)
	}

	@Test func fallsBackToColorMatrix1() {
		let color = ColorMetadata(metadata: ["{DNG}": ["ColorMatrix1": DuoDNGFixture.colorMatrix1]])
		#expect(color.colorMatrixSource == "ColorMatrix1")
	}

	@Test func missingMetadataIsIdentity() {
		let color = ColorMetadata(metadata: [:])
		#expect(color == ColorMetadata())
		#expect(color.whiteBalanceGains == .one)
		#expect(color.cameraToSRGB == matrix_identity_float3x3)
		#expect(color.exposureGain == 1)
	}

	@Test func malformedNeutralIsIgnored() {
		for neutral in [[1, 2], [0.5, 0, 0.4], ["a", "1", "0.3"]] as [[Any]] {
			#expect(ColorMetadata(metadata: ["{DNG}": ["AsShotNeutral": neutral]]).neutral == nil)
		}
	}

	@Test func whiteBalanceGainsInvertNeutralWithGreenAtOne() {
		let gains = ColorMetadata(metadata: DuoDNGFixture.metadata).whiteBalanceGains
		#expect(gains.y == 1)
		#expect(abs(gains.x - 1 / 0.53201717) < 1e-4)
		#expect(abs(gains.z - 1 / 0.36470485) < 1e-4)
	}

	@Test func exposureGainIsTwoToTheBaseline() {
		#expect(abs(ColorMetadata(metadata: DuoDNGFixture.metadata).exposureGain - 2.0076933) < 1e-5)
	}
}
