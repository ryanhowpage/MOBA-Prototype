shader_type spatial;
// Tongues of fire standing up off the deck (visuals/flame_fx.gd). One quad per
// tongue in a MultiMesh: its Y axis is the way the flame licks, and it turns
// around that axis to face the camera. INSTANCE_CUSTOM is (delay, life, seed,
// lift). It burns like the game's other particles: a white-hot heart that
// blooms, a soft falloff and thin licks that add light to what is behind them.
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform;

#include "res://visuals/shaders/fx_flame_shape.gdshaderinc"

uniform vec4 deep : source_color = vec4(0.80, 0.27, 0.03, 1.0);
uniform vec4 mid : source_color = vec4(1.0, 0.55, 0.12, 1.0);
uniform vec4 hot : source_color = vec4(1.0, 0.93, 0.55, 1.0);
// Seconds since the fire was lit.
uniform float age = 0.0;
// Height and strength of the whole fire, for one that builds up or dies down.
uniform float power = 1.0;
// How far a tongue tips toward the camera's up, so a camera looking down on
// it still sees a tall flame.
uniform float lean = 0.3;
uniform float speed = 1.0;

varying float seed;
varying float gone;
varying float tall;

void vertex() {
	float t = clamp((age - INSTANCE_CUSTOM.x) / max(INSTANCE_CUSTOM.y, 0.01), 0.0, 1.0);
	seed = INSTANCE_CUSTOM.z;
	// Shoots up, holds, then tears off the ground and burns out as it climbs.
	float shoot = clamp((age - INSTANCE_CUSTOM.x) / clamp(INSTANCE_CUSTOM.y * 0.28, 0.01, 0.25), 0.0, 1.0);
	float rise = 1.0 - pow(1.0 - shoot, 3.0);
	gone = smoothstep(0.42, 1.0, t);
	vec3 base = MODEL_MATRIX[3].xyz;
	vec3 axis = normalize(MODEL_MATRIX[1].xyz);
	float wide = length(MODEL_MATRIX[0].xyz);
	tall = length(MODEL_MATRIX[1].xyz) * rise * power;
	vec3 up = normalize(mix(axis, INV_VIEW_MATRIX[1].xyz, lean));
	vec3 side = normalize(cross(up, CAMERA_POSITION_WORLD - base));
	vec3 at = base + side * VERTEX.x * wide * (0.6 + 0.4 * rise) * sqrt(min(power, 1.0))
			+ up * (VERTEX.y * tall + gone * INSTANCE_CUSTOM.w);
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	float y = 1.0 - UV.y;
	float heat = flame_heat(UV.x * 2.0 - 1.0, y, seed, TIME * speed, gone);
	if (heat <= 0.0) {
		discard;
	}
	vec4 fire = flame_color(heat, y, gone, deep.rgb, mid.rgb, hot.rgb);
	ALBEDO = fire.rgb;
	ALPHA = fire.a;
}
