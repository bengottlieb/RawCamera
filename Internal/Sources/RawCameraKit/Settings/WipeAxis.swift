import SharedSettings

/// Direction of the compare divider line. Vertical: raw left, processed right, dragged left/right.
/// Horizontal: raw above, processed below, dragged up/down. Raw values match the shader's `wipeAxis`.
public enum WipeAxis: String, Codable, Sendable {
	case vertical, horizontal

	public var toggled: Self { self == .vertical ? .horizontal : .vertical }

	var shaderValue: UInt32 { self == .vertical ? 0 : 1 }
}

/// Persists the compare divider's orientation; `-WipeAxisKey horizontal` selects it for one launch.
struct WipeAxisKey: SettingsKey {
	static let defaultValue = WipeAxis.vertical
}
