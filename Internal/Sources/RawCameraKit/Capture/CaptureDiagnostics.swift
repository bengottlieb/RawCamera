import AVFoundation
import Suite

/// One-off console output describing what the device actually delivers, for discovery and on-device verification.
enum CaptureDiagnostics {
	static func logFormats(all: [OSType], bayer: [OSType], preset: String) {
		let names = { (formats: [OSType]) in formats.map(\.fourCharacterCode).joined(separator: ", ") }
		AppLogger.info("RawCamera: RAW formats with \(preset, privacy: .public): all=[\(names(all), privacy: .public)] bayer=[\(names(bayer), privacy: .public)]")
	}

	static func logFirstPhoto(_ photo: AVCapturePhoto, pixelBuffer: CVPixelBuffer) {
		let metadata = photo.properties
		AppLogger.info("RawCamera: photo metadata keys: \(metadata.keys.sorted().joined(separator: ", "), privacy: .public)")
		if let dng = metadata["{DNG}"] {
			AppLogger.info("RawCamera: {DNG} = \(String(describing: dng), privacy: .public)")
			AppLogger.info("RawCamera: {DNG} colour value types: \(colorValueTypes(dng as? [String: Any] ?? [:]), privacy: .public)")
		}
		let attachments = CVBufferCopyAttachments(pixelBuffer, .shouldPropagate) as? [String: Any] ?? [:]
		AppLogger.info("RawCamera: pixel buffer attachment keys: \(attachments.keys.sorted().joined(separator: ", "), privacy: .public)")
		let format = CVPixelBufferGetPixelFormatType(pixelBuffer).fourCharacterCode
		let ioSurface = CVPixelBufferGetIOSurface(pixelBuffer) != nil
		AppLogger.info("RawCamera: buffer \(CVPixelBufferGetWidth(pixelBuffer))x\(CVPixelBufferGetHeight(pixelBuffer)) \(format, privacy: .public) bytesPerRow=\(CVPixelBufferGetBytesPerRow(pixelBuffer)) ioSurface=\(ioSurface)")
	}

	/// Runtime classes of the colour keys (and of their first element), since the dictionary's description quotes numbers.
	private static func colorValueTypes(_ dng: [String: Any]) -> String {
		["AsShotNeutral", "ColorMatrix1", "ColorMatrix2", "BaselineExposure", "FixVignetteRadial"].map { key in
			guard let value = dng[key] else { return "\(key)=missing" }
			let element = (value as? [Any])?.first.map { "[\(type(of: $0))]" } ?? ""
			return "\(key)=\(type(of: value))\(element)"
		}.joined(separator: " ")
	}
}
