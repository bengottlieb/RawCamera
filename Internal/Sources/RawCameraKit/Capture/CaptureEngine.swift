import AVFoundation

/// Owns the capture session (RAW stills plus the processed video feed for the compare view) and fires RAW stills. Isolated to its own actor so session work stays off the main actor.
actor CaptureEngine {
	let session = AVCaptureSession()
	let output = AVCapturePhotoOutput()
	let videoOutput = AVCaptureVideoDataOutput()
	/// Processed-feed receiver; `Sendable`, so the main actor can toggle it and read its stream directly.
	nonisolated let video = VideoFrameReceiver()
	private(set) var format: BayerFormat?
	private var activeRuns = 0
	private var inFlight: [Int64: PhotoCaptureDelegate] = [:]
	private var hasLoggedPhoto = false
	/// Interruption state; see `CaptureEngine+Interruption`.
	var interruption: String?
	var interruptionWaiters: [UUID: CheckedContinuation<Void, Never>] = [:]
	var interruptionObservers: [any NSObjectProtocol] = []

	/// Builds the session once and returns the Bayer format it will capture in.
	func configure() throws -> BayerFormat {
		if let format { return format }
		guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back) else { throw CaptureError.noCamera }
		let input = try AVCaptureDeviceInput(device: device)

		session.beginConfiguration()
		session.sessionPreset = .photo
		if session.canAddInput(input) { session.addInput(input) }
		if session.canAddOutput(output) { session.addOutput(output) }
		addVideoOutput()
		session.commitConfiguration()
		observeInterruptions()

		// RAW support must survive adding the video output; the format log below shows what is still offered.

		let chosen = try selectBayerFormat(device: device)
		format = chosen
		return chosen
	}

	/// Reference counted so overlapping start/stop from quick foreground/background flips never stop a live loop.
	func start() {
		activeRuns += 1
		if !session.isRunning { session.startRunning() }
	}

	func stop() {
		activeRuns = max(0, activeRuns - 1)
		guard activeRuns == 0 else { return }
		if session.isRunning { session.stopRunning() }
		endInterruption()
	}

	/// Captures one Bayer RAW still and returns its buffer once the photo output delivers it.
	func capture() async throws -> RawFrame {
		guard let format, session.isRunning, output.connection(with: .video)?.isActive == true else { throw CaptureError.notRunning }
		let settings = makeRawSettings(for: format)
		settings.photoQualityPrioritization = .speed
		settings.flashMode = .off
		#if os(iOS)
			// Every frame is a real photo capture; without this the system shutter sound plays on each one.
			if output.isShutterSoundSuppressionSupported { settings.isShutterSoundSuppressionEnabled = true }
		#endif
		let logsMetadata = !hasLoggedPhoto
		hasLoggedPhoto = true
		let id = settings.uniqueID
		defer { inFlight[id] = nil }

		return try await withCheckedThrowingContinuation { continuation in
			let delegate = PhotoCaptureDelegate(format: format, logsMetadata: logsMetadata, continuation: continuation)
			inFlight[id] = delegate
			output.capturePhoto(with: settings, delegate: delegate)
		}
	}
}
