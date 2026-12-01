/// Smoothed captures-per-second. Smooths the frame interval, not the per-frame rate: photo delivery
/// is bursty, and averaging 1/interval overweights the short gaps (it read ~30 fps at a real ~11 fps).
struct FrameRateMeter {
	private let clock = ContinuousClock()
	private var last: ContinuousClock.Instant?
	private var interval = 0.0

	/// Records a frame and returns the smoothed rate (0 until the second frame).
	mutating func tick() -> Double {
		let now = clock.now
		defer { last = now }
		guard let last else { return 0 }
		let seconds = (now - last) / .seconds(1)
		interval = interval == 0 ? seconds : interval * 0.9 + seconds * 0.1
		return interval > 0 ? 1 / interval : 0
	}
}
