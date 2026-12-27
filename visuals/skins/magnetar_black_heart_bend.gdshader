shader_type spatial;
// The light bent round Black Heart's crushed star
// (entities/models/skins/magnetar_black_heart.gd): a card that faces the
// camera. A dark gap where light cannot get out, one thin white ring, and arcs
// of the stars behind it, stretched and dragged round.
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform;

uniform vec4 pale : source_color = vec4(0.92, 0.96, 1.0, 1.0);
uniform vec4 cool : source_color = vec4(0.52, 0.66, 1.0, 1.0);
uniform float power = 1.0;
// 1 at rest; smaller pulls the rings in to the star.
uniform float reach = 1.0;

varying vec2 at;

void vertex() {
	vec3 middle = MODEL_MATRIX[3].xyz;
	float size = length(MODEL_MATRIX[1].xyz);
	at = VERTEX.xy / 0.39;
	vec3 world = middle + (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y) * size;
	VERTEX = (VIEW_MATRIX * vec4(world, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

// A stretched star: an arc of `wide` turns at angle `mid`, radius `r0`.
float drawn(float r, float turn, float r0, float mid, float wide, float thin) {
	float d = abs(fract(turn - mid + 0.5) - 0.5) / wide;
	float dr = (r - r0 - 0.02 * d * d) / (thin * max(1.0 - d * d, 0.02));
	return step(d, 1.0) * exp(-dr * dr);
}

void fragment() {
	float r = length(at) / max(reach, 0.05);
	float turn = atan(at.y, at.x) / 6.2831853;
	float t = TIME * 0.035;
	float ring = exp(-pow(abs(r - 0.46) / 0.017, 2.0)) * (0.78 + 0.22 * sin(6.2831853 * (turn * 2.0 + t * 4.0)));
	float halo = exp(-abs(r - 0.46) * 15.0) * 0.30;
	float arcs = 0.0;
	arcs += drawn(r, turn, 0.62, 0.08 + t, 0.13, 0.014);
	arcs += drawn(r, turn, 0.60, 0.61 + t, 0.10, 0.012);
	arcs += 0.8 * drawn(r, turn, 0.74, 0.33 + t * 0.7, 0.09, 0.012);
	arcs += 0.8 * drawn(r, turn, 0.76, 0.84 + t * 0.7, 0.07, 0.011);
	arcs += 0.6 * drawn(r, turn, 0.88, 0.17 + t * 0.5, 0.055, 0.009);
	arcs += 0.6 * drawn(r, turn, 0.90, 0.56 + t * 0.5, 0.05, 0.009);
	float dark = smoothstep(0.20, 0.27, r) * smoothstep(0.50, 0.40, r) * 0.85;
	vec3 col = pale.rgb * (ring * 1.7 + arcs * 0.9) + cool.rgb * halo;
	ALBEDO = col * power;
	ALPHA = clamp(dark + ring + arcs * 0.8 + halo * 0.3, 0.0, 1.0) * power * step(r, 1.0);
}
