shader_type spatial;
// The globe of sky behind Solstice in her third form, half day and half night. It
// is drawn as a ball seen from outside, so the line between the halves turns
// with her: from the front down the middle, from her right all day. A thin
// card on her far side, and mostly see-through.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform;

#include "res://visuals/skins/solstice_longest_day_sky.gdshaderinc"

uniform float power = 1.0;
uniform float back = 0.24;
// 0 split evenly; -1 all day, 1 all night.
uniform float turn = 0.0;

varying flat mat3 own;

void vertex() {
	vec3 middle = MODEL_MATRIX[3].xyz;
	vec3 away = middle - CAMERA_POSITION_WORLD;
	away.y = 0.0;
	middle += normalize(away + vec3(0.0001)) * back;
	vec3 side = INV_VIEW_MATRIX[0].xyz;
	vec3 up = INV_VIEW_MATRIX[1].xyz;
	float size = length(MODEL_MATRIX[1].xyz);
	own = transpose(mat3(normalize(MODEL_MATRIX[0].xyz), normalize(MODEL_MATRIX[1].xyz), normalize(MODEL_MATRIX[2].xyz))) * mat3(INV_VIEW_MATRIX);
	VERTEX = (VIEW_MATRIX * vec4(middle + (side * VERTEX.x + up * VERTEX.y) * size, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	vec2 p = (UV * 2.0 - 1.0) * vec2(1.0, -1.0) / 0.80;
	float r = length(p);
	float ball = smoothstep(1.0, 0.985, r);
	vec3 n = own * vec3(p, sqrt(max(1.0 - r * r, 0.0)));
	float edge = n.x + turn;
	float up = clamp(0.5 + 0.5 * n.y, 0.0, 1.0);
	vec2 q = vec2(atan(n.x, n.z) * 0.9, up * 1.5);
	float w = smoothstep(-0.015, 0.015, edge);
	vec3 col = mix(day_sky(q, up, TIME), night_sky(q, up, TIME) * 1.2, w);
	// A bright seam where the longest day meets its night, and a thin rim.
	float seam = exp(-abs(edge) * 40.0);
	float rim = exp(-abs(r - 0.985) * 60.0);
	col += vec3(1.0, 0.92, 0.75) * seam * 0.8;
	col = mix(col, mix(vec3(1.0, 0.82, 0.42), vec3(0.78, 0.84, 1.0), w), clamp(rim, 0.0, 1.0));
	// Outside the ball: short rays by day, faint sparks by night.
	float a = atan(p.y, p.x) / 6.2831853;
	float d = 1.0 - w;
	float ray = pow(abs(cos(a * 3.14159 * 24.0)) + 0.001, 10.0) * smoothstep(1.22, 1.03, r) * step(1.02, r) * d;
	col = mix(col, vec3(1.0, 0.80, 0.38), step(1.0, r) * d);
	ALBEDO = col;
	ALPHA = clamp(ball * (0.62 + 0.3 * rim + 0.3 * seam) + ray * 0.8 + 0.8 * rim * step(1.0, r), 0.0, 1.0) * power;
}
