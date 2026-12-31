shader_type spatial;
// A shot of light in flight (visuals/shot_look.gd). One quad that lies along
// the way it flies (its node's Z axis, the nose toward +Z) and turns round that
// to face the camera. It draws either the shot itself, a comet with a hot nose
// and a boiling tail, or (wake) the bow wave in its team's color round a shot
// that has a shape of its own.
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform;

uniform vec4 color : source_color = vec4(0.4, 0.7, 1.0, 1.0);
// How far the nose has turned white, and how bright it all is.
uniform float heat = 0.5;
uniform float power = 1.0;
// How ragged the tail is (0 is a clean streak), and how fast it streams back.
uniform float boil = 1.0;
uniform float flow = 5.0;
// 0 is a round nose, 1 a long sharp point.
uniform float point = 0.0;
uniform float wake = 0.0;

// How many half widths long it is.
varying flat float ratio;
varying vec2 at_uv;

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

void vertex() {
	vec3 axis = MODEL_MATRIX[2].xyz;
	vec3 base = MODEL_MATRIX[3].xyz;
	float wide = length(MODEL_MATRIX[0].xyz);
	float far = max(length(axis), 0.0001);
	vec3 side = cross(axis / far, CAMERA_POSITION_WORLD - base);
	side /= max(length(side), 0.0001);
	at_uv = vec2(VERTEX.x * 0.5 + 0.5, wake > 0.5 ? -VERTEX.z : UV.y);
	ratio = far / max(wide, 0.0001);
	VERTEX = (VIEW_MATRIX * vec4(base + axis * VERTEX.z + side * VERTEX.x * wide, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	float x = abs(at_uv.x * 2.0 - 1.0);
	float v = clamp(at_uv.y, 0.0, 1.0);
	// Half widths back from the nose, so a long tail is not a stretched short one.
	float m = v * ratio;
	float t = TIME * flow;
	float n = 0.62 * noise(vec2(at_uv.x * 4.4, m * 1.1 - t)) + 0.38 * noise(vec2(at_uv.x * 10.0 + 7.0, m * 2.6 - t * 1.6));
	float keep = ALPHA;
	float back = max(1.0 - v, 0.0001);
	vec3 lit;
	float cover;
	if (wake > 0.5) {
		// A bow wave: round in front, open behind, bright along its edge.
		float front = max(1.0 - m / 0.9, 0.0);
		float open = sqrt(max(1.0 - front * front, 0.0)) * mix(0.66, 0.95, v);
		float d = open - x;
		float edge = (d - 0.06) * 12.0;
		float rim = exp(-edge * edge);
		float fill = smoothstep(0.0, 0.5, d) * 0.10 + smoothstep(-0.05, 0.14, d) * 0.16 * back;
		float k = (rim * 0.95 + fill) * pow(back, 1.3) * smoothstep(0.0, 0.03, v);
		k *= mix(1.0, 0.45 + 1.0 * n, smoothstep(0.12, 0.6, v)) * power;
		lit = color.rgb * 1.5 * k;
		cover = clamp(k * 0.55, 0.0, 0.8);
	} else {
		float front = max(1.0 - m / 1.1, 0.0);
		float nose = sqrt(max(1.0 - front * front, 0.0));
		nose = mix(nose, sin(clamp(m / 3.0, 0.0, 1.0) * 1.5708), point);
		float tail = pow(back, 0.8);
		float rag = smoothstep(0.05, 0.7, v) * boil;
		float wide = max(nose * tail * 0.70 * (1.0 + (n - 0.5) * 1.5 * rag), 0.015);
		float e = x / wide;
		float body = (1.0 - smoothstep(0.45, 1.0, e)) * back * mix(1.0, 0.35 + 1.2 * n, rag);
		float core = (1.0 - smoothstep(0.15, 0.62, e + v * 0.8)) * smoothstep(0.0, 0.02, v) * back;
		float glow = exp(-x * x * 4.5) * (1.0 - x) * tail * nose * 0.30;
		vec3 white = mix(color.rgb, vec3(1.0), 0.45 + 0.5 * heat);
		lit = (color.rgb * (body * 1.5 + glow) + white * core * (0.7 + 1.2 * heat)) * power;
		cover = clamp(body * 0.8 + core * 0.8 + glow * 0.25, 0.0, 0.95) * min(power, 1.0);
	}
	if (cover < 0.004) {
		discard;
	}
	ALBEDO = lit * keep * color.a;
	ALPHA = cover * keep * color.a;
}
