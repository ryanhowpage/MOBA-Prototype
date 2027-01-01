shader_type spatial;
// An after-image: a body drawn as thin colored glass. Its edges catch the
// light, its middle stays clear, and fine lines run down through it. `power`
// fades it (visuals/retrograde_fx.gd).
render_mode unshaded, blend_mix, cull_back, depth_draw_always, shadows_disabled;

uniform vec4 body : source_color = vec4(0.5, 0.3, 1.0, 1.0);
uniform vec4 rim : source_color = vec4(0.8, 0.7, 1.0, 1.0);
uniform float power = 1.0;

varying float height;

void vertex() {
	height = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	float edge = 1.0 - abs(dot(normalize(NORMAL), normalize(VIEW)));
	edge *= edge;
	float lines = 0.85 + 0.15 * sin(height * 70.0 + TIME * 9.0);
	ALBEDO = mix(body.rgb, rim.rgb * 1.25, edge);
	ALPHA = clamp((0.34 + 0.75 * edge) * lines * power, 0.0, 1.0);
}
