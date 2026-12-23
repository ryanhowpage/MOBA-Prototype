shader_type spatial;
// A wave drawn along a line (visuals/fx_kits/maser.gd): two ribbons one unit
// long down +Z that bend up and down against each other. `run` slides the
// wave along; at 0 it stands still and only swings between its knots.
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform;

uniform vec4 body : source_color = vec4(0.17, 0.94, 0.64, 1.0);
uniform vec4 heart : source_color = vec4(1.0);
// Meters it swings to each side, and half waves from end to end.
uniform float high = 0.25;
uniform float turns = 4.0;
uniform float run = 0.0;
uniform float power = 1.0;
// Half the ribbon's width, in meters.
uniform float thick = 0.055;

varying float ribbon;

float swing(float z) {
	float side = ribbon < 0.5 ? 1.0 : -1.0;
	float ends = smoothstep(0.0, 0.04, z)*smoothstep(1.0, 0.96, z);
	float w = run > 0.0 ? sin(z*turns*PI - TIME*run) : sin(z*turns*PI)*cos(TIME*17.0);
	return side*high*ends*w;
}

void vertex() {
	ribbon = UV2.x;
	vec3 up = normalize(MODEL_MATRIX[1].xyz);
	vec3 a = (MODEL_MATRIX*vec4(0.0, 0.0, UV.x, 1.0)).xyz + up*swing(UV.x);
	vec3 b = (MODEL_MATRIX*vec4(0.0, 0.0, UV.x + 0.004, 1.0)).xyz + up*swing(UV.x + 0.004);
	vec3 side = normalize(cross(b - a, CAMERA_POSITION_WORLD - a));
	VERTEX = (VIEW_MATRIX*vec4(a + side*(UV.y*2.0 - 1.0)*thick, 1.0)).xyz;
}

void fragment() {
	float across = abs(UV.y*2.0 - 1.0);
	float glow = pow(1.0 - across, 1.6);
	float core = 1.0 - smoothstep(0.12, 0.42, across);
	vec3 col = mix(body.rgb, heart.rgb, core*0.8);
	float a = clamp((glow*0.7 + core*0.6)*power*(ribbon < 0.5 ? 1.0 : 0.6), 0.0, 1.0);
	ALBEDO = col*a*1.25;
	ALPHA = a*0.75;
}
