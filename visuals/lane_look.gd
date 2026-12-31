class_name LaneLook
extends MeshInstance3D
## A lane on the deck that shows exactly where a beam, a burning line or a
## corridor reaches (visuals/shaders/fx_lane.gdshader): light in the ability's
## color running between two rails in the team's color. One quad, one draw.

const SHADER := preload("res://visuals/shaders/fx_lane.gdshader")

var mat := ShaderMaterial.new()


## Lays one under `parent`, `width` meters across and `length` along +Z, with
## its middle at `at`. `look` sets any of the shader's body, charge, cap, soft,
## flow and curved.
static func lay(parent: Node3D, width: float, length: float, at: Vector3, col: Color, team: int, look := {}) -> LaneLook:
	var l := LaneLook.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(width, length)
	l.mesh = pm
	l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	l.position = at
	l.mat.shader = SHADER
	l.material_override = l.mat
	l.set_look("size", pm.size)
	l.set_look("color", col)
	l.set_look("team_color", Game.team_color(team))
	l.set_look("hostile", 1.0 if AbilityFx.is_hostile(team) else 0.0)
	for k: String in look:
		l.set_look(k, look[k])
	parent.add_child(l)
	return l


## 1 for light that runs in curves, 0 for kinetic, which is angular. `ability`
## may be null.
static func curve_of(ability: AbilityData) -> float:
	return 0.0 if ability != null and ability.damage_type_id() == Unit.DMG_KINETIC else 1.0


func set_look(key: String, value: Variant) -> void:
	mat.set_shader_parameter(key, value)


## Stretches it over the deck from `from` to `to`, `width` meters across and
## `tall` meters up. Both are points in the world.
func fit(from: Vector3, to: Vector3, width: float, tall: float) -> void:
	var flat := Vector3(to.x - from.x, 0.0, to.z - from.z)
	var size := Vector2(width, flat.length())
	if (mesh as PlaneMesh).size != size:
		(mesh as PlaneMesh).size = size
		set_look("size", size)
	global_transform = Transform3D(Basis(Vector3.UP, atan2(flat.x, flat.z)), Vector3((from.x + to.x) * 0.5, tall, (from.z + to.z) * 0.5))


## 0 gone, 1 in full.
func fade(k: float) -> void:
	mat.set_shader_parameter("fade", k)
