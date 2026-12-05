import SharedSettings

/// Persists whether the top stats bar is collapsed to a bullet; `-StatsCollapsedKey YES` selects it for one launch.
struct StatsCollapsedKey: SettingsKey {
	static let defaultValue = false
}
