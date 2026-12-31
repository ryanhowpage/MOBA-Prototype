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
	var p := level("up", 1.0 if built else 0.0, 0.45)
	var stand := smoothstep(0.0, 0.72, p)
	var lock := smoothstep(0.56, 0.76, p) * (1.0 - smoothstep(0.76, 1.0, p))
	var kick := pulse("fire", 0.16)
	var return_stroke := sin(PI * smoothstep(0.52, 1.0, progress("fire")))
	for i in 3:
		var foot := smoothstep(0.045 * i, 0.61 + 0.045 * i, p)
		pose("Leg%d" % i, Vector3(-0.7 * (1.0 - foot) + 0.07 * lock - 0.065 * kick, 0, 0),
			Vector3(0, -0.3 * (1.0 - stand) - 0.034 * kick, 0))
	# Keep the bolt axis parallel to TrussFx's aim throughout recoil.
	var head := part("Head")
	if head != null:
		var yaw := head.rotation.y
		var back := Vector3(sin(yaw), 0, cos(yaw)) * (-0.12 * kick + 0.017 * return_stroke)
		var lift := -0.42 * (1.0 - stand) + 0.05 * lock - 0.035 * kick
		head.rotation = Vector3(0.35 * (1.0 - stand) * (1.0 - kick), yaw, 0)
		head.position = (_rest["Head"] as Transform3D).origin + Vector3(0, lift, 0) + back
	var slide := 0.014 * sin(t * 1.8) * stand - 0.12 * (1.0 - smoothstep(0.35, 0.91, p)) - 0.21 * kick + 0.035 * return_stroke
	pose("Head/Barrel", Vector3.ZERO, Vector3(0, 0, slide))


func _pylon() -> void:
	var p := progress("land")
	var bite := smoothstep(0.0, 0.32, p)
	var ring := sin((p - 0.25) * 17.0) * smoothstep(0.2, 0.32, p) * (1.0 - smoothstep(0.3, 1.0, p))
	for i in 4:
		var spread := smoothstep(0.04 * (i % 2), 0.3 + 0.04 * (i % 2), p)
		pose("Foot%d" % i, Vector3(-0.9 * (1.0 - spread) + 0.08 * ring, 0, 0),
			Vector3(0, 0, 0.045 * ring))
	pose("CoreRing", Vector3(0.12 * sin(t * 1.3), turn("ring", 0.85) + 0.51 * ring, 0.15 * ring))
	var lift := 0.08 + 0.045 * sin(t * 1.7) - 0.2 * (1.0 - bite) + 0.115 * ring
	pose("Cap", Vector3(-0.12 * ring, turn("cap", 0.36) - 0.32 * ring, 0), Vector3(0, lift, 0))


func _tripwire() -> void:
	# Online a mine reaches the client already armed: it digs in as it appears.
	var u := host() as TripwireMine
	if not built and u != null and u.armed:
		built = true
		play("arm", ARM_TIME)
	var p := progress("arm") if built else 0.0
	var tension := smoothstep(0.24, 0.43, p) * (1.0 - smoothstep(0.43, 0.7, p))
	for i in 3:
		var grip := smoothstep(i * 0.055, 0.33 + i * 0.055, p)
		pose("Claw%d" % i, Vector3(-0.8 * (1.0 - grip) + 0.11 * tension, 0, 0),
			Vector3(0, 0, 0.022 * tension))
	var wind := TAU * smoothstep(0.17, 0.84, p) + 0.21 * sin(PI * smoothstep(0.8, 1.0, p))
	pose("Spool", Vector3(0, turn("spool", 0.42) + wind, 0), Vector3(0, 0.038 * tension, 0))


func _wall() -> void:
	if delay > 0.0:
		delay -= _dt
		if delay > 0.0 or _late <= 0.0:
			pose("Crown", Vector3.ZERO, Vector3(0, -0.6, 0))
			return
	if not _moves.has("rise"):
		play("rise", RISE_TIME)
	var p := progress("rise")
	# Each panel keeps its own delay. Strike the stop, compress and lock.
	var lift := -0.6 + 0.68 * smoothstep(0.0, 0.59, p)
	lift -= 0.1 * smoothstep(0.59, 0.8, p)
	lift += 0.02 * smoothstep(0.8, 1.0, p)
	pose("Crown", Vector3.ZERO, Vector3(0, lift, 0))
	if p >= 1.0:
		set_process(false)
