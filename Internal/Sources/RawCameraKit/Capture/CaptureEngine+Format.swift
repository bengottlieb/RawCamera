import AVFoundation

extension CaptureEngine {
	/// Picks a 14-bit Bayer format, first under the `.photo` preset, then by walking the device's formats
	/// (largest first) until the photo output offers one.
	func selectBayerFormat(device: AVCaptureDevice) throws -> BayerFormat {
		if let format = bestBayerFormat(context: "preset .photo") { return format }

		for deviceFormat in device.formats.reversed() {
			try device.lockForConfiguration()
			device.activeFormat = deviceFormat
			device.unlockForConfiguration()
			let dimensions = CMVideoFormatDescriptionGetDimensions(deviceFormat.formatDescription)
			if let format = bestBayerFormat(context: "format \(dimensions.width)x\(dimensions.height)") { return format }
		}
		throw CaptureError.noBayerFormat(available: rawPixelFormats)
	}

	private func bestBayerFormat(context: String) -> BayerFormat? {
		let bayer = rawPixelFormats.filter(Self.isBayer)
		CaptureDiagnostics.logFormats(all: rawPixelFormats, bayer: bayer, preset: context)
		return bayer.lazy.compactMap { BayerFormat(pixelFormat: $0) }.first
	}

	// The RAW APIs below are unavailable on macOS; the package also builds there only so the pure tests can run.
	var rawPixelFormats: [OSType] {
		#if os(iOS)
			output.availableRawPhotoPixelFormatTypes
		#else
			[]
		#endif
	}

	static func isBayer(_ format: OSType) -> Bool {
		#if os(iOS)
			AVCapturePhotoOutput.isBayerRAWPixelFormat(format)
		#else
			false
		#endif
	}

	func makeRawSettings(for format: BayerFormat) -> AVCapturePhotoSettings {
		#if os(iOS)
			AVCapturePhotoSettings(rawPixelFormatType: format.pixelFormat)
		#else
			AVCapturePhotoSettings()
		#endif
	}
}
