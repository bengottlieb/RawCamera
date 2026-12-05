/// Metal source for the Bayer renderer, compiled at startup with `makeLibrary(source:options:)`
/// (avoids depending on SwiftPM's handling of `.metal` resources). Split in two: declarations and the
/// vertex stage here, the processing stages and fragment function in `BayerShaderSource+Stages`.
enum BayerShaderSource {
	static let vertexFunction = "bayerVertex"
	static let fragmentFunction = "bayerFragment"

	static var source: String { declarations + stages }

	static let declarations = """
	#include <metal_stdlib>
	using namespace metal;

	struct Uniforms {
		float2 scale;   // aspect-fill scale in clip space (> 1 on the overflowing axis)
		float black;
		float white;
		uint mode;      // 0 = mono, 1 = CFA tinted (stages 1-3 only)
		uint cfa;       // CFALayout raw value: RGGB, GRBG, GBRG, BGGR
		uint2 cropOrigin; // active area in buffer pixels
		uint2 cropSize;
		uint compare;   // 1 = show the processed feed right of (or below) the wipe
		float wipe;     // wipe position along wipeAxis, 0...1 across the image
		uint wipeAxis;  // 0 = vertical divider (raw left), 1 = horizontal divider (raw above)
		uint stage;     // ProcessingStage raw value, 1 = sensor ... 7 = tone curve
		float exposure; // 2^BaselineExposure
		float2 vignetteCenter; // optical centre in active-area pixels
		float vignetteScale;   // 1 / distance from the centre to the farthest corner
		float vignetteK4;
		float4 vignetteK;      // k0...k3
		float3 whiteBalance;   // per-channel gains, green = 1
		float3x3 cameraToSRGB;
	};

	// Output channel (R=0, G=1, B=2) for each layout and 2x2 position (y * 2 + x).
	constant uint cfaChannel[16] = { 0, 1, 1, 2,   1, 0, 2, 1,   1, 2, 0, 1,   2, 1, 1, 0 };

	struct VertexOut {
		float4 position [[position]];
		float2 sensorUV;
		float2 outputUV; // 0...1 across the image, origin top-left
	};

	vertex VertexOut bayerVertex(uint vid [[vertex_id]], constant Uniforms &u [[buffer(0)]]) {
		// Triangle strip corners in output space, origin top-left.
		float2 corner = float2(vid & 1, vid >> 1);
		VertexOut out;
		out.position = float4(float2(corner.x * 2 - 1, 1 - corner.y * 2) * u.scale, 0, 1);
		// The sensor buffer is landscape; rotate 90 degrees clockwise so a portrait phone shows the scene upright.
		out.sensorUV = float2(corner.y, 1 - corner.x);
		out.outputUV = corner;
		return out;
	}

	"""
}
