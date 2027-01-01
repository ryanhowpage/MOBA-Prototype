shader_type spatial;
// Wiretap's little green screens (visuals/fx_kits/wiretap.gd): the icon of a
// recorded ultimate with scan lines rolling over it, or a tape reel turning.
// A quad that always faces the camera and shows over the bodies it hangs by.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

uniform sampler2D icon : source_color, filter_linear_mipmap;
// 0 an icon, 1 an icon crossed out, 2 a turning reel.
uniform int mode = 0;
uniform vec4 mid : source_color = vec4(0.70, 1.0, 0.48, 1.0);
uniform vec4 deep : source_color = vec4(0.05, 0.12, 0.06, 1.0);
uniform float age = 0.0;
uniform float life = 600.0;
uniform float turn = 5.0;
uniform float strength = 1.0;

void vertex() {
	vec3 wide = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), 1.0);
	// It snaps open like an old tube: a line first, then the picture.
	float open = clamp(age / 0.14, 0.0, 1.0) * (1.0 - smoothstep(life - 0.18, life, age));
	vec2 size = VERTEX.xy * wide.xy * vec2(min(1.0, open * 2.5), mix(0.06, 1.0, open));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	VERTEX = vec3(size, 0.0);
	NORMAL = vec3(0.0, 0.0, 1.0);
}

float ring(float v, float w) {
	return smoothstep(w, w * 0.45, abs(v));
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float shown = step(0.0, age) * step(age, life) * strength;
	float lines = 0.80 + 0.20 * step(0.5, fract(UV.y * 11.0 - TIME * 0.9));
	float roll = smoothstep(0.88, 1.0, sin(UV.y * 3.0 - TIME * 3.4));
	vec3 col;
	float a;
	if (mode == 2) {
		float r = length(p);
		float ang = atan(p.y, p.x) + TIME * turn;
		// The reel: rim, hub and three round windows, with tape wound inside.
		vec2 q = vec2(cos(ang), sin(ang)) * r;
		float hole = 9.0;
		for (int i = 0; i < 3; i++) {
			float b = 6.28318 * float(i) / 3.0;
			hole = min(hole, length(q - vec2(cos(b), sin(b)) * 0.47) - 0.21);
		}
		float disc = smoothstep(0.95, 0.90, r);
		float lit = max(ring(r - 0.86, 0.10), ring(r - 0.13, 0.07));
		lit = max(lit, ring(hole, 0.07));
		float body = disc * smoothstep(-0.03, 0.03, hole);
		col = mix(deep.rgb, mid.rgb * 0.42, body);
		col = mix(col, mid.rgb * 1.15, lit);
		a = disc * mix(0.80, 1.0, lit);
		col *= mix(1.0, lines, 0.4);
	} else {
		float frame = max(abs(p.x), abs(p.y));
		vec3 pic = texture(icon, (p / 0.86) * 0.5 + 0.5).rgb;
		float grey = dot(pic, vec3(0.30, 0.55, 0.15));
		// Its own colors, seen through a green tube.
		vec3 tube = mix(deep.rgb, mid.rgb, smoothstep(0.03, 0.75, grey)) + vec3(0.35) * smoothstep(0.65, 1.0, grey);
		col = mix(tube, pic, 0.38) * lines + mid.rgb * 0.22 * roll;
		float edge = smoothstep(0.84, 0.88, frame);
		col = mix(col, mode == 1 ? vec3(0.90, 0.92, 0.88) : mid.rgb, edge);
		if (mode == 1) {
			// Can't be recorded: dimmed, with a bar across it.
			float bar = abs(p.x + p.y) * 0.707;
			col = mix(vec3(dot(col, vec3(0.33))) * 0.55, vec3(0.95, 0.96, 0.92), max(edge, step(bar, 0.09)));
			col = mix(col, vec3(0.03), step(0.09, bar) * step(bar, 0.16) * (1.0 - edge));
		}
		a = smoothstep(1.0, 0.98, frame) * 0.96;
	}
	ALBEDO = col;
	ALPHA = a * shown;
}
