shader_type canvas_item;
// Ghost In The Wires' kill: telegraph wires run round the edges and small amber
// lights hop along them from pole to pole (ui/kill_flash.gd).
render_mode unshaded;

#include "res://visuals/skins/kills/kill_frame.gdshaderinc"

const vec3 AMBER = vec3(1.0, 0.80, 0.44);
const vec3 LILAC = vec3(0.76, 0.58, 0.94);
const vec3 NIGHT = vec3(0.10, 0.05, 0.15);
const vec3 WOOD = vec3(0.36, 0.23, 0.20);
const float STEP = 0.52;

void fragment() {
	vec2 p = spot(UV);
	// How far round the frame this is, and how far in from its edge.
	vec2 far = vec2(aspect, 1.0);
	vec2 from = far - abs(p);
	float along;
	float deep;
	float whole;
	if (from.y < from.x) {
		along = p.x + far.x;
		deep = from.y;
		whole = 2.0 * far.x;
	} else {
		along = p.y + far.y;
		deep = from.x;
		whole = 2.0 * far.y;
	}
	float count = max(floor(whole / STEP + 0.5), 1.0);
	float s = along / whole * count;
	float id = floor(s);
	float x = fract(s);
	float size = whole / count;
	float side = (from.y < from.x ? 0.0 : 7.0) + (p.x + p.y > 0.0 ? 3.0 : 0.0);
	// Wires come up one after the other, the outermost first.
	vec3 col = NIGHT;
	float a = 0.42 * smoothstep(0.34, 0.0, deep);
	float drop = 4.0 * x * (1.0 - x);
	for (int k = 0; k < 3; k++) {
		float f = float(k);
		float at = 0.050 + 0.062 * f + drop * (0.022 + 0.006 * f);
		float shown = smoothstep(0.05 + 0.06 * f, 0.16 + 0.06 * f, t);
		float wire = smoothstep(0.0055, 0.002, abs(deep - at)) * shown;
		vec3 tone = k == 1 ? LILAC : AMBER;
		col = mix(col, tone * 0.8, wire);
		a = max(a, wire * 0.75);
		// A light on this wire: it hops one pole on, waits, and hops again.
		float go = t * 4.2 + hash(vec2(f, side)) * 3.0;
		float hop = floor(go) + smoothstep(0.15, 0.85, fract(go));
		float pos = mod(hop + f * 1.7, count);
		float gap = min(abs(s - pos), min(abs(s - pos - count), abs(s - pos + count))) * size;
		vec2 to = vec2(gap, deep - at);
		float dot_ = smoothstep(0.020, 0.010, length(to)) * shown;
		float halo = exp(-dot(to, to) * 700.0) * 0.8 * shown;
		col = mix(col, tone, halo);
		col = mix(col, vec3(1.0, 0.97, 0.88), dot_);
		a = max(a, max(dot_, halo));
	}
	// The poles, with an arm for each wire.
	float px = (x > 0.5 ? x - 1.0 : x) * size;
	float up = smoothstep(0.0, 0.12, t - 0.02 * mod(id + step(0.5, x), 4.0));
	float pole = smoothstep(0.010, 0.006, abs(px)) * step(deep, 0.24 * up);
	for (int k = 0; k < 3; k++) {
		float at = 0.050 + 0.062 * float(k);
		pole = max(pole, smoothstep(0.044, 0.038, abs(px)) * smoothstep(0.0075, 0.004, abs(deep - at - 0.012)) * step(at, 0.24 * up));
	}
	col = mix(col, WOOD, pole);
	a = max(a, pole * 0.9);
	COLOR.rgb = col;
	COLOR.a = frame(a, UV);
}
