import CoreVideo
import Suite

/// Colour filter array arrangement of a Bayer buffer, named by its top-left 2×2 block.
/// Raw values match the shader's `cfa` uniform.
public enum CFALayout: UInt32, Sendable, CaseIterable {
	case rggb = 0, grbg = 1, gbrg = 2, bggr = 3

	/// Colour channel (0 = R, 1 = G, 2 = B) at a sensor coordinate.
	public func channel(x: Int, y: Int) -> Int {
		let position = (y & 1) * 2 + (x & 1)
		switch self {
		case .rggb: return [0, 1, 1, 2][position]
		case .grbg: return [1, 0, 2, 1][position]
		case .gbrg: return [1, 2, 0, 1][position]
		case .bggr: return [2, 1, 1, 0][position]
		}
	}

	public var name: String { String(describing: self).uppercased() }
}

/// What a Bayer RAW pixel format type tells us: CFA layout and bit depth.
public struct BayerFormat: Sendable, Equatable {
	public let pixelFormat: OSType
	public let layout: CFALayout
	public let bitDepth: Int

	public init?(pixelFormat: OSType) {
		switch pixelFormat {
		case kCVPixelFormatType_14Bayer_RGGB: layout = .rggb
		case kCVPixelFormatType_14Bayer_GRBG: layout = .grbg
		case kCVPixelFormatType_14Bayer_GBRG: layout = .gbrg
		case kCVPixelFormatType_14Bayer_BGGR: layout = .bggr
		default: return nil
		}
		self.pixelFormat = pixelFormat
		self.bitDepth = 14
	}

	/// Largest code value the format can hold, used when the photo carries no white level.
	public var defaultWhiteLevel: Int { (1 << bitDepth) - 1 }

	/// For example "rgg4 · 14-bit RGGB".
	public var name: String { "\(pixelFormat.fourCharacterCode) · \(bitDepth)-bit \(layout.name)" }
}
