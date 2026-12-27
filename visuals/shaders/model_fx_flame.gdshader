shader_type spatial;
// A flame that never goes out, on a torch, a vent or a crown (visuals/model_fx.gd).
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform;

#include "res://visuals/shaders/fx_flame_shape.gdshaderinc"
#include "res://visuals/shaders/model_fx.gdshaderinc"

// A crown of fire: tongues stand out all round a ring that faces forward, over
// this much of a full turn, starting `fan_from` of a turn clockwise from the top.
uniform float fan = 0.0;
uniform float fan_from = 0.0;

void vertex() {
	// Several tongues on one root are uneven, like a real fire.
	seed = INSTANCE_CUSTOM.x + UV2.y * 9.7;
	mat4 m = MODEL_MATRIX;
	if (fan > 0.0) {
		float a = 6.2832 * (fan_from + fan * UV2.x);
		vec3 away = normalize(m[0].xyz) * sin(a) + normalize(m[1].xyz) * cos(a);
		m[3].xyz += away * INSTANCE_CUSTOM.w;
		m[1].xyz = away * length(m[1].xyz);
	} else {
		m[3].xyz += on_ring(m, UV2, INSTANCE_CUSTOM.w);
	}
	m[0].xyz *= 0.8 + 0.4 * UV2.y;
	m[1].xyz *= 1.05 - 0.5 * UV2.x * UV2.y;
	power = INSTANCE_CUSTOM.y;
	extra = INSTANCE_CUSTOM.w;
	vec3 at = along(VERTEX, m, INSTANCE_CUSTOM, COLOR.xyz, CAMERA_POSITION_WORLD, INV_VIEW_MATRIX[1].xyz, 0.35 + 0.65 * power, 0.3);
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	float y = 1.0 - UV.y;
	// Dying down thins it as well as lowering it.
	float heat = flame_heat(UV.x * 2.0 - 1.0, y, seed, TIME + seed, 0.0) - 0.25 * (1.0 - min(power, 1.0));
	if (heat <= 0.0) {
		discard;
	}
	vec4 fire = flame_color(heat, y, 0.0, deep.rgb, mid.rgb, hot.rgb);
	ALBEDO = fire.rgb;
	ALPHA = fire.a;
}
