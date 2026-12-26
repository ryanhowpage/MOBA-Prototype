shader_type spatial;
// The cloth of Solstice's third form: the sky itself, day on her right and night
// on her left. The mesh writes where each point sits into its color: red round
// her (under a half is day), green from hem to collar, both as a share of blue,
// which only carries the body's own shading.
render_mode cull_disabled;

#include "res://visuals/skins/solstice_longest_day_sky.gdshaderinc"

// 0 .. 1: her night stance; the half that is on duty shines more.
uniform float night_on = 0.0;

void fragment() {
	float shade = max(COLOR.b, 0.01);
	vec2 at = COLOR.rg / shade;
	bool night = at.r > 0.5;
	vec2 p = vec2(at.r * 6.5, at.g * 1.5);
	vec3 col = night ? night_sky(p, at.g, TIME) : day_sky(p, at.g, TIME);
	float on = night ? night_on : 1.0 - night_on;
	ALBEDO = col * shade;
	EMISSION = col * shade * (night ? 0.55 : 0.28) * (0.7 + 0.6 * on);
	ROUGHNESS = 0.85;
	SPECULAR = 0.2;
}
