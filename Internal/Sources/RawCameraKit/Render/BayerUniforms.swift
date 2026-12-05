import CoreGraphics
import simd

/// Mirrors `Uniforms` in the shader source byte for byte (160 bytes). Swift's SIMD3 / simd_float3x3 have
/// Metal's float3 / float3x3 size and 16-byte alignment, so the padding before `vignetteK` (72 → 80) matches.
/// `BayerUniformsLayoutTests` pins every offset.
struct BayerUniforms {
	var scale: SIMD2<Float>
	var black: Float
	var white: Float
	var mode: UInt32
	var cfa: UInt32
	var cropOrigin: SIMD2<UInt32>
	var cropSize: SIMD2<UInt32>
	var compare: UInt32 = 0
	var wipe: Float = 1
	var wipeAxis: UInt32 = 0
	var stage: UInt32
	var exposure: Float = 1
	var vignetteCenter: SIMD2<Float> = .zero
	var vignetteScale: Float = 0
	var vignetteK4: Float = 0
	var vignetteK: SIMD4<Float> = .zero
	var whiteBalance: SIMD3<Float> = .one
	var cameraToSRGB = matrix_identity_float3x3

	init(frame: RawFrame, mode: RenderMode, stage: ProcessingStage = .sensor, scale: SIMD2<Float> = .one) {
		self.scale = scale
		self.black = frame.levels.black
		self.white = frame.levels.white
		self.mode = mode == .mono ? 0 : 1
		self.cfa = frame.format.layout.rawValue
		let area = frame.activeArea
		self.cropOrigin = SIMD2(UInt32(area.x), UInt32(area.y))
		self.cropSize = SIMD2(UInt32(area.width), UInt32(area.height))
		self.stage = UInt32(stage.rawValue)
		setColor(frame.color, area: area)
	}

	/// Colour-pipeline uniforms; missing metadata leaves each stage at identity.
	mutating func setColor(_ color: ColorMetadata, area: ActiveArea) {
		exposure = color.exposureGain
		whiteBalance = color.whiteBalanceGains
		cameraToSRGB = color.cameraToSRGB
		guard let vignette = color.vignette else { return }
		vignetteCenter = vignette.pixelCenter(width: area.width, height: area.height)
		vignetteScale = vignette.inverseMaxDistance(width: area.width, height: area.height)
		let k = vignette.coefficients
		vignetteK = SIMD4(k[0], k[1], k[2], k[3])
		vignetteK4 = k[4]
	}

	/// Clip-space scale that aspect-fills a drawable with the rotated (portrait) sensor image, centred;
	/// the axis that overflows is scaled past 1 and clipped.
	static func aspectFillScale(area: ActiveArea, drawable: CGSize) -> SIMD2<Float> {
		guard drawable.width > 0, drawable.height > 0 else { return .one }
		let imageAspect = Float(area.height) / Float(area.width)	// rotated: sensor height becomes width
		let viewAspect = Float(drawable.width / drawable.height)
		return imageAspect > viewAspect ? SIMD2(imageAspect / viewAspect, 1) : SIMD2(1, viewAspect / imageAspect)
	}
}
