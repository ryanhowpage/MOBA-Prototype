shader_type canvas_item;
// Davy's Locker's kill: brass portholes close in at the corners of the screen
// and bubbles drift up between them (ui/kill_flash.gd).
render_mode unshaded;

#include "res://visuals/skins/kills/kill_frame.gdshaderinc"

const vec3 BRASS = vec3(0.86, 0.62, 0.28);
const vec3 SHINE = vec3(1.0, 0.92, 0.66);
const vec3 DEEP = vec3(0.03, 0.22, 0.28);
const vec3 GHOST = vec3(0.42, 0.94, 0.91);

void fragment() {
	vec2 p = spot(UV);
	vec2 m = vec2(abs(p.x), p.y);
	float shut = 1.0 - pow(1.0 - clamp(t / 0.34, 0.0, 1.0), 3.0);
	vec3 col = DEEP;
	float a = 0.0;

	// Dark water that gathers at the edge behind it all.
	float murk = edge(UV) * (0.45 + 0.25 * noise(p * 3.0 + vec2(0.0, t * 2.0)));
	a = murk * shut;
	col = mix(DEEP, GHOST * 0.55, smoothstep(0.5, 0.8, noise(p * 4.5 + vec2(t, t * 3.0))) * 0.5);

	// A porthole in each corner and a smaller one half way up each side.
	for (int i = 0; i < 3; i++) {
		float r = i == 2 ? 0.17 : 0.30;
		vec2 home = i == 0 ? vec2(aspect - 0.10, -0.86) : (i == 1 ? vec2(aspect - 0.10, 0.86) : vec2(aspect - 0.02, 0.02));
		vec2 q = m - home - vec2(0.55 * (1.0 - shut), 0.0);
		float d = length(q);
		float turn = atan(q.y, q.x) + (1.0 - shut) * 4.0;
		float rim = smoothstep(r + 0.008, r, d) * smoothstep(r - 0.082, r - 0.074, d);
		float glass = smoothstep(r - 0.074, r - 0.082, d);
		// Eight bolts round the rim, and one side of it lit.
		float slot = TAU / 8.0;
		float b = mod(turn, slot) - slot * 0.5;
		float bolt = smoothstep(0.018, 0.013, length(vec2(b * (r - 0.04), d - (r - 0.04))));
		float lit = 0.55 + 0.45 * dot(q / max(d, 0.001), vec2(-0.6, -0.8));
		float ridge = smoothstep(0.012, 0.0, abs(d - (r - 0.012))) + smoothstep(0.012, 0.0, abs(d - (r - 0.066)));
		vec3 metal = mix(BRASS * 0.55, BRASS, lit) + (SHINE - BRASS) * ridge * lit * 0.8;
		metal = mix(metal, SHINE * (0.55 + 0.45 * lit), bolt);
		metal = mix(metal, vec3(0.28, 0.60, 0.54), smoothstep(0.62, 0.78, noise(q * 14.0 + float(i) * 5.0)) * 0.6);
		vec3 pane = mix(DEEP, GHOST, 0.18 + 0.5 * smoothstep(r, 0.0, length(q - vec2(-0.05, 0.05))));
		pane += GHOST * 0.35 * smoothstep(0.02, 0.0, abs(dot(q, vec2(0.7, 0.7)) + 0.06)) * step(d, r - 0.1);
		col = mix(col, pane, glass);
		col = mix(col, metal, rim);
		a = max(a, max(rim, glass * 0.75));
	}

	// Bubbles: thin rings with a bright spot, each on its own way up.
	for (int i = 0; i < 2; i++) {
		float n = 5.0 + 3.0 * float(i);
		vec2 g = vec2(p.x, p.y + t * (0.9 + 0.5 * float(i))) * n;
		vec2 cell = floor(g);
		float h = hash(cell + float(i) * 17.0);
		vec2 q = fract(g) - 0.5 - 0.2 * vec2(sin(h * 40.0 + t * 7.0), h - 0.5);
		float r = 0.12 + 0.16 * h;
		float ring = smoothstep(0.045, 0.01, abs(length(q) - r)) + smoothstep(0.07, 0.03, length(q - vec2(-0.4, -0.4) * r));
		ring *= step(0.45, h) * smoothstep(0.1, 0.3, t);
		col = mix(col, vec3(0.86, 1.0, 0.99), clamp(ring, 0.0, 1.0));
		a = max(a, ring * 0.9);
	}
	COLOR.rgb = col;
	COLOR.a = frame(a, UV);
}
