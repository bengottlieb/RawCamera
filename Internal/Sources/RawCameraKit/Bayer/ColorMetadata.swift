import Foundation
import simd

/// The colour-pipeline values from a photo's `{DNG}` metadata. Each is optional; a missing one makes its stage identity.
public struct ColorMetadata: Sendable, Equatable {
	/// `AsShotNeutral`: the camera's response to neutral grey, per channel R, G, B.
	public let neutral: SIMD3<Float>?
	/// XYZ → camera, from `ColorMatrix2` (D65) when present, else `ColorMatrix1`.
	public let colorMatrix: simd_float3x3?
	/// Which DNG key `colorMatrix` came from, for the log.
	public let colorMatrixSource: String?
	/// `BaselineExposure`, in stops.
	public let baselineExposure: Float?
	/// `FixVignetteRadial`.
	public let vignette: VignetteModel?

	public init(neutral: SIMD3<Float>? = nil, colorMatrix: simd_float3x3? = nil, colorMatrixSource: String? = nil, baselineExposure: Float? = nil, vignette: VignetteModel? = nil) {
		self.neutral = neutral
		self.colorMatrix = colorMatrix
		self.colorMatrixSource = colorMatrixSource
		self.baselineExposure = baselineExposure
		self.vignette = vignette
	}

	/// Reads the `{DNG}` dictionary. On the Duo the numeric arrays log as quoted strings, so both
	/// `NSNumber` and numeric `String` elements are accepted.
	public init(metadata: [String: Any]) {
		let dng = metadata["{DNG}"] as? [String: Any] ?? [:]
		let neutral = Self.floats(dng["AsShotNeutral"]).flatMap { $0.count == 3 && $0.allSatisfy { $0 > 0 } ? SIMD3($0[0], $0[1], $0[2]) : nil }
		let matrixKey = ["ColorMatrix2", "ColorMatrix1"].first { Self.floats(dng[$0])?.count == 9 }
		let matrix = matrixKey.flatMap { Self.floats(dng[$0]) }.map { values in
			simd_float3x3(rows: [SIMD3(values[0], values[1], values[2]), SIMD3(values[3], values[4], values[5]), SIMD3(values[6], values[7], values[8])])
		}
		let exposure = Self.floats(dng["BaselineExposure"]).flatMap { $0.count == 1 ? $0[0] : nil }
		let vignette = Self.floats(dng["FixVignetteRadial"]).flatMap(VignetteModel.init(values:))
		self.init(neutral: neutral, colorMatrix: matrix, colorMatrixSource: matrixKey, baselineExposure: exposure, vignette: vignette)
	}

	/// White-balance multipliers per channel: 1 / neutral, normalised so green is 1. All 1 without a neutral.
	public var whiteBalanceGains: SIMD3<Float> {
		guard let neutral else { return .one }
		let gains = 1 / neutral
		return gains / gains.y
	}

	/// White-balanced camera RGB → linear sRGB; identity without a usable colour matrix.
	public var cameraToSRGB: simd_float3x3 {
		colorMatrix.flatMap(ColorTransform.cameraToSRGB(xyzToCamera:)) ?? matrix_identity_float3x3
	}

	/// Linear gain for `BaselineExposure`; 1 when missing.
	public var exposureGain: Float { exp2(baselineExposure ?? 0) }

	/// One line for the first-frame log saying what was found.
	public var summary: String {
		let neutralText = neutral.map { "\($0.x),\($0.y),\($0.z)" } ?? "missing"
		let gains = whiteBalanceGains
		return "neutral=\(neutralText) wb=\(gains.x),\(gains.y),\(gains.z) matrix=\(colorMatrixSource ?? "missing") baselineExposure=\(baselineExposure.map { "\($0)" } ?? "missing") vignette=\(vignette?.summary ?? "missing")"
	}

	/// A number, a numeric string, or an array of either, as floats; nil if any element is not numeric.
	static func floats(_ value: Any?) -> [Float]? {
		if let array = value as? [Any] {
			let numbers = array.compactMap(float)
			return numbers.count == array.count && !numbers.isEmpty ? numbers : nil
		}
		return float(value).map { [$0] }
	}

	private static func float(_ value: Any?) -> Float? {
		if let number = value as? NSNumber { return number.floatValue }
		if let string = value as? String { return Float(string.trimmingCharacters(in: .whitespaces)) }
		return nil
	}
}
