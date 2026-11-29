class_name FogOverlay
extends MeshInstance3D
## Draws the fog of war for the player's team: a violet nebula haze with
## slowly drifting dust over the ground, and clear circles (with soft edges)
## where the team has sight. Presentation
## only; which units are hidden is decided by core/vision.gd.

const MAX_SOURCES := 128
## How dark unseen ground is (0 = no fog drawn, 1 = black).
@export var fog_alpha := 0.6

var _mat: ShaderMaterial
## Materials of things that stand above the ground (rocks, scrap; see
## map/terrain.gd). They take the same sight circles so they darken in the
## fog too. Each needs fog_sources, fog_count and fog_alpha uniforms.
static var tinted: Array = []

const SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec3 sources[128];
uniform int source_count = 0;
uniform float fog_alpha = 0.6;
uniform vec3 void_col : source_color;
uniform vec3 haze_col : source_color;
varying vec3 world_pos;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float lit = 0.0;
	for (int i = 0; i < source_count; i++) {
		float d = distance(world_pos.xz, sources[i].xy);
		lit = max(lit, 1.0 - smoothstep(sources[i].z - 1.4, sources[i].z, d));
	}
	// Two layers of dust drifting in different directions.
	vec2 p = world_pos.xz * 0.18;
	float t = TIME * 0.05;
	float dust = noise(p + vec2(t, t * 0.4)) * 0.6 + noise(p * 2.3 - vec2(t * 0.7, -t)) * 0.4;
	ALBEDO = mix(void_col, haze_col, dust * 0.6);
	ALPHA = fog_alpha * (0.85 + 0.25 * dust) * (1.0 - lit);
}
"""


func _ready() -> void:
	process_priority = 60
	var plane := PlaneMesh.new()
	plane.size = Game.floor_size
	mesh = plane
	position.y = 0.08
	var sh := Shader.new()
	sh.code = SHADER
	_mat = ShaderMaterial.new()
	_mat.shader = sh
	_mat.set_shader_parameter("fog_alpha", fog_alpha)
	_mat.set_shader_parameter("void_col", DarkRelay.VOID)
	_mat.set_shader_parameter("haze_col", DarkRelay.NEBULA.darkened(0.35))
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _process(_delta: float) -> void:
	var p = Game.player
	if Game.vision == null or p == null or not is_instance_valid(p):
		_mat.set_shader_parameter("source_count", 0)
		for m in tinted:
			if is_instance_valid(m):
				m.set_shader_parameter("fog_alpha", 0.0)
		return
	var pts := PackedVector3Array()
	for u in Game.vision.sight_sources(p.team):
		if pts.size() >= MAX_SOURCES:
			break
		pts.append(Vector3(u.global_position.x, u.global_position.z, u.effective_sight()))
	var count := pts.size()
	pts.resize(MAX_SOURCES)
	_mat.set_shader_parameter("sources", pts)
	_mat.set_shader_parameter("source_count", count)
	for m in tinted:
		if is_instance_valid(m):
			m.set_shader_parameter("fog_sources", pts)
			m.set_shader_parameter("fog_count", count)
			m.set_shader_parameter("fog_alpha", fog_alpha)
