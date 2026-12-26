shader_type spatial;
// A cloud on a card that always faces the camera, lit from a baked picture of
// its shape (tools/voyager_meshes/clouds.py): red and green say which way it
// faces, blue how open to the sky it is, alpha how thick it is. Used by the
// weather skins: Gyre's nine small clouds, Ion's cloud giant.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform;

uniform sampler2D shape : hint_default_transparent, filter_linear_mipmap, repeat_disable;
// The part of the picture this cloud uses: corner and size.
uniform vec4 tile = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec4 lit : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec4 shade : source_color = vec4(0.62, 0.70, 0.84, 1.0);
// Light from inside: lightning, or a lamp behind the eyes.
uniform vec4 inner : source_color = vec4(0.75, 0.85, 1.0, 1.0);
// 0 dark, 1 it flickers now and then, 2 it is struck all the time.
uniform float storm = 0.0;
// How bright the two eye hollows of the giant's face glow.
uniform float eyes = 0.0;
uniform vec4 eye_light : source_color = vec4(1.0, 0.88, 0.55, 1.0);
// More than 1 deepens the shaded folds.
uniform float relief = 1.0;
// 0 gone .. 1 there: it gathers from its thick middle outward.
uniform float power = 1.0;
uniform float solid = 1.0;
// How far (m) it is set back from the camera, so that it stays behind whoever wears it.
uniform float back = 0.0;
uniform float flip = 1.0;
uniform float seed = 0.0;

float hash(float n) {
	return fract(sin(n * 91.345) * 47453.545);
}

void vertex() {
	vec3 middle = MODEL_MATRIX[3].xyz;
	vec3 away = middle - CAMERA_POSITION_WORLD;
	away.y = 0.0;
	middle += normalize(away + vec3(0.0001)) * back;
	vec3 side = INV_VIEW_MATRIX[0].xyz * length(MODEL_MATRIX[0].xyz) * flip;
	vec3 up = INV_VIEW_MATRIX[1].xyz * length(MODEL_MATRIX[1].xyz);
	VERTEX = (VIEW_MATRIX * vec4(middle + side * VERTEX.x + up * VERTEX.y, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	// It boils slowly: the picture is pulled about a little.
	vec2 p = UV + 0.007 * vec2(sin(TIME * 0.9 + UV.y * 13.0 + seed), cos(TIME * 0.7 + UV.x * 11.0 + seed * 2.0));
	vec4 s = texture(shape, tile.xy + clamp(p, 0.0, 1.0) * tile.zw);
	vec2 n = (s.rg * 2.0 - 1.0) * vec2(flip, 1.0);
	float z = sqrt(max(1.0 - dot(n, n), 0.0));
	float sun = clamp(0.42 + 0.60 * dot(vec3(n, z), vec3(-0.40, 0.75, 0.42)), 0.0, 1.0);
	float l = smoothstep(0.12, 0.92, sun) * (0.45 + 0.55 * s.b);
	l = pow(max(l, 0.0001), relief);
	vec3 col = mix(shade.rgb, lit.rgb * 1.12, l);
	// Lightning in one part of it after another.
	float beat = floor(TIME * 2.3 + seed);
	vec2 at = vec2(0.25 + 0.5 * hash(beat + seed), 0.3 + 0.4 * hash(beat * 1.7 + 3.0 + seed));
	float run = fract(TIME * 2.3 + seed);
	float on = step(1.0 - 0.42 * storm, hash(beat * 2.3 + 7.0 + seed)) * smoothstep(1.0, 0.0, run) * (0.6 + 0.4 * sin(run * 44.0));
	float flash = on * smoothstep(0.42, 0.0, length(UV - at));
	float cracks = 1.0 - 0.6 * s.b;
	col += inner.rgb * flash * (0.5 + 1.6 * cracks);
	// The face: a light in each hollow under the brows, dark round it.
	vec2 q = vec2(abs(UV.x - 0.5) - 0.0875, UV.y - 0.447);
	float socket = exp(-dot(q / vec2(0.055, 0.042), q / vec2(0.055, 0.042))) * eyes;
	q.y += 0.25 * q.x;
	float eye = smoothstep(1.0, 0.35, length(q / vec2(0.036, 0.020))) * eyes;
	col = mix(col, shade.rgb * 0.35, clamp(socket * 0.95, 0.0, 1.0));
	col = mix(col, eye_light.rgb * 1.8, clamp(eye, 0.0, 1.0)) + eye_light.rgb * 0.25 * socket;
	ALBEDO = col;
	float there = smoothstep(1.0 - power, 1.25 - power, s.a * 0.999 + 0.0005);
	ALPHA = clamp(s.a * solid + 0.25 * flash * step(0.02, s.a), 0.0, 1.0) * mix(there, 1.0, step(0.999, power));
}
