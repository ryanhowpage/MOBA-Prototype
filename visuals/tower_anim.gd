class_name TowerAnim
extends Node
## Poses a tower's model (StructureModels.tower) from what its tower is
## doing: an idle, a charge-up while a shot winds up and a kick when it
## fires. Presentation only: it reads the unit, never changes it. The fall is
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
var _t := randf() * 10.0    ## Model time, so towers don't idle in step.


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
	_strike = 1.0
	_wind = 0.0


func _process(delta: float) -> void:
	_t += delta
	var u = get_parent().get_parent()
	var winding: bool = u is Unit and u.alive and u.is_winding_up()
	_wind = move_toward(_wind, 1.0 if winding else 0.0, delta / WIND_TIME)
	_strike = maxf(0.0, _strike - delta / STRIKE_TIME)
	_pose(_strike_curve())


## 0 to 1 and back over a strike: a fast kick (first 20%), a slow settle.
func _strike_curve() -> float:
	if _strike <= 0.0:
		return 0.0
	var p := 1.0 - _strike
	if p < 0.2:
		return smoothstep(0.0, 1.0, p / 0.2)
	return smoothstep(0.0, 1.0, 1.0 - (p - 0.2) / 0.8)


## Moves the pivots; `c` is the strike curve (0 to 1).
func _pose(c: float) -> void:
	_ring.rotation.y = _t * 0.4
	_orb.scale = Vector3.ONE * (1.0 + 0.1 * _wind - 0.1 * c)
