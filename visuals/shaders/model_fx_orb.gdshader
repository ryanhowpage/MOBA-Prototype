shader_type spatial;
// A ball of plasma, a caged sun, a star (visuals/model_fx.gd): a boiling
// surface with a hot limb, and a corona that licks off it. The quad is wider
// than the ball; the ball fills BALL of it. Extra is how far the licks reach.
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform;

#include "res://visuals/shaders/fx_flame_shape.gdshaderinc"
#include "res://visuals/shaders/model_fx.gdshaderinc"

const float BALL = 0.42;

void vertex() {
	seed = INSTANCE_CUSTOM.x;
	power = INSTANCE_CUSTOM.y;
	extra = INSTANCE_CUSTOM.w;
	float wide = length(MODEL_MATRIX[0].xyz) / BALL;
	vec4 at = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0);
	VERTEX = at.xyz + vec3(VERTEX.x, VERTEX.y - 0.5, 0.0) * wide;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	vec2 p = vec2(UV.x, 1.0 - UV.y) * 2.0 - 1.0;
	float r = length(p) / BALL;
	float t = TIME + seed * 3.0;
	vec3 col = vec3(0.0);
	float cover = 0.0;
	if (r < 1.0) {
		// The ball: its skin turns, and the cells on it well up and fold under.
		float z = sqrt(1.0 - r * r);
		vec2 q = p / BALL;
		vec2 skin = vec2(atan(q.x, z + 0.25) * 1.6 + t * 0.35, q.y * 1.7);
		vec2 warp = vec2(noise(skin * 2.0 + t * 0.5), noise(skin * 2.0 + 7.3 - t * 0.4));
		float n = 0.7 * noise(skin * 1.7 + warp * 1.4 + seed) + 0.3 * noise(skin * 3.6 - warp * 1.6 - t * 0.6);
		// Bright filaments between darker cells, hottest toward the middle.
		float vein = 1.0 - smoothstep(0.0, 0.30, abs(n - 0.5));
		float bright = 0.62 * vein + 0.75 * z * z;
		col = mix(deep.rgb * 1.2, mid.rgb * 1.7, smoothstep(0.0, 0.65, bright));
		col = mix(col, hot.rgb * 2.4, smoothstep(0.55, 1.25, bright));
		cover = 1.0;
		// The limb is thin, so the corona shows through it.
		float limb = smoothstep(1.0, 0.86, r);
		col *= limb;
		cover *= limb;
	}
	// The corona: licks that stream outward, longer on the upper side.
	float out_r = max(r - 0.9, 0.0);
	float a = atan(p.y, p.x);
	float lick = 0.55 * noise(vec2(a * 2.2 + 20.0 + seed, out_r * 1.6 - t * 1.5)) + 0.45 * noise(vec2(a * 5.7 + 40.0, out_r * 3.0 - t * 2.7));
	// The angle wraps behind the ball; blend its seam away.
	float seam = smoothstep(2.6, 3.14, abs(a));
	lick = mix(lick, 0.5, seam);
	float reach = (0.30 + 0.75 * extra * lick * lick * 2.0) * (1.0 + 0.35 * p.y / max(length(p), 0.001)) * (0.6 + 0.4 * power);
	float fire = smoothstep(reach, 0.0, out_r) * step(0.82, r);
	float halo = exp(-out_r * 2.6) * 0.35 * step(0.82, r) * smoothstep(1.0, 0.7, length(p));
	float rim = smoothstep(1.0, 0.7, length(p));
	col += (1.0 - cover) * rim * (mix(deep.rgb, mid.rgb * 1.5, fire) * fire * fire * 1.1 + mid.rgb * halo);
	float k = min(power, 1.7);
	ALBEDO = col * (0.4 + 0.6 * k) * min(power * 4.0, 1.0);
	ALPHA = max(cover, fire * fire * 0.4 * rim) * min(power * 4.0, 1.0);
}
