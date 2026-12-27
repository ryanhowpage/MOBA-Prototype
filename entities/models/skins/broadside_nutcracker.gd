extends "res://entities/models/broadside.gd"
## Nutcracker (Deep Space), a skin for Broadside: pivots of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _jaw: Node3D  ## The mask's square jaw with its beard, hinged below the ears. rotation.x opens it (0 shut, 0.5 wide).
var _key: Node3D  ## The wind-up key in the small of her back. Winds on rotation.z.
var _tail_l: Node3D  ## The coat's long tails, left and right of the split. rotation.x swings one back (positive), z out.
var _tail_low_l: Node3D  ## The lower half of each, a joint of its own (a child of the upper half; the same turns).
var _tail_r: Node3D
var _tail_low_r: Node3D
var _epaulette_l: Node3D  ## The fringed epaulettes, on the shoulders. Small hops on y, turns on z.
var _epaulette_r: Node3D
var _hat: Node3D  ## The tall crown-hat with the wool hair's top. Small tilts.


func _build() -> void:
	super()
	_jaw = pivot(Vector3(0, -0.035, 0.03), head)
	_key = pivot(Vector3(0, 0.205, -0.15), torso)
	_tail_l = pivot(Vector3(0.09, 0.02, -0.12), hips)
	_tail_low_l = pivot(Vector3(0.03, -0.32, -0.06), _tail_l)
	_tail_r = pivot(Vector3(-0.09, 0.02, -0.12), hips)
	_tail_low_r = pivot(Vector3(-0.03, -0.32, -0.06), _tail_r)
	_epaulette_l = pivot(Vector3(0.235, 0.645, 0), torso)
	_epaulette_r = pivot(Vector3(-0.235, 0.645, 0), torso)
	_hat = pivot(Vector3(0, 0.1, 0), head)
	acts_recall = true


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0 or dying:
		return
	# The clockwork in her ticks, eight teeth a second.
	_key.rotation.z = (floorf(time * 4.0) + ease01(fposmod(time * 4.0, 1.0) * 3.0)) * TAU / 16.0
	_tail_l.rotation = _coat_l.rotation + Vector3(0.1 * minf(stride_scale, 1.0), 0, 0)
	_tail_r.rotation = _coat_r.rotation + Vector3(0.1 * minf(stride_scale, 1.0), 0, 0)
	_tail_low_l.rotation = Vector3(0.12 * gait_wave(-0.7) + 0.5 * _coat_b.rotation.x, 0, 0)
	_tail_low_r.rotation = Vector3(-0.12 * gait_wave(-0.7) + 0.5 * _coat_b.rotation.x, 0, 0)
	# It cracks a nut with every shot.
	_jaw.rotation.x = 0.42 * _heat * _heat
