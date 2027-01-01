shader_type canvas_item;
// Brings a still splash picture to life: the Voyager breathes, its cape and hair
// sway, its lights pulse, its fire climbs, and behind it the clouds drift and
// the light rays turn. What moves where comes from the picture's motion map
// (tools/champion_portraits/motion.gd); ui/splash_motion.gd sets everything here.
// Works for any cut of the picture, as long as UV runs over the whole of it.

uniform sampler2D motion : filter_linear, repeat_disable;
// Runs in seconds while the picture is on screen.
uniform float clock = 0.0;
// 0 is the still picture, 1 full motion.
uniform float alive = 0.0;
// 1 draws it gray and dim: a player who is still loading.
uniform float muted = 0.0;

// motion.gd, MOST and PANEL.
const float MOST = 0.011;
const vec2 PANEL = vec2(192.0, 108.0);
const float ASPECT = 16.0 / 9.0;
// Speed of the breath, radians a second.
const float BREATH = 2.0;
// Where the studio's light sits (backdrop.gdshader, center).
const vec2 LAMP = vec2(0.5, 0.34);
const int MOST_READS = 8;

varying vec4 tint;

float panel(vec2 uv, float x, float y) {
	vec2 in_panel = clamp(uv * PANEL, vec2(0.5), PANEL - 0.5);
	return textureLod(motion, (in_panel + vec2(x, y) * PANEL) / (PANEL * 3.0), 0.0).r;
}

float swing(vec2 uv, float x, float y) {
	float v = panel(uv, x, y) * 2.0 - 1.0;
	// Gray that compression left a little off still means: stand still.
	return sign(v) * max(abs(v) - 0.02, 0.0) * MOST;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}

float weight(float x) {
	x = abs(x);
	return x < 1.0 ? 1.0 + x * x * (1.5 * x - 2.5) : 2.0 + x * (-4.0 + x * (2.5 - 0.5 * x));
}

// Specks of dust rising through the light: one in a few cells of a grid.
float motes(vec2 p, float cells, float speed) {
	p = p * cells + vec2(sin(clock * 0.21 + p.y * 3.0) * 0.4, clock * speed);
	vec2 cell = floor(p);
	float pick = hash(cell);
	vec2 at = vec2(0.25) + 0.5 * vec2(hash(cell + 7.3), hash(cell + 3.1));
	float size = 0.035 + 0.05 * hash(cell + 1.7);
	float seen = 0.5 + 0.5 * sin(clock * (0.6 + pick) + pick * 40.0);
	return step(0.72, pick) * smoothstep(size, 0.0, distance(fract(p), at)) * seen;
}

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec2 size = 1.0 / TEXTURE_PIXEL_SIZE;
	vec2 across = dFdx(UV);
	vec2 down = dFdy(UV);
	vec2 uv = UV;
	float body = panel(uv, 0.0, 2.0);
	float glow = panel(uv, 2.0, 1.0);
	float fire = panel(uv, 2.0, 2.0) * alive;

	// The idle, as its joints swing.
	vec2 move = vec2(swing(uv, 0.0, 0.0), swing(uv, 1.0, 0.0)) * cos(clock * BREATH)
			+ vec2(swing(uv, 2.0, 0.0), swing(uv, 0.0, 1.0)) * sin(clock * BREATH);
	// A wave runs down what hangs loose.
	float soft = panel(uv, 1.0, 1.0);
	float wave = sin(clock * 1.7 - uv.y * 13.0 + uv.x * 5.0) + 0.5 * sin(clock * 2.9 - uv.y * 21.0);
	move += soft * vec2(0.0042 * wave, 0.0015 * sin(clock * 2.1 - uv.x * 15.0));
	// The view drifts a little, near parts more than far ones.
	move.x += (panel(uv, 1.0, 2.0) - 0.35) * 0.006 * sin(clock * 0.45) * smoothstep(0.0, 0.3, panel(uv, 1.0, 2.0));
	// Fire and gas lick upward.
	vec2 lick = vec2(noise(uv * vec2(26.0, 15.0) + vec2(0.0, clock * 2.6)), noise(uv * vec2(22.0, 13.0) + vec2(5.0, clock * 2.1))) - 0.5;
	move += fire * lick * vec2(0.012, 0.022);

	// One read where the picture is drawn large, and like ui/sharp_picture.gdshader
	// where it is drawn small, so fine lines don't shimmer as they move.
	vec2 from = uv - move * alive;
	float shrunk = max(length(across * size), length(down * size));
	vec3 col = textureLod(TEXTURE, from, 0.0).rgb;
	if (shrunk > 1.05) {
		// Each smoothed read covers two pixels of the picture.
		int reads = clamp(int(ceil(shrunk * 1.5)), 2, MOST_READS);
		vec3 sum = vec3(0.0);
		float total = 0.0;
		for (int y = 0; y < reads; y++) {
			float v = ((float(y) + 0.5) / float(reads) * 2.0 - 1.0) * 1.5;
			for (int x = 0; x < reads; x++) {
				float u = ((float(x) + 0.5) / float(reads) * 2.0 - 1.0) * 1.5;
				float w = weight(u) * weight(v);
				sum += w * textureLod(TEXTURE, from + across * u + down * v, 0.0).rgb;
				total += w;
			}
		}
		col = clamp(sum / total, 0.0, 1.0);
	}

	// The backdrop: clouds drift across, rays turn round the lamp.
	vec2 wide = vec2(uv.x * ASPECT, uv.y);
	vec2 from_lamp = wide - LAMP * vec2(ASPECT, 1.0);
	float far = length(from_lamp);
	vec2 dir = from_lamp / max(far, 0.0001);
	float turn = clock * 0.05;
	dir = vec2(dir.x * cos(turn) - dir.y * sin(turn), dir.x * sin(turn) + dir.y * cos(turn));
	float ray = noise(dir * 5.0 + 3.0) * 0.6 + noise(dir * 13.0 - vec2(clock * 0.12, 9.0)) * 0.4;
	float cloud = noise(wide * 2.2 + vec2(clock * 0.10, clock * 0.03)) * 0.6
			+ noise(wide * 5.1 + vec2(clock * 0.17, -clock * 0.05)) * 0.3
			+ noise(wide * 11.0 - vec2(clock * 0.11, clock * 0.13)) * 0.1;
	float light = (cloud - 0.5) * 1.5 + (ray - 0.5) * 0.45 * smoothstep(0.05, 0.3, far);
	light += 0.07 * sin(clock * 0.9);
	float behind = (1.0 - body) * (1.0 - fire) * alive;
	col *= 1.0 + light * behind;

	// The Voyager's lights, and its fire, flare and fade.
	float pulse = 0.5 + 0.5 * sin(clock * 2.4 - uv.y * 6.0);
	col *= 1.0 + glow * alive * (0.34 * pulse - 0.12);
	col *= 1.0 + fire * (noise(vec2(clock * 5.0, uv.x * 9.0)) - 0.4) * 0.7;

	// Dust in the lamp's color, mostly behind.
	vec3 lamp = textureLod(TEXTURE, vec2(0.36, 0.12), 0.0).rgb;
	float dust = motes(wide, 9.0, 0.22) * (1.0 - body) + motes(wide + 4.0, 5.0, 0.16) * (1.0 - 0.6 * body);
	col += (lamp + 0.18) * dust * 0.75 * alive;

	float gray = dot(col, vec3(0.299, 0.587, 0.114));
	// ui/loading_portrait.gdshader's look.
	col = mix(col, mix(vec3(gray), col, 0.28) * 0.72, muted);
	COLOR = vec4(col, texture(TEXTURE, UV).a) * tint;
}
