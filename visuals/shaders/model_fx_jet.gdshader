shader_type spatial;
// Exhaust under pressure: a white core with shock diamonds in a sheath that
// streams away and frays (visuals/model_fx.gd).
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform;

#include "res://visuals/shaders/fx_flame_shape.gdshaderinc"
#include "res://visuals/shaders/model_fx.gdshaderinc"

void vertex() {
	seed = INSTANCE_CUSTOM.x;
	power = INSTANCE_CUSTOM.y;
	extra = INSTANCE_CUSTOM.w;
	vec3 at = along(VERTEX, MODEL_MATRIX, INSTANCE_CUSTOM, COLOR.xyz, CAMERA_POSITION_WORLD, INV_VIEW_MATRIX[1].xyz, 0.3 + 0.7 * power, 0.0);
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	float y = 1.0 - UV.y;
	float x = UV.x * 2.0 - 1.0;
	float t = TIME + seed;
	float n = 0.6 * noise(vec2(x * 3.0 + seed * 9.0, y * 3.5 - t * 9.0)) + 0.4 * noise(vec2(x * 7.0 - seed * 4.0, y * 8.0 - t * 15.0));
	x += (noise(vec2(seed * 5.0, y * 2.5 - t * 7.0)) - 0.5) * 0.5 * y;
	// Leaves the nozzle at full width, bells out a little, then runs to a point.
	float wide = 0.50 * (1.0 + 0.5 * y) * pow(max(1.0 - y, 0.0), 0.75) * smoothstep(-0.08, 0.05, y);
	float heat = wide - abs(x) - (n - 0.35) * (0.10 + 0.65 * y);
	if (heat <= 0.0) {
		discard;
	}
	float core = smoothstep(0.02, 0.30, heat - 0.16 * y);
	// Shock diamonds stand still in the stream.
	float beads = 0.5 + 0.5 * cos(y * 24.0 - 1.0);
	core *= mix(1.0, 0.45 + 0.9 * beads, smoothstep(0.02, 0.2, y) * (1.0 - y));
	vec3 col = mix(deep.rgb * 1.1, mid.rgb * 1.6, smoothstep(0.0, 0.22, heat));
	col = mix(col, hot.rgb * 2.6, clamp(core, 0.0, 1.0));
	float thick = smoothstep(0.0, 0.16, heat) * (1.0 - 0.55 * y) * min(power * 1.6, 1.0);
	ALBEDO = col * thick;
	ALPHA = thick * mix(0.25, 0.8, core);
}
