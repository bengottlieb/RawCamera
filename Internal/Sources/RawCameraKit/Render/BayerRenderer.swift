import MetalKit

/// Draws the latest Bayer frame into an `MTKView`, only when a new frame lands or the mode changes.
@MainActor final class BayerRenderer: NSObject, MTKViewDelegate {
	let pipeline: BayerPipeline
	private(set) var current: RawTexture?
	private weak var view: MTKView?

	var mode = RenderMode.mono {
		didSet { if mode != oldValue { redraw() } }
	}

	init(pipeline: BayerPipeline) {
		self.pipeline = pipeline
	}

	func attach(to view: MTKView) {
		view.device = pipeline.device
		view.colorPixelFormat = BayerPipeline.outputPixelFormat
		view.clearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 1)
		view.framebufferOnly = true
		view.isPaused = true
		view.enableSetNeedsDisplay = true
		view.delegate = self
		self.view = view
	}

	func show(_ frame: RawFrame) throws {
		current = try pipeline.texture(for: frame)
		redraw()
	}

	func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {
		redraw()
	}

	private func redraw() {
		#if os(iOS)
			view?.setNeedsDisplay()
		#else
			view?.needsDisplay = true
		#endif
	}

	func draw(in view: MTKView) {
		guard let pass = view.currentRenderPassDescriptor, let drawable = view.currentDrawable,
			  let buffer = pipeline.queue.makeCommandBuffer(),
			  let encoder = buffer.makeRenderCommandEncoder(descriptor: pass) else { return }
		if let current {
			let scale = BayerUniforms.aspectFitScale(frame: current.frame, drawable: view.drawableSize)
			pipeline.encode(current, mode: mode, scale: scale, into: encoder)
		}
		encoder.endEncoding()
		buffer.present(drawable)
		buffer.commit()
	}
}
