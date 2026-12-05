import simd

/// DNG `FixVignetteRadial`: gain = 1 + k0·r² + k1·r⁴ + k2·r⁶ + k3·r⁸ + k4·r¹⁰, where r is the pixel distance
/// from the optical centre divided by the distance from that centre to the farthest corner of the active area.
public struct VignetteModel: Sendable, Equatable {
	/// k0…k4.
	public let coefficients: [Float]
	/// Optical centre, relative 0…1 coordinates of the active area (x across, y down).
	public let center: SIMD2<Float>

	public init(coefficients: [Float], center: SIMD2<Float>) {
		self.coefficients = coefficients
		self.center = center
	}

	/// The opcode's seven parameters: k0, k1, k2, k3, k4, cx, cy. Nil for any other shape or an off-image centre.
	public init?(values: [Float]) {
		guard values.count == 7 else { return nil }
		let center = SIMD2(values[5], values[6])
		guard (0...1).contains(center.x), (0...1).contains(center.y) else { return nil }
		self.init(coefficients: Array(values[0..<5]), center: center)
	}

	/// Optical centre in active-area pixels.
	public func pixelCenter(width: Int, height: Int) -> SIMD2<Float> {
		center * SIMD2(Float(width), Float(height))
	}

	/// 1 / the distance in pixels from the centre to the farthest corner.
	public func inverseMaxDistance(width: Int, height: Int) -> Float {
		let size = SIMD2(Float(width), Float(height))
		let reach = simd_max(center, 1 - center) * size
		let distance = simd_length(reach)
		return distance > 0 ? 1 / distance : 0
	}

	/// Gain at a point given in active-area pixels; mirrors the shader.
	public func gain(at point: SIMD2<Float>, width: Int, height: Int) -> Float {
		let d = (point - pixelCenter(width: width, height: height)) * inverseMaxDistance(width: width, height: height)
		let r2 = simd_dot(d, d)
		return 1 + coefficients.reversed().reduce(0) { ($0 + $1) * r2 }
	}

	var summary: String {
		"k=\(coefficients.map { "\($0)" }.joined(separator: ",")) c=\(center.x),\(center.y)"
	}
}
