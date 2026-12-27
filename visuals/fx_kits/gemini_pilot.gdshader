shader_type spatial;
// One of Gemini's two pilots as a body of light (visuals/fx_kits/gemini.gd):
// threads of light stream down the suit and off the boots, brighter at its edge. COLOR.r marks the visor.
// gemini_pilot_depth.gdshader draws first, so limbs don't show through.
render_mode unshaded, blend_premul_alpha, cull_back, depth_draw_never, shadows_disabled;

uniform vec4 deep : source_color = vec4(0.7, 0.4, 0.05, 1.0);
uniform vec4 mid : source_color = vec4(1.0, 0.78, 0.25, 1.0);
uniform vec4 hot : source_color = vec4(1.0, 0.97, 0.85, 1.0);
uniform float age = 0.0;
uniform float strength = 1.0;

varying vec3 spot;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f*f*(3.0 - 2.0*f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	spot = VERTEX;
}

void fragment() {
	float face = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	// Light runs down the suit in threads.
	float thread = noise(vec2((spot.x*1.3 + spot.z)*17.0, spot.y*3.2 + age*11.0));
	float broad = noise(vec2((spot.x + spot.z)*5.0 + 3.0, spot.y*2.0 + age*6.0));
	float rim = pow(1.0 - face, 2.0);
	float lit = 0.25 + 0.55*smoothstep(0.45, 0.85, thread) + 0.4*broad + 0.7*rim;
	vec3 col = mix(deep.rgb, mid.rgb, smoothstep(0.15, 0.75, lit));
	col = mix(col*1.15, hot.rgb*1.9, smoothstep(0.75, 1.3, lit));
	// The visor is a dark pane with a glint, so the head reads as a helmet.
	col = mix(col, deep.rgb*0.25 + hot.rgb*2.0*smoothstep(0.9, 0.98, face), COLOR.r);
	// The boots stream away into nothing.
	float foot = smoothstep(0.1, 0.75, spot.y + 0.5*(thread - 0.5));
	float a = smoothstep(0.0, 0.25, face)*foot*strength*clamp(0.45 + 0.6*lit, 0.0, 1.0);
	ALBEDO = col*a;
	ALPHA = a*0.7;
}
