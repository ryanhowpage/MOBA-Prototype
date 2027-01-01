// How Torpor's small moths are painted, one at a time (torpor_moth.gdshader)
// or many together (torpor_swarm.gdshader). COLOR.b marks wings; on them UV is
// the place on the wing, x from the body to the tip.
vec3 moth_paint(vec2 uv, float wing, out float shine) {
	vec3 fur = vec3(0.93, 0.89, 0.78);
	float eye = length((uv - vec2(0.60, 0.5)) * vec2(1.0, 1.15));
	vec3 col = mix(vec3(0.26, 0.52, 0.47), vec3(0.74, 0.90, 0.82), smoothstep(0.05, 0.6, uv.x));
	col = mix(col, vec3(0.10, 0.24, 0.24), smoothstep(0.82, 0.88, uv.x));
	col = mix(col, vec3(0.07, 0.17, 0.18), 1.0 - smoothstep(0.21, 0.24, eye));
	col = mix(col, vec3(0.97, 0.96, 0.84), 1.0 - smoothstep(0.10, 0.13, eye));
	shine = mix(0.3, 0.25, wing);
	return mix(fur, col, wing);
}
