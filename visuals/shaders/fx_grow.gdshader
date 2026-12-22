shader_type spatial;
// Living things for ability effects (visuals/grow_fx.gd): petals, leaves,
// vines, bark, mushrooms, shell halves. They sprout out of the deck, can fold
// open or closed around their foot, sway a little, then wilt back into it.
// Lit and opaque like a model, with light shining through thin parts.
// INSTANCE_CUSTOM is (delay, life, seed, how far it ends up folded open in
// radians). The mesh's COLOR.r mixes `low` into `high`; COLOR.g is where the
// veins run, 0 at the midrib and 1 at the rim.
render_mode cull_disabled;

uniform vec4 low : source_color = vec4(0.3, 0.45, 0.15, 1.0);
uniform vec4 high : source_color = vec4(0.8, 0.95, 0.4, 1.0);
// Light of its own at the rim and tip.
uniform float glow = 0.5;
uniform float veins = 0.0;
// Dark bands across it (hornet nest, beetle shell).
uniform float bands = 0.0;
uniform float rough = 0.55;
uniform float age = 0.0;
// Seconds it takes to come up, how far open it starts, when and how fast it
// folds to where it ends up.
uniform float sprout = 0.22;
uniform float shut = 0.0;
uniform float open_at = 0.05;
uniform float open_time = 0.35;
uniform float sway = 0.03;

varying float up;
varying float rim;
varying float tint;
varying float wilt;

void vertex() {
	float t = age - INSTANCE_CUSTOM.x;
	float life = max(INSTANCE_CUSTOM.y, 0.05);
	float seed = INSTANCE_CUSTOM.z;
	float c = clamp(t / min(sprout, life * 0.4), 0.0, 1.0) - 1.0;
	float grown = 1.0 + 2.2 * c * c * c + 1.2 * c * c;
	float away = min(0.32, life * 0.35);
	wilt = smoothstep(life - away, life, t);
	float size = max(grown * (1.0 - wilt), 0.0) * step(0.0, t);
	up = clamp(VERTEX.y, 0.0, 1.0);
	rim = COLOR.g;
	tint = COLOR.r;
	// Folds about its foot, more toward the tip, with a soft overshoot.
	float o = clamp((t - open_at) / max(open_time, 0.01), 0.0, 1.0);
	float s = o * o * (3.0 - 2.0 * o) + 0.16 * sin(o * 3.14159) * o;
	float fold = (mix(shut, INSTANCE_CUSTOM.w, s) + sway * sin(TIME * 2.6 + seed * 40.0)) * (0.55 + 0.45 * up);
	mat3 turn = mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, cos(fold), sin(fold)), vec3(0.0, -sin(fold), cos(fold)));
	VERTEX = turn * VERTEX * vec3(sqrt(size), size, sqrt(size));
	NORMAL = turn * NORMAL;
}

void fragment() {
	vec3 col = mix(low.rgb, high.rgb, tint);
	// Midrib and side veins.
	float side = abs(fract(up * 7.0 - rim * 1.6) - 0.5) * 2.0;
	float vein = max(1.0 - smoothstep(0.0, 0.14, rim), (1.0 - smoothstep(0.0, 0.22, side)) * 0.6);
	col = mix(col, low.rgb * 0.75, vein * veins);
	float band = smoothstep(0.35, 0.5, abs(fract(up * max(bands, 0.001)) - 0.5) * 2.0);
	col *= mix(1.0, 0.45 + 0.55 * band, step(0.5, bands));
	ALBEDO = mix(col, col * vec3(0.7, 0.6, 0.5), wilt);
	ROUGHNESS = rough;
	vec3 n = FRONT_FACING ? NORMAL : -NORMAL;
	NORMAL = n;
	BACKLIGHT = high.rgb * 0.35;
	float edge = pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 2.5);
	EMISSION = high.rgb * glow * (0.55 * edge + 0.5 * smoothstep(0.6, 1.0, rim) * tint + 0.3 * tint * up) * (1.0 - wilt);
}
