import RawCameraKit
import SwiftUI

@main
struct RawCameraApp: App {
	init() {
		RawCameraSetup.configure()
	}

	var body: some Scene {
		WindowGroup {
			CameraScreen()
		}
	}
}
