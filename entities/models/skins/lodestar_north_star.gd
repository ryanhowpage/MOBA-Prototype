extends "res://entities/models/lodestar.gd"
## North Star, a skin for Lodestar: a street lamp keeper, then a lantern saint,
## then a star child. The pivots hold parts of the skin's mesh
## (tools/voyager_meshes/skins/lodestar_north_star.py). Her star (_star) is the
## light in the lantern, and in the third form the light inside her face.

var _cape: Node3D  ## What hangs down her back: the keeper's coat cape, the saint's veil, the child's train (every form has something here). Swings about X.
var _cape_low: Node3D  ## The lower half of the veil and the train (second and third form), a child of `_cape`. Swings about X.
var _crown: Node3D  ## The ring of candles (second form). Turns about Y.
var _wicks: Array[Node3D] = []  ## The eight candle tops, from the front toward her left (second form). Scale one to nothing to put its flame out.
var _rays: Node3D  ## The eight long rays behind her, facing +Z (third form). Turn about Z, scale to fold them in.
var _ray: Array[Node3D] = []  ## Each ray, on the middle of `_rays`, growing along its own +Y: scale Y to draw it in.
var _scarf_end: Node3D  ## The loose end of the keeper's knitted scarf (first form). Swings about X.


func _build() -> void:
	super()
	_cape = pivot(Vector3(0, 0.7, -0.15), torso)
	_cape_low = pivot(Vector3(0, -0.7, -0.14), _cape)
	_crown = pivot(Vector3(0, 0.2, 0), head)
	for i in 8:
		var a := TAU * i / 8.0
		_wicks.append(pivot(Vector3(sin(a) * 0.205, 0.14, cos(a) * 0.205), _crown))
	_rays = pivot(Vector3(0, 0.92, -0.2), torso)
	for i in 8:
		var ray := pivot(Vector3.ZERO, _rays)
		ray.rotation.z = TAU * i / 8.0
		_ray.append(ray)
	_scarf_end = pivot(Vector3(0.12, 0.7, 0.12), torso)


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	var spell := cast_env() if cast_pulse > 0.0 else 0.0
	var lag := sin(gait_phase - 0.63) * move_blend
	_cape.rotation = Vector3(0.03 + 0.24 * move_blend + 0.03 * sin(time * 1.1) + 0.14 * spell, 0, 0.04 * lag)
	_cape_low.rotation = Vector3(0.12 * move_blend + 0.04 * sin(time * 1.1 - 0.9), 0, 0.05 * lag)
	_scarf_end.rotation = Vector3(-0.2 * move_blend + 0.08 * lag, 0, 0.06 * sin(time * 1.5))
	if not dying:
		_crown.rotation.y = time * 0.25
		_rays.rotation.z = 0.05 * sin(time * 0.5)
		_rays.scale = Vector3.ONE * (1.0 + 0.03 * sin(time * 1.3) + 0.1 * spell)
