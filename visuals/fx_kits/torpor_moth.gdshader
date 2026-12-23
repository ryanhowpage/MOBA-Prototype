shader_type spatial;
// The moth Torpor throws: SwarmFx's bug, one at a time. COLOR.b marks wings.
render_mode cull_disabled, shadows_disabled;

uniform vec4 fur : source_color = vec4(0.93, 0.90, 0.80, 1.0);
uniform vec4 light : source_color = vec4(0.75, 0.96, 0.88, 1.0);

varying float wing;

void vertex() {
	wing = COLOR.b;
	VERTEX.y += wing * abs(VERTEX.x) * 0.75 * sin(TIME * 42.0);
}

void fragment() {
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	ALBEDO = mix(fur.rgb, vec3(0.90, 0.95, 0.91), wing);
	ROUGHNESS = 0.8;
	EMISSION = light.rgb * mix(0.35, 0.55, wing);
}
