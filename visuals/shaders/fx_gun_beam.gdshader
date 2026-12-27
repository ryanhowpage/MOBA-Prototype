shader_type spatial;
// The light that runs through a gun as it fires (visuals/gun_charge.gd): a
// soft tube along the gun's open channel with a white-hot core that cools to
// the weapon's color at the edge. UV.x is how far along the path a point is
// (0 breech, 1 muzzle); only the stretch between `tail` and `head` is lit.
render_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled;

uniform vec4 color : source_color = vec4(0.35, 0.95, 1.0, 1.0);
uniform float head = 0.0;
uniform float tail = 0.0;
uniform float gain = 1.0;
// The tube is built as wide as the gap it runs through (UV2.x); this is how
// much of the gap the light fills, never more than all of it.
uniform float fill = 1.0;
uniform float tail_fade = 0.25;
// Openings (vents, coils) as places along the path. With `vented` on, light
// shows only there; otherwise the beam just swells as it passes each one.
uniform float openings[8];
uniform int opening_count = 0;
uniform float opening_width = 0.03;
uniform float vented = 0.0;

varying vec3 axis;

float near_opening(float u) {
	float s = 0.0;
	for (int i = 0; i < opening_count; i++) {
		float d = (u - openings[i]) / opening_width;
		s = max(s, exp(-d * d));
	}
	return s;
}

void vertex() {
	float nose = sqrt(clamp((head - UV.x) / 0.06, 0.0, 1.0));
	float swell = 1.0 + 0.15 * near_opening(UV.x) * exp(-abs(head - UV.x) * 7.0);
	float thin = mix(0.45, 1.0, smoothstep(tail - 0.02, tail + tail_fade, UV.x));
	VERTEX += NORMAL * UV2.x * (min(fill * nose * swell * thin, 1.0) - 1.0);
	axis = (MODELVIEW_MATRIX * vec4(TANGENT, 0.0)).xyz;
}

void fragment() {
	// How far across the tube this is, whatever angle it is seen from.
	vec3 a = normalize(axis);
	vec3 v = VIEW - a * dot(VIEW, a);
	float f = clamp(dot(normalize(NORMAL), v / max(length(v), 0.001)), 0.0, 1.0);
	float x2 = 1.0 - f * f;
	float glow = max(exp(-x2 * 4.0) - 0.0183, 0.0);
	float core = exp(-x2 * 26.0);
	float along = smoothstep(tail - 0.02, tail + tail_fade, UV.x) * step(UV.x, head);
	along *= mix(0.6, 1.0, smoothstep(head - 0.4, head, UV.x));
	along *= 0.88 + 0.12 * sin(UV.x * 70.0 - TIME * 60.0);
	along *= mix(1.0, near_opening(UV.x), vented);
	vec3 cool = color.rgb * mix(color.rgb, vec3(1.0), 0.25);
	ALBEDO = (cool * glow * 0.8 + mix(color.rgb, vec3(1.0), 0.75) * core * 2.6) * gain;
	ALPHA = clamp(along, 0.0, 1.0);
}
