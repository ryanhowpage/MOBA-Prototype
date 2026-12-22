shader_type spatial;
// The posts around a relay pad (RecallFx.PadPosts): lit steel that slides up
// out of the deck, with a lamp in its head (UV.x 1). INSTANCE_CUSTOM.x is the
// charge at which this post's lamp comes on, 0 to 1.
render_mode cull_disabled;

uniform vec4 steel : source_color = vec4(0.30, 0.33, 0.40, 1.0);
uniform vec4 lamp : source_color = vec4(0.3, 0.55, 1.0, 1.0);
uniform float progress = 0.0;
// 0 is down in the deck, 1 all the way up.
uniform float raised = 0.0;

varying float lit;
varying float bulb;

void vertex() {
	float up = clamp(raised * 1.5 - 0.5 * INSTANCE_CUSTOM.y, 0.0, 1.0);
	up = up * up * (3.0 - 2.0 * up);
	VERTEX.y -= (1.0 - up) * 0.75;
	bulb = UV.x;
	// Comes on with its share of the ring, a little bright at first.
	float since = progress - INSTANCE_CUSTOM.x + 0.02;
	lit = smoothstep(0.0, 0.015, since) * (1.0 + 1.2 * exp(-max(since, 0.0) * 22.0));
}

void fragment() {
	ALBEDO = mix(steel.rgb, mix(lamp.rgb * 0.22, lamp.rgb, min(lit, 1.0)), bulb);
	ROUGHNESS = 0.45;
	METALLIC = 0.4 * (1.0 - bulb);
	EMISSION = lamp.rgb * bulb * (0.12 + 1.9 * lit);
}
