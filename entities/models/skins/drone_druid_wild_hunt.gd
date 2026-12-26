extends "res://entities/models/drone_druid.gd"
## Wild Hunt (Flagship), a skin for the Drone Druid: pivots of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins). The
## wolves are his four drones: each runs toward +Z of its own pivot.

var _mask: Node3D  ## All forms: the stag mask with its antlers. It drops when he dies.
var _horn: Node3D  ## All forms: the hunting horn on his left hip, hung from its strap.
var _cloak: Node3D  ## All forms: the cloak of leaves. Turn x to blow it back (positive swings it out).
var _cloak_low: Node3D  ## All forms: its lower half, a joint of its own (a child of _cloak; the same turns).
var _antler_l: Node3D  ## All forms: the antlers, on the mask. Small turns only: they are wood.
var _antler_r: Node3D
var _forest: Node3D  ## Form 3: the forest on his back.
var _birds: Node3D  ## Form 3: three tiny birds of light over the trees. Turns on rotation.y.
var _spear: Node3D  ## All forms: the head of the staff, over the crook.

var _spirit_mat: ShaderMaterial  ## The light the wolves and birds are made of: `power` for how bright, `solid` for how much there is.


func _build() -> void:
	super()
	_spirit_mat = ShaderMaterial.new()
	_spirit_mat.shader = preload("res://visuals/skins/spirit_light.gdshader")
	_spirit_mat.set_shader_parameter("body", Color("4FC9C4"))
	_spirit_mat.set_shader_parameter("edge", Color("EFFFF9"))
	_spirit_mat.set_shader_parameter("inside", 0.42)
	_mask = pivot(Vector3(0, 0.02, 0.1), head)
	_horn = pivot(Vector3(0.24, 0.12, 0.06), torso)
	_cloak = pivot(Vector3(0, 0.62, -0.15), torso)
	_cloak_low = pivot(Vector3(0, -0.5, -0.18), _cloak)
	_antler_l = pivot(Vector3(0.05, 0.16, 0.05), _mask)
	_antler_r = pivot(Vector3(-0.05, 0.16, 0.05), _mask)
	_forest = pivot(Vector3(0, 0.6, -0.14), torso)
	_birds = pivot(Vector3(0, 0.52, -0.06), _forest)
	_spear = pivot(Vector3(0, 1.3, 0), _staff)
