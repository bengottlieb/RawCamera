/// Converts the compare wipe between view space (where the SwiftUI divider is drawn) and
/// image space (where the shader splits raw from processed). Both work along one axis: x for a
/// vertical divider, y for a horizontal one.
public enum WipeGeometry {
	public static let defaultPosition = 0.5

	/// Wipe position for a touch at `touch` along a view `length` points long, clamped to 0...1.
	public static func position(touch: Double, length: Double) -> Double {
		guard length > 0 else { return defaultPosition }
		return min(max(touch / length, 0), 1)
	}

	/// Maps a view-space wipe into the centred image quad, whose clip-space scale along the axis is `scale`:
	/// below 1 the image is letterboxed, above 1 (aspect fill) it overflows the view and is clipped.
	public static func imagePosition(viewPosition: Double, scale: Double) -> Double {
		guard scale > 0 else { return viewPosition }
		return (viewPosition - (1 - scale) / 2) / scale
	}
}
