class_name FogOverlay
extends MeshInstance3D
## Draws the fog of war for the player's team: a dark, see-through sheet
## over the ground with clear circles where the team has sight. Presentation
## only; which units are hidden is decided by core/vision.gd.

const MAX_SOURCES := 128
## How dark unseen ground is (0 = no fog drawn, 1 = black).
@export var fog_alpha := 0.5

var _mat: ShaderMaterial

const SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec3 sources[128];
uniform int source_count = 0;
uniform float fog_alpha = 0.5;
varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float lit = 0.0;
	for (int i = 0; i < source_count; i++) {
		float d = distance(world_pos.xz, sources[i].xy);
		lit = max(lit, 1.0 - smoothstep(sources[i].z - 0.8, sources[i].z, d));
	}
	ALBEDO = vec3(0.02, 0.03, 0.06);
	ALPHA = fog_alpha * (1.0 - lit);
}
"""


func _ready() -> void:
	process_priority = 60
	var plane := PlaneMesh.new()
	plane.size = Vector2(110, 34)
	mesh = plane
	position.y = 0.08
	var sh := Shader.new()
	sh.code = SHADER
	_mat = ShaderMaterial.new()
	_mat.shader = sh
	_mat.set_shader_parameter("fog_alpha", fog_alpha)
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _process(_delta: float) -> void:
	var p = Game.player
	if Game.vision == null or p == null or not is_instance_valid(p):
		_mat.set_shader_parameter("source_count", 0)
		return
	var pts := PackedVector3Array()
	for u in Game.vision.sight_sources(p.team):
		if pts.size() >= MAX_SOURCES:
			break
		pts.append(Vector3(u.global_position.x, u.global_position.z, u.sight_radius))
	var count := pts.size()
	pts.resize(MAX_SOURCES)
	_mat.set_shader_parameter("sources", pts)
	_mat.set_shader_parameter("source_count", count)
