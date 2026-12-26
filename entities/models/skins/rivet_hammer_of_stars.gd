extends "res://entities/models/rivet.gd"
## Hammer Of Stars, a skin for Rivet: a plain hammer, a runed one, a small sun.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins). The long
## front cloth of forms 2 and 3 hangs on his own _apron (empty in form 1).

var _hammer: Node3D  ## The whole hammer, head and handle, in his right fist: its head is at -Y 0.5, its pommel at +Y 0.33. All forms.
var _sun: Node3D  ## Form 3: the small sun in the hammer's cage. Turns in place on any axis. Empty before.
var _runes_l: Node3D  ## The rune plates round his left forearm: turn round Y, slide along Y. Forms 2 and 3.
var _runes_r: Node3D  ## The ones round his right forearm.
var _tools: Node3D  ## The pouch and tools on his left hip: swings round X and Z. All forms.


func _build() -> void:
	super()
	_hammer = pivot(Vector3.ZERO, _driver)
	_sun = pivot(Vector3(0, -0.5, 0), _hammer)
	_runes_l = pivot(Vector3.ZERO, arm_l)
	_runes_r = pivot(Vector3.ZERO, arm_r)
	_tools = pivot(Vector3(0.32, 0.15, -0.02), torso)


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0 or dying:
		return
	_sun.rotation = Vector3(time * 0.7, time * 0.45, 0)
	_tools.rotation.x = 0.16 * gait_wave() * minf(stride_scale, 1.0)
