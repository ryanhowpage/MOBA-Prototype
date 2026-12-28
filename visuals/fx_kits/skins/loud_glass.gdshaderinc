// Stained glass for Cathedral Chorus: her window light, her panes and her kill
// effect all use these colors. `glass_pick` is one pane's color from 0 to 1.
vec3 glass_pick(float n) {
	float k = floor(clamp(n, 0.0, 0.999) * 6.0);
	if (k < 1.0) { return vec3(1.00, 0.62, 0.16); }
	if (k < 2.0) { return vec3(0.52, 0.30, 1.00); }
	if (k < 3.0) { return vec3(0.12, 0.74, 0.80); }
	if (k < 4.0) { return vec3(1.00, 0.36, 0.74); }
	if (k < 5.0) { return vec3(0.22, 0.46, 1.00); }
	return vec3(1.00, 0.84, 0.46);
}

float glass_odd(float n) {
	return fract(sin(n * 127.1 + 3.7) * 4375.5453);
}

// A round window one unit in radius: rgb the glass, a 1 on glass and 0 on the
// lead between the panes.
vec4 rose_window(vec2 p) {
	float r = length(p);
	float way_round = atan(p.y, p.x) / 6.2831853 + 0.5;
	float ring = r < 0.17 ? 0.0 : r < 0.42 ? 1.0 : r < 0.70 ? 2.0 : 3.0;
	float count = ring < 0.5 ? 1.0 : ring < 1.5 ? 6.0 : 12.0;
	if (ring > 2.5) { count = 24.0; }
	float cell = way_round * count + (ring == 2.0 ? 0.5 : 0.0);
	float id = mod(floor(cell), count);
	float side = abs(fract(cell) - 0.5) * 2.0;
	float gap = 0.028 / max(r * 6.2831853 / count, 0.02);
	float lead = ring < 0.5 ? 1.0 : 1.0 - smoothstep(1.0 - gap * 2.0, 1.0 - gap, side);
	lead *= smoothstep(0.012, 0.026, abs(r - 0.17)) * smoothstep(0.012, 0.026, abs(r - 0.42)) * smoothstep(0.012, 0.026, abs(r - 0.70));
	// The petals are pointed.
	if (ring == 2.0) {
		float tip = 0.66 - 0.13 * side * side;
		lead *= 1.0 - smoothstep(0.0, 0.02, abs(r - tip) - 0.012) < 0.5 ? 1.0 : 0.0;
	}
	float pick = ring < 0.5 ? 0.95 : ring < 1.5 ? (mod(id, 2.0) < 0.5 ? 0.2 : 0.55) : ring < 2.5 ? mod(id, 3.0) / 3.0 + 0.02 : glass_odd(id);
	return vec4(glass_pick(pick), lead * (1.0 - smoothstep(0.96, 0.99, r)));
}
