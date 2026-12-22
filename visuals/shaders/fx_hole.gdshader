shader_type spatial;
// A black hole or a neutron star (visuals/hole_fx.gd). `part` 1 is
// the disc of matter falling in (a flat plane), 2 the ring of bent light and the
// glow round it (a quad turned to the camera). The ball is fx_hole_ball.gdshader.
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled;

uniform int part = 1;
uniform float star = 0.0;
uniform vec4 deep : source_color = vec4(0.3, 0.1, 0.7, 1.0);
uniform vec4 mid : source_color = vec4(0.7, 0.4, 1.0, 1.0);
uniform vec4 hot : source_color = vec4(1.0);
uniform float age = 0.0;
uniform float spin = 1.0;
uniform float power = 1.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// Noise that joins up after `wrap` steps along x.
float noise(vec2 p, float wrap) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float x0 = mod(i.x, wrap);
	float x1 = mod(i.x + 1.0, wrap);
	return mix(mix(hash(vec2(x0, i.y)), hash(vec2(x1, i.y)), f.x),
			mix(hash(vec2(x0, i.y + 1.0)), hash(vec2(x1, i.y + 1.0)), f.x), f.y);
}

void vertex() {
	if (part == 2) {
		float size = length(MODEL_MATRIX[0].xyz);
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * size, INV_VIEW_MATRIX[1] * size, INV_VIEW_MATRIX[2] * size, MODEL_MATRIX[3]);
	}
}

void fragment() {
	vec3 col = vec3(0.0);
	float a = 0.0;
	if (part == 1) {
		vec2 p = (UV - 0.5) * 6.8;
		float r = length(p);
		float ang = atan(p.y, p.x) / 6.2831853;
		// Matter winds in tighter and faster near the ball.
		float swirl = ang + 0.32 * log(max(r, 0.2)) * 2.0 + age * spin * 0.55;
		float n = noise(vec2(swirl * 9.0, r * 2.6 - age * -1.2), 9.0) * 0.65
				+ noise(vec2(swirl * 21.0 + 3.0, r * 5.0 + age * 2.0), 21.0) * 0.35;
		float body = smoothstep(1.12, 1.35, r) * (1.0 - smoothstep(1.7, 3.3, r));
		float streak = smoothstep(0.25, 0.8, n);
		// The side that turns toward the camera burns brighter.
		float side = 0.72 + 0.4 * sin(ang * 6.2831853 + 0.6);
		float heat = 1.0 - smoothstep(1.2, 2.4, r);
		col = mix(deep.rgb, mid.rgb * 1.5, smoothstep(0.0, 0.7, heat + n * 0.3 - 0.1));
		col = mix(col, hot.rgb * 2.2, heat * heat * streak);
		a = body * (0.3 + 0.9 * streak) * side;
		col *= a;
		a = clamp(a * 0.9, 0.0, 1.0);
	} else {
		vec2 p = (UV - 0.5) * 6.0;
		float r = length(p);
		float glow = exp(-max(r - 1.0, 0.0) * 2.4) * (1.0 - smoothstep(2.2, 3.0, r));
		if (star > 0.5) {
			// Squared by hand here and below: pow() of 0 or less breaks on Direct3D 12.
			vec2 ray = max(1.0 - abs(p) * 1.6, 0.0);
			ray *= ray;
			ray *= ray;
			ray *= ray;
			a = glow * (0.8 + 0.5 * (ray.x + ray.y));
			col = mix(mid.rgb, hot.rgb * 1.6, glow * glow) * a;
			a *= 0.35;
		} else {
			// Light bent round the edge: thin, white and brightest on top.
			float in_ = (r - 1.13) * 13.0;
			float off = (r - 1.42) * 7.0;
			float ring = exp(-in_ * in_) * (0.75 + 0.35 * clamp(p.y * -1.0, -1.0, 1.0));
			float arc = exp(-off * off) * (1.0 - smoothstep(-1.0, 0.2, p.y));
			float out_ = step(1.0, r);
			col = hot.rgb * 2.0 * ring + mid.rgb * 1.2 * arc + deep.rgb * 0.55 * glow * out_;
			a = clamp(ring + arc * 0.8 + glow * 0.45 * out_, 0.0, 1.0);
		}
	}
	ALBEDO = col * power;
	ALPHA = a * power;
}
