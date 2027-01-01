class_name TowerAnim
extends Node
## Poses a tower's model (StructureModels.tower) from what its tower is
## doing: an idle, a charge-up while a shot winds up and a kick when it
## fires. It also keeps the model's damage (TowerDamage) up to date. Presentation only: it reads the unit, never changes it. The fall is
## drawn by StructureDebris.
##
## Lives as a child of the model and moves its named pivots: "Crown" (the
## claws and their turntable), "Crown/CrownRing" (the broken ring round the
## orb) and "Orb". Shots start from a fixed height, not from the orb node, so
## moving it changes nothing in play. Offline the wind-up comes from the unit
## and the strike from Tower._release_attack; online the wind-up comes from
## the snapshot's wind-up flag and the strike from the server's "attack" event
## (FxDirector.play), so both look the same.

## Seconds a strike takes to play out (kick and settle).
const STRIKE_TIME := 0.5
## Seconds the charge-up takes to build; a tower's wind-up is about this long.
const WIND_TIME := 0.1

var _crown: Node3D
var _ring: Node3D
var _orb: Node3D
var _wind := 0.0            ## 0 to 1 while a shot winds up.
var _strike := 0.0          ## 1 when a shot fires, down to 0.
var _missed := 0.0          ## Seconds it rested out of the camera's view (Offstage).
var _t := randf() * 10.0    ## Model time, so towers don't idle in step.
var _damage: TowerDamage    ## The cracks, fire and lean of a worn tower, or null.
var _watched := false       ## Whether it was in view, out of the fog, last frame.


## Gives tower model `model` its animator. The pivots must be in place.
static func attach(model: Node3D) -> TowerAnim:
	var a := TowerAnim.new()
	a.name = "TowerAnim"
	a._crown = model.get_node("Crown")
	a._ring = model.get_node("Crown/CrownRing")
	a._orb = model.get_node("Orb")
	model.add_child(a)
	return a


func _ready() -> void:
	set_process(Game.presentation)


## The TowerAnim on tower `u`'s model, or null.
static func of(u) -> TowerAnim:
	if u == null or not is_instance_valid(u):
		return null
	return u.get_node_or_null("Model/TowerAnim") as TowerAnim


## The shot leaves now: play the strike.
func strike() -> void:
	# The seconds rested out of view before this shot don't count against it.
	_strike = 1.0 + _missed / STRIKE_TIME
	_wind = 0.0


func _process(delta: float) -> void:
	var model := get_parent() as Node3D
	if Offstage.away(model.global_position) and Offstage.in_match(self):
		_missed += delta
		_watched = false
		return
	if Offstage.skips_turn(self):
		_missed += delta
		return
	delta += _missed
	_missed = 0.0
	_t += delta
	var u = model.get_parent()
	var winding: bool = u is Unit and u.alive and u.is_winding_up()
	_wind = move_toward(_wind, 1.0 if winding else 0.0, delta / WIND_TIME)
	_strike = maxf(0.0, _strike - delta / STRIKE_TIME)
	_pose(_strike_curve())
	if model.is_visible_in_tree():
		_damage = TowerDamage.show_on(model, u, _damage, delta, _watched)
		_watched = true
	else:
		_watched = false


## Reach maximum recoil in about four frames at 60 Hz. The turntable
## brakes before the end of the clip, leaving time for a small rebound.
func _strike_curve() -> float:
	var p := 1.0 - _strike
	return smoothstep(0.0, 0.14, p) * (1.0 - smoothstep(0.14, 0.72, p))


func _pose(c: float) -> void:
	var p := 1.0 - _strike
	# strike() clears the wind-up. Carry its pose into the first recoil
	# frames so the claws never jump through neutral at the release.
	var load_up := smoothstep(0.0, 1.0, _wind)
	if _strike > 0.0:
		load_up = 1.0 - smoothstep(0.0, 0.14, p)
	var rebound := smoothstep(0.48, 0.71, p) * (1.0 - smoothstep(0.71, 1.0, p))
	var kick := c - 0.16 * rebound
	var follow := smoothstep(0.04, 0.23, p) * (1.0 - smoothstep(0.23, 0.95, p))

	# A slow watch from side to side. The core turns against the claws
	# and rises a little between shots. Let the charge take over its size.
	var sweep := 0.44 * sin(_t * 0.82)
	var pulse := (0.5 - 0.5 * cos(_t * 1.85)) * (1.0 - load_up - c)

	# The claws ride one turntable. Wind it back, then drive it down
	# against the collar and flare the jaws as the shot leaves.
	var span := 1.0 + 0.09 * load_up + 0.25 * kick
	var lift := 1.0 + 0.12 * load_up - 0.21 * kick
	_crown.rotation.y = sweep - 0.46 * load_up + 0.48 * kick
	_crown.scale = Vector3(span, lift, span)
	_ring.rotation.y = _t * 0.4 + 0.9 * load_up - 1.45 * follow
	_ring.rotation.x = 0.08 * sin(_t * 1.55) + 0.14 * follow
	_ring.position.y = 0.7 + 0.045 * pulse + 0.09 * follow

	# The orb is outside the turntable. Keep it near the muzzle even
	# while the claws recoil and the broken ring carries on turning.
	_orb.position.y = 4.7 + 0.065 * pulse + 0.10 * load_up - 0.07 * kick
	_orb.scale = Vector3.ONE * (1.0 + 0.065 * pulse + 0.31 * load_up - 0.36 * kick)
	_orb.rotation.y = -_t * 0.58 - 0.65 * load_up + 1.15 * follow
