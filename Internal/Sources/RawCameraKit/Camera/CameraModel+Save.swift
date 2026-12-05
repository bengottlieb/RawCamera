import Achtung
import Chronicle
import ImageIO
import Suite

extension CameraModel {
	/// Saves the frame currently on screen, rendered with `mode` up to `stage`, as a JPEG in Photos.
	public func saveCurrentFrame(mode: RenderMode, stage: ProcessingStage) async {
		guard !isSaving, let renderer else { return }
		isSaving = true
		defer { isSaving = false }
		do {
			guard let frame = renderer.current?.frame else { throw ExportError.noFrame }
			let jpeg = try await FrameExporter(pipeline: renderer.pipeline).jpegData(for: frame, mode: mode, stage: stage)
			AppLogger.info("RawCamera: encoded JPEG \(Self.pixelSize(of: jpeg), privacy: .public) mode=\(mode.rawValue, privacy: .public) stage=\(stage.rawValue)")
			let identifier = try await PhotoLibrarySaver.save(jpeg: jpeg)
			Chronicle.track("photo_saved", context: ["asset": .string(identifier), "mode": .string(mode.rawValue), "stage": .int(stage.rawValue)])
			await Achtung.instance.show(toast: Achtung.Toast("Saved", .custom))
		} catch {
			Chronicle.error(error, description: "Saving JPEG to Photos failed")
			await Achtung.show(title: "Couldn't Save Photo", error: error)
		}
	}

	/// Pixel dimensions read back from the encoded JPEG header, for the save log.
	static func pixelSize(of jpeg: Data) -> String {
		guard let source = CGImageSourceCreateWithData(jpeg as CFData, nil),
			  let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
			  let width = properties[kCGImagePropertyPixelWidth], let height = properties[kCGImagePropertyPixelHeight] else { return "unknown size" }
		return "\(width)x\(height)"
	}
}
