import Achtung
import Chronicle
import Suite

/// One-time app launch setup for the shared frameworks.
public enum RawCameraSetup {
	@MainActor public static func configure() {
		do {
			try Chronicle.instance.configure()
		} catch {
			AppLogger.error("RawCamera: Chronicle setup failed: \(error.localizedDescription, privacy: .public)")
		}
		Achtung.instance.setup()
	}
}
