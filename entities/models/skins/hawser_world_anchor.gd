extends "res://entities/models/hawser.gd"
## World Anchor, a Flagship skin for Hawser. First a dock hand with one iron
## hook, then chains that rise round her by themselves, then a giant with a
## beard of braided rope and an anchor made of blue stars. The hook and the
## anchor ride on _grapnel, at the end of her line.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins); each
## form fills only its own.

## Where the rising chains leave her back (torso space) and how each leans.
const CHAINS := [Vector3(0.17, 0.42, -0.20), Vector3(-0.17, 0.42, -0.20), Vector3(0.13, 0.12, -0.22), Vector3(-0.13, 0.12, -0.22)]
## Its second half starts this far up the first.
const LINK := Vector3(0, 0.26, 0)

## Forms 2 and 3: four chains that rise from her back, each in two halves.
## Straight up is rest; rotation.z leans one out (left ones: negative).
var _chains: Array[Node3D] = []
var _chain_tips: Array[Node3D] = []
var _beard: Node3D  ## Form 3: the braided beard, at the chin, and its lower half.
var _beard_tip: Node3D
var _mantle: Node3D  ## Form 3: the short mantle over her shoulders' back.
var _neckerchief: Node3D  ## Form 1: the knot's loose ends, at the throat.


func _build() -> void:
	super()
	for i in CHAINS.size():
		var c := pivot(CHAINS[i], torso)
		c.rotation = chain_lean(i)
		var tip := pivot(LINK, c)
		tip.rotation = tip_lean(i)
		_chains.append(c)
		_chain_tips.append(tip)
	_beard = pivot(Vector3(0, -0.115, 0.125), head)
	_beard_tip = pivot(Vector3(0, -0.21, 0.035), _beard)
	_mantle = pivot(Vector3(0, 0.66, -0.12), torso)
	_neckerchief = pivot(Vector3(0, 0.60, 0.15), torso)


## How chain `i` stands at rest, and its second half on the first.
static func chain_lean(i: int) -> Vector3:
	var side := 1.0 if i % 2 == 0 else -1.0
	return Vector3(-0.35, 0, -side * (0.62 if i < 2 else 1.25))


static func tip_lean(i: int) -> Vector3:
	var side := 1.0 if i % 2 == 0 else -1.0
	return Vector3(0.45, 0, side * (0.55 if i < 2 else 0.95))


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	var live := 1.0 - smoothstep(0.0, 0.5, death_t) if dying else 1.0
	var walk := minf(stride_scale, 1.0)
	var cast := cast_env() if cast_pulse > 0.0 else 0.0
	for i in _chains.size():
		var side := 1.0 if i % 2 == 0 else -1.0
		var drift := sin(time * 1.15 + i * 1.7)
		var late := sin(time * 1.15 + i * 1.7 - 0.9)
		_chains[i].rotation = chain_lean(i) + Vector3(0.10 * drift + 0.14 * walk - 0.20 * attack_kick, 0, side * (0.08 * late + 0.30 * cast)) * live
		_chain_tips[i].rotation = tip_lean(i) + Vector3(0.14 * late - 0.25 * attack_kick, 0, side * (0.14 * drift - 0.35 * cast)) * live
	_beard.rotation = Vector3(-0.05 + 0.05 * sin(time * 1.3) - 0.16 * walk + 0.15 * attack_kick, 0, 0.05 * sin(time * 0.9) + 0.07 * walk * sin(gait_phase)) * live
	_beard_tip.rotation = Vector3(0.07 * sin(time * 1.3 - 0.8) - 0.12 * walk, 0, 0.08 * sin(time * 0.9 - 0.8) + 0.10 * walk * sin(gait_phase - 0.6)) * live
	_mantle.rotation = Vector3(0.05 + 0.25 * move_blend + 0.04 * sin(time * 1.4) + 0.2 * cast, 0, 0.05 * walk * sin(gait_phase)) * live
	_neckerchief.rotation = Vector3(-0.10 * sin(time * 1.9) - 0.2 * walk, 0, 0.12 * sin(time * 1.5)) * live
