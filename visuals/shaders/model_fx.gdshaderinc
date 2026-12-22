// What a Voyager's own fire, jets, gas, plasma and lightning share
// (visuals/model_fx.gd). One instance is one emitter; its mesh holds a quad for
// each of its pieces, turned to the camera here, so a whole match of them costs
// a few draws and no particles. UV2 is (which piece, 0 to 1; a random number).
// The instance's Y axis is the way it burns and its length, X its width.
// INSTANCE_CUSTOM is (seed, power, how far it turns to straight up, extra).
// COLOR.xyz is the wind it feels: how far its end is left behind as the part
// it burns on moves, in meters.

uniform vec4 deep : source_color = vec4(0.80, 0.27, 0.03, 1.0);
uniform vec4 mid : source_color = vec4(1.0, 0.55, 0.12, 1.0);
uniform vec4 hot : source_color = vec4(1.0, 0.93, 0.55, 1.0);

varying float seed;
varying float power;
varying float extra;

// Where on a ring `r` wide round its emitter piece `uv2` starts.
vec3 on_ring(mat4 m, vec2 uv2, float r) {
	float a = 6.2832 * (uv2.x + 0.07 * uv2.y);
	return (normalize(m[0].xyz) * cos(a) + normalize(m[2].xyz) * sin(a)) * r;
}

// Where a quad's corner goes: `v.x` -0.5 to 0.5 across, `v.y` 0 to 1 along.
vec3 along(vec3 v, mat4 m, vec4 custom, vec3 wind, vec3 cam, vec3 cam_up, float reach, float lean) {
	vec3 at = m[3].xyz;
	float size = length(m[1].xyz);
	vec3 axis = normalize(mix(m[1].xyz / max(size, 0.0001), vec3(0.0, 1.0, 0.0), custom.z) + vec3(0.0001, 0.0, 0.0));
	axis = normalize(mix(axis, cam_up, lean * custom.z));
	vec3 tip = axis * size * reach + wind;
	// Bends with the wind: the root stays put, the end trails.
	vec3 spine = at + axis * size * reach * v.y + wind * v.y * v.y;
	vec3 side = normalize(cross(tip, cam - at) + vec3(0.0, 0.0001, 0.0));
	return spine + side * v.x * length(m[0].xyz);
}
