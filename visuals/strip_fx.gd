class_name StripFx
extends MeshInstance3D
## A strip on the deck that something keeps going: Kite's line of thrust,
## Crucible's poured metal (visuals/shaders/fx_strip.gdshader). Its outline is
## its real size. It has the same rim (what it does) and team band (whose it is)
## as the round zones. lay() makes one, fit() places it and can be called every
## frame.

const SHADER := preload("res://visuals/shaders/fx_strip.gdshader")
## Patterns.
const THRUST := 0
const METAL := 1

var mat := ShaderMaterial.new()
var _tall := 0.05


## `colors` are the outer glow, the body and the heart. `style` is the rim:
## AbilityFx.rim_for's 0 solid, 1 hazard dashes, 2 slow dots.
static func lay(parent: Node3D, look: int, colors: Array, team: int, style: int, tall := 0.05) -> StripFx:
	colors = SkinKit.toned_all(colors)
	var s := StripFx.new()
	s._tall = tall
	s.mesh = PlaneMesh.new()
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.mat.shader = SHADER
	s.material_override = s.mat
	s.mat.set_shader_parameter("pattern", look)
	for i in 3:
		s.mat.set_shader_parameter(["deep", "mid", "hot"][i], Color(colors[i]))
	s.mat.set_shader_parameter("team_color", Game.team_color(team))
	s.mat.set_shader_parameter("hostile", 1.0 if AbilityFx.is_hostile(team) else 0.0)
	s.mat.set_shader_parameter("rim_style", style)
	s.mat.set_shader_parameter("edge_color", [Color(colors[1]), AbilityFx.STUN_EDGE, AbilityFx.SLOW_EDGE][style])
	parent.add_child(s)
	return s


## From `start` m along `dir` out to `length` m past that, `width` across.
func fit(dir: Vector3, width: float, length: float, start := 0.0) -> void:
	(mesh as PlaneMesh).size = Vector2(width, maxf(length, 0.05))
	mat.set_shader_parameter("size", Vector2(width, maxf(length, 0.05)))
	position = dir * (start + length * 0.5) + Vector3(0, _tall, 0)
	rotation.y = atan2(dir.x, dir.z)


func fade(k: float) -> void:
	mat.set_shader_parameter("fade", k)
