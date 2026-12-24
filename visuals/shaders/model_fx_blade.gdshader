shader_type spatial;
// Plasma held to an edge: it clings to a blade and boils off it
// (visuals/model_fx.gd). The quad runs from the guard to past the point.
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform;

#include "res://visuals/shaders/fx_flame_shape.gdshaderinc"
#include "res://visuals/shaders/model_fx.gdshaderinc"

void vertex() {
	seed = INSTANCE_CUSTOM.x;
	power = INSTANCE_CUSTOM.y;
	extra = INSTANCE_CUSTOM.w;
	vec3 at = along(VERTEX, MODEL_MATRIX, INSTANCE_CUSTOM, COLOR.xyz, CAMERA_POSITION_WORLD, INV_VIEW_MATRIX[1].xyz, 1.0, 0.0);
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	float y = 1.0 - UV.y;
	float x = abs(UV.x * 2.0 - 1.0);
	float t = TIME + seed;
	float n = 0.6 * noise(vec2(UV.x * 6.0 + seed * 9.0, y * 9.0 - t * 4.5)) + 0.4 * noise(vec2(UV.x * 13.0 - seed * 4.0, y * 21.0 - t * 9.0));
	float wide = 0.34 * smoothstep(0.0, 0.05, y) * pow(max(1.0 - y, 0.0), 0.32);
	// Wisps tear off the edge now and then.
	float heat = wide - x + (n - 0.42) * (0.34 + 0.3 * power);
	float glow = exp(-max(x - wide * 0.5, 0.0) * 6.0) * smoothstep(0.0, 0.1, y) * smoothstep(1.0, 0.8, y) * smoothstep(1.0, 0.75, x);
	float edge = smoothstep(0.0, 0.18, heat) * smoothstep(1.0, 0.8, x);
	vec3 col = mix(mid.rgb * 1.3, hot.rgb * 2.4, smoothstep(0.10, 0.42, heat));
	float beat = 0.85 + 0.15 * sin(t * 11.0 + y * 7.0);
	ALBEDO = (col * edge * 0.75 + deep.rgb * glow * 0.45) * min(power, 1.6) * beat;
	ALPHA = edge * 0.35 * min(power, 1.0);
}
