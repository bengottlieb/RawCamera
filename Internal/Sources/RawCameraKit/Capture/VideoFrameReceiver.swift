import AVFoundation
import Suite
import Synchronization

/// One ISP-processed BGRA video frame. The buffer is not mutated after delivery.
struct VideoFrame: @unchecked Sendable {
	let pixelBuffer: CVPixelBuffer
}

/// Receives the processed video feed on its dispatch queue and forwards frames into an `AsyncStream`,
/// but only while comparison is enabled, so the raw-only mode does no extra work.
final class VideoFrameReceiver: NSObject, AVCaptureVideoDataOutputSampleBufferDelegate, Sendable {
	/// The delegate queue AVFoundation requires; the app's only dispatch queue.
	let queue = DispatchQueue(label: "com.standalone.RawCamera.video")

	private struct State {
		var isEnabled = false
		var hasLogged = false
		var continuation: AsyncStream<VideoFrame>.Continuation?
	}
	private let state = Mutex(State())

	var isEnabled: Bool {
		get { state.withLock { $0.isEnabled } }
		set { state.withLock { $0.isEnabled = newValue } }
	}

	/// A fresh stream for one run of the capture loop; it replaces (and finishes) any earlier one.
	func makeStream() -> AsyncStream<VideoFrame> {
		let (stream, continuation) = AsyncStream.makeStream(of: VideoFrame.self, bufferingPolicy: .bufferingNewest(1))
		let previous = state.withLock { state in
			defer { state.continuation = continuation }
			return state.continuation
		}
		previous?.finish()
		return stream
	}

	func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
		guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
		let (continuation, shouldLog) = state.withLock { state in
			defer { state.hasLogged = true }
			return (state.isEnabled ? state.continuation : nil, !state.hasLogged)
		}
		if shouldLog {
			let format = CVPixelBufferGetPixelFormatType(pixelBuffer).fourCharacterCode
			AppLogger.info("RawCamera: video frames \(CVPixelBufferGetWidth(pixelBuffer))x\(CVPixelBufferGetHeight(pixelBuffer)) \(format, privacy: .public) rotation=\(connection.videoRotationAngle)")
		}
		continuation?.yield(VideoFrame(pixelBuffer: pixelBuffer))
	}
}
