shader_type canvas_item;
// Cathedral's kill: a stained glass window fills in from the four corners,
// pane by pane, with the light coming on behind it (ui/kill_flash.gd).
render_mode unshaded;

#include "res://visuals/skins/kills/kill_frame.gdshaderinc"
#include "res://visuals/fx_kits/skins/loud_glass.gdshaderinc"

const vec3 LEAD = vec3(0.05, 0.04, 0.09);
const vec3 GOLD = vec3(1.0, 0.80, 0.42);

// A quarter of a round window about one corner: ring by ring outward.
void fragment() {
	vec2 p = spot(UV);
	vec2 q = vec2(aspect, 1.0) - abs(p);
	float r = length(q);
	float a = atan(q.y, q.x) / 1.5707963;
	float ring = floor(r / 0.15);
	float count = max(ring * 1.0 + 1.0, 1.0) + 1.0;
	float cell = a * count + 0.5 * mod(ring, 2.0);
	float side = abs(fract(cell) - 0.5) * 2.0;
	float across = abs(fract(r / 0.15) - 0.5) * 2.0;
	float gap = 0.022 / max((r * 1.5707963) / count, 0.02);
	float lead = max(smoothstep(1.0 - gap, 1.0 - gap * 0.5, side), smoothstep(0.86, 0.93, across));
	float id = hash(vec2(ring * 7.0 + (p.x > 0.0 ? 31.0 : 0.0) + (p.y > 0.0 ? 57.0 : 0.0), floor(cell)));
	// Each pane drops in as the window grows out of its corner.
	float when = r * 0.30 + 0.10 * id;
	float set_ = smoothstep(when, when + 0.06, t);
	float light = 0.62 + 0.45 * smoothstep(when, when + 0.30, t) + 0.16 * noise(p * 6.0 + t * 1.5);
	vec3 col = glass_pick(hash(vec2(id, 3.0))) * light;
	col = mix(col, LEAD, lead);
	// A pane is brightest the moment it goes in.
	col += GOLD * 0.35 * smoothstep(when, when + 0.05, t) * (1.0 - smoothstep(when + 0.05, when + 0.22, t)) * (1.0 - lead);
	// Gilt along the frame itself.
	float rim = min(q.x, q.y);
	float gilt = 1.0 - smoothstep(0.018, 0.026, rim);
	float run = smoothstep(0.0, 0.5, t);
	col = mix(col, GOLD, gilt);
	COLOR.rgb = col;
	COLOR.a = frame(max(set_ * 0.95, gilt * run), UV);
}
