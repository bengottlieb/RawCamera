import Foundation
import CoreVideo
import Metal

/// Metal state shared by the on-screen view and the offscreen JPEG export.
@MainActor final class BayerPipeline {
	static let outputPixelFormat = MTLPixelFormat.bgra8Unorm

	let device: any MTLDevice
	let queue: any MTLCommandQueue
	private let state: any MTLRenderPipelineState
	private let textureCache: CVMetalTextureCache

	init() throws {
		guard let device = MTLCreateSystemDefaultDevice(), let queue = device.makeCommandQueue() else { throw RenderError.noMetal }
		let library = try device.makeLibrary(source: BayerShaderSource.source, options: nil)
		let descriptor = MTLRenderPipelineDescriptor()
		descriptor.vertexFunction = library.makeFunction(name: BayerShaderSource.vertexFunction)
		descriptor.fragmentFunction = library.makeFunction(name: BayerShaderSource.fragmentFunction)
		descriptor.colorAttachments[0].pixelFormat = Self.outputPixelFormat

		var cache: CVMetalTextureCache?
		guard CVMetalTextureCacheCreate(nil, nil, device, nil, &cache) == kCVReturnSuccess, let cache else { throw RenderError.noTextureCache }

		self.device = device
		self.queue = queue
		self.state = try device.makeRenderPipelineState(descriptor: descriptor)
		self.textureCache = cache
	}

	/// Wraps the Bayer buffer's IOSurface as an `r16Uint` texture, with no CPU copy.
	/// Keep the returned `RawTexture` alive until the GPU has finished reading it.
	func texture(for frame: RawFrame) throws -> RawTexture {
		var cvTexture: CVMetalTexture?
		let status = CVMetalTextureCacheCreateTextureFromImage(nil, textureCache, frame.pixelBuffer, nil, .r16Uint, frame.width, frame.height, 0, &cvTexture)
		guard status == kCVReturnSuccess, let cvTexture, let texture = CVMetalTextureGetTexture(cvTexture) else { throw RenderError.textureWrap(status) }
		return RawTexture(frame: frame, cvTexture: cvTexture, texture: texture)
	}

	/// Wraps a processed BGRA video frame as a `bgra8Unorm` texture through the same cache.
	func texture(for frame: VideoFrame) throws -> VideoTexture {
		let buffer = frame.pixelBuffer
		var cvTexture: CVMetalTexture?
		let status = CVMetalTextureCacheCreateTextureFromImage(nil, textureCache, buffer, nil, .bgra8Unorm, CVPixelBufferGetWidth(buffer), CVPixelBufferGetHeight(buffer), 0, &cvTexture)
		guard status == kCVReturnSuccess, let cvTexture, let texture = CVMetalTextureGetTexture(cvTexture) else { throw RenderError.textureWrap(status) }
		return VideoTexture(cvTexture: cvTexture, texture: texture)
	}

	/// Draws the full-screen quad for `raw` into an encoder whose render pass targets `outputPixelFormat`.
	/// With `processed`, the part right of (or, for a horizontal `axis`, below) `wipe` in image space shows the processed feed instead.
	func encode(_ raw: RawTexture, processed: VideoTexture? = nil, wipe: Float = 1, axis: WipeAxis = .vertical, mode: RenderMode, stage: ProcessingStage, scale: SIMD2<Float>, into encoder: any MTLRenderCommandEncoder) {
		var uniforms = BayerUniforms(frame: raw.frame, mode: mode, stage: stage, scale: scale)
		if let processed {
			uniforms.compare = 1
			uniforms.wipe = wipe
			uniforms.wipeAxis = axis.shaderValue
			encoder.setFragmentTexture(processed.texture, index: 1)
		}
		encoder.setRenderPipelineState(state)
		encoder.setVertexBytes(&uniforms, length: MemoryLayout<BayerUniforms>.stride, index: 0)
		encoder.setFragmentBytes(&uniforms, length: MemoryLayout<BayerUniforms>.stride, index: 0)
		encoder.setFragmentTexture(raw.texture, index: 0)
		encoder.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: 4)
	}
}

/// A processed video frame's Metal view; holding it keeps the CoreVideo texture alive.
struct VideoTexture {
	let cvTexture: CVMetalTexture
	let texture: any MTLTexture
}

/// A frame together with its Metal view; holding it keeps the CoreVideo texture (and buffer) alive.
struct RawTexture {
	let frame: RawFrame
	let cvTexture: CVMetalTexture
	let texture: any MTLTexture
}

enum RenderError: LocalizedError {
	case noMetal, noTextureCache, textureWrap(CVReturn), noTarget

	var errorDescription: String? {
		switch self {
		case .noMetal: "Metal is not available on this device."
		case .noTextureCache: "Could not create a Metal texture cache."
		case .textureWrap(let status): "Could not wrap a camera buffer as a Metal texture (CVReturn \(status))."
		case .noTarget: "Could not create the offscreen render target."
		}
	}
}
