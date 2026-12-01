import Foundation
/// The part of the sensor buffer that holds image data, in buffer pixels.
public struct ActiveArea: Sendable, Equatable {
	public let x: Int
	public let y: Int
	public let width: Int
	public let height: Int

	public init(x: Int, y: Int, width: Int, height: Int) {
		self.x = x
		self.y = y
		self.width = width
		self.height = height
	}

	/// Reads `{DNG}` `ActiveArea` (top, left, bottom, right). Falls back to the whole buffer when it
	/// is missing or does not fit inside a `bufferWidth` × `bufferHeight` buffer.
	public init(metadata: [String: Any], bufferWidth: Int, bufferHeight: Int) {
		let dng = metadata["{DNG}"] as? [String: Any] ?? [:]
		let values = (dng["ActiveArea"] as? [Any])?.compactMap { ($0 as? NSNumber)?.intValue } ?? []
		if values.count == 4 {
			let (top, left, bottom, right) = (values[0], values[1], values[2], values[3])
			if top >= 0, left >= 0, bottom > top, right > left, bottom <= bufferHeight, right <= bufferWidth {
				self.init(x: left, y: top, width: right - left, height: bottom - top)
				return
			}
		}
		self.init(x: 0, y: 0, width: bufferWidth, height: bufferHeight)
	}
}
