shader_type spatial;
// Parsec's ground patterns: parallax triangles, two sightings of one star.
// Pattern numbers follow `grounds` in parsec.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

// Distance to a triangle with a corner up, `size` from middle to side.
float tri(vec2 p, float size) {
	p.y = -p.y;
	return max(abs(p.x)*0.866 + p.y*0.5, -p.y) - size;
}

float motif(vec2 p, float r, float a, float t) {
	float one = line(tri(p, 0.3), 0.05);
	float two = line(tri(p + vec2(0.1*sin(t), 0.0), 0.2), 0.045);
	if (pattern == 0) {
		return line(tri(p + vec2(0.0, 0.22), 0.2), 0.05) + line(tri(p - vec2(0.0, 0.05), 0.2), 0.05) + line(tri(p - vec2(0.0, 0.32), 0.2), 0.05);
	}
	if (pattern == 1) {
		float s = 2.0944;
		float b = mod(a + 0.5*s, s) - 0.5*s;
		vec2 q = r*vec2(sin(b), cos(b));
		return one + line(tri(q - vec2(0.0, 0.58), 0.09), 0.04);
	}
	if (pattern == 2) {
		return line(abs(r - 0.4) - 0.07 - 0.03*sin(a*8.0), 0.04) + two;
	}
	if (pattern == 3) {
		float fall = fract(-t*0.45);
		float turn = 0.4*t;
		vec2 q = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn)))*p;
		return line(tri(q, 0.36), 0.035) + line(tri(-q, 0.36), 0.035) + 0.8*line(tri(q, 0.36*fall), 0.05) + line(r - 0.1, 0.04);
	}
	return pattern == 4 ? one + two : line(tri(p, 0.36), 0.05) + line(tri(-p, 0.18), 0.05);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
