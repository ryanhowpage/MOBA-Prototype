shader_type spatial;
// Close-view surface of a sculpted Voyager (visuals/voyager_finish.gd): cloth
// with a weave, leather with grain, worn metal that mirrors the studio lights.
// The pattern is laid out on the body's rest pose (CUSTOM0 position, CUSTOM1
// normal), so it stays put on a moving arm. Menus only; matches use the plain
// painted materials.

uniform vec4 paint : source_color = vec4(1.0);
// The wide pattern matches use too (plate seams, patches).
uniform sampler2D pattern : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform float pattern_scale = 0.0;
// R, G tilt, B tone, A wear: tools/voyager_finish/bake.py.
uniform sampler2DArray sheets : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;

varying vec3 rest;
varying vec3 rest_n;
varying flat int kind;

// Per kind, in VoyagerFinish.KINDS order.
const int LAYER[14] = { 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 7, 7 };
const float TILE[14] = { 0.40, 0.40, 0.36, 0.36, 0.42, 0.40, 0.55, 0.70, 0.46, 0.40, 0.34, 0.50, 0.70, 0.70 };
const float RELIEF[14] = { 0.75, 0.7, 0.75, 0.35, 0.7, 0.6, 0.6, 0.8, 0.8, 0.8, 0.8, 0.8, 0.6, 0.0 };
const float ROUGH[14] = { 0.92, 0.9, 0.85, 0.42, 0.6, 0.72, 0.5, 0.48, 0.8, 0.45, 0.45, 0.5, 0.55, 0.07 };
// Roughness where the sheet is worn all the way.
const float WORN[14] = { 0.95, 0.95, 0.9, 0.3, 0.36, 0.85, 0.2, 0.3, 0.75, 0.35, 0.28, 0.2, 0.5, 0.07 };
const float METAL[14] = { 0.0, 0.0, 0.0, 0.25, 0.0, 0.0, 0.8, 0.1, 0.0, 0.3, 0.15, 0.0, 0.05, 0.35 };
// How much of the wear shows bare metal, and how much soft light cloth catches at its edge.
const float BARE[14] = { 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.85, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0 };
const float SHEEN[14] = { 0.35, 0.4, 0.3, 0.0, 0.0, 0.0, 0.0, 0.0, 0.4, 0.0, 0.0, 0.1, 0.0, 0.0 };

void vertex() {
	rest = CUSTOM0.xyz;
	rest_n = CUSTOM1.xyz * 2.0 - 1.0;
	kind = int(CUSTOM1.w * 255.0 + 0.5);
	// Vertex colors are sRGB: paint times baked shade.
	COLOR.rgb = mix(pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), COLOR.rgb / 12.92, lessThan(COLOR.rgb, vec3(0.04045)));
}

void fragment() {
	int k = clamp(kind, 0, 13);
	vec3 w = pow(abs(rest_n), vec3(5.0));
	w /= w.x + w.y + w.z + 1e-5;
	vec3 p = vec3(rest.x, -rest.y, rest.z) / TILE[k];
	float layer = float(LAYER[k]);
	// The tile's size changes from kind to kind, so the mip level comes from
	// the smooth rest position.
	vec3 px = vec3(dFdx(rest.x), -dFdx(rest.y), dFdx(rest.z)) / TILE[k];
	vec3 py = vec3(dFdy(rest.x), -dFdy(rest.y), dFdy(rest.z)) / TILE[k];
	vec4 sx = textureGrad(sheets, vec3(p.zy, layer), px.zy, py.zy);
	vec4 sy = textureGrad(sheets, vec3(p.xz, layer), px.xz, py.xz);
	vec4 sz = textureGrad(sheets, vec3(p.xy, layer), px.xy, py.xy);
	vec4 s = sx * w.x + sy * w.y + sz * w.z;
	vec2 tx = (sx.xy * 2.0 - 1.0) * w.x;
	vec2 ty = (sy.xy * 2.0 - 1.0) * w.y;
	vec2 tz = (sz.xy * 2.0 - 1.0) * w.z;
	// How steeply the surface rises along each axis of the rest pose.
	vec3 rise = vec3(ty.x + tz.x, -(tx.y + tz.y), tx.x + ty.y) * RELIEF[k];

	vec3 col = paint.rgb * COLOR.rgb;
	if (pattern_scale > 0.0) {
		vec3 q = rest * vec3(pattern_scale, -pattern_scale, pattern_scale);
		col *= texture(pattern, q.zy).rgb * w.x + texture(pattern, q.xz).rgb * w.y + texture(pattern, q.xy).rgb * w.z;
	}
	bool glass = k == 13;
	float wear = glass ? 0.0 : s.a;
	if (!glass) {
		float tone = s.b * 2.0;
		// Dark strokes lean cool, light ones warm, as on the maps.
		col *= tone * mix(vec3(0.95, 0.98, 1.08), vec3(1.04, 1.01, 0.96), clamp(s.b, 0.0, 1.0));
	}
	float bare = wear * BARE[k];
	col = mix(col, vec3(0.42, 0.43, 0.45), bare);

	// Tilt the normal by the rise, worked out from how the rest pose moves
	// across the screen, so no tangents are needed.
	vec3 dx = dFdx(VERTEX);
	vec3 dy = dFdy(VERTEX);
	vec3 r1 = cross(dy, NORMAL);
	vec3 r2 = cross(NORMAL, dx);
	float det = dot(dx, r1);
	vec3 grad = sign(det) * (dot(rise, dFdx(rest)) * r1 + dot(rise, dFdy(rest)) * r2);
	NORMAL = normalize(abs(det) * NORMAL - grad + NORMAL * 1e-12);

	ALBEDO = col;
	METALLIC = mix(METAL[k], 0.85, bare);
	ROUGHNESS = mix(ROUGH[k], WORN[k], wear);
	SPECULAR = glass ? 0.6 : (SHEEN[k] > 0.0 ? 0.15 : 0.3);
	// Woven cloth lights up softly where it turns away.
	RIM = SHEEN[k];
	RIM_TINT = 0.7;
}
