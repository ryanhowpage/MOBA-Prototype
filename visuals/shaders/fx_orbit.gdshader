shader_type spatial;
// Solid pieces held in the air by gravity or a magnet (visuals/orbit_fx.gd).
// Lit and opaque like the models. COLOR is (how far out, how high, seed);
// INSTANCE_CUSTOM is (delay, life, seed, angle round the circle).
render_mode cull_disabled;
// Marks its pixels like a unit's body (Unit.mark_xray_blocker), so a piece passing
// in front of an allied Voyager doesn't set off its see-through-walls silhouette.
stencil_mode write, 1;

uniform vec4 low : source_color = vec4(0.35, 0.35, 0.4, 1.0);
uniform vec4 high : source_color = vec4(1.0, 0.8, 0.4, 1.0);
uniform float age = 0.0;
// Radians a second round the body.
uniform float spin = 1.0;
// Seconds it takes to arrive and to go.
uniform float enter = 0.25;
uniform float leave = 0.25;
// Where it comes from and goes to: a share of its circle, and meters up or down.
uniform float from_r = 1.0;
uniform float from_y = -0.6;
uniform float to_r = 1.0;
uniform float to_y = -0.4;
// Extra turns (radians) while it goes, for a spiral into the middle.
uniform float whirl = 0.0;
// Tips its top away from the body (radians), and turns over (radians a second).
uniform float lean = 0.0;
uniform float tumble = 0.0;
// How far it drifts up and down (m).
uniform float bob = 0.05;
// How much of itself a piece nearest the camera keeps, so it hides nobody.
uniform float near = 0.75;
// How much its edges light up; above 0, trim paints a lit band along the top.
uniform float glow = 0.4;
uniform float trim = 0.0;
uniform float rough = 0.6;
uniform float metal = 0.1;

varying float up;

mat3 turn_y(float a) {
	float c = cos(a);
	float s = sin(a);
	return mat3(vec3(c, 0.0, -s), vec3(0.0, 1.0, 0.0), vec3(s, 0.0, c));
}

mat3 turn_x(float a) {
	float c = cos(a);
	float s = sin(a);
	return mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, c, s), vec3(0.0, -s, c));
}

void vertex() {
	float t = age - INSTANCE_CUSTOM.x;
	float life = max(INSTANCE_CUSTOM.y, 0.05);
	float seed = INSTANCE_CUSTOM.z;
	float into = clamp(t / max(min(enter, life * 0.5), 0.01), 0.0, 1.0);
	// Cubed by hand here and below: pow() of 0 breaks on Direct3D 12.
	into = 1.0 - (1.0 - into) * (1.0 - into) * (1.0 - into);
	float off = clamp((t - life + leave) / max(leave, 0.01), 0.0, 1.0);
	float gone = off * off;
	float show = step(0.0, t) * step(t, life);
	float a = INSTANCE_CUSTOM.w + spin * max(t, 0.0) + whirl * gone;
	float r = COLOR.x * mix(from_r, 1.0, into) * mix(1.0, to_r, gone);
	float y = COLOR.y + from_y * (1.0 - into) + to_y * gone + bob * sin(TIME * 2.1 + seed * 40.0) * into;
	vec3 s = max(vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz)), vec3(0.0001));
	float size = min(into * 1.6, 1.0) * (1.0 - smoothstep(0.55, 1.0, off)) * show * mix(1.0, near, clamp(cos(a), 0.0, 1.0));
	up = clamp(VERTEX.y, 0.0, 1.0);
	mat3 way = turn_y(a) * turn_x(lean) * turn_y(tumble * t * (0.5 + seed)) * turn_x(tumble * t * (0.4 + COLOR.z) + step(0.001, abs(tumble)) * seed * 6.3);
	// The instance only scales, so these are the root's own axes.
	VERTEX = (way * (VERTEX * s) * size + vec3(sin(a) * r, y, cos(a) * r)) / s;
	NORMAL = s * (way * (NORMAL / s));
	COLOR = vec4(1.0);
}

void fragment() {
	float lit = trim > 0.0 ? smoothstep(trim, trim + 0.03, up) : 0.0;
	ALBEDO = mix(low.rgb, high.rgb, lit);
	ROUGHNESS = rough;
	METALLIC = metal;
	vec3 n = FRONT_FACING ? NORMAL : -NORMAL;
	float edge = 1.0 - clamp(dot(n, VIEW), 0.0, 1.0);
	edge = edge * edge * edge;
	EMISSION = high.rgb * glow * (edge + lit * 1.5);
}
