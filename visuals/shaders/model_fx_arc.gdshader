shader_type spatial;
// Lightning between two points (visuals/model_fx.gd): it jumps to a new path
// many times a second and is pinned at both ends. The quad runs from one end
// to the other; its extra value is how long it is for its width.
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform;

#include "res://visuals/shaders/fx_flame_shape.gdshaderinc"
#include "res://visuals/shaders/model_fx.gdshaderinc"

void vertex() {
	// Each strip shares the emitter but has its own phase in ModelFx._pieces.
	seed = fract(INSTANCE_CUSTOM.x + UV2.x);
	power = INSTANCE_CUSTOM.y;
	extra = INSTANCE_CUSTOM.w;
	vec3 at = along(VERTEX, MODEL_MATRIX, INSTANCE_CUSTOM, COLOR.xyz, CAMERA_POSITION_WORLD, INV_VIEW_MATRIX[1].xyz, 1.0, 0.0);
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

// A jagged line: straight runs between random kinks.
float kinks(float y, float step_n, float s) {
	float p = y * step_n;
	float i = floor(p);
	return mix(hash(vec2(i, s)), hash(vec2(i + 1.0, s)), p - i) - 0.5;
}

float strand(float x, float y, float s, float pin) {
	float long = max(extra, 1.0);
	float off = (kinks(y, long * 1.7, s) * 0.95 + kinks(y, long * 5.0, s + 3.7) * 0.38) * pin;
	return abs(x - off);
}

void fragment() {
	float y = 1.0 - UV.y;
	float x = UV.x * 2.0 - 1.0;
	float t = TIME * 15.0 + seed * 7.0;
	float s = floor(t);
	float fade = 1.0 - 0.45 * fract(t);
	float pin = smoothstep(0.0, 0.22, y) * smoothstep(1.0, 0.78, y);
	float d = strand(x, y, s * 1.31 + seed, pin);
	// A thinner branch that comes and goes.
	float d2 = strand(x, y, s * 2.17 + seed + 40.0, pin * 1.35) + 0.05 + 0.6 * step(0.55, hash(vec2(s, seed)));
	float line = exp(-d * 26.0) + 0.5 * exp(-d2 * 34.0);
	float glow = exp(-min(d, d2 + 0.1) * 5.0) * 0.4 + exp(-abs(x) * 4.0) * 0.12;
	float ends = smoothstep(0.0, 0.02, y) * smoothstep(1.0, 0.98, y) * smoothstep(1.0, 0.7, abs(x));
	// Where it bites, it flares; the soft light stops short of the quad's ends.
	float near = min(y, 1.0 - y) * extra;
	float bite = exp(-length(vec2(near - 0.18, x)) * 9.0);
	glow *= smoothstep(0.0, 0.3, near);
	bite *= smoothstep(0.0, 0.12, near);
	vec3 col = hot.rgb * 2.6 * smoothstep(0.35, 0.9, line) + mid.rgb * (line * 1.3 + glow) + hot.rgb * bite * 1.2;
	float k = ends * fade * min(power, 2.0);
	ALBEDO = col * k;
	ALPHA = clamp(line, 0.0, 1.0) * 0.55 * ends * min(power, 1.0);
}
