shader_type spatial;
// Marks and status pieces standing on a unit (visuals/mark_fx.gd): teeth,
// blades, drones, cracked plates, stars, chains. Lit and opaque like a model,
// so they catch the sun and get the ink outline, with parts that glow.
// The mesh's vertex color says what is what: r blends `low` to `high`, g is
// how much it glows in `hot`, b is how far it swings (a wing, a tip).
// INSTANCE_CUSTOM.x is how far the piece is out (0 gone, 1 full, a little
// over 1 as it snaps in), .y a number of its own so no two move alike.
render_mode cull_disabled;

uniform vec4 low : source_color = vec4(0.5, 0.5, 0.55, 1.0);
uniform vec4 high : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec4 hot : source_color = vec4(1.0, 0.3, 0.6, 1.0);
uniform float glow = 2.0;
// The light along the outline.
uniform float rim = 0.15;
uniform float rough = 0.4;
// 0 to 1: the set is complete, so the next hit sets it off.
uniform float ready = 0.0;
// 0 to 1: it is about to run out.
uniform float warn = 0.0;
// How far a tip bends inward (toward the unit) when ready, in mesh heights.
uniform float bite = 0.0;
uniform float bite_rate = 7.0;
// Wing beats: how far, and how fast.
uniform float flap = 0.0;
uniform float flap_rate = 16.0;
// Gentle rise and fall, in units.
uniform float bob = 0.0;

// 1 turns the piece to face the camera (stars, signs), rocking a little.
uniform float face = 0.0;

varying vec3 paint;

void vertex() {
	paint = COLOR.rgb;
	float out_by = INSTANCE_CUSTOM.x;
	float seed = INSTANCE_CUSTOM.y;
	vec3 v = VERTEX;
	float snap = 0.5 + 0.5 * sin(TIME * bite_rate);
	v.z -= paint.b * v.y * bite * mix(0.12, 0.25 + 0.75 * snap * snap, ready);
	v.y += paint.b * flap * sin(TIME * flap_rate + seed * 6.28);
	v *= out_by;
	v.y += bob * sin(TIME * 2.6 + seed * 6.28);
	if (face > 0.5) {
		float turn = 0.22 * sin(TIME * 5.0 + seed * 6.28);
		v.xy = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * v.xy;
		float big = length(MODEL_MATRIX[1].xyz);
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * big, INV_VIEW_MATRIX[1] * big, INV_VIEW_MATRIX[2] * big, MODEL_MATRIX[3]);
		MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
	}
	VERTEX = v;
}

void fragment() {
	float edge = pow(max(1.0 - abs(dot(NORMAL, VIEW)), 0.00001), 2.5);
	float beat = 0.5 + 0.5 * sin(TIME * 8.0);
	// Running out: the light stutters, so it reads at a glance.
	float blink = mix(1.0, step(0.45, fract(TIME * 4.0)) * 1.3, warn);
	ALBEDO = mix(low.rgb, high.rgb, paint.r) * mix(1.0, 0.55 + 0.45 * blink, warn);
	ROUGHNESS = rough;
	EMISSION = hot.rgb * glow * blink * (paint.g * (1.0 + 0.9 * ready * beat) + edge * rim * (1.0 + 3.0 * ready * beat));
}
