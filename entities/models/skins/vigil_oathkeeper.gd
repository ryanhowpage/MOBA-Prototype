extends "res://entities/models/vigil.gd"
## Oathkeeper (Flagship), a skin for Vigil: pivots of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _sword: Node3D  ## All forms: the sword, in the right fist. It leans 35 degrees forward of the arm; its point is 1.2 m down -Y before that.
var _cape: Node3D  ## All forms: the squire's short cape, the knight's long one. Turn x to blow it back (positive swings it out).
var _wing_l: Node3D  ## Form 3: the wings, at the shoulder blades. rotation.y opens the left one with a positive turn, the right one with a negative.
var _wing_r: Node3D
var _wing_tip_l: Node3D  ## Form 3: the outer half of each wing, at its wrist. rotation.z spreads the long feathers.
var _wing_tip_r: Node3D
var _halo: Node3D  ## Form 3: the ring of writing behind her helmet. Turns on rotation.z.
var _tabard: Node3D  ## All forms: the cloth in front of the hips.

var _lines_a: Node3D  ## Form 2 on: loose lines of the oath round her waist. They turn on rotation.y.
var _lines_b: Node3D  ## Form 2 on: a second pair round her hips, turning the other way.
var _spirit_mat: ShaderMaterial  ## The light in the feathers and the blade: `power` for how bright, `solid` for how much there is.


func _build() -> void:
	super()
	_spirit_mat = ShaderMaterial.new()
	_spirit_mat.shader = preload("res://visuals/skins/spirit_light.gdshader")
	_spirit_mat.set_shader_parameter("body", Color("FFC24A"))
	_spirit_mat.set_shader_parameter("edge", Color("FFF4CC"))
	_spirit_mat.set_shader_parameter("inside", 0.45)
	_lines_a = pivot(Vector3(0, 0.30, 0), torso)
	_lines_b = pivot(Vector3(0, 0.02, 0), torso)
	_sword = pivot(Vector3(0, -0.02, 0), hand_r)
	_cape = pivot(Vector3(0, 0.66, -0.2), torso)
	_wing_l = pivot(Vector3(0.12, 0.56, -0.2), torso)
	_wing_r = pivot(Vector3(-0.12, 0.56, -0.2), torso)
	_wing_tip_l = pivot(Vector3(0.3, 0.36, -0.1), _wing_l)
	_wing_tip_r = pivot(Vector3(-0.3, 0.36, -0.1), _wing_r)
	_halo = pivot(Vector3(0, 0.06, -0.24), head)
	_tabard = pivot(Vector3(0, 0.08, 0.2), hips)
