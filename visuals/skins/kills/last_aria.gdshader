shader_type canvas_item;
// Last Aria's kill: the curtain comes down. Red velvet swings in from both
// sides, gathers in gold cord, and roses land along the bottom (ui/kill_flash.gd).
render_mode unshaded;

#include "res://visuals/skins/kills/kill_frame.gdshaderinc"

const vec3 VELVET = vec3(0.56, 0.03, 0.10);
const vec3 DEEP = vec3(0.14, 0.0, 0.04);
const vec3 GOLD = vec3(1.0, 0.78, 0.34);

// A rose at `c`, `r` wide: a rose curl of petals. rgb and how much it covers.
vec4 rose(vec2 p, vec2 c, float r, float n) {
	vec2 q = (p - c) / r;
	float d = length(q);
	float a = atan(q.y, q.x) + n;
	float rim = 0.88 + 0.10 * cos(a * 5.0);
	float on = 1.0 - smoothstep(rim - 0.05, rim, d);
	float curl = fract(d * 2.6 - a / 6.2831853);
	float lit = smoothstep(0.0, 0.75, curl) * (1.0 - smoothstep(0.80, 0.98, curl));
	vec3 col = mix(vec3(0.34, 0.0, 0.08), vec3(0.95, 0.16, 0.30), lit * (0.45 + 0.55 * d));
	return vec4(col, on);
}

void fragment() {
	vec2 p = spot(UV);
	float swing = 1.0 - pow(1.0 - clamp(t / 0.42, 0.0, 1.0), 3.0);
	// How far in from its own side of the screen, 0 at the edge.
	float from = aspect - abs(p.x);
	float down = UV.y;
	// Gathered: full at the top, held back by a cord two thirds of the way down.
	float tie = exp(-pow((down - 0.64) / 0.16, 2.0));
	float wide = swing * (0.56 + 0.10 * (1.0 - down) - 0.20 * tie + 0.02 * sin(down * 9.0 + t * 9.0));
	float on = 1.0 - smoothstep(wide - 0.012, wide, from);
	float fold = from / max(wide, 0.05);
	float pleat = 0.5 + 0.5 * sin(fold * 27.0 + 0.7 * sin(down * 5.0));
	vec3 col = mix(DEEP, VELVET, pleat * pleat * 0.85 + 0.15);
	col += vec3(0.30, 0.06, 0.08) * pow(max(pleat, 0.001), 6.0);
	// The gold hem and the cord.
	col = mix(col, GOLD * (0.7 + 0.3 * pleat), smoothstep(wide - 0.045, wide - 0.035, from));
	float cord = 1.0 - smoothstep(0.012, 0.02, abs(down - 0.64 - 0.03 * fold));
	col = mix(col, GOLD * (0.65 + 0.35 * sin(fold * 60.0)), cord);
	// A swag across the top.
	float bay = abs(fract(p.x * 0.9 + 0.5) - 0.5) * 2.0;
	float swag = swing * (0.10 + 0.13 * (1.0 - bay * bay));
	float top = 1.0 - smoothstep(swag - 0.01, swag, down);
	float drape = 0.5 + 0.5 * sin((down / max(swag, 0.02)) * 13.0);
	vec3 cloth = mix(DEEP, VELVET, drape * 0.8 + 0.1);
	cloth = mix(cloth, GOLD, smoothstep(swag - 0.03, swag - 0.02, down));
	col = mix(col, cloth, top);
	on = max(on, top);
	// Roses, thrown from the seats: they land one after the other.
	for (int i = 0; i < 13; i++) {
		float n = float(i);
		float x = (n / 12.0 * 2.0 - 1.0) * aspect * 0.94;
		float land = 0.12 + 0.30 * hash(vec2(n, 1.0));
		float fall = clamp((t - land + 0.16) / 0.16, 0.0, 1.0);
		vec2 at = vec2(x + 0.06 * sin(n * 5.0), mix(1.3, 0.90 - 0.05 * hash(vec2(n, 4.0)), fall));
		vec4 r = rose(p, at, 0.105 + 0.03 * hash(vec2(n, 9.0)), n * 1.7);
		col = mix(col, r.rgb, r.a);
		on = max(on, r.a);
	}
	COLOR.rgb = col;
	COLOR.a = frame(on, UV);
}
