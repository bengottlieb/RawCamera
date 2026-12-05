import MetalKit

/// Draws the latest Bayer frame into an `MTKView`, only when a new frame lands or a setting changes.
/// In compare mode it also redraws on every processed video frame, re-sampling the latest raw texture.
@MainActor final class BayerRenderer: NSObject, MTKViewDelegate {
	let pipeline: BayerPipeline
	private(set) var current: RawTexture?
	private var processed: VideoTexture?
	private weak var view: MTKView?

	var mode = RenderMode.mono {
		didSet { if mode != oldValue { redraw() } }
	}

	var stage = ProcessingStage.sensor {
		didSet { if stage != oldValue { redraw() } }
	}

	var isComparing = false {
		didSet {
			guard isComparing != oldValue else { return }
			if !isComparing { processed = nil }
			redraw()
		}
	}

	/// View-space wipe position along `wipeAxis`, 0...1 left to right or top to bottom.
	var wipe = WipeGeometry.defaultPosition {
		didSet { if isComparing, wipe != oldValue { redraw() } }
	}

	var wipeAxis = WipeAxis.vertical {
		didSet { if isComparing, wipeAxis != oldValue { redraw() } }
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

	func showProcessed(_ frame: VideoFrame) throws {
		guard isComparing else { return }
		processed = try pipeline.texture(for: frame)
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
			let scale = BayerUniforms.aspectFillScale(area: current.frame.activeArea, drawable: view.drawableSize)
			let axisScale = wipeAxis == .vertical ? scale.x : scale.y
			let imageWipe = WipeGeometry.imagePosition(viewPosition: wipe, scale: Double(axisScale))
			pipeline.encode(current, processed: isComparing ? processed : nil, wipe: Float(imageWipe), axis: wipeAxis, mode: mode, stage: stage, scale: scale, into: encoder)
		}
		encoder.endEncoding()
		buffer.present(drawable)
		buffer.commit()
	}
}
