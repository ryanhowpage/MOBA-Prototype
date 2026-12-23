shader_type spatial;
// One of Torpor's small moths: the one she throws, and those that settle on
// an enemy she has dusted.
render_mode cull_disabled, shadows_disabled;

#include "res://visuals/fx_kits/torpor_moth.gdshaderinc"

uniform vec4 light : source_color = vec4(0.75, 0.96, 0.88, 1.0);
uniform float beat = 34.0;

varying float wing;

void vertex() {
	wing = COLOR.b;
	VERTEX.y += wing * abs(VERTEX.x) * (0.25 + 0.75 * sin(TIME * beat));
}

void fragment() {
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	float shine;
	ALBEDO = moth_paint(UV, wing, shine);
	ROUGHNESS = 0.8;
	EMISSION = light.rgb * ALBEDO * shine;
}
