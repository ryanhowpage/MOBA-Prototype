extends "res://entities/models/solstice.gd"
## Sun And Moon Dance, a skin for Solstice: pivots and moves of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins). The
## fans take over what the sun and moon show on the default look: by Day the
## sun fan is open, by Night the moon fan, and in her dual stance both. A fan
## that isn't hers right now is folded to a third, never all the way.

## Five leaves each, all turning round the rivet in her hand. Turning a leaf by
## rotation.z spreads it: +-30 degrees between neighbors is wide open.
var _sun_fan: Array[Node3D] = []  ## Right hand, gold.
var _moon_fan: Array[Node3D] = []  ## Left hand, silver.
var _sun_grip: Node3D  ## Holds the whole sun fan: turn it to wave the fan.
var _moon_grip: Node3D  ## The same for the moon fan.
var _crown: Node3D  ## The half circle of blades and its bells.
## The blue ribbons at her left temple, three joints from the head to the
## bells: rotation.x lifts them behind her, rotation.z swings them sideways.
var _ribbon_l: Array[Node3D] = []
var _ribbon_r: Array[Node3D] = []  ## The same in red at her right temple.
## The skirt's three layers, waist to hem: rotation.y turns one, scale.x and .z
## open it, scale.y lifts its hem.
var _skirts: Array[Node3D] = []
var _bow: Node3D  ## The bow behind and its two long ends.


func _build() -> void:
	super()
	_sun_grip = pivot(Vector3(0.0, -0.05, 0.02), hand_r)
	_moon_grip = pivot(Vector3(0.0, -0.05, 0.02), hand_l)
	# Upright, turned to the front and a little outward, with her arms at rest.
	_sun_grip.basis = Basis.from_euler(Vector3(-0.6, 0, -0.35)).inverse() * Basis.from_euler(Vector3(-0.35, -0.2, 0.62))
	_moon_grip.basis = Basis.from_euler(Vector3(-0.6, 0, 0.35)).inverse() * Basis.from_euler(Vector3(-0.35, 0.2, -0.62))
	for i in 5:
		_sun_fan.append(pivot(Vector3.ZERO, _sun_grip))
		_moon_fan.append(pivot(Vector3.ZERO, _moon_grip))
	_crown = pivot(Vector3(0, 0.18, -0.02), head)
	for side: float in [1.0, -1.0]:
		var chain := _ribbon_l if side > 0.0 else _ribbon_r
		chain.append(pivot(Vector3(0.19 * side, 0.055, -0.06), head))
		for i in 2:
			chain.append(pivot(Vector3(0.043 * side, -0.287, -0.053), chain[-1]))
	for i in 3:
		_skirts.append(pivot(Vector3(0, [-0.01, -0.2, -0.45][i], 0), robe))
	_bow = pivot(Vector3(0, 0.15, -0.16), torso)


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	var flick := ease01(maxf(windup_blend * 0.5, attack_kick)) * 0.12
	_open(_sun_fan, lerpf(0.34, 1.0, maxf(1.0 - _night, _dual)) + flick)
	_open(_moon_fan, lerpf(0.34, 1.0, maxf(_night, _dual)) + flick)
	var run := minf(stride_scale, 1.0)
	var lag := gait_wave(-0.8) * run
	var air := 0.08 * sin(time * 1.4)
	for i in 3:
		var late := gait_wave(-0.8 - 0.5 * i) * run
		var back := (0.45 if i == 0 else 0.12) * run + (0.1 if i == 0 else 0.0)
		var sway := 0.08 * sin(time * 1.4 - 0.8 * i)
		_ribbon_l[i].rotation = Vector3(back + 0.12 * late, 0.0, (0.1 if i == 0 else 0.0) + sway)
		_ribbon_r[i].rotation = Vector3(back - 0.12 * late, 0.0, (-0.1 if i == 0 else 0.0) + sway)
		var open := 1.0 + (0.05 + 0.03 * i) * flick * 8.0 + 0.02 * run
		_skirts[i].rotation = Vector3(0.03 * late, 0.06 * late + 0.02 * sin(time * 1.1 - i), 0.0)
		_skirts[i].scale = Vector3(open, 1.0, open)
	_bow.rotation = Vector3(0.05 + 0.3 * run, 0.0, 0.06 * sin(time * 1.9) + 0.1 * lag)


## Spreads a fan: 0 closed, 1 wide open.
func _open(fan: Array[Node3D], much: float) -> void:
	for i in fan.size():
		fan[i].rotation.z = (2 - i) * deg_to_rad(30.0) * clampf(much, 0.0, 1.08)
