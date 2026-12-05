import AVFoundation
import Chronicle
import Observation
import Suite

/// Drives the RAW capture loop and hands each Bayer frame to the renderer.
@Observable @MainActor public final class CameraModel {
	public enum State: Equatable {
		case starting, unauthorized, unavailable(String), running
	}

	public private(set) var state = State.starting
	public private(set) var formatName: String?
	public private(set) var framesPerSecond = 0.0
	public internal(set) var isSaving = false

	@ObservationIgnored let renderer: BayerRenderer?
	@ObservationIgnored let engine = CaptureEngine()
	@ObservationIgnored private var meter = FrameRateMeter()
	@ObservationIgnored private var frameCount = 0

	public init() {
		do {
			renderer = BayerRenderer(pipeline: try BayerPipeline())
		} catch {
			renderer = nil
			state = .unavailable(error.localizedDescription)
			Chronicle.error(error, description: "Metal pipeline setup failed")
			AppLogger.error("RawCamera: Metal pipeline setup failed: \(error.localizedDescription, privacy: .public)")
		}
	}

	/// Runs the capture loop until the calling task is cancelled (view disappears or app backgrounds).
	public func run() async {
		guard renderer != nil, await prepare(), !Task.isCancelled else { return }
		let videoFrames = engine.video.makeStream()
		let videoTask = Task { await receiveVideo(videoFrames) }
		defer { videoTask.cancel() }
		await engine.start()
		state = .running
		AppLogger.info("RawCamera: capture loop started")
		while !Task.isCancelled {
			await waitOutInterruption()
			do {
				receive(try await engine.capture())
			} catch {
				Chronicle.error(error, description: "RAW capture failed")
				AppLogger.error("RawCamera: capture failed: \(String(describing: error), privacy: .public)")
				try? await Task.sleep(for: .milliseconds(250))
			}
		}
		await engine.stop()
		meter = FrameRateMeter()
		framesPerSecond = 0
		AppLogger.info("RawCamera: capture loop stopped")
	}

	/// Logs an interruption once at its start and once at its end, suspending the loop in between.
	private func waitOutInterruption() async {
		guard let reason = await engine.interruptionReason else { return }
		AppLogger.info("RawCamera: capture interrupted: \(reason, privacy: .public)")
		Chronicle.track("capture interrupted", description: reason)
		await engine.waitWhileInterrupted()
		AppLogger.info("RawCamera: capture resumed")
	}

	private func prepare() async -> Bool {
		guard await AVCaptureDevice.requestAccess(for: .video) else {
			state = .unauthorized
			return false
		}
		do {
			formatName = try await engine.configure().name
			return true
		} catch {
			state = .unavailable(error.localizedDescription)
			Chronicle.error(error, description: "Capture session setup failed")
			return false
		}
	}

	private func receive(_ frame: RawFrame) {
		framesPerSecond = meter.tick()
		frameCount += 1
		do {
			try renderer?.show(frame)
		} catch {
			Chronicle.error(error, description: "Bayer texture wrap failed")
			AppLogger.error("RawCamera: texture wrap failed: \(error.localizedDescription, privacy: .public)")
		}
		if frameCount == 1 {
			AppLogger.info("RawCamera: colour metadata \(frame.color.summary, privacy: .public)")
		}
		if frameCount == 1 || frameCount.isMultiple(of: 10) {
			let levels = frame.levels
			let stage = renderer?.stage.rawValue ?? 0
			AppLogger.info("RawCamera: frame \(self.frameCount) \(frame.width)x\(frame.height) active=\(frame.activeArea.width)x\(frame.activeArea.height)@\(frame.activeArea.x),\(frame.activeArea.y) fps=\(self.framesPerSecond, format: .fixed(precision: 2)) black=\(levels.black) white=\(levels.white) levels=\(levels.source.rawValue, privacy: .public) stage=\(stage)")
		}
	}
}
