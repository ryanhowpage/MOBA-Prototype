shader_type spatial;
// A lane on the deck (visuals/lane_look.gd): the warning under a beam, a
// burning line, a corridor. One quad draws all of it: light that runs along the
// lane and cools toward its edges, the charge that spreads from the middle, and
// rails in the team's color on its true edge, with teeth when it is an enemy's.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

// Meters across and along; the lane runs toward +Z.
uniform vec2 size = vec2(2.0, 8.0);
uniform vec4 color : source_color = vec4(1.0);
uniform vec4 team_color : source_color = vec4(1.0);
uniform float hostile = 0.0;
// How strong the light between the rails is; 0 leaves only the rails.
uniform float body = 1.0;
// How far the charge has spread from the middle, 0 to 1; below 0 for none.
uniform float charge = -1.0;
// 1 draws a rail across the far end too.
uniform float cap = 0.0;
// 1 where the light runs out softly at the near and the far end, 0 where
// another stretch goes on.
uniform vec2 soft = vec2(1.0);
// Meters a second the light runs.
uniform float flow = 3.0;
// 0 angular light (kinetic), 1 curved (energy).
uniform float curved = 1.0;
uniform float fade = 1.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
			mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 at = UV * size;
	float side = min(at.x, size.x - at.x);
	float far = size.y - at.y;
	// 0 in the middle, 1 on the edge.
	float off = abs(UV.x - 0.5) * 2.0;
	float px = max(fwidth(at.x), fwidth(at.y));

	vec3 col = color.rgb;
	float alpha = 0.0;
	if (body > 0.0) {
		// Long streaks that rush along it, bent into arrowheads when angular.
		float lead = at.y - TIME * flow + mix(off * size.x * 0.5, 0.0, curved);
		float sway = curved * 0.35 * sin(at.y * 1.1 - TIME * 2.0);
		float streak = noise(vec2((at.x + sway) * 5.0, lead * 0.7));
		streak = smoothstep(0.45, 0.95, streak);
		float beat = 0.5 + 0.5 * sin(lead * 2.6);
		beat = beat * beat * beat * (1.0 - off * 0.6);
		// Light pools against the rails and leaves the middle clear.
		float pool = exp(-side * 5.0);
		float glow = 0.10 + 0.34 * streak + 0.16 * beat + 0.30 * pool;
		if (charge >= 0.0) {
			float inside = 1.0 - smoothstep(charge - 0.03, charge + 0.01, off);
			float front = exp(-abs(off - charge) * size.x * 5.0) * step(0.001, charge);
			glow = glow * (0.45 + 0.75 * inside) + 0.10 * inside + 0.5 * front;
			col = mix(col, vec3(1.0), front * 0.5);
		}
		col = mix(col, vec3(1.0), streak * 0.25);
		// Both ends run out softly.
		float ends = mix(1.0, smoothstep(0.0, 0.5, at.y), soft.x) * mix(1.0, smoothstep(0.0, 0.5, far), soft.y * (1.0 - cap));
		alpha = clamp(glow * body * ends, 0.0, 0.8);
	}

	float wide = hostile > 0.5 ? 0.14 : 0.07;
	float rim = mix(side, min(side, far), cap);
	float rail = 1.0 - smoothstep(wide - px * 0.5, wide + px, rim);
	float tooth = 0.0;
	if (hostile > 0.5) {
		float run = side < far || cap < 0.5 ? at.y : at.x;
		float t = abs(fract(run * 0.9) - 0.5) * 2.0;
		tooth = step(t, 1.0 - (rim - wide) / 0.16) * step(rim, wide + 0.16) * step(t, 0.5);
	}
	float ink = (1.0 - smoothstep(wide + 0.04, wide + 0.10, rim)) * (1.0 - rail) * 0.45;
	col = mix(col, vec3(0.0), ink);
	alpha = max(alpha, ink);
	float whose = max(rail, tooth) * (hostile > 0.5 ? 0.85 + 0.15 * sin(TIME * 7.0) : 0.8);
	col = mix(col, team_color.rgb * (hostile > 0.5 ? 1.5 : 1.15), max(rail, tooth));
	alpha = max(alpha, whose);
	ALBEDO = col;
	ALPHA *= clamp(alpha * fade, 0.0, 1.0);
}
