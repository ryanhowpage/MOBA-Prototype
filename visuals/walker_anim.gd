class_name WalkerAnim
extends StructureAnim
## Poses the Siege Walker (SiegeWalkerModel). CalldownFx tells it what
## happens (step_down, fire, die, carried) and draws the dust, flash and smoke.
##
## Pivots: Body; on it Cannon (Cannon/Barrel slides back along Z), Hatch
## (hinged at its rear edge), Antenna, FlapL, FlapR (exhaust covers, hinged at
## their rear edge); LegL, LegR (hips), LegL/KneeL and LegL/KneeL/FootL, and
## the same on the right.
##
## "step" plays with every stomp, left says which foot. "fire" plays with
## every shot. carried is true while the dropship lowers it: the legs hang.

const STEP_TIME := 0.34
const FIRE_TIME := 0.45
const DIE_TIME := 0.6

var left := false
var carried := false
var dying := false


static func attach(model: Node3D) -> WalkerAnim:
	var a := WalkerAnim.new()
	a.join(model, "siege_walker")
	return a


## A foot comes down: the left one if `is_left`.
func step_down(is_left: bool) -> void:
	left = is_left
	play("step", STEP_TIME)


func fire() -> void:
	play("fire", FIRE_TIME)


func die() -> void:
	dying = true
	play("die", DIE_TIME)


func _pose() -> void:
	var hang := ease_in_out(level("hang", 1.0 if carried else 0.0, 0.25, 1.0 if carried else 0.0))
	var fall := progress("die") if dying else 0.0
	fall *= fall
	var alive := 1.0 - fall
	var swing := pulse("step", 0.5) * alive
	var kick := pulse("fire", 0.14) * alive
	pose("Body", Vector3(0.31 * fall - 0.07 * kick, 0, 0.16 * fall + 0.03 * swing * (1.0 if left else -1.0)),
		Vector3(0, 0.12 * swing + 0.02 * sin(t * 1.6) * alive - 1.2 * fall, 0))
	pose("Body/Cannon", Vector3(0.25 * fall, 0, 0), Vector3(0, 0, -0.2 * kick))
	pose("Body/Cannon/Barrel", Vector3.ZERO, Vector3(0, 0, -0.35 * kick))
	pose("Body/Hatch", Vector3(-0.08 * swing - 0.5 * fall, 0, 0))
	pose("Body/Antenna", Vector3(0.08 * sin(t * 3.0) * alive - 0.25 * kick - 0.15 * swing, 0, 0.06 * sin(t * 2.3) * alive + 0.4 * fall))
	for s in ["L", "R"]:
		var lift := swing if (s == "L") == left else 0.0
		pose("Body/Flap" + s, Vector3(-0.15 - 0.1 * sin(t * 5.0 + (0.0 if s == "L" else 1.5)) * alive - 0.6 * kick, 0, 0))
		var buckle := (0.7 if s == "L" else 0.5) * fall
		pose("Leg" + s, Vector3(-0.42 * lift - 0.2 * hang - buckle, 0, 0))
		pose("Leg%s/Knee%s" % [s, s], Vector3(0.5 * lift + 0.45 * hang + 1.5 * buckle, 0, 0))
		pose("Leg%s/Knee%s/Foot%s" % [s, s, s], Vector3(-0.1 * lift + 0.35 * hang - 0.8 * buckle, 0, 0))
