import CoreVideo
import Testing
@testable import RawCameraKit

struct BayerFormatTests {
	@Test(arguments: [
		(kCVPixelFormatType_14Bayer_RGGB, CFALayout.rggb),
		(kCVPixelFormatType_14Bayer_GRBG, CFALayout.grbg),
		(kCVPixelFormatType_14Bayer_GBRG, CFALayout.gbrg),
		(kCVPixelFormatType_14Bayer_BGGR, CFALayout.bggr),
	])
	func derivesLayoutAndBitDepth(pixelFormat: OSType, layout: CFALayout) throws {
		let format = try #require(BayerFormat(pixelFormat: pixelFormat))
		#expect(format.layout == layout)
		#expect(format.bitDepth == 14)
		#expect(format.defaultWhiteLevel == 16383)
	}

	@Test func rejectsNonBayerFormats() {
		#expect(BayerFormat(pixelFormat: kCVPixelFormatType_32BGRA) == nil)
		#expect(BayerFormat(pixelFormat: kCVPixelFormatType_16VersatileBayer) == nil)
	}

	@Test func channelFollowsLayout() {
		// Top-left 2x2 block, read row by row; 0 = R, 1 = G, 2 = B.
		let block = { (layout: CFALayout) in [(0, 0), (1, 0), (0, 1), (1, 1)].map { layout.channel(x: $0.0, y: $0.1) } }
		#expect(block(.rggb) == [0, 1, 1, 2])
		#expect(block(.grbg) == [1, 0, 2, 1])
		#expect(block(.gbrg) == [1, 2, 0, 1])
		#expect(block(.bggr) == [2, 1, 1, 0])
		#expect(CFALayout.rggb.channel(x: 3, y: 5) == CFALayout.rggb.channel(x: 1, y: 1))
	}

	@Test func levelsFallBackToFullScale() throws {
		let format = try #require(BayerFormat(pixelFormat: kCVPixelFormatType_14Bayer_RGGB))
		let levels = RawLevels(metadata: [:], format: format)
		#expect(levels == RawLevels(black: 0, white: 16383, source: .fallback))
	}

	@Test func levelsReadFromDNGMetadata() throws {
		let format = try #require(BayerFormat(pixelFormat: kCVPixelFormatType_14Bayer_RGGB))
		let metadata: [String: Any] = ["{DNG}": ["BlackLevel": [528, 528, 528, 528], "WhiteLevel": 4095]]
		#expect(RawLevels(metadata: metadata, format: format) == RawLevels(black: 528, white: 4095, source: .metadata))
	}
}
