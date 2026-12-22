shader_type spatial;
// Flashpoint's ground patterns: a furnace split into curved vents.
// Pattern numbers follow `grounds` in flashpoint.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float motif(vec2 p, float r, float a, float t) {
	float core = line(r - 0.22 - 0.025*sin(t*6.0), 0.065);
	float vane = a + r*1.65 - t*0.85;
	if (pattern == 0) {
		return core + line(r - 0.45, 0.07) * smoothstep(-0.4, 0.3, sin(3.0*vane));
	}
	if (pattern == 1) {
		float ports = smoothstep(0.05, 0.55, cos(6.0*vane));
		return core + ports * (line(r - 0.54, 0.245) + line(r - 0.74, 0.035));
	}
	if (pattern == 2) {
		return core + line(r - 0.53 + 0.18*cos(2.0*a + 4.0*t), 0.065);
	}
	if (pattern == 3) {
		return line(r - 0.62, 0.09) * smoothstep(-0.7, -0.3, cos(a*8.0 - t))
				+ line(r - 0.44, 0.045) * smoothstep(-0.5, 0.0, sin(a*8.0 + t));
	}
	// A stationary network of molten seams. The warning fill lights
	// the fissures from the center out, without moving the stun rim.
	float bend = 0.085*sin(21.0*r + 3.0*a) + 0.042*sin(48.0*r - 6.0*a);
	float seam = abs(fract((a + bend)*1.27323954 + 0.5) - 0.5);
	float trunk = line(seam * max(r, 0.17), 0.034 - 0.019*r);
	float split = abs(fract(r*3.4 + 0.22*sin(5.0*a) + bend) - 0.5);
	float branch = line(split - 0.56*seam, 0.055) * (1.0 - smoothstep(0.23, 0.46, seam));
	float fissure = max(trunk, 0.82*branch);
	float heat = 1.0 - smoothstep(0.06, 0.24, r);
	return max(heat, fissure) * (1.0 - smoothstep(0.68, 0.77, r));
}

#define KIT_PAINT
vec3 paint(vec3 col, float body, float r, float a, float t) {
	if (pattern != 4) {
		return col;
	}
	float heat = 1.0 - smoothstep(0.05, 0.58, r);
	vec3 lava = mix(vec3(1.65, 0.32, 0.012), vec3(2.5, 1.28, 0.24), heat*heat);
	return lava * body * (1.0 + 0.08*sin(5.0*t + r*16.0));
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
