shader_type spatial;
// Liquid metal (visuals/molten_fx.gd): a ring of it that rolls outward or
// lies in a channel, or any mesh coated in it. Bright and runny while hot,
// with a dark crust that closes over it as it cools.
render_mode cull_disabled;

uniform vec4 crust : source_color = vec4(0.16, 0.10, 0.09, 1.0);
uniform vec4 body : source_color = vec4(1.0, 0.30, 0.02, 1.0);
uniform vec4 hot : source_color = vec4(1.0, 0.74, 0.22, 1.0);
uniform float age = 0.0;
uniform float life = 1.0;
// A ring: UV.x goes around it and UV.y over it, from its inner foot to its
// outer one. 0 leaves the mesh as it is.
uniform float ring = 0.0;
uniform float r_from = 0.5;
uniform float r_to = 2.0;
uniform float roll = 0.35;
uniform float wide = 0.7;
uniform float tall = 0.8;
// How far the crest hangs over its outer foot.
uniform float curl = 0.35;
// How much crust it has at the start and at the end.
uniform float crusty = 0.15;
uniform float crusted = 0.7;
uniform float glow = 1.5;
// The part of its life after which a ring sinks into the deck.
uniform float sink = 0.55;

varying vec3 where;
varying float crest;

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
	crest = 0.0;
	if (ring > 0.5) {
		float a = UV.x * 6.2831853;
		float go = clamp(age / max(roll, 0.01), 0.0, 1.0);
		float r = mix(r_from, r_to, 1.0 - pow(max(1.0 - go, 0.0001), 2.2));
		vec2 way = vec2(cos(a), sin(a));
		float lumps = 0.55 + 0.55 * noise(way * 3.2 + age * 1.4) + 0.22 * noise(way * 8.0 - age * 2.5);
		// Swells up as it is thrown, then sinks into the deck.
		float h = tall * lumps * smoothstep(0.0, 0.12, age) * (1.0 - smoothstep(life * sink, life, age));
		// Lower on the side facing the camera (+Z).
		h *= 1.0 - 0.35 * max(way.y, 0.0);
		crest = sin(UV.y * 3.14159);
		float over = (UV.y - 0.5) * wide + curl * crest * crest * h;
		VERTEX = vec3(way.x * (r + over), pow(max(crest, 0.0001), 0.75) * h - 0.02, way.y * (r + over));
	}
	where = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 n = cross(dFdx(VERTEX), dFdy(VERTEX));
	float flat_area = length(n);
	n = flat_area > 0.0000001 ? n / flat_area : vec3(0.0, 0.0, 1.0);
	NORMAL = n.z < 0.0 ? -n : n;
	float t = clamp(age / max(life, 0.01), 0.0, 1.0);
	vec2 p = where.xz * 2.6 + vec2(where.y * 2.0, -where.y * 1.5);
	float cells = 0.6 * noise(p + age * 0.5) + 0.4 * noise(p * 2.7 - age * 0.8);
	float skin = smoothstep(0.0, 0.16, mix(crusty, crusted, t) - cells);
	float heat = smoothstep(0.42, 1.05, cells + 0.3 * crest) * (1.0 - 0.6 * t);
	vec3 metal = mix(body.rgb, hot.rgb, heat);
	ALBEDO = mix(metal * 0.35, crust.rgb, skin);
	ROUGHNESS = mix(0.25, 0.85, skin);
	EMISSION = metal * glow * (0.48 + 1.15 * heat * heat) * (1.0 - skin);
}
