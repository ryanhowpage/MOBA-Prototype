shader_type spatial;
// Solstice's ground patterns: a sundial's hours and the moon's phases.
// Pattern numbers follow `grounds` in solstice.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float sun(vec2 p, float r, float a, float t) {
	float rays = smoothstep(0.35, 0.95, cos(12.0*a + 0.5*sin(t))) * smoothstep(0.30, 0.36, r) * (1.0 - smoothstep(0.44, 0.60, r));
	return line(r - 0.27, 0.045) + rays;
}

float crescent(vec2 p, float size) {
	float outer = 1.0 - smoothstep(size - 0.03, size, length(p));
	float bite = smoothstep(size*0.80 - 0.02, size*0.80 + 0.03, length(p - vec2(size*0.38, -size*0.12)));
	return outer * bite;
}

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 0 || pattern == 7) {
		// The year: sun on one side, moon on the other.
		return p.x < 0.0 ? sun(p, r, a, t) : crescent(p - vec2(0.12, 0.0), 0.42);
	}
	if (pattern == 1) {
		return sun(p, r, a, t);
	}
	if (pattern == 2) {
		return crescent(p, 0.5) + line(r - 0.62, 0.03);
	}
	if (pattern == 3) {
		return crescent(p, 0.5) + sun(p, r, a, t);
	}
	if (pattern == 4) {
		// Noon: the hours of a sundial, its shadow short under the gnomon.
		float hour = smoothstep(0.86, 0.97, cos(12.0*a)) * smoothstep(0.60, 0.64, r) * (1.0 - smoothstep(0.72, 0.76, r));
		return sun(p, r, a + 0.12*t, t) + 0.8*hour + 0.7*line(r - 0.79, 0.02);
	}
	if (pattern == 5) {
		// Moonrise: eight phases around a full crescent.
		float s = 0.785398;
		float k = floor((a + 0.12*t)/s + 0.5);
		float b = k*s - 0.12*t;
		vec2 q = p - 0.62*vec2(cos(b), sin(b));
		return crescent(p, 0.36) + 0.9*crescent(q, 0.105) + 0.6*line(r - 0.47, 0.02);
	}
	// Twilight: the horizon with a half disc either side of it.
	float horizon = line(p.y - 0.02*sin(p.x*9.0 + 2.0*t), 0.035) * step(r, 0.76);
	return horizon + line(r - 0.42, 0.05) + 0.7*line(r - 0.62, 0.025) * step(0.0, sin(24.0*a));
}

#define KIT_PAINT
vec3 paint(vec3 col, float body, float r, float a, float t) {
	vec3 day = vec3(1.30, 0.80, 0.16) * body;
	vec3 night = vec3(0.62, 0.46, 1.30) * body;
	if (pattern == 4) {
		return day;
	}
	if (pattern == 6) {
		return mix(day, night, smoothstep(-0.05, 0.05, sin(a)));
	}
	return col;
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
