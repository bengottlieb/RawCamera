#if os(iOS)
	import MetalKit
	import SwiftUI

	/// The one UIKit bridge in the app: an `MTKView` driven by `BayerRenderer`.
	struct BayerMetalView: UIViewRepresentable {
		let renderer: BayerRenderer
		let mode: RenderMode

		func makeUIView(context: Context) -> MTKView {
			let view = MTKView()
			renderer.attach(to: view)
			renderer.mode = mode
			return view
		}

		func updateUIView(_ view: MTKView, context: Context) {
			renderer.mode = mode
		}
	}
#endif
