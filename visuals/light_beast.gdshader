shader_type spatial;
// Animals made of light (visuals/light_beasts.gd): a clear body with a bright
// rim, light streaming through it from nose to tail. With `gait` above 0 the
// mesh gallops by itself (the hounds are one mesh each); an animal with real
// leg pivots leaves it at 0.
// COLOR: r how far down the leg, g which leg (its place in the stride), b light
// of its own (eyes, antlers), a 1 on a hind leg, 0.5 on the tail, 0 elsewhere.
// UV2 is the hip or shoulder a leg turns about (y, z).
render_mode unshaded, blend_mix, cull_back, depth_draw_always, shadows_disabled;

uniform vec4 deep : source_color = vec4(0.37, 0.53, 0.91, 1.0);
uniform vec4 mid : source_color = vec4(0.66, 0.75, 1.0, 1.0);
uniform vec4 hot : source_color = vec4(0.96, 0.98, 1.0, 1.0);
// 0 gone, 1 all there. It comes together and comes apart in streaks.
uniform float show = 1.0;
uniform float glow = 1.9;
// Strides so far, and how far the legs reach.
uniform float stride = 0.0;
uniform float gait = 0.0;
// Where the front and hind legs bend (y, z).
uniform vec2 knee_front = vec2(0.27, 0.27);
uniform vec2 knee_hind = vec2(0.34, -0.30);

varying vec3 at;
varying float lamp;

mat2 turn(float a) {
	return mat2(vec2(cos(a), -sin(a)), vec2(sin(a), cos(a)));
}

void vertex() {
	at = VERTEX;
	lamp = COLOR.b;
	if (gait > 0.0) {
		float beat = stride * 6.2831853;
		vec2 p = VERTEX.yz;
		vec2 n = NORMAL.yz;
		if (UV2.x > 0.0) {
			float hind = step(0.75, COLOR.a);
			float w = beat + COLOR.g * 6.2831853;
			float swing = gait * mix(0.85, 0.75, hind) * sin(w);
			// The foot tucks up while the leg comes forward.
			float fold = gait * max(cos(w - 0.35), 0.0) * mix(1.7, 1.25, hind);
			vec2 knee = mix(knee_front, knee_hind, hind);
			float low = smoothstep(knee.x + 0.05, knee.x - 0.05, p.x);
			mat2 bend = turn(-fold * low);
			p = knee + bend * (p - knee);
			n = bend * n;
			mat2 sway = turn(swing);
			p = UV2 + sway * (p - UV2);
			n = sway * n;
		} else if (COLOR.a > 0.25) {
			// The tail streams and waves.
			p.x += 0.10 * COLOR.r * sin(beat - COLOR.r * 2.5);
		} else {
			// The back arches and stretches with each bound.
			float z = p.y;
			p.x += gait * 0.10 * (z * z - 0.06) * -4.0 * sin(beat + 0.6);
		}
		// The whole body rocks and leaves the ground.
		float rock = gait * 0.13 * sin(beat + 0.9);
		p = vec2(0.5, 0.0) + turn(rock) * (p - vec2(0.5, 0.0));
		n = turn(rock) * n;
		p.x += gait * 0.07 * (0.5 + 0.5 * sin(beat * 1.0 + 2.2));
		VERTEX.yz = p;
		NORMAL.yz = n;
	}
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	float face = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float rim = pow(1.0 - face, 2.0);
	// Fur: long streaks of light running back along the body.
	float fur = noise(vec2(at.z * 5.0 + TIME * 2.6, (at.y + at.x * 0.6) * 26.0));
	float lit = clamp(0.36 + 1.05 * rim + 0.60 * (fur - 0.35) + lamp, 0.0, 1.0);
	vec3 col = mix(deep.rgb, mid.rgb, smoothstep(0.05, 0.55, lit));
	col = mix(col, hot.rgb, smoothstep(0.55, 0.95, lit));
	ALBEDO = col * mix(0.95, glow, smoothstep(0.4, 1.0, lit));
	float here = smoothstep(0.0, 0.18, show * 1.2 - 0.2 * noise(vec2(at.z * 3.0, at.y * 18.0)) - (0.5 - at.z * 0.5) * 0.35 * (1.0 - show));
	ALPHA = clamp(0.68 + 0.6 * rim + 0.25 * fur + lamp, 0.0, 1.0) * here;
}
