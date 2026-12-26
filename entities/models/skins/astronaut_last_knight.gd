extends "res://entities/models/astronaut.gd"
## The Last Knight From Home, a skin for Astronaut: pivots and moves of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins). The
## right fist turns with the wrist, so the sword points where the arm means it
## to, and the shield keeps its face to the enemy. Momentum Shot throws the
## shield, so it leaves the arm until the throw comes back.

var _plume: Node3D  ## The red plume.
var _tabard: Node3D  ## The red cloth in front. It also gives way to the thighs.
var _cape: Node3D  ## The cape.
var _shield: Node3D  ## The star shield, on the left forearm.
var _fist_r: Node3D  ## The right gauntlet, closed round the sword's grip.
var _sword: Node3D  ## The longsword, at its grip; the blade runs along +Z.

## How the shield is turned on the arm, and the part of the cast it is away for.
const SHIELD_TURN := 0.62
const AWAY := [0.16, 0.84]


func _build() -> void:
	super()
	_plume = pivot(Vector3(0, 0.26, -0.01), head)
	_tabard = pivot(Vector3(0, 0.05, 0.22), hips)
	_cape = pivot(Vector3(0, 0.74, -0.16), torso)
	_shield = pivot(Vector3(0.11, 0.09, 0.085), hand_l)
	_shield.rotation.y = SHIELD_TURN
	_fist_r = pivot(Vector3(0, -0.035, 0), hand_r)
	_sword = pivot(Vector3.ZERO, _fist_r)


func _pose(delta: float) -> void:
	super(delta)
	_fist_r.rotation = Vector3.ZERO
	_shield.rotation = Vector3(0, SHIELD_TURN, 0)
	_shield.scale = Vector3.ONE
	if time <= 0.0:
		return
	# Where the blade points, 0 level ahead and minus up from there: low at rest,
	# back over the shoulder in the wind-up, level through the cut.
	var wind := ease01(windup_blend) * (1.0 - attack_kick)
	var cut := ease01(attack_kick / 0.9)
	var point := lerpf(lerpf(0.72, -2.1, wind), -0.1 - 0.5 * sin(PI * cut), cut)
	if cast_pulse > 0.0:
		point = lerpf(point, arm_r.rotation.x + 0.35, cast_env())
	if dying:
		point = lerpf(point, arm_r.rotation.x + 0.9, ease01(death_t / 0.4))
	_fist_r.rotation.x = clampf(point - arm_r.rotation.x, -1.0, 1.35)
	_shield.rotation.x = clampf(-arm_l.rotation.x * 0.85, -1.0, 1.6)
	if cast_key == "E" and cast_pulse > 0.0 and cast_t() > AWAY[0] and cast_t() < AWAY[1]:
		_shield.scale = Vector3.ONE * 0.001
