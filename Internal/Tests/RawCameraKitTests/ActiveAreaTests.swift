import Testing
@testable import RawCameraKit

struct ActiveAreaTests {
	@Test func duoActiveAreaCropsPaddingColumns() {
		let metadata: [String: Any] = ["{DNG}": ["ActiveArea": [0, 0, 3024, 4032]]]
		let area = ActiveArea(metadata: metadata, bufferWidth: 4224, bufferHeight: 3024)
		#expect(area == ActiveArea(x: 0, y: 0, width: 4032, height: 3024))
	}

	@Test func offsetActiveAreaUsesTopLeftOrigin() {
		let metadata: [String: Any] = ["{DNG}": ["ActiveArea": [2, 1, 3022, 4031]]]
		let area = ActiveArea(metadata: metadata, bufferWidth: 4224, bufferHeight: 3024)
		#expect(area == ActiveArea(x: 1, y: 2, width: 4030, height: 3020))
	}

	@Test(arguments: [nil, [0, 0, 3024], [0, 0, 4000, 4032], [10, 10, 5, 4032]] as [[Int]?])
	func missingOrInvalidFallsBackToWholeBuffer(activeArea: [Int]?) {
		let metadata: [String: Any] = activeArea.map { ["{DNG}": ["ActiveArea": $0]] } ?? [:]
		let area = ActiveArea(metadata: metadata, bufferWidth: 4224, bufferHeight: 3024)
		#expect(area == ActiveArea(x: 0, y: 0, width: 4224, height: 3024))
	}
}
