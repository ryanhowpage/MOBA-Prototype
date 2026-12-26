extends "res://entities/models/epoch.gd"
## End Of Days (Flagship), a skin for Epoch: pivots and moves of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _crown: Node3D  ## On the helmet: a loupe and cap, the sundial, then the spires of midnight. rotation.y turns the dial.
var _gnomon: Node3D  ## The sundial's pointer (second form) and the tall spire (third), on the crown.
## Behind the shoulders: coat tails, then the noon mantle, then the dial cloak.
## rotation.x swings it back (positive); the sides fold in round Y.
var _cloak: Node3D
var _cloak_l: Node3D
var _cloak_r: Node3D
## The clock hands on the dial cloak (third form; empty before). rotation.z turns one, 0 is twelve.
var _dial_hour: Node3D
var _dial_minute: Node3D
var _apron: Node3D  ## What hangs in front of the hips: apron, then stole. rotation.x swings it forward (negative).
var _chain: Node3D  ## The watch on its chain at the right hip. Hangs free.


func _build() -> void:
	super()
	_crown = pivot(Vector3(0, 0.15, 0), head)
	_cloak = pivot(Vector3(0, 0.74, -0.15), torso)
	_gnomon = pivot(Vector3(0, 0.08, 0), _crown)
	_cloak_l = pivot(Vector3(0.16, -0.04, 0), _cloak)
	_cloak_r = pivot(Vector3(-0.16, -0.04, 0), _cloak)
	_dial_hour = pivot(Vector3(0, -0.42, -0.16), _cloak)
	_dial_minute = pivot(Vector3(0, -0.42, -0.175), _cloak)
	_apron = pivot(Vector3(0, 0.08, 0.15), hips)
	_chain = pivot(Vector3(-0.20, 0.10, 0.10), hips)
