shader_type spatial;
// Soft clouds for ability effects (visuals/puff_fx.gd): dust, snow, steam, gas
// and wet foam. One quad per puff in a MultiMesh, turned to the camera. The
// instance's X axis is its size and its Y axis the way it was thrown (m/s);
// INSTANCE_CUSTOM is (delay, life, seed, thickness). A puff is a picture of
// a real billow, lit from above, so it reads as a volume and not a glow.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform;

// The underside and the lit top.
uniform vec4 low : source_color = vec4(0.4, 0.36, 0.3, 1.0);
uniform vec4 high : source_color = vec4(0.9, 0.86, 0.78, 1.0);
uniform float age = 0.0;
// How fast the throw dies down, how much it swells, and how it climbs (m/s).
uniform float drag = 3.0;
uniform float grow = 2.2;
uniform float rise = 0.25;
// 0 is thin wisps, 1 a tight ball (foam).
uniform float dense = 0.35;
// Extra light of its own, for gas and for steam lit by something hot.
uniform float glow = 0.0;
// Six billows from the particles' sheet (visuals/mote_look.gd). green: the light
// on it, blue: grain, alpha: how much it hides.
uniform sampler2DArray sheet : filter_linear_mipmap, repeat_disable;

varying float seed;
varying float gone;
varying float thick;
varying float height;

void vertex() {
	float t = age - INSTANCE_CUSTOM.x;
	float life = max(INSTANCE_CUSTOM.y, 0.05);
	float u = clamp(t / life, 0.0, 1.0);
	seed = INSTANCE_CUSTOM.z;
	gone = smoothstep(0.35, 1.0, u);
	thick = INSTANCE_CUSTOM.w * smoothstep(0.0, min(0.12, life * 0.2), t);
	t = max(t, 0.0);
	float size = length(MODEL_MATRIX[0].xyz) * mix(0.45, grow, 1.0 - pow(max(1.0 - u, 0.00001), 2.5));
	vec3 at = MODEL_MATRIX[3].xyz + MODEL_MATRIX[1].xyz * (1.0 - exp(-max(drag, 0.01) * t)) / max(drag, 0.01);
	at.y += rise * t;
	// Turns slowly as it drifts. It is lit from above, so it never turns far.
	float turn = (seed - 0.5) * (0.9 + 0.8 * min(t, 1.5));
	vec2 q = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * VERTEX.xy;
	// The billow leaves room round it in its picture.
	at += (INV_VIEW_MATRIX[0].xyz * q.x + INV_VIEW_MATRIX[1].xyz * q.y) * size * 1.12 * step(0.001, thick);
	height = at.y;
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	if (thick <= 0.0) {
		discard;
	}
	// Every other one is mirrored.
	float pick = fract(seed * 7.31) * 12.0;
	vec2 at = vec2(pick < 6.0 ? UV.x : 1.0 - UV.x, UV.y);
	vec4 t = texture(sheet, vec3(at, 24.0 + mod(floor(pick), 6.0)), 0.8 * (1.0 - dense));
	// Thin ones are half eaten away from the start, and all of them fray as they go.
	float eaten = (1.0 - dense) * 0.30 + gone * 0.75;
	float a = t.a * smoothstep(eaten - 0.60, eaten + 0.34, t.b + 0.04);
	a *= a * mix(1.0, a, 0.5 * (1.0 - dense));
	// Thin ones never hide who stands in them.
	a *= mix(0.55, 1.0, smoothstep(0.0, 0.9, dense));
	a *= thick * (1.0 - gone * gone) * smoothstep(-0.02, 0.28, height + (0.5 - UV.y) * 0.6);
	if (a < 0.004) {
		discard;
	}
	ALBEDO = mix(low.rgb * 0.82, high.rgb, t.g) * (1.0 + glow);
	ALPHA *= a;
}
