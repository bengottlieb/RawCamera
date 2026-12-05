import SharedSettings

/// How far down the camera pipeline the shader goes; each stage includes every earlier one.
/// Raw values match the shader's `stage` uniform.
public enum ProcessingStage: Int, Codable, Sendable, CaseIterable, Comparable {
	case sensor = 1, lensShading, whiteBalance, demosaic, colorMatrix, exposure, toneCurve

	public var title: String {
		switch self {
		case .sensor: "Sensor"
		case .lensShading: "Lens shading"
		case .whiteBalance: "White balance"
		case .demosaic: "Demosaic"
		case .colorMatrix: "Colour matrix"
		case .exposure: "Exposure"
		case .toneCurve: "Tone curve"
		}
	}

	/// Up to white balance there is still one value per photosite, so Mono / CFA tinted applies.
	public var isMosaic: Bool { self < .demosaic }

	/// Stage number, writable so a `Stepper` can bind to it.
	public var number: Int {
		get { rawValue }
		set { self = ProcessingStage(rawValue: newValue) ?? self }
	}

	public static let numbers = sensor.rawValue...toneCurve.rawValue

	public static func < (lhs: Self, rhs: Self) -> Bool { lhs.rawValue < rhs.rawValue }
}

/// Persists the selected stage across launches.
struct ProcessingStageKey: SettingsKey {
	static let defaultValue = ProcessingStage.sensor
}
