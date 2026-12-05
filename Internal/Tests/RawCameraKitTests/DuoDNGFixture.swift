import Foundation

/// The colour keys of the iPhone Duo's real `{DNG}` dictionary (rear wide camera, logged 2026-12-01).
enum DuoDNGFixture {
	static let neutral = [0.5320171713829041, 1, 0.3647048473358154]
	static let colorMatrix1 = [1.104526400566101, -0.5064690113067627, -0.203751802444458, -0.3926585912704468, 1.438327789306641, -0.01194959692656994, -0.02741331793367863, 0.1448327898979187, 0.5488790273666382]
	static let colorMatrix2 = [0.8117119073867798, -0.2800345122814178, -0.1132982820272446, -0.388371467590332, 1.275677442550659, 0.08973740041255951, -0.08624348789453506, 0.2081394344568253, 0.3980814218521118]
	static let baselineExposure = 1.00553822517395
	static let vignette = [2.989148616790771, -2.516910552978516, 9.304564476013184, -14.42913150787354, 7.649284839630127, 0.5005790486, 0.5065954404]

	/// As delivered: arrays of NSNumber.
	static var metadata: [String: Any] {
		["{DNG}": [
			"ActiveArea": [0, 0, 3024, 4032],
			"AsShotNeutral": neutral.map(NSNumber.init(value:)),
			"BaselineExposure": NSNumber(value: baselineExposure),
			"BlackLevel": 2112,
			"ColorMatrix1": colorMatrix1.map(NSNumber.init(value:)),
			"ColorMatrix2": colorMatrix2.map(NSNumber.init(value:)),
			"FixVignetteRadial": vignette.map(NSNumber.init(value:)),
			"WhiteLevel": 16383,
		] as [String: Any]]
	}

	/// The same values as strings, the way the dictionary's description prints them.
	static var stringMetadata: [String: Any] {
		["{DNG}": [
			"AsShotNeutral": neutral.map { "\($0)" },
			"BaselineExposure": "\(baselineExposure)",
			"ColorMatrix2": colorMatrix2.map { "\($0)" },
			"FixVignetteRadial": vignette.map { "\($0)" },
		] as [String: Any]]
	}
}
