import CoreVideo
import Metal
@testable import RawCameraKit

/// An 8×8 14-bit BGGR buffer with one constant code value per CFA channel, rendered offscreen by the real
/// pipeline. Output is portrait: output (x, y) shows sensor (y, 7 - x).
@MainActor struct SyntheticBayer {
	static let size = 8
	let frame: RawFrame

	/// `codes` are the R, G, B code values; levels are black 0, white 1000.
	init(codes: SIMD3<UInt16>, color: ColorMetadata) throws {
		var buffer: CVPixelBuffer?
		let attributes: [String: Any] = [kCVPixelBufferIOSurfacePropertiesKey as String: [:], kCVPixelBufferMetalCompatibilityKey as String: true]
		let status = CVPixelBufferCreate(nil, Self.size, Self.size, kCVPixelFormatType_14Bayer_BGGR, attributes as CFDictionary, &buffer)
		guard status == kCVReturnSuccess, let buffer else { throw SyntheticError.bufferCreation(status) }
		CVPixelBufferLockBaseAddress(buffer, [])
		let base = CVPixelBufferGetBaseAddress(buffer)!
		let rowBytes = CVPixelBufferGetBytesPerRow(buffer)
		for y in 0..<Self.size {
			let row = (base + y * rowBytes).assumingMemoryBound(to: UInt16.self)
			for x in 0..<Self.size { row[x] = codes[CFALayout.bggr.channel(x: x, y: y)] }
		}
		CVPixelBufferUnlockBaseAddress(buffer, [])
		let format = BayerFormat(pixelFormat: kCVPixelFormatType_14Bayer_BGGR)!
		let area = ActiveArea(x: 0, y: 0, width: Self.size, height: Self.size)
		frame = RawFrame(pixelBuffer: buffer, format: format, levels: RawLevels(black: 0, white: 1000, source: .metadata), activeArea: area, color: color)
	}

	/// Renders at `stage` and returns the BGRA output pixel at (x, y) as 0…1 RGB. With `compare`, a solid
	/// blue processed frame is shown past the image-space wipe along its axis.
	func render(stage: ProcessingStage, mode: RenderMode = .mono, scale: SIMD2<Float> = .one, compare: (wipe: Float, axis: WipeAxis)? = nil, x: Int, y: Int) async throws -> SIMD3<Float> {
		let pipeline = try BayerPipeline()
		let raw = try pipeline.texture(for: frame)
		let processed = try compare.map { _ in try pipeline.texture(for: VideoFrame(pixelBuffer: Self.solidBlue())) }
		let descriptor = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: BayerPipeline.outputPixelFormat, width: Self.size, height: Self.size, mipmapped: false)
		descriptor.usage = [.renderTarget]
		descriptor.storageMode = .shared
		let pass = MTLRenderPassDescriptor()
		guard let target = pipeline.device.makeTexture(descriptor: descriptor), let buffer = pipeline.queue.makeCommandBuffer() else { throw SyntheticError.render }
		pass.colorAttachments[0].texture = target
		pass.colorAttachments[0].loadAction = .clear
		pass.colorAttachments[0].storeAction = .store
		guard let encoder = buffer.makeRenderCommandEncoder(descriptor: pass) else { throw SyntheticError.render }
		pipeline.encode(raw, processed: processed, wipe: compare?.wipe ?? 1, axis: compare?.axis ?? .vertical, mode: mode, stage: stage, scale: scale, into: encoder)
		encoder.endEncoding()
		await withCheckedContinuation { continuation in
			buffer.addCompletedHandler { _ in continuation.resume() }
			buffer.commit()
		}
		withExtendedLifetime((raw, processed)) {}
		var bgra = [UInt8](repeating: 0, count: 4)
		target.getBytes(&bgra, bytesPerRow: 4 * Self.size, from: MTLRegionMake2D(x, y, 1, 1), mipmapLevel: 0)
		return SIMD3(Float(bgra[2]), Float(bgra[1]), Float(bgra[0])) / 255
	}

	/// A `size`×`size` BGRA buffer of pure blue, standing in for the ISP-processed feed.
	private static func solidBlue() throws -> CVPixelBuffer {
		var buffer: CVPixelBuffer?
		let attributes: [String: Any] = [kCVPixelBufferIOSurfacePropertiesKey as String: [:], kCVPixelBufferMetalCompatibilityKey as String: true]
		let status = CVPixelBufferCreate(nil, size, size, kCVPixelFormatType_32BGRA, attributes as CFDictionary, &buffer)
		guard status == kCVReturnSuccess, let buffer else { throw SyntheticError.bufferCreation(status) }
		CVPixelBufferLockBaseAddress(buffer, [])
		let base = CVPixelBufferGetBaseAddress(buffer)!
		for y in 0..<size {
			let row = (base + y * CVPixelBufferGetBytesPerRow(buffer)).assumingMemoryBound(to: UInt32.self)
			for x in 0..<size { row[x] = 0xFF0000FF }	// little-endian bytes B, G, R, A = FF, 00, 00, FF
		}
		CVPixelBufferUnlockBaseAddress(buffer, [])
		return buffer
	}

	enum SyntheticError: Error {
		case bufferCreation(CVReturn), render
	}
}
