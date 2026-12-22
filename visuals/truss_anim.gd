class_name TrussAnim
extends StructureAnim
## Poses what Truss builds (TrussModel): the Arc Turret, the Keystone, the
## Tripwire and the panels of the Blast Wall.
##
## Kinds and pivots:
##   turret    Leg0..Leg2 (hips, +Z is out), Head, Head/Barrel (slides along
##             Z). TrussFx.animate_build turns the Head to its target and
##             sets built; "fire" plays with every bolt.
##   pylon     Foot0..Foot3 (outriggers, +Z is out), CoreRing (spins round
##             the core), Cap (the keystone on top). "land" plays as it lands.
##   tripwire  Claw0..Claw2 (+Z is out), Spool (wire drum and eye). "arm"
##             plays when the wire goes live.
##   wall      Crown (the top course, slides up out of the panel). "rise"
##             plays as the wall goes up, `delay` seconds later for each panel along.

const FIRE_TIME := 0.24
const LAND_TIME := 0.5
const ARM_TIME := 0.5
const RISE_TIME := 0.35

## False while an Arc Turret is still building (it sits folded low) and
## until a Tripwire has gone live.
var built := true
## Seconds this wall panel waits before its crown rises.
var delay := 0.0


static func attach(model: Node3D, called: String) -> TrussAnim:
	var a := TrussAnim.new()
	a.join(model, called)
	match called:
		"pylon":
			a.play("land", LAND_TIME)
		"tripwire":
			a.built = false
	return a


## An Arc Turret bolt leaves now (TrussFx.bolt).
func fire() -> void:
	play("fire", FIRE_TIME)


func _pose() -> void:
	match kind:
		"turret":
			_turret()
		"pylon":
			_pylon()
		"tripwire":
			_tripwire()
		"wall":
			_wall()


func _turret() -> void:
	var up := ease_in_out(level("up", 1.0 if built else 0.0, 0.45))
	var kick := pulse("fire", 0.2)
	for i in 3:
		pose("Leg%d" % i, Vector3(-0.7 * (1.0 - up) - 0.05 * kick, 0, 0), Vector3(0, -0.3 * (1.0 - up), 0))
	# The Head's heading belongs to TrussFx.animate_build; add to it only.
	var head := part("Head")
	if head != null:
		var yaw := head.rotation.y
		var back := Vector3(sin(yaw), 0, cos(yaw)) * -0.1 * kick
		head.rotation = Vector3(0.35 * (1.0 - up) - 0.12 * kick, yaw, 0)
		head.position = (_rest["Head"] as Transform3D).origin + Vector3(0, -0.42 * (1.0 - up), 0) + back
	pose("Head/Barrel", Vector3.ZERO, Vector3(0, 0, -0.14 * kick - 0.12 * (1.0 - up)))


func _pylon() -> void:
	var down := ease_in_out(progress("land"))
	for i in 4:
		pose("Foot%d" % i, Vector3(-0.9 * (1.0 - down), 0, 0))
	pose("CoreRing", Vector3(0.12 * sin(t * 1.3), turn("ring", 1.2), 0))
	pose("Cap", Vector3(0, turn("cap", 0.4), 0), Vector3(0, 0.08 + 0.05 * sin(t * 1.7) - 0.2 * (1.0 - down), 0))


func _tripwire() -> void:
	# Online a mine reaches the client already armed: it digs in as it appears.
	var u := host() as TripwireMine
	if not built and u != null and u.armed:
		built = true
		play("arm", ARM_TIME)
	var p := ease_in_out(progress("arm")) if built else 0.0
	for i in 3:
		pose("Claw%d" % i, Vector3(-0.8 * (1.0 - p), 0, 0))
	pose("Spool", Vector3(0, turn("spool", 0.6 + 14.0 * pulse("arm", 0.4)), 0))


func _wall() -> void:
	if delay > 0.0:
		delay -= _dt
		pose("Crown", Vector3.ZERO, Vector3(0, -0.6, 0))
		return
	if not _moves.has("rise"):
		play("rise", RISE_TIME)
	var p := progress("rise")
	pose("Crown", Vector3.ZERO, Vector3(0, -0.6 * (1.0 - ease_in_out(p)) + 0.06 * sin(p * PI), 0))
	if p >= 1.0:
		set_process(false)
