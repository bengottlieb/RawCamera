import AVFoundation

extension CaptureEngine {
	/// Why the session is currently interrupted, or nil while it can capture.
	var interruptionReason: String? { interruption }

	/// Returns at once unless the session is interrupted; otherwise suspends until the interruption ends, the last run stops, or the task is cancelled.
	func waitWhileInterrupted() async {
		guard interruption != nil, !Task.isCancelled else { return }
		let id = UUID()
		await withTaskCancellationHandler {
			await withCheckedContinuation { continuation in
				interruptionWaiters[id] = continuation
			}
		} onCancel: {
			Task { await self.resumeWaiter(id) }
		}
	}

	/// Watches the session's interruption notifications. Called once, from `configure()`.
	func observeInterruptions() {
		#if os(iOS)
			let center = NotificationCenter.default
			interruptionObservers.append(center.addObserver(forName: AVCaptureSession.wasInterruptedNotification, object: session, queue: nil) { [weak self] note in
				let raw = note.userInfo?[AVCaptureSessionInterruptionReasonKey] as? Int
				let reason = raw.flatMap(AVCaptureSession.InterruptionReason.init(rawValue:)).map(Self.describe) ?? "unknown"
				Task { await self?.beginInterruption(reason) }
			})
			interruptionObservers.append(center.addObserver(forName: AVCaptureSession.interruptionEndedNotification, object: session, queue: nil) { [weak self] _ in
				Task { await self?.endInterruption() }
			})
		#endif
	}

	func beginInterruption(_ reason: String) {
		interruption = reason
	}

	/// Clears the interruption and wakes every waiting loop.
	func endInterruption() {
		interruption = nil
		let waiters = interruptionWaiters.values
		interruptionWaiters.removeAll()
		waiters.forEach { $0.resume() }
	}

	private func resumeWaiter(_ id: UUID) {
		interruptionWaiters.removeValue(forKey: id)?.resume()
	}

	#if os(iOS)
		nonisolated static func describe(_ reason: AVCaptureSession.InterruptionReason) -> String {
			switch reason {
			case .videoDeviceNotAvailableInBackground: "video device not available in background"
			case .audioDeviceInUseByAnotherClient: "audio device in use by another client"
			case .videoDeviceInUseByAnotherClient: "video device in use by another client"
			case .videoDeviceNotAvailableWithMultipleForegroundApps: "video device not available with multiple foreground apps"
			case .videoDeviceNotAvailableDueToSystemPressure: "video device not available due to system pressure"
			case .sensitiveContentMitigationActivated: "sensitive content mitigation activated"
			@unknown default: "reason \(reason.rawValue)"
			}
		}
	#endif
}
