shader_type spatial;
// A small black hole seen the way light really reaches us from one
// (visuals/quasar_core_fx.gd): a dark heart, the thin ring of light around it, the
// hot disc that circles it, and the back of that disc bent up over the top.
// One quad that always faces the camera.
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 deep : source_color = vec4(0.30, 0.10, 0.70, 1.0);
uniform vec4 mid : source_color = vec4(0.70, 0.45, 1.0, 1.0);
uniform vec4 hot : source_color = vec4(1.0, 0.97, 1.0, 1.0);
uniform float age = 0.0;
uniform float life = 1.0;
uniform float open = 0.2;
uniform float shut = 0.3;
// How flat the disc looks (0 edge on, 1 face on), and how it leans (radians).
uniform float face = 0.26;
uniform float lean = -0.25;
uniform float speed = 2.2;
uniform float power = 1.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p, float wrap) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mod(i.x, wrap);
	float b = mod(i.x + 1.0, wrap);
	return mix(mix(hash(vec2(a, i.y)), hash(vec2(b, i.y)), f.x),
			mix(hash(vec2(a, i.y + 1.0)), hash(vec2(b, i.y + 1.0)), f.x), f.y);
}

void vertex() {
	float size = smoothstep(0.0, open, age) * (1.0 + 0.25 * (1.0 - smoothstep(open, open * 2.5, age))) * (1.0 - smoothstep(life - shut, life, age));
	vec3 at = MODEL_MATRIX[3].xyz + (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y) * length(MODEL_MATRIX[0].xyz) * size;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(at, 1.0);
}

// atan() has no answer at the very middle on some graphics drivers.
float angle(vec2 v) {
	return atan(v.y, abs(v.x) < 1e-4 ? 1e-4 : v.x);
}

// The disc's own light at `r` (0 its inner edge, 1 its outer) and angle `a`.
float glowing(float r, float a) {
	float turns = a / 6.2831853 * 10.0;
	float swirl = 0.55 * noise(vec2(turns - age * speed + r * 3.0, r * 5.0), 10.0) + 0.45 * noise(vec2(turns * 2.0 - age * speed * 2.6 + r * 5.0, r * 11.0), 20.0);
	return smoothstep(0.0, 0.10, r) * pow(max(1.0 - r, 0.0001), 1.3) * (0.35 + 1.25 * swirl);
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	p = vec2(p.x * cos(lean) - p.y * sin(lean), p.x * sin(lean) + p.y * cos(lean));
	p.y = -p.y;
	float r = length(p);
	const float dark = 0.25;
	// The disc itself: a flat ring seen from the side.
	vec2 q = vec2(p.x, p.y / face);
	float qr = length(q);
	float disc = glowing((qr - 0.38) / 0.58, angle(q)) * step(0.38, qr) * step(qr, 0.96);
	// The half behind the hole is hidden by it, the half in front is not.
	float front = 1.0 - smoothstep(-0.02, 0.02, p.y);
	disc *= mix(smoothstep(dark, dark + 0.03, r), 1.0, front);
	// Its far side, bent up over the top and a little under the bottom.
	float over = (r - dark - 0.02) / 0.26;
	float bent = glowing(clamp(over, 0.0, 1.0), angle(p)) * step(0.0, over) * step(over, 1.0);
	bent *= mix(0.35, 1.0, smoothstep(-0.2, 0.25, p.y));
	// The side that turns toward us is brighter.
	float turned = 1.0 - 0.5 * p.x;
	float off = (r - dark - 0.012) / 0.016;
	float ring = exp(-off * off);
	float halo = pow(max(1.0 - r, 0.0001), 3.0) * 0.35;
	float light = (disc * 1.5 + bent * 1.15) * turned;
	vec3 col = mix(deep.rgb, mid.rgb * 1.4, smoothstep(0.05, 0.5, light));
	col = mix(col, hot.rgb * 2.2, smoothstep(0.55, 1.35, light));
	col = col * min(light, 1.4) + hot.rgb * ring * 1.8 + deep.rgb * halo;
	float hole = (1.0 - smoothstep(dark - 0.015, dark + 0.01, r));
	float cover = clamp(light * 0.8 + ring * 0.6, 0.0, 0.9);
	cover = max(cover, hole * 0.97);
	col *= mix(1.0, step(0.001, light), hole);
	ALBEDO = col * power;
	ALPHA = cover;
	if (cover + halo < 0.004 || r > 1.0) {
		discard;
	}
}
