import Chronicle
import Suite

extension CameraModel {
	/// Turns the processed feed on or off. Off, the video delegate drops frames before they leave its queue.
	public func setComparing(_ isComparing: Bool) {
		engine.video.isEnabled = isComparing
		renderer?.isComparing = isComparing
		AppLogger.info("RawCamera: compare \(isComparing ? "on" : "off", privacy: .public)")
	}

	/// The compare wipe position in view space, 0...1 along the divider's axis.
	public func setWipe(_ position: Double) {
		renderer?.wipe = position
	}

	/// Which way the compare divider runs: vertical (raw left) or horizontal (raw above).
	public func setWipeAxis(_ axis: WipeAxis) {
		renderer?.wipeAxis = axis
		AppLogger.info("RawCamera: compare divider \(axis.rawValue, privacy: .public)")
	}

	/// Hands processed frames to the renderer until the stream ends or the run is cancelled.
	func receiveVideo(_ frames: AsyncStream<VideoFrame>) async {
		for await frame in frames {
			do {
				try renderer?.showProcessed(frame)
			} catch {
				Chronicle.error(error, description: "Video texture wrap failed")
				AppLogger.error("RawCamera: video texture wrap failed: \(error.localizedDescription, privacy: .public)")
			}
		}
	}
}
