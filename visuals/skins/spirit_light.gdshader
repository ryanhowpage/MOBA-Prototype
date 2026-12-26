shader_type spatial;
// A body made of pale light that you can see through: ghosts, spirits and wings
// of the Flagship skins. The mesh paints how solid each point is into the vertex
// color (red, as a share of blue, which only carries the body's own shading) and
// how brightly it is lit (green), so a ghost can fade out toward its feet.
render_mode unshaded, cull_back, depth_draw_never, shadows_disabled;

uniform vec4 body : source_color = vec4(0.42, 0.66, 1.0, 1.0);
uniform vec4 edge : source_color = vec4(0.90, 0.97, 1.0, 1.0);
// How much of it there is, and how bright it shines: 1 at rest.
uniform float solid = 1.0;
uniform float power = 1.0;
// How strongly the outline is drawn against the inside.
uniform float inside = 0.20;

varying vec3 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	float base = max(COLOR.b, 0.01);
	float here = clamp(COLOR.r / base, 0.0, 1.0);
	float lit = clamp(COLOR.g / base, 0.0, 1.0);
	float rim = pow(max(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 0.001), 1.8);
	float drift = 0.85 + 0.15 * sin(at.y * 16.0 - TIME * 1.7 + sin(at.x * 11.0));
	ALBEDO = mix(body.rgb, edge.rgb, clamp(rim + lit * 0.8, 0.0, 1.0)) * (0.8 + 0.4 * power);
	ALPHA = clamp(here * solid * drift * mix(inside, 0.80, clamp(rim + lit * 0.5, 0.0, 1.0)), 0.0, 1.0);
}
