shader_type spatial;
// Soft glowing lines for ability effects (visuals/strand_fx.gd): arcs, hoops,
// spirals, drawn signs, plasma cords, and braided rope. The mesh is a strip
// along a path (VERTEX the path, NORMAL the way it runs, UV.x how far along,
// UV.y which side) that this turns to face the camera, so a line has the same
// width from anywhere. INSTANCE_CUSTOM is (delay, life, seed, half width in m).
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform;

uniform vec4 deep : source_color = vec4(0.1, 0.4, 0.8, 1.0);
uniform vec4 mid : source_color = vec4(0.4, 0.8, 1.0, 1.0);
uniform vec4 hot : source_color = vec4(1.0);
uniform float age = 0.0;
// Size when it starts and when it ends, as a share of its full size.
uniform vec2 swell = vec2(1.0, 1.0);
// Turns about its own up axis (radians a second) and climbs (m/s).
uniform float spin = 0.0;
uniform float climb = 0.0;
// Seconds it takes to be drawn from one end to the other.
uniform float draw_time = 0.0;
// How far (m) it wriggles, for plasma and wind.
uniform float wriggle = 0.0;
uniform float wriggle_size = 1.4;
// Beads of light running along it: how many, how fast, how strong.
uniform float beads = 0.0;
uniform float bead_speed = 1.0;
uniform float bead_power = 0.6;
// 1 lets the ends fade out, 0 keeps them (a closed loop).
uniform float taper = 1.0;
// Breaks the line into wisps, for wind and gas.
uniform float wisp = 0.0;
// Above 0 it is a solid rope with this many turns of braid.
uniform float braid = 0.0;
// How low its middle hangs (m).
uniform float sag = 0.0;
uniform float strength = 1.0;

varying float seed;
varying float up;
varying float shown;
varying float lit;
// Seconds since this piece began.
varying float since;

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
	float t = age - INSTANCE_CUSTOM.x;
	float life = max(INSTANCE_CUSTOM.y, 0.05);
	up = clamp(t / life, 0.0, 1.0);
	seed = INSTANCE_CUSTOM.z;
	lit = smoothstep(0.0, min(life * 0.08, 0.08), t);
	since = max(t, 0.0);
	shown = t > 0.0 && t < life ? 1.0 : 0.0;
	float size = mix(swell.x, swell.y, 1.0 - pow(max(1.0 - up, 0.00001), 2.5));
	float turn = spin * max(t, 0.0);
	mat3 spun = mat3(vec3(cos(turn), 0.0, -sin(turn)), vec3(0.0, 1.0, 0.0), vec3(sin(turn), 0.0, cos(turn)));
	vec3 at = (MODEL_MATRIX * vec4(spun * VERTEX * size, 1.0)).xyz;
	vec3 way = normalize((MODEL_MATRIX * vec4(spun * NORMAL, 0.0)).xyz + vec3(1e-5));
	at.y += climb * max(t, 0.0) - sag * 4.0 * UV.x * (1.0 - UV.x);
	vec3 side = cross(way, normalize(CAMERA_POSITION_WORLD - at));
	// Thinner where it runs straight at the camera, so a tight bend can't fold.
	float broad = mix(0.35, 1.0, smoothstep(0.05, 0.6, length(side)));
	side = normalize(side + vec3(1e-5));
	if (wriggle > 0.0) {
		float hold = taper > 0.5 ? smoothstep(0.0, 0.12, UV.x) * smoothstep(1.0, 0.88, UV.x) : 1.0;
		float w = noise(vec2(UV2.x * wriggle_size - TIME * 5.0, seed * 31.0)) - 0.5
				+ 0.6 * (noise(vec2(UV2.x * wriggle_size * 2.6 + TIME * 9.0, seed * 17.0)) - 0.5);
		at += side * w * wriggle * 2.0 * hold;
	}
	at += side * (UV.y * 2.0 - 1.0) * INSTANCE_CUSTOM.w * broad * shown;
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	if (shown < 0.5) {
		discard;
	}
	float d = UV.y * 2.0 - 1.0;
	float along = UV.x;
	float cut = draw_time > 0.0 ? smoothstep(0.0, 0.04, since / draw_time - along) : 1.0;
	float fade = lit * (1.0 - smoothstep(0.55, 1.0, up));
	if (braid > 0.0) {
		// Rope: a round body, two strands crossing over it, dark in the lay.
		float round_ = sqrt(max(1.0 - d * d, 0.0));
		float lay = abs(fract(along * braid + d * 0.35) - 0.5) * 2.0;
		vec3 rope = mix(deep.rgb, mid.rgb, round_ * (0.45 + 0.55 * smoothstep(0.1, 0.6, lay)));
		rope += hot.rgb * 0.35 * pow(max(1.0 - abs(d + 0.3), 0.00001), 6.0) * lay;
		float a = smoothstep(1.0, 0.86, abs(d)) * cut * fade * strength;
		ALBEDO = rope * a;
		ALPHA = a;
	} else {
		float ends = mix(1.0, smoothstep(0.0, 0.18, along) * smoothstep(1.0, 0.82, along), taper);
		float bead = beads > 0.0 ? pow(max(0.5 + 0.5 * cos(6.2831853 * (along * beads - TIME * bead_speed + seed)), 0.00001), 6.0) : 0.0;
		float s = 1.0 + bead_power * (bead * 2.0 - 0.35) * step(0.5, beads);
		if (wisp > 0.0) {
			float n = noise(vec2(UV2.x * 1.1 - TIME * 3.0 + seed * 19.0, d * 1.3 + seed * 7.0));
			s *= mix(1.0, smoothstep(0.30, 0.75, n) * 1.5, wisp);
		}
		float halo = pow(max(1.0 - abs(d), 0.00001), 2.2);
		float core = exp(-d * d * 60.0);
		float heat = clamp(core * (0.7 + 0.5 * bead), 0.0, 1.0);
		vec3 col = mix(deep.rgb, mid.rgb * 1.5, smoothstep(0.1, 0.55, halo));
		col = mix(col, hot.rgb * 2.2, heat * 0.8);
		float a = clamp((halo * 0.8 + core * 0.5) * s, 0.0, 1.3) * ends * cut * fade * strength;
		ALBEDO = col * a;
		ALPHA = clamp(a * 0.85, 0.0, 1.0);
	}
}
