import AVFoundation
import Suite

extension CaptureEngine {
	/// Adds the ISP-processed video feed used by the compare view. Call inside a session configuration block.
	func addVideoOutput() {
		videoOutput.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA]
		videoOutput.alwaysDiscardsLateVideoFrames = true
		videoOutput.setSampleBufferDelegate(video, queue: video.queue)
		guard session.canAddOutput(videoOutput) else {
			AppLogger.error("RawCamera: cannot add video data output; compare view unavailable")
			return
		}
		session.addOutput(videoOutput)
		// Keep the sensor's landscape-native orientation, matching the Bayer buffer, so the shader's rotation applies to both.
		if let connection = videoOutput.connection(with: .video), connection.isVideoRotationAngleSupported(0) {
			connection.videoRotationAngle = 0
		}
	}
}
