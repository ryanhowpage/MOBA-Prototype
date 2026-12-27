// Ground motifs shared by the five Small Heroes skins: stars, paw prints,
// hoofprints, birds and pines, each about one unit tall around the middle.

float fill_(float d, float soft) {
	return 1.0 - smoothstep(0.0, soft, d);
}

// Where `r`, `a` lies in one of `n` slices: x across it, y out from the middle.
vec2 slice(float r, float a, float n) {
	float w = 6.2831853 / n;
	float b = mod(a + w * 0.5, w) - w * 0.5;
	return vec2(sin(b), cos(b)) * r;
}

// A five-pointed star `s` across: filled, with its folds drawn darker.
float star(vec2 p, float s) {
	p /= s * 0.5;
	float r = length(p);
	float a = atan(p.x, p.y);
	float w = 6.2831853 / 5.0;
	float b = abs(mod(a + w * 0.5, w) - w * 0.5);
	vec2 q = vec2(sin(b), cos(b)) * r;
	// The edge from the tip (0, 1) to the notch (0.225, 0.31).
	vec2 e = normalize(vec2(0.69, 0.225));
	float d = dot(q - vec2(0.0, 1.0), e);
	float fold = smoothstep(0.0, 0.10, b * r) * 0.4 + 0.6;
	return fill_(d, 0.05) * fold;
}

float dot_(vec2 p, vec2 at, vec2 size) {
	return fill_(length((p - at) / size) - 1.0, 0.16);
}

float paw(vec2 p, float s) {
	p /= s;
	float m = dot_(p, vec2(0.0, -0.16), vec2(0.26, 0.20));
	m = max(m, dot_(p, vec2(-0.34, 0.10), vec2(0.10, 0.15)));
	m = max(m, dot_(p, vec2(-0.13, 0.30), vec2(0.105, 0.16)));
	m = max(m, dot_(p, vec2(0.13, 0.30), vec2(0.105, 0.16)));
	return max(m, dot_(p, vec2(0.34, 0.10), vec2(0.10, 0.15)));
}

// A horseshoe, open toward -y.
float hoof(vec2 p, float s) {
	p /= s;
	p.x *= 1.15;
	float r = length(p);
	float ring = fill_(abs(r - 0.36) - 0.10, 0.04);
	float gap = smoothstep(0.10, 0.16, abs(p.x) + max(p.y + 0.05, 0.0) * 4.0);
	return ring * gap;
}

// A bird from above, flying toward +y.
float bird(vec2 p, float s, float beat) {
	p /= s;
	float x = abs(p.x);
	float back = p.y + x * (0.55 + 0.25 * beat) - 0.12;
	float wing = fill_(abs(back) - 0.13 * (1.0 - x * 1.9), 0.04) * step(x, 0.5);
	float body = fill_(length(p * vec2(5.0, 1.7)) - 0.62, 0.15);
	return max(wing, body);
}

float pine(vec2 p, float s) {
	p /= s;
	float m = 0.0;
	for (int i = 0; i < 3; i++) {
		float y = p.y - 0.28 * float(i) + 0.42;
		float w = (0.36 - 0.07 * float(i)) * (1.0 - y / 0.40);
		m = max(m, fill_(abs(p.x) - w, 0.03) * step(0.0, y) * step(y, 0.40));
	}
	return m;
}
