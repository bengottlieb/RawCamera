import Foundation
import simd
import Testing
@testable import RawCameraKit

/// Renders a synthetic BGGR mosaic (R = 0.2, G = 0.3, B = 0.05 after normalising) through the real shader.
/// Output (x, y) shows sensor (y, 7 - x): output (4, 3) is the R site at sensor (3, 3), (5, 2) the B site at (2, 2).
@MainActor struct StageRenderTests {
	private static let matrix = ColorMetadata(metadata: DuoDNGFixture.metadata).colorMatrix
	private static let color = ColorMetadata(neutral: SIMD3(0.5, 1, 0.25), colorMatrix: matrix, baselineExposure: -1)
	/// After white balance (gains 2, 1, 4).
	private static let balanced = SIMD3<Float>(0.4, 0.3, 0.2)
	private let tolerance: Float = 1.5 / 255

	private func render(_ stage: ProcessingStage, mode: RenderMode = .mono, color: ColorMetadata = color, x: Int, y: Int) async throws -> SIMD3<Float> {
		try await SyntheticBayer(codes: SIMD3(200, 300, 50), color: color).render(stage: stage, mode: mode, x: x, y: y)
	}

	private func expectClose(_ actual: SIMD3<Float>, _ expected: SIMD3<Float>, sourceLocation: SourceLocation = #_sourceLocation) {
		#expect(simd_reduce_max(simd_abs(actual - expected)) <= tolerance, "\(actual) vs \(expected)", sourceLocation: sourceLocation)
	}

	@Test func sensorShowsNormalisedPhotosites() async throws {
		expectClose(try await render(.sensor, x: 4, y: 3), SIMD3(repeating: 0.2))
		expectClose(try await render(.sensor, mode: .cfa, x: 4, y: 3), SIMD3(0.2, 0, 0))
		expectClose(try await render(.sensor, mode: .cfa, x: 5, y: 2), SIMD3(0, 0, 0.05))
	}

	@Test func lensShadingAppliesRadialGain() async throws {
		let vignette = VignetteModel(coefficients: [10, 0, 0, 0, 0], center: SIMD2(0.5, 0.5))
		let gain = vignette.gain(at: SIMD2(3.5, 3.5), width: 8, height: 8)
		#expect(gain > 1.1)
		expectClose(try await render(.lensShading, color: ColorMetadata(vignette: vignette), x: 4, y: 3), SIMD3(repeating: 0.2 * gain))
	}

	@Test func whiteBalanceScalesEachChannel() async throws {
		expectClose(try await render(.whiteBalance, x: 4, y: 3), SIMD3(repeating: 0.4))
		expectClose(try await render(.whiteBalance, x: 5, y: 2), SIMD3(repeating: 0.2))
	}

	@Test func demosaicFillsEveryChannelIncludingEdges() async throws {
		for (x, y) in [(4, 3), (5, 2), (5, 3), (0, 0), (7, 7), (0, 7)] {
			expectClose(try await render(.demosaic, x: x, y: y), Self.balanced)
		}
	}

	@Test func laterStagesMatchTheCPUMath() async throws {
		let linear = simd_clamp(Self.color.cameraToSRGB * Self.balanced, .zero, .one)
		expectClose(try await render(.colorMatrix, x: 2, y: 2), linear)
		let exposed = simd_clamp(Self.color.cameraToSRGB * Self.balanced * 0.5, .zero, .one)
		expectClose(try await render(.exposure, x: 2, y: 2), exposed)
		let encoded = exposed.map { $0 <= 0.0031308 ? 12.92 * $0 : 1.055 * pow($0, 1 / 2.4) - 0.055 }
		expectClose(try await render(.toneCurve, x: 2, y: 2), encoded)
	}

	/// The processed feed (solid blue) shows right of a vertical wipe and below a horizontal one; raw (grey, mono) elsewhere.
	@Test func compareSplitsAlongTheChosenAxis() async throws {
		let bayer = try SyntheticBayer(codes: SIMD3(200, 300, 50), color: Self.color)
		let blue = SIMD3<Float>(0, 0, 1)
		let vertical = (wipe: Float(0.5), axis: WipeAxis.vertical)
		expectClose(try await bayer.render(stage: .sensor, compare: vertical, x: 6, y: 1), blue)
		#expect(try await bayer.render(stage: .sensor, compare: vertical, x: 1, y: 6).isGrey)
		let horizontal = (wipe: Float(0.5), axis: WipeAxis.horizontal)
		expectClose(try await bayer.render(stage: .sensor, compare: horizontal, x: 1, y: 6), blue)
		#expect(try await bayer.render(stage: .sensor, compare: horizontal, x: 6, y: 1).isGrey)
	}

	/// Under aspect fill the image is wider than the target; the boundary still lands where WipeGeometry puts the view-space wipe.
	@Test func fillScaledWipeLandsOnTheViewPosition() async throws {
		let bayer = try SyntheticBayer(codes: SIMD3(200, 300, 50), color: Self.color)
		let image = Float(WipeGeometry.imagePosition(viewPosition: 0.25, scale: 2))	// view boundary at x = 2 of 8
		let compare = (wipe: image, axis: WipeAxis.vertical)
		#expect(try await bayer.render(stage: .sensor, scale: SIMD2(2, 1), compare: compare, x: 1, y: 4).isGrey)
		expectClose(try await bayer.render(stage: .sensor, scale: SIMD2(2, 1), compare: compare, x: 2, y: 4), SIMD3(0, 0, 1))
	}
}

private extension SIMD3<Float> {
	func map(_ transform: (Float) -> Float) -> Self { Self(transform(x), transform(y), transform(z)) }
	var isGrey: Bool { x == y && y == z && z < 0.5 }
}
