import Suite

extension CameraModel {
	/// How far down the processing pipeline the live view (and the shutter's JPEG) goes.
	public func setStage(_ stage: ProcessingStage) {
		renderer?.stage = stage
		AppLogger.info("RawCamera: stage \(stage.rawValue) \(stage.title, privacy: .public)")
	}
}
