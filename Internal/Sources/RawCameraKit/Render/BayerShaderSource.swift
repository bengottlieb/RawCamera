/// Metal source for the Bayer renderer, compiled at startup with `makeLibrary(source:options:)`
/// (avoids depending on SwiftPM's handling of `.metal` resources).
enum BayerShaderSource {
	static let vertexFunction = "bayerVertex"
	static let fragmentFunction = "bayerFragment"

	static let source = """
	#include <metal_stdlib>
	using namespace metal;

	struct Uniforms {
		float2 scale;   // aspect-fit scale in clip space
		float black;
		float white;
		uint mode;      // 0 = mono, 1 = CFA tinted
		uint cfa;       // CFALayout raw value: RGGB, GRBG, GBRG, BGGR
		uint2 cropOrigin; // active area in buffer pixels
		uint2 cropSize;
		uint compare;   // 1 = show the processed feed right of the wipe
		float wipe;     // wipe position in output x, 0...1 across the image
	};

	// Output channel (R=0, G=1, B=2) for each layout and 2x2 position (y * 2 + x).
	constant uint cfaChannel[16] = { 0, 1, 1, 2,   1, 0, 2, 1,   1, 2, 0, 1,   2, 1, 1, 0 };

	struct VertexOut {
		float4 position [[position]];
		float2 sensorUV;
		float outputX;  // 0...1 across the image, left to right
	};

	vertex VertexOut bayerVertex(uint vid [[vertex_id]], constant Uniforms &u [[buffer(0)]]) {
		// Triangle strip corners in output space, origin top-left.
		float2 corner = float2(vid & 1, vid >> 1);
		VertexOut out;
		out.position = float4(float2(corner.x * 2 - 1, 1 - corner.y * 2) * u.scale, 0, 1);
		// The sensor buffer is landscape; rotate 90 degrees clockwise so a portrait phone shows the scene upright.
		out.sensorUV = float2(corner.y, 1 - corner.x);
		out.outputX = corner.x;
		return out;
	}

	fragment float4 bayerFragment(VertexOut in [[stage_in]],
	                              texture2d<ushort, access::read> raw [[texture(0)]],
	                              texture2d<float> processed [[texture(1)]],
	                              constant Uniforms &u [[buffer(0)]]) {
		if (u.compare != 0 && in.outputX > u.wipe) {
			// The processed frame spans the same field of view as the active area; it is already display-encoded.
			constexpr sampler linear(filter::linear, address::clamp_to_edge);
			return float4(processed.sample(linear, in.sensorUV).rgb, 1);
		}
		// Map into the active area; p is the absolute buffer coordinate, so CFA parity stays right for odd origins.
		uint2 p = u.cropOrigin + min(uint2(in.sensorUV * float2(u.cropSize)), u.cropSize - 1);
		float value = clamp((float(raw.read(p).r) - u.black) / (u.white - u.black), 0.0, 1.0);
		if (u.mode == 0) { return float4(value, value, value, 1); }
		float4 color = float4(0, 0, 0, 1);
		color[cfaChannel[u.cfa * 4 + (p.y & 1) * 2 + (p.x & 1)]] = value;
		return color;
	}
	"""
}
