import Photos
import Suite

/// Adds JPEG data to the Photos library with add-only access.
enum PhotoLibrarySaver {
	/// Returns the new asset's local identifier.
	static func save(jpeg: Data) async throws -> String {
		let status = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
		guard status == .authorized || status == .limited else { throw ExportError.notAuthorized }

		let identifier = ThreadsafeMutex<String?>(nil)
		try await PHPhotoLibrary.shared().performChanges {
			let request = PHAssetCreationRequest.forAsset()
			request.addResource(with: .photo, data: jpeg, options: nil)
			identifier.set(request.placeholderForCreatedAsset?.localIdentifier)
		}
		let created = identifier.value ?? "unknown"
		AppLogger.info("RawCamera: saved \(jpeg.count) byte JPEG to Photos as asset \(created, privacy: .public)")
		return created
	}
}
