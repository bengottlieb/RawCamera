extension BayerShaderSource {
	/// Cumulative processing stages: per-photosite (sensor, lens shading, white balance), then bilinear
	/// demosaic, colour matrix, exposure and the sRGB tone curve. `u.stage` is uniform, so branches are coherent.
	static let stages = """
	uint channelAt(int2 q, uint cfa) {
		return cfaChannel[cfa * 4 + (q.y & 1) * 2 + (q.x & 1)];
	}

	// Stage 2: DNG FixVignetteRadial, gain = 1 + k0 r^2 + ... + k4 r^10.
	float vignetteGain(int2 q, constant Uniforms &u) {
		float2 d = (float2(q - int2(u.cropOrigin)) + 0.5 - u.vignetteCenter) * u.vignetteScale;
		float r2 = dot(d, d);
		float4 k = u.vignetteK;
		return 1 + r2 * (k.x + r2 * (k.y + r2 * (k.z + r2 * (k.w + r2 * u.vignetteK4))));
	}

	// Stages 1-3 for the photosite at absolute buffer coordinate q.
	float photosite(texture2d<ushort, access::read> raw, int2 q, constant Uniforms &u) {
		float value = clamp((float(raw.read(uint2(q)).r) - u.black) / (u.white - u.black), 0.0, 1.0);
		if (u.stage >= 2) { value *= vignetteGain(q, u); }
		if (u.stage >= 3) { value = min(value * u.whiteBalance[channelAt(q, u.cfa)], 1.0); }
		return value;
	}

	// Stage 4: bilinear. The photosite's own channel is its value; each other channel is the mean of that
	// channel's samples in the 3x3 neighbourhood. Neighbours are clamped into the active area, and each
	// sample's channel comes from where it was actually read.
	float3 demosaic(texture2d<ushort, access::read> raw, int2 p, constant Uniforms &u) {
		int2 lo = int2(u.cropOrigin);
		int2 hi = lo + int2(u.cropSize) - 1;
		float3 sum = 0;
		float3 count = 0;
		float own = 0;
		for (int dy = -1; dy <= 1; dy++) {
			for (int dx = -1; dx <= 1; dx++) {
				int2 q = clamp(p + int2(dx, dy), lo, hi);
				float value = photosite(raw, q, u);
				if (dx == 0 && dy == 0) { own = value; }
				uint c = channelAt(q, u.cfa);
				sum[c] += value;
				count[c] += 1;
			}
		}
		float3 rgb = sum / max(count, 1.0);
		rgb[channelAt(p, u.cfa)] = own;
		return rgb;
	}

	// Stage 7: the sRGB transfer function.
	float3 srgbEncode(float3 linear) {
		float3 c = clamp(linear, 0.0, 1.0);
		return select(1.055 * pow(c, 1.0 / 2.4) - 0.055, 12.92 * c, c <= 0.0031308);
	}

	fragment float4 bayerFragment(VertexOut in [[stage_in]],
	                              texture2d<ushort, access::read> raw [[texture(0)]],
	                              texture2d<float> processed [[texture(1)]],
	                              constant Uniforms &u [[buffer(0)]]) {
		if (u.compare != 0 && (u.wipeAxis == 0 ? in.outputUV.x : in.outputUV.y) > u.wipe) {
			// The processed frame spans the same field of view as the active area; it is already display-encoded.
			constexpr sampler linear(filter::linear, address::clamp_to_edge);
			return float4(processed.sample(linear, in.sensorUV).rgb, 1);
		}
		// Map into the active area; p is the absolute buffer coordinate, so CFA parity stays right for odd origins.
		int2 p = int2(u.cropOrigin + min(uint2(in.sensorUV * float2(u.cropSize)), u.cropSize - 1));
		if (u.stage < 4) {
			float value = photosite(raw, p, u);
			if (u.mode == 0) { return float4(value, value, value, 1); }
			float4 color = float4(0, 0, 0, 1);
			color[channelAt(p, u.cfa)] = value;
			return color;
		}
		float3 rgb = demosaic(raw, p, u);
		if (u.stage >= 5) { rgb = u.cameraToSRGB * rgb; }
		if (u.stage >= 6) { rgb *= u.exposure; }
		if (u.stage >= 7) { rgb = srgbEncode(rgb); }
		return float4(rgb, 1);
	}
	"""
}
