import Testing
@testable import RawCameraKit

/// Pins `BayerUniforms` to the shader's `Uniforms` layout (Metal float3 / float3x3: 16-byte aligned, 16 / 48 bytes).
struct BayerUniformsLayoutTests {
	@Test func fieldOffsets() {
		let expected: [(String, PartialKeyPath<BayerUniforms>, Int)] = [
			("scale", \.scale, 0), ("black", \.black, 8), ("white", \.white, 12), ("mode", \.mode, 16), ("cfa", \.cfa, 20),
			("cropOrigin", \.cropOrigin, 24), ("cropSize", \.cropSize, 32), ("compare", \.compare, 40), ("wipe", \.wipe, 44),
			("stage", \.stage, 48), ("exposure", \.exposure, 52), ("vignetteCenter", \.vignetteCenter, 56),
			("vignetteScale", \.vignetteScale, 64), ("vignetteK4", \.vignetteK4, 68), ("vignetteK", \.vignetteK, 80),
			("whiteBalance", \.whiteBalance, 96), ("cameraToSRGB", \.cameraToSRGB, 112),
		]
		for (name, keyPath, offset) in expected {
			#expect(MemoryLayout<BayerUniforms>.offset(of: keyPath) == offset, "\(name)")
		}
	}

	@Test func sizeAndStride() {
		#expect(MemoryLayout<BayerUniforms>.size == 160)
		#expect(MemoryLayout<BayerUniforms>.stride == 160)
		#expect(MemoryLayout<BayerUniforms>.alignment == 16)
	}
}
