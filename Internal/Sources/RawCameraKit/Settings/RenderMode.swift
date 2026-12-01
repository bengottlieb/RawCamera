import SharedSettings

/// How Bayer samples are shown. Neither mode demosaics.
public enum RenderMode: String, Codable, Sendable, CaseIterable, Identifiable {
	case mono, cfa

	public var id: Self { self }

	public var title: String {
		switch self {
		case .mono: "Mono"
		case .cfa: "CFA tinted"
		}
	}
}

/// Persists the selected mode across launches.
struct RenderModeKey: SettingsKey {
	static let defaultValue = RenderMode.mono
}
