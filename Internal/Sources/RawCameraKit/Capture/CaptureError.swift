import Foundation
import Suite

enum CaptureError: LocalizedError {
	case noCamera
	case noBayerFormat(available: [OSType])
	case notRunning
	case noPixelBuffer

	var errorDescription: String? {
		switch self {
		case .noCamera: "This device has no rear wide-angle camera."
		case .noBayerFormat(let available):
			"The rear camera offers no supported Bayer RAW format (available: \(available.map(\.fourCharacterCode).joined(separator: ", ")))."
		case .notRunning: "The capture session is not running."
		case .noPixelBuffer: "The RAW photo carried no pixel buffer."
		}
	}
}
