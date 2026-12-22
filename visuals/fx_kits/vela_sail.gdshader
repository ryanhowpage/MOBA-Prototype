shader_type spatial;
// A sail of light for Vela: thin foil that opens off its mast, bellies in the
// wind and fades. UV.x runs from the mast to the free edge, UV.y from the foot
// to the peak. The mesh is flat; the belly is made here.
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 deep : source_color = vec4(0.2, 0.55, 0.9, 1.0);
uniform vec4 mid : source_color = vec4(0.65, 0.9, 1.0, 1.0);
uniform vec4 seam : source_color = vec4(0.95, 0.8, 0.35, 1.0);
uniform float age = 0.0;
uniform float life = 1.0;
// Seconds until it is fully open.
uniform float open = 0.16;
uniform float belly = 0.28;
uniform float strength = 1.0;

varying float shown;

void vertex() {
	float c = clamp(age / open, 0.0, 1.0) - 1.0;
	float out_ = 1.0 + 2.4 * c * c * c + 1.4 * c * c;
	float gust = 1.0 + 0.16 * sin(age * 17.0 + UV.y * 4.0) * (1.0 - smoothstep(0.0, 0.6, age / life));
	VERTEX.x *= out_;
	VERTEX.y *= 0.55 + 0.45 * out_;
	VERTEX.z += belly * gust * sin(3.14159 * UV.x) * (1.0 - UV.y * 0.7) * out_;
	VERTEX.z += 0.035 * sin(UV.x * 9.0 - age * 24.0) * UV.x;
	shown = smoothstep(0.0, 0.05, age) * (1.0 - smoothstep(0.5, 1.0, age / life));
}

void fragment() {
	float peak = 1.0 - UV.y;
	// How far in from the mast, the free edge and the foot.
	float mast = UV.x;
	float leech = 1.0 - UV.x;
	float soft = smoothstep(0.0, 0.05, leech) * smoothstep(0.0, 0.04, UV.y);
	float seams = pow(1.0 - abs(fract(UV.y * 5.0 + UV.x * 0.35) - 0.5) * 2.0, 14.0);
	float edge = exp(-mast * 26.0) + 0.8 * exp(-leech * 20.0) + 0.6 * exp(-UV.y * 26.0);
	// Light runs across it as it fills.
	float sweep = exp(-pow((UV.x + UV.y * 0.4) * 1.1 - age / open * 0.8 + 0.2, 2.0) * 22.0);
	vec3 col = mix(deep.rgb, mid.rgb, 0.35 + 0.65 * UV.x) * (0.34 + 0.25 * peak);
	col += seam.rgb * (edge * 1.5 + seams * 0.55) + mid.rgb * sweep * 1.3;
	float a = clamp(0.42 + 0.5 * edge + 0.3 * seams + 0.4 * sweep, 0.0, 1.0) * soft * shown * strength;
	ALBEDO = col * soft * shown * strength;
	ALPHA = a * 0.8;
}
