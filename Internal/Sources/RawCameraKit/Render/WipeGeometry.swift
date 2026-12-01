/// Converts the compare wipe between view space (where the SwiftUI divider is drawn) and
/// image space (where the shader splits raw from processed).
public enum WipeGeometry {
	public static let defaultPosition = 0.5

	/// Wipe position for a touch at `x` in a view `width` points wide, clamped to 0...1.
	public static func position(touchX x: Double, width: Double) -> Double {
		guard width > 0 else { return defaultPosition }
		return min(max(x / width, 0), 1)
	}

	/// Maps a view-space wipe into the aspect-fitted image quad, whose clip-space x scale is `scaleX`.
	public static func imagePosition(viewPosition: Double, scaleX: Double) -> Double {
		guard scaleX > 0 else { return viewPosition }
		return (viewPosition - (1 - scaleX) / 2) / scaleX
	}
}
