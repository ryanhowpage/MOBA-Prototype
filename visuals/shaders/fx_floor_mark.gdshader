shader_type spatial;
// What a big ability leaves on the floor for a few seconds: scorch, cracks or
// frost (visuals/floor_marks.gd). One MultiMesh draws every mark. They stay
// dim, have ragged edges and never a rim, so none reads as a zone.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

// Seconds on the marks' own clock.
uniform float now = 0.0;

// Kind (0 scorch, 1 cracks, 2 frost), seed, when it was laid, seconds it lasts.
varying flat vec4 mark;
// The ability's color, and how strong the mark is.
varying flat vec4 look;
// Half its size in meters, and where on it this is.
varying flat vec2 half_size;
varying vec2 at;

void vertex() {
	mark = INSTANCE_CUSTOM;
	look = COLOR;
	half_size = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[2].xyz));
	at = VERTEX.xz * half_size;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
			mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// 1 on thin winding lines, 0 between them.
float ridge(vec2 p) {
	return 1.0 - abs(noise(p) * 2.0 - 1.0);
}

// How far p is from the nearest edge between broken plates.
float plate_edge(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	float a = 8.0;
	float b = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			vec2 o = vec2(hash(cell + g), hash(cell + g + 57.0));
			float d = length(g + o - f);
			if (d < a) {
				b = a;
				a = d;
			} else {
				b = min(b, d);
			}
		}
	}
	return b - a;
}

void fragment() {
	float age = now - mark.z;
	float left = mark.w - age;
	// 0 in the middle, 1 at the edge. A long mark is a strip with round ends.
	float across = min(half_size.x, half_size.y);
	vec2 off = max(abs(at) - (half_size - across), 0.0);
	float r = length(half_size.x < half_size.y ? vec2(at.x, off.y) : vec2(off.x, at.y)) / across;
	if (r >= 1.0 || left <= 0.0 || age < 0.0) {
		discard;
	}
	vec2 p = at + mark.y * 37.0;
	// It wears away from its edge inward over its last part.
	float worn = 1.0 - smoothstep(0.0, mark.w * 0.6, left);
	float ragged = r + (noise(p * 1.3) - 0.5) * 0.5 + (noise(p * 4.0) - 0.5) * 0.2;
	float body = (1.0 - smoothstep(0.5, 0.95, ragged + worn * 0.6)) * (1.0 - smoothstep(0.85, 1.0, r));
	float shown = smoothstep(0.0, 0.15, age) * (1.0 - worn * worn) * look.a;
	float heat = exp(-age * 1.5);
	vec3 col;
	float alpha;
	if (mark.x < 0.5) {
		// Char, thickest in the middle, flung outward in streaks, with embers
		// that go out in a second or two.
		vec2 out_dir = at / max(length(at), 0.001);
		float streak = noise(out_dir * 5.5 + mark.y * 19.0 + p * 0.25) * 0.65 + noise(out_dir * 13.0 + mark.y * 7.0) * 0.35;
		streak = half_size.x < half_size.y ? noise(vec2(p.x * 6.0, p.y * 0.9)) : streak;
		float reach = r + (0.5 - streak) * 0.75 + worn * 0.6;
		float soot = (1.0 - smoothstep(0.55, 0.85, reach)) * (1.0 - smoothstep(0.88, 1.0, r));
		float flake = smoothstep(0.35, 0.6, noise(p * 3.4) * 0.6 + noise(p * 8.0) * 0.4);
		soot *= (1.0 - 0.3 * r) * (0.7 + 0.3 * flake);
		float ember = pow(ridge(p * 1.9), 9.0) * smoothstep(0.35, 0.7, noise(p * 3.1 + 9.0)) * soot * heat;
		col = mix(vec3(0.014, 0.011, 0.010), look.rgb, clamp(ember * 1.4, 0.0, 1.0));
		alpha = max(soot * 0.82, ember * 0.8);
	} else if (mark.x < 1.5) {
		// Broken plates: dark gaps that thin out toward the edge, over dust.
		vec2 bent = p * 1.15 + vec2(noise(p * 2.3), noise(p * 2.3 + 31.0)) * 0.45;
		float gap = plate_edge(bent);
		float wide = 0.11 * (1.0 - 0.75 * r);
		float aa = fwidth(gap) + 0.004;
		float keep = smoothstep(0.3, 0.45, noise(p * 0.9 + 70.0) + 0.35 * (1.0 - r)) * smoothstep(0.02, 0.3, body);
		float crack = (1.0 - smoothstep(wide - aa, wide + aa, gap)) * keep;
		// The lit lip beside each gap makes it read as deep.
		float lip = (1.0 - smoothstep(wide + aa, wide + aa + 0.05, gap)) * (1.0 - crack) * keep;
		float dust = body * (0.13 + 0.20 * noise(p * 1.7));
		col = mix(vec3(0.02, 0.018, 0.018), vec3(0.32, 0.31, 0.30), lip * 0.8);
		col = mix(col, look.rgb, crack * heat * 0.45);
		alpha = max(max(crack * 0.8, lip * 0.22), dust);
	} else {
		// Frost that creeps out over the floor and thaws from its edge.
		float grown = 1.0 - smoothstep(0.0, 0.25, r - 0.35 - age * 1.8);
		// Ice in flat facets with pale seams, coarse sheets over fine ones.
		vec2 bent = p + vec2(noise(p * 1.4), noise(p * 1.4 + 23.0)) * 0.5;
		float big = plate_edge(bent * 1.05);
		float small = plate_edge(bent * 2.9 + 40.0);
		float seam = max(1.0 - smoothstep(0.02, 0.07, big), 0.55 * (1.0 - smoothstep(0.02, 0.10, small)));
		float sheet = smoothstep(0.35, 0.65, noise(floor(bent * 1.05 + 0.5) * 3.7 + p * 0.9));
		float rime = body * grown;
		col = mix(vec3(0.34, 0.47, 0.56), look.rgb * 0.75, 0.2) * (0.8 + 0.5 * seam);
		alpha = rime * (0.17 + 0.10 * sheet + 0.26 * seam);
	}
	ALBEDO = col;
	ALPHA = clamp(alpha * shown, 0.0, 0.75);
}
