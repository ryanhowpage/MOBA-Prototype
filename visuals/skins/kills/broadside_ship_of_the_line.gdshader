shader_type canvas_item;
// Ship Of The Line: the gilded stern of a first rate frames the screen, its
// rows of small windows lit one deck after another, with white powder smoke
// drifting off it.

#include "kill_frame.gdshaderinc"

const vec3 OAK = vec3(0.23, 0.13, 0.07);
const vec3 GILT = vec3(0.98, 0.74, 0.28);
const vec3 LAMPS = vec3(1.0, 0.90, 0.58);
const vec3 SMOKE = vec3(0.97, 0.96, 0.92);

// A carved scroll in a cell from -0.5 to 0.5.
float scroll(vec2 c) {
	float r = length(c);
	float a = atan(c.y, c.x);
	float curl = fract(r * 4.2 - a / 6.2831853);
	return smoothstep(0.26, 0.12, abs(curl - 0.5)) * smoothstep(0.48, 0.40, r);
}

void fragment() {
	vec2 p = spot(UV);
	vec2 q = vec2(abs(p.x) - aspect, abs(p.y) - 1.0);
	// How far in from the nearest side, and how far along it.
	float in_x = -q.x;
	float in_y = -q.y;
	bool up = in_x < in_y;
	float deep = up ? in_x : in_y;
	float along = up ? p.y : p.x;
	vec3 col = OAK * (0.85 + 0.3 * noise(vec2(along * 3.0, deep * 40.0)));
	float body = smoothstep(0.40, 0.37, deep);
	// Two gilded rails with a band of scrolls between them.
	float rail = smoothstep(0.016, 0.008, abs(deep - 0.365)) + smoothstep(0.012, 0.006, abs(deep - 0.235)) + smoothstep(0.020, 0.010, abs(deep - 0.02));
	float shine = 0.75 + 0.35 * sin(along * 7.0 - t * 9.0);
	float carved = deep > 0.245 && deep < 0.355 ? scroll(vec2(fract(along * 8.5) - 0.5, (deep - 0.30) * 8.5)) : 0.0;
	col = mix(col, GILT * shine, clamp(rail + carved, 0.0, 1.0));
	// Small stern windows, lit from the bottom deck up.
	vec2 cell = vec2(fract(along * 6.5) - 0.5, (deep - 0.13) * 6.5);
	float pane = smoothstep(0.03, 0.0, max(abs(cell.x) - 0.30, abs(cell.y) - 0.42));
	float bars = smoothstep(0.03, 0.05, abs(cell.x)) * smoothstep(0.03, 0.05, abs(cell.y));
	float sill = smoothstep(0.03, 0.0, max(abs(cell.x) - 0.37, abs(cell.y) - 0.49)) - pane;
	float wake = smoothstep(0.0, 0.10, t * 1.3 - 0.22 * (1.0 - (p.y * 0.5 + 0.5)));
	float flick = 0.85 + 0.15 * hash(vec2(floor(along * 6.5), 3.0));
	col = mix(col, GILT * 0.8, clamp(sill, 0.0, 1.0));
	col = mix(col, mix(OAK * 0.4, LAMPS * flick * 1.15, wake), pane * bars);
	// Powder smoke rolls off it, in from the corners.
	float fog = noise(vec2(p.x * 2.4 - t * 2.0, p.y * 3.0 + t * 1.4)) * 0.6 + noise(vec2(p.x * 5.6 + t * 1.6, p.y * 6.0)) * 0.4;
	float veil = smoothstep(0.46, 0.86, fog) * smoothstep(0.62, 0.16, deep) * smoothstep(0.02, 0.35, t);
	col = mix(col, SMOKE * (0.85 + 0.2 * fog), veil * 0.75);
	COLOR = vec4(col, frame(max(body * 0.92, veil * 0.6), UV));
}
