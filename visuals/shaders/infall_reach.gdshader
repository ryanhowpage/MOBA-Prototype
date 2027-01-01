shader_type spatial;
// How far Hot Disc burns (visuals/infall_fx.gd): embers and heat drifting round
// a thin broken line on the floor. `alarm` turns the line into a red pulse for
// Infall's own player when she has little health left to pay with.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 team_color : source_color = vec4(0.3, 0.6, 1.0, 1.0);
uniform float radius = 3.0;
uniform float alarm = 0.0;
uniform vec3 ember = vec3(1.0, 0.61, 0.14);

const float SIZE = 4.5;

float hash(float n) {
	return fract(sin(n * 91.7) * 43758.5453);
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0 * SIZE;
	float r = length(p);
	float a = atan(p.x, p.y) / TAU + 0.5;
	float turned = a * 30.0 - TIME * 0.55;
	float bit = hash(mod(floor(turned), 30.0));
	float dash_long = 1.0 - smoothstep(0.20, 0.26 + 0.24 * bit, abs(fract(turned) - 0.5));
	float edge = (1.0 - smoothstep(0.015, 0.05, abs(r - radius))) * dash_long * (0.35 + 0.65 * bit);
	float heat = smoothstep(radius - 1.1, radius, r) * step(r, radius) * 0.10;
	float pulse = alarm * ((1.0 - smoothstep(0.03, 0.12, abs(r - 0.95))) + 0.30 * (1.0 - smoothstep(0.0, 0.95, r)));
	vec3 col = mix(ember, team_color.rgb, 0.25 * edge);
	ALBEDO = mix(col, vec3(1.0, 0.10, 0.06), clamp(pulse * 2.0, 0.0, 1.0));
	ALPHA = clamp(edge * 0.55 + heat + pulse * 0.8, 0.0, 0.9);
}
