extends "res://entities/models/keel.gd"
## Drowned Admiral, a skin for Keel: the beard is alive. Its three bunches of
## tentacles sway out of step, trail behind a turn and splay on every order.
## The arms that creep out under the coat hang on _coat_l, _coat_r and _coat_b.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _hat: Node3D  ## The hat, its badge and starfish.
var _beard: Array[Node3D] = []  ## The tentacles: right, middle, left.


func _build() -> void:
	super()
	_hat = pivot(Vector3(0, 0.13, 0.0), head)
	for x in [-0.07, 0.0, 0.07]:
		_beard.append(pivot(Vector3(x, -0.075, 0.105), head))


func _pose(delta: float) -> void:
	super(delta)
	if _beard.is_empty() or time == 0.0:
		return
	var live := 1.0 - ease01(death_t / 0.6) if dying else 1.0
	var walk := minf(stride_scale, 1.0)
	for i in 3:
		var side := i - 1.0
		var sway := sin(time * 1.4 + i * 1.3)
		_beard[i].rotation = Vector3(0.05 * sway + 0.10 * walk * sin(gait_phase * 2.0 - 0.6 * i) - 0.22 * cast_pulse,
				0.0, 0.06 * sin(time * 1.1 + i * 2.1) + 0.12 * walk * sin(gait_phase - 0.8) + 0.20 * side * (cast_pulse + 0.6 * attack_kick)) * live
