import AVFoundation
import Synchronization

/// Bridges one RAW `capturePhoto` request to an async continuation.
final class PhotoCaptureDelegate: NSObject, AVCapturePhotoCaptureDelegate, Sendable {
	private let format: BayerFormat
	private let logsMetadata: Bool
	private let continuation: Mutex<CheckedContinuation<RawFrame, Error>?>

	init(format: BayerFormat, logsMetadata: Bool, continuation: CheckedContinuation<RawFrame, Error>) {
		self.format = format
		self.logsMetadata = logsMetadata
		self.continuation = Mutex(continuation)
	}

	func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: Error?) {
		if let error { return finish(.failure(error)) }
		guard let pixelBuffer = photo.pixelBuffer else { return finish(.failure(CaptureError.noPixelBuffer)) }
		if logsMetadata { CaptureDiagnostics.logFirstPhoto(photo, pixelBuffer: pixelBuffer) }
		let metadata = photo.properties
		let levels = RawLevels(metadata: metadata, format: format)
		let area = ActiveArea(metadata: metadata, bufferWidth: CVPixelBufferGetWidth(pixelBuffer), bufferHeight: CVPixelBufferGetHeight(pixelBuffer))
		finish(.success(RawFrame(pixelBuffer: pixelBuffer, format: format, levels: levels, activeArea: area, color: ColorMetadata(metadata: metadata))))
	}

	func photoOutput(_ output: AVCapturePhotoOutput, didFinishCaptureFor resolvedSettings: AVCaptureResolvedPhotoSettings, error: Error?) {
		// Normally already resumed with the photo; this only matters if no photo was ever delivered.
		finish(.failure(error ?? CaptureError.noPixelBuffer))
	}

	private func finish(_ result: Result<RawFrame, Error>) {
		continuation.withLock { pending in
			pending?.resume(with: result)
			pending = nil
		}
	}
}

extension AVCapturePhoto {
	/// `metadata`, which is unavailable on macOS (the package builds there only for the pure tests).
	var properties: [String: Any] {
		#if os(iOS)
			metadata
		#else
			[:]
		#endif
	}
}
