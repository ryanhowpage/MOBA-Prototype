// Shapes for the Night Wings skins' ground patterns. Include it after
// fx_ground_base.gdshaderinc.

// A feather from the middle of `p` up: `len` long, with its quill and barbs.
float plume(vec2 p, float len) {
	float k = p.y / len;
	float w = 0.17 * len * sqrt(clamp(k * (1.0 - k) * 4.0, 0.0001, 1.0));
	float body = (1.0 - smoothstep(w - 0.02, w, abs(p.x))) * step(0.0, k) * step(k, 1.0);
	float barb = 0.45 + 0.35 * step(0.5, fract((p.y - abs(p.x)) * 14.0));
	return max(body * barb, line(p.x, 0.014) * step(-0.12, k) * step(k, 0.96));
}

// `n` copies of the space around the middle, each with +Y outward.
vec2 petal(float r, float a, float n) {
	float slice = 6.2831853 / n;
	float b = mod(a, slice) - slice * 0.5;
	return vec2(sin(b), cos(b)) * r;
}

float blob(vec2 p, vec2 at, vec2 size, float turn) {
	p -= at;
	p = vec2(cos(turn) * p.x + sin(turn) * p.y, cos(turn) * p.y - sin(turn) * p.x) / size;
	return 1.0 - smoothstep(0.88, 1.0, length(p));
}

// A moth with open wings, `size` from the middle to a wing tip, head at +Y.
float moth(vec2 p, float size) {
	p /= size;
	p.x = abs(p.x);
	float m = max(blob(p, vec2(0.52, 0.32), vec2(0.52, 0.30), 0.55), blob(p, vec2(0.36, -0.30), vec2(0.36, 0.27), -0.7)) * 0.75;
	m = max(m, blob(p, vec2(0.0, 0.0), vec2(0.09, 0.45), 0.0));
	float eye = max(line(length(p - vec2(0.62, 0.38)) - 0.12, 0.05), line(length(p - vec2(0.38, -0.32)) - 0.09, 0.045));
	return max(m - 0.55 * blob(p, vec2(0.62, 0.38), vec2(0.17), 0.0) - 0.55 * blob(p, vec2(0.38, -0.32), vec2(0.13), 0.0), eye);
}

// A crescent moon `size` in radius, its horns toward +X.
float crescent(vec2 p, float size) {
	return (1.0 - smoothstep(size - 0.02, size, length(p))) * smoothstep(size * 0.84 - 0.02, size * 0.84, length(p - vec2(size * 0.42, 0.0)));
}
