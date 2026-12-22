// Where a flying thing is at a moment: shared by the drones themselves
// (fx_flock.gdshader) and the light they trail (fx_flock_trail.gdshader).
// The instance's transform holds no rotation, only vectors (visuals/flock_fx.gd):
//   on a pass: X is where it starts, Y the bend it flies toward, Z where it ends
//   circling:  X and Z are the two arms of its lap, Y how high it flies
// INSTANCE_CUSTOM is (delay, seconds for one pass or lap, seed, size in m).

uniform float age = 0.0;
uniform float life = 1.0;
uniform float circling = 0.0;
// A pass starts again every this many seconds (0 flies it once).
uniform float every = 0.0;
// How wide the laps are when they start and when they end.
uniform vec2 wide = vec2(1.0, 1.0);
uniform float bob = 0.08;
// 1 keeps it hanging at the end of its pass until `life` is over.
uniform float hold = 0.0;

vec3 flown(mat4 m, float t, float secs, float seed) {
	float hover = bob * sin(t * 6.0 + seed * 40.0);
	if (circling > 0.5) {
		float a = 6.2831853 * t / secs;
		float w = mix(wide.x, wide.y, 1.0 - pow(max(1.0 - max(t, 0.0) / max(life, 0.05), 0.00001), 2.0));
		return m[3].xyz + (m[0].xyz * cos(a) + m[2].xyz * sin(a)) * w + m[1].xyz + vec3(0.0, hover, 0.0);
	}
	float u = clamp(t / secs, 0.0, 1.0);
	float v = 1.0 - u;
	return m[3].xyz + m[0].xyz * v * v + m[1].xyz * 2.0 * u * v + m[2].xyz * u * u + vec3(0.0, hover, 0.0);
}

// Seconds into the current pass; below zero when it is not out yet or done.
float clock(float t, float secs) {
	if (t < 0.0 || age > life) {
		return -1.0;
	}
	if (circling > 0.5) {
		return t;
	}
	if (every > 0.0) {
		t = mod(t, every);
	}
	return t > secs && hold < 0.5 ? -1.0 : t;
}
