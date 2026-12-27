shader_type spatial;
// Late Show's pictures (visuals/fx_kits/skins/wiretap_late_show.gd): color bars
// or snow on a round-cornered tube that rolls up as an old set does. A quad
// that always faces the camera.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

// 0 color bars, 1 snow.
uniform int mode = 0;
uniform float age = 0.0;
uniform float life = 600.0;
uniform float strength = 1.0;
// Pictures that roll by each second.
uniform float rolls = 0.8;

const vec3 BARS[7] = vec3[7](vec3(0.90, 0.87, 0.80), vec3(0.90, 0.70, 0.22), vec3(0.28, 0.70, 0.72), vec3(0.42, 0.62, 0.66), vec3(0.72, 0.38, 0.66), vec3(0.86, 0.47, 0.22), vec3(0.34, 0.32, 0.56));

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	vec3 wide = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), 1.0);
	float open = clamp(age / 0.14, 0.0, 1.0) * (1.0 - smoothstep(life - 0.18, life, age));
	vec2 size = VERTEX.xy * wide.xy * vec2(min(1.0, open * 2.5) * 1.25, mix(0.06, 1.0, open));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	VERTEX = vec3(size, 0.0);
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	// The tube: a square with round corners, a cream rim, a dark line inside it.
	vec2 q = abs(p) - vec2(0.62);
	float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - 0.34;
	float shape = smoothstep(0.02, -0.02, d);
	// The picture holds, slips, and holds again.
	float go = age * rolls;
	float roll = floor(go) + smoothstep(0.55, 0.95, fract(go));
	float y = fract(UV.y + roll);
	vec3 col = BARS[int(clamp(UV.x * 7.0, 0.0, 6.0))];
	if (y > 0.70) {
		col = vec3(floor(UV.x * 6.0) / 6.0 * 0.85 + 0.05);
	}
	if (mode == 1) {
		float n = hash(floor(UV * vec2(26.0, 20.0)) + floor(TIME * 16.0) * 0.37);
		col = mix(vec3(0.16, 0.16, 0.19), vec3(0.95, 0.94, 0.90), step(0.5, n));
	}
	// The dark gap between two pictures.
	col *= smoothstep(0.0, 0.03, min(y, 1.0 - y) - 0.02);
	col *= 0.78 + 0.22 * step(0.4, fract(UV.y * 13.0));
	col += vec3(0.14, 0.12, 0.08) * smoothstep(0.9, 1.0, sin(UV.y * 3.0 - TIME * 3.0));
	col = mix(col, vec3(0.08, 0.07, 0.08), smoothstep(-0.14, -0.12, d));
	col = mix(col, vec3(1.0, 0.86, 0.62), smoothstep(-0.09, -0.07, d));
	ALBEDO = col;
	ALPHA = shape * 0.95 * step(0.0, age) * step(age, life) * strength;
}
