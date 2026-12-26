extends "res://entities/models/photon.gd"
## Angler's Light, a skin for Photon: a drowned lighthouse keeper in a yellow
## slicker, with an anglerfish's lure over her sou'wester. Her two mirrors
## (_mirrors) are scallop shells.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _hat: Node3D  ## The sou'wester with its coral, at its band.
## The lure is a chain: the stalk's lower half at the crown of the hat, its
## upper half from the bend, and the lamp hung from the tip. rotation.x swings
## each forward (positive) and back, rotation.z to the side.
var _lure: Node3D
var _lure_tip: Node3D
var _lamp: Node3D
## The slicker below the belt: front and back halves, hung at the waist.
## rotation.x swings one. The lower part also follows the legs.
var _skirt_f: Node3D
var _skirt_b: Node3D
## Weed trailing out from under it: right, middle (behind), left.
var _weed: Array[Node3D] = []


func _build() -> void:
	super()
	_hat = pivot(Vector3(0, 0.07, 0), head)
	_lure = pivot(Vector3(0, 0.28, -0.04), head)
	_lure_tip = pivot(Vector3(0, 0.40, 0.10), _lure)
	_lamp = pivot(Vector3(0, -0.02, 0.38), _lure_tip)
	_skirt_f = pivot(Vector3(0, 0.12, 0.10), hips)
	_skirt_b = pivot(Vector3(0, 0.12, -0.10), hips)
	_weed.append(pivot(Vector3(-0.22, -0.28, 0.02), hips))
	_weed.append(pivot(Vector3(0.05, -0.28, -0.20), hips))
	_weed.append(pivot(Vector3(0.22, -0.28, 0.02), hips))


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	var live := 1.0 - smoothstep(0.0, 0.5, death_t) if dying else 1.0
	var walk := minf(stride_scale, 1.0)
	var bob := sin(time * 1.7)
	_lure.rotation = Vector3(0.05 * bob - 0.10 * move_blend + 0.18 * attack_kick + 0.22 * cast_pulse, 0, 0.05 * sin(time * 1.1) + 0.05 * walk * sin(gait_phase)) * live
	_lure_tip.rotation = Vector3(0.06 * sin(time * 1.7 - 0.5) + 0.12 * attack_kick, 0, 0.05 * sin(time * 1.1 - 0.5)) * live
	_lamp.rotation = Vector3(-0.16 * sin(time * 1.7 - 0.9) - 0.3 * attack_kick, 0, 0.16 * sin(time * 1.1 - 0.9)) * live
	_skirt_f.rotation = Vector3(-0.04 - 0.05 * walk, 0, 0.03 * walk * sin(gait_phase)) * live
	_skirt_b.rotation = Vector3(0.05 + 0.16 * move_blend + 0.03 * bob, 0, 0.03 * walk * sin(gait_phase)) * live
	for i in 3:
		_weed[i].rotation = Vector3(0.25 * move_blend + 0.12 * sin(time * 1.9 + i * 1.6), 0, 0.12 * sin(time * 1.4 + i * 2.1)) * live
