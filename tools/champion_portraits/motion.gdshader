shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
// Draws how a Voyager moves instead of how it looks, for the motion maps of
// its splash art (tools/champion_portraits/motion.gd). Each bone's idle swing
// is a cosine part and a sine part; this draws how far they carry each pixel
// across the picture.

// Which numbers go out as red, green and blue (motion.gd, PASSES).
uniform int pass_id = 0;
// Per bone: where the cosine and the sine part of its swing take a point.
uniform mat4 swing_a[96];
uniform mat4 swing_b[96];
// Per bone: where a soft part (cape, tail, hair) hangs from, and how soft.
uniform vec4 hangs[96];
// A part without bones uses the first entry.
uniform bool boned = true;
uniform float glow = 0.0;
// Nearest and farthest point of the Voyager from the camera.
uniform vec2 near_far = vec2(1.0, 10.0);

varying vec4 at;
varying vec4 at_a;
varying vec4 at_b;
varying float soft;
varying float away;

void vertex() {
	vec4 w = MODEL_MATRIX * vec4(VERTEX, 1.0);
	vec4 a = vec4(0.0);
	vec4 b = vec4(0.0);
	soft = 0.0;
	if (boned) {
		for (int i = 0; i < 4; i++) {
			uint n = BONE_INDICES[i];
			float share = BONE_WEIGHTS[i];
			a += share * (swing_a[n] * w);
			b += share * (swing_b[n] * w);
			soft += share * hangs[n].w * smoothstep(0.0, 0.7, distance(hangs[n].xyz, w.xyz));
		}
	} else {
		a = swing_a[0] * w;
		b = swing_b[0] * w;
		soft = hangs[0].w * smoothstep(0.0, 0.7, distance(hangs[0].xyz, w.xyz));
	}
	mat4 see = PROJECTION_MATRIX * VIEW_MATRIX;
	at = see * w;
	at_a = see * vec4(w.xyz + a.xyz, 1.0);
	at_b = see * vec4(w.xyz + b.xyz, 1.0);
	away = -(VIEW_MATRIX * w).z;
}

void fragment() {
	// Shares of the picture's width and height, y down.
	vec2 here = at.xy / at.w;
	vec2 a = (at_a.xy / at_a.w - here) * 0.5;
	vec2 b = (at_b.xy / at_b.w - here) * 0.5;
	if (pass_id == 0) {
		ALBEDO = vec3(a.x, a.y, b.x) * 4.0 + 0.5;
	} else if (pass_id == 1) {
		ALBEDO = vec3(b.y * 4.0 + 0.5, soft, glow);
	} else {
		ALBEDO = vec3(1.0, 1.0 - smoothstep(near_far.x, near_far.y, away), 0.0);
	}
}
