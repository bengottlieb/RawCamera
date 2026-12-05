import CoreImage
import Metal

/// Renders a frame at full sensor resolution with the on-screen shader, then encodes it as JPEG.
@MainActor struct FrameExporter {
	let pipeline: BayerPipeline

	func jpegData(for frame: RawFrame, mode: RenderMode, stage: ProcessingStage) async throws -> Data {
		let raw = try pipeline.texture(for: frame)
		let target = try await render(raw, mode: mode, stage: stage)
		let srgb = CGColorSpace(name: CGColorSpace.sRGB)!
		// Core Image's origin is bottom-left, Metal's top-left: flip vertically.
		guard let image = CIImage(mtlTexture: target, options: [.colorSpace: srgb])?.oriented(.downMirrored) else { throw ExportError.imageCreation }
		return try await Self.encodeJPEG(image, colorSpace: srgb)
	}

	/// Output is portrait: the rotated active area fills the target exactly (3024×4032 on the Duo).
	private func render(_ raw: RawTexture, mode: RenderMode, stage: ProcessingStage) async throws -> any MTLTexture {
		let descriptor = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: BayerPipeline.outputPixelFormat, width: raw.frame.activeArea.height, height: raw.frame.activeArea.width, mipmapped: false)
		descriptor.usage = [.renderTarget, .shaderRead]
		descriptor.storageMode = .private
		let pass = MTLRenderPassDescriptor()
		guard let target = pipeline.device.makeTexture(descriptor: descriptor), let buffer = pipeline.queue.makeCommandBuffer() else { throw RenderError.noTarget }
		pass.colorAttachments[0].texture = target
		pass.colorAttachments[0].loadAction = .clear
		pass.colorAttachments[0].storeAction = .store
		guard let encoder = buffer.makeRenderCommandEncoder(descriptor: pass) else { throw RenderError.noTarget }
		pipeline.encode(raw, mode: mode, stage: stage, scale: .one, into: encoder)
		encoder.endEncoding()

		await withCheckedContinuation { continuation in
			buffer.addCompletedHandler { _ in continuation.resume() }
			buffer.commit()
		}
		withExtendedLifetime(raw) {}
		return target
	}

	/// The GPU readback and JPEG compression run off the main actor.
	@concurrent private static func encodeJPEG(_ image: CIImage, colorSpace srgb: CGColorSpace) async throws -> Data {
		let context = CIContext()
		let options = [CIImageRepresentationOption(rawValue: kCGImageDestinationLossyCompressionQuality as String): 0.9]
		guard let data = context.jpegRepresentation(of: image, colorSpace: srgb, options: options) else { throw ExportError.jpegEncoding }
		return data
	}
}

enum ExportError: LocalizedError {
	case imageCreation, jpegEncoding, notAuthorized, noFrame

	var errorDescription: String? {
		switch self {
		case .imageCreation: "Could not read the rendered frame."
		case .jpegEncoding: "Could not encode the frame as JPEG."
		case .notAuthorized: "RawCamera is not allowed to add photos. Enable it in Settings › Privacy › Photos."
		case .noFrame: "No RAW frame has arrived yet."
		}
	}
}
