import simd

/// dcraw-style camera → sRGB matrix from a DNG colour matrix.
enum ColorTransform {
	/// Linear sRGB → XYZ, D65 white.
	static let srgbToXYZ = simd_double3x3(rows: [
		SIMD3(0.412453, 0.357580, 0.180423),
		SIMD3(0.212671, 0.715160, 0.072169),
		SIMD3(0.019334, 0.119193, 0.950227),
	])

	/// `xyzToCamera` × sRGB→XYZ gives sRGB → camera; each row is normalised to sum 1 (so camera white,
	/// after white balance, is sRGB white), then the result is inverted. Nil if it cannot be inverted.
	static func cameraToSRGB(xyzToCamera: simd_float3x3) -> simd_float3x3? {
		let xyzToCam = simd_double3x3(rows: (0..<3).map { row in SIMD3<Double>(xyzToCamera.transpose[row]) })
		let srgbToCam = xyzToCam * srgbToXYZ
		var rows = (0..<3).map { srgbToCam.transpose[$0] }
		for index in rows.indices {
			let sum = rows[index].sum()
			guard abs(sum) > 1e-9 else { return nil }
			rows[index] /= sum
		}
		let normalised = simd_double3x3(rows: rows)
		guard abs(normalised.determinant) > 1e-9 else { return nil }
		let inverse = normalised.inverse
		return simd_float3x3(rows: (0..<3).map { SIMD3<Float>(inverse.transpose[$0]) })
	}
}
