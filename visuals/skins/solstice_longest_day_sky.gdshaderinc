// The two skies of Solstice's Longest Day, shared by her cloth and by the globe
// behind her. `p` is a place in the sky, about one unit from hem to waist, and
// `up` how high in the sky it is (0 the horizon, 1 straight up).

float sky_hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float sky_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(sky_hash(i), sky_hash(i + vec2(1.0, 0.0)), f.x), mix(sky_hash(i + vec2(0.0, 1.0)), sky_hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float sky_fold(vec2 p) {
	return sky_noise(p) * 0.55 + sky_noise(p * 2.1 + 5.0) * 0.28 + sky_noise(p * 4.3 + 9.0) * 0.17;
}

// Noon blue over a warm horizon, with heaped white clouds sailing round her.
vec3 day_sky(vec2 p, float up, float time) {
	vec3 col = mix(vec3(1.0, 0.86, 0.62), vec3(0.42, 0.76, 0.98), smoothstep(0.0, 0.30, up));
	col = mix(col, vec3(0.13, 0.47, 0.90), smoothstep(0.35, 1.0, up));
	vec2 q = p * vec2(2.6, 5.2) + vec2(time * 0.10, 0.0);
	float c = sky_fold(q);
	float low = sky_fold(q + vec2(0.0, 0.35));
	float body = smoothstep(0.50, 0.60, c);
	vec3 white = mix(vec3(0.72, 0.80, 0.94), vec3(1.0, 1.0, 0.98), smoothstep(-0.06, 0.10, c - low + 0.03));
	return mix(col, white, body);
}

// Midnight over a violet horizon: the milky way, and stars that twinkle.
vec3 night_sky(vec2 p, float up, float time) {
	vec3 col = mix(vec3(0.36, 0.22, 0.56), vec3(0.07, 0.08, 0.27), smoothstep(0.0, 0.40, up));
	col = mix(col, vec3(0.020, 0.028, 0.11), smoothstep(0.4, 1.0, up));
	float way = exp(-pow(abs(p.y - 0.55 - 0.35 * sin(p.x * 1.3)) * 4.0 + 0.001, 2.0));
	col += vec3(0.24, 0.22, 0.46) * way * sky_fold(p * 6.0);
	for (int i = 0; i < 2; i++) {
		float size = i == 0 ? 9.0 : 19.0;
		vec2 g = p * size;
		vec2 cell = floor(g);
		float h = sky_hash(cell + float(i) * 17.0);
		vec2 at = vec2(0.25) + 0.5 * vec2(sky_hash(cell + 3.1), sky_hash(cell + 7.7));
		vec2 d = abs(fract(g) - at);
		float spark = i == 0 ? max(exp(-dot(d, d) * 160.0), 0.8 * exp(-d.x * 26.0 - d.y * 7.0) + 0.8 * exp(-d.y * 26.0 - d.x * 7.0)) : exp(-dot(d, d) * 60.0);
		col += vec3(0.88, 0.92, 1.0) * spark * step(i == 0 ? 0.62 : 0.55, h) * (0.65 + 0.45 * sin(time * (1.0 + 2.0 * h) + h * 40.0)) * (i == 0 ? 1.3 : 0.7);
	}
	return col;
}
