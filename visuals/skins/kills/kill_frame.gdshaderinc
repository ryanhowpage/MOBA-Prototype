// What every Flagship kill effect shares (ui/kill_flash.gd). Use frame() for
// the last word on ALPHA, so the middle of the screen always stays clear.
uniform float t : hint_range(0.0, 1.0) = 0.0; // 0 at the kill, 1 when it is over
uniform float aspect = 1.7778;

// -1..1 from the middle of the screen, the same length both ways.
vec2 spot(vec2 uv) {
	return (uv * 2.0 - 1.0) * vec2(aspect, 1.0);
}

// 0 where the fight is, 1 at the edge of the screen.
float edge(vec2 uv) {
	vec2 q = abs(uv * 2.0 - 1.0);
	return smoothstep(0.62, 1.0, pow(pow(q.x, 4.0) + pow(q.y, 4.0), 0.25));
}

// In fast, out slowly.
float pulse() {
	return smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(0.45, 1.0, t));
}

float frame(float alpha, vec2 uv) {
	return clamp(alpha, 0.0, 0.85) * edge(uv) * pulse();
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
