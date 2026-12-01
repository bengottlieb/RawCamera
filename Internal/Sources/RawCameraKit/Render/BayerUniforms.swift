import CoreGraphics
import simd

/// Mirrors `Uniforms` in the shader source (48 bytes: crop vectors at offsets 24 and 32, then `compare` at 40 and `wipe` at 44).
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

	init(frame: RawFrame, mode: RenderMode, scale: SIMD2<Float> = .one) {
		self.scale = scale
		self.black = frame.levels.black
		self.white = frame.levels.white
		self.mode = mode == .mono ? 0 : 1
		self.cfa = frame.format.layout.rawValue
		let area = frame.activeArea
		self.cropOrigin = SIMD2(UInt32(area.x), UInt32(area.y))
		self.cropSize = SIMD2(UInt32(area.width), UInt32(area.height))
	}

	/// Clip-space scale that aspect-fits the rotated (portrait) sensor image into a drawable.
	static func aspectFitScale(frame: RawFrame, drawable: CGSize) -> SIMD2<Float> {
		guard drawable.width > 0, drawable.height > 0 else { return .one }
		let area = frame.activeArea
		let imageAspect = Float(area.height) / Float(area.width)	// rotated: sensor height becomes width
		let viewAspect = Float(drawable.width / drawable.height)
		return imageAspect > viewAspect ? SIMD2(1, viewAspect / imageAspect) : SIMD2(imageAspect / viewAspect, 1)
	}
}
