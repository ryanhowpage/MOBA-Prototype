shader_type spatial;
// What a cold or burning Voyager wears over its own paint (visuals/status_body.gd):
// ice that climbs the body in facets, and soot with embers in its cracks. Drawn
// on a second copy of the sculpted mesh, grown a little past its ink outline.
// The pattern lies on the mesh's rest pose (UV, VoyagerFinish.unrolled), so it
// stays put on a moving arm. Glowing and see-through surfaces set `bare`: lights
// and team strips shine on through the ice.
render_mode blend_mix, depth_draw_always, cull_back, shadows_disabled;

// How far the ice has climbed (0 none, 1 over the head) and how thick it is.
uniform float ice = 0.0;
uniform float thick = 1.0;
// How much of the body is charred, and how hot its cracks still are.
uniform float soot = 0.0;
uniform float ember = 0.0;
// The top of the head, in the model's meters.
uniform float tall = 2.0;
uniform bool bare = false;
uniform float seen = 1.0;

varying vec3 at;

vec2 hash2(vec2 p) {
	return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453);
}

float soft(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i).x, hash2(i + vec2(1.0, 0.0)).x, f.x),
			mix(hash2(i + vec2(0.0, 1.0)).x, hash2(i + vec2(1.0, 1.0)).x, f.x), f.y);
}

// Broken cells: how far it is to the nearest crack, and the cell's own numbers.
vec3 cells(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float near = 8.0;
	float next = 8.0;
	vec2 id = vec2(0.0);
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 o = vec2(float(x), float(y));
			vec2 h = hash2(i + o);
			float d = length(o + h - f);
			if (d < near) {
				next = near;
				near = d;
				id = h;
			} else if (d < next) {
				next = d;
			}
		}
	}
	return vec3(next - near, id);
}

void vertex() {
	at = VERTEX;
	VERTEX += NORMAL * (0.026 + 0.03 * thick * step(0.001, ice));
	if (bare || ice + soot <= 0.001) {
		VERTEX = vec3(0.0);
	}
}

void fragment() {
	float up = at.y / tall;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);

	// Soot in patches, so the paint still says who it is.
	float patchy = soft(UV * 4.5) * 0.65 + soft(UV * 11.0) * 0.35;
	float burnt = smoothstep(0.62, 0.40, patchy + 0.5 * (1.0 - soot)) * smoothstep(0.0, 0.25, soot);
	vec3 crack = cells(UV * 6.5);
	float line = smoothstep(0.13, 0.02, crack.x) * burnt;
	float beat = 0.65 + 0.35 * sin(TIME * (3.0 + 4.0 * crack.y) + crack.z * 6.28);
	vec3 col = mix(vec3(0.045, 0.032, 0.03), vec3(0.11, 0.085, 0.075), crack.y);
	vec3 light = mix(vec3(0.9, 0.16, 0.01), vec3(1.0, 0.55, 0.12), line) * line * beat * ember * 2.6;
	float cover = max(burnt * 0.80, line * ember);

	// Ice over that, from the feet up with a jagged edge.
	vec3 pane = cells(UV * 5.0);
	float front = ice * 1.25 - up + (pane.y - 0.5) * 0.34;
	float iced = smoothstep(0.0, 0.05, front) * step(0.001, ice);
	float seam = smoothstep(0.10, 0.02, pane.x);
	float lip = smoothstep(0.14, 0.02, front) * iced;
	vec3 frost = mix(vec3(0.07, 0.42, 0.78), vec3(0.50, 0.84, 1.0), pane.z * 0.75 + 0.25 * rim);
	frost = mix(frost, vec3(0.93, 0.99, 1.0), clamp(seam * 0.6 + rim * 0.35 + lip, 0.0, 1.0));
	// Some panes are thick and white, the rest clear enough to see the paint
	// (and who it is), most of all round the head.
	float slab = smoothstep(0.58, 0.72, pane.z);
	float solid = iced * clamp(0.14 + 0.52 * slab + 0.26 * seam + 0.16 * rim + 0.35 * lip, 0.0, 0.92);
	solid *= 1.0 - 0.6 * smoothstep(0.62, 0.82, up) * thick;
	col = mix(col, frost, iced);
	light = mix(light, frost * (0.04 + 0.18 * rim), iced);
	cover = mix(cover, max(solid, cover * 0.5), iced);

	ALBEDO = col;
	EMISSION = light;
	ROUGHNESS = mix(0.9, 0.3, iced);
	SPECULAR = mix(0.2, 0.45, iced);
	// Each pane catches the light its own way.
	NORMAL = normalize(NORMAL + iced * 0.45 * vec3(pane.yz - 0.5, 0.0));
	ALPHA *= cover * seen;
}
