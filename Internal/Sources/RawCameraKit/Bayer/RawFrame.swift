import CoreVideo
import Foundation

/// One Bayer RAW capture, ready for the renderer.
/// `CVPixelBuffer` is immutable once delivered by the photo output, so sharing it across actors is safe.
public struct RawFrame: @unchecked Sendable {
	public let pixelBuffer: CVPixelBuffer
	public let format: BayerFormat
	public let levels: RawLevels
	/// Image-bearing region; the buffer can be wider (the Duo's is 4224 wide, active 4032).
	public let activeArea: ActiveArea
	/// White balance, colour matrix, baseline exposure and lens shading from `{DNG}`.
	public let color: ColorMetadata

	public var width: Int { CVPixelBufferGetWidth(pixelBuffer) }
	public var height: Int { CVPixelBufferGetHeight(pixelBuffer) }
}

/// Black and white code values used to normalise sensor data to 0…1.
public struct RawLevels: Sendable, Equatable {
	public enum Source: String, Sendable { case metadata, fallback }

	public let black: Float
	public let white: Float
	public let source: Source

	/// Reads `BlackLevel` / `WhiteLevel` from the photo's `{DNG}` metadata dictionary;
	/// otherwise black = 0 and white = the format's full-scale value.
	public init(metadata: [String: Any], format: BayerFormat) {
		let dng = metadata["{DNG}"] as? [String: Any] ?? [:]
		let black = Self.average(dng["BlackLevel"])
		let white = Self.average(dng["WhiteLevel"])
		if let white, white > (black ?? 0) {
			self.init(black: black ?? 0, white: white, source: .metadata)
		} else {
			self.init(black: 0, white: Float(format.defaultWhiteLevel), source: .fallback)
		}
	}

	public init(black: Float, white: Float, source: Source) {
		self.black = black
		self.white = white
		self.source = source
	}

	/// DNG levels are a single number or one value per CFA position; average the latter.
	static func average(_ value: Any?) -> Float? {
		if let number = value as? NSNumber { return number.floatValue }
		guard let numbers = value as? [NSNumber], !numbers.isEmpty else { return nil }
		return numbers.map(\.floatValue).reduce(0, +) / Float(numbers.count)
	}
}
