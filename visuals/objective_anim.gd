class_name ObjectiveAnim
extends StructureAnim
## Poses the map objectives: the Delta's Reactor and the Spire Beacon
## (ReactorModel), the Jammer (JammerModel) and the Relay Gate
## (NpcModels.relay_gate).
##
## Kinds and pivots:
##   delta_reactor  Fin0..Fin2 (containment arms hinged at the plinth, +X is
##                  out: a negative turn round Z opens one), Cap (the crown),
##                  Cap/Injector (the rod in it), CageA, CageB (loose rings
##                  round the core)
##   spire_beacon   Halo0, Halo1 (tilted gimbal rings), Hold0/Claw0..
##                  Hold3/Claw3 (claws round the crystal, +Z is out: a
##                  positive turn round X opens one)
##   jammer         Body/ForkL, Body/ForkR (tines of the signal fork, hinged
##                  at the mast head), Body/Flap0..Flap3 (armor flaps hinged at the top
##                  edge: a negative turn round X lifts one), and the dish's
##                  feed horn (JammerModel._feed), which slides along its Z.
##                  JammerModel turns the dish itself.
##   relay_gate     Body/Ring/Dial (toothed dial, turns on Z),
##                  Body/SpireL, Body/SpireR (hover over the pylons)
##
## For the two capture objectives: open is 1 while it can be captured, held
## is 1 while a team holds it, fill is the leading team's charge (0 to 1),
## busy is 1 while one team charges it alone. "opened" plays as it comes
## online and "captured" as a team takes it.

const OPENED_TIME := 1.2
const CAPTURED_TIME := 1.6

var open := 0.0
var held := 0.0
var fill := 0.0
var busy := 0.0
var _state := ""


static func attach(model: Node3D, called: String) -> ObjectiveAnim:
	var a := ObjectiveAnim.new()
	a.join(model, called)
	return a


func _pose() -> void:
	match kind:
		"delta_reactor":
			_read_capture()
			_reactor()
		"spire_beacon":
			_read_capture()
			_beacon()
		"jammer":
			_jammer()
		"relay_gate":
			_relay_gate()


func _read_capture() -> void:
	var r := host() as CaptureReactor
	if r == null:
		return
	if _state != r.state:
		if _state != "" and r.state == "ready":
			play("opened", OPENED_TIME)
		elif _state == "ready" and r.state == "reforming":
			play("captured", CAPTURED_TIME)
		_state = r.state
	open = level("open", 1.0 if r.state == "ready" else 0.0, 1.0, 1.0 if r.state == "ready" else 0.0)
	held = level("held", 1.0 if r.state == "reforming" and Game.is_team(r.last_captor) else 0.0, 0.8)
	var most := 0.0
	for c in r.charge:
		most = maxf(most, c)
	fill = level("fill", most / r.rules.capture_seconds if r.rules != null else 0.0, 0.6)
	busy = level("busy", 1.0 if r.state == "ready" and r.present.size() == 1 else 0.0, 0.4)


func _reactor() -> void:
	var o := ease_in_out(open)
	var slam := pulse("captured", 0.15)
	for i in 3:
		pose("Fin%d" % i, Vector3(0, 0, -0.22 * o + 0.1 * fill - 0.12 * slam))
	pose("Cap", Vector3(0, turn("cap", 0.2 * o + 1.2 * busy), 0), Vector3(0, 0.35 * o + 0.05 * sin(t * 1.4) * o - 0.15 * slam, 0))
	pose("Cap/Injector", Vector3.ZERO, Vector3(0, -0.12 * fill + 0.06 * sin(t * 5.0) * busy, 0))
	var rate := 0.25 + 0.6 * o + 2.2 * busy + 0.4 * held
	pose("CageA", Vector3(0.25 * sin(t * 0.5), turn("cage_a", rate), 0))
	pose("CageB", Vector3(0, -turn("cage_b", rate * 1.3), 0.25 * sin(t * 0.6)))


func _beacon() -> void:
	var spin := turn("halo", 2.4 if busy > 0.5 else (0.8 if open > 0.5 else 0.25))
	for i in 2:
		# Round the mast, so the ring's tilt goes round with it.
		var halo := part("Halo%d" % i)
		if halo != null:
			halo.rotation.y = spin * (1.0 if i == 0 else -1.3)
	var o := ease_in_out(open)
	var grip := pulse("captured", 0.15)
	for i in 4:
		pose("Hold%d/Claw%d" % [i, i], Vector3(0.3 * o + 0.03 * sin(t * 1.5 + i) * o + 0.25 * grip, 0, 0))


func _jammer() -> void:
	var m := get_parent() as JammerModel
	if m == null:
		return
	var on := ease_in_out(level("on", 1.0 if m._active and not m._captured else 0.0, 0.8))
	var dead := ease_in_out(level("dead", 1.0 if m._captured else 0.0, 1.2))
	var fight := level("fight", 1.0 if m._contested or m._progress > 0.0 else 0.0, 0.3) * on
	var hum := 0.05 * sin(t * (6.0 + 14.0 * fight)) * on
	pose("Body/ForkL", Vector3(0.5 * dead, 0, -0.18 * on - hum - 0.5 * dead))
	pose("Body/ForkR", Vector3(0.2 * dead, 0, 0.18 * on + hum + 0.3 * dead))
	for i in 4:
		pose("Body/Flap%d" % i, Vector3(-0.45 * on - 0.08 * sin(t * 2.0 + i) * on - (0.12 + 0.05 * i) * dead, 0, 0))
	if m._feed != null:
		pose(str(m.get_path_to(m._feed)), Vector3.ZERO, Vector3(0, 0, 0.06 * sin(t * 3.0) * on))


func _relay_gate() -> void:
	pose("Body/Ring/Dial", Vector3(0, 0, turn("dial", 0.35)))
	pose("Body/SpireL", Vector3(0, 0.25 * sin(t * 0.5), 0), Vector3(0, 0.12 * sin(t * 1.1), 0))
	pose("Body/SpireR", Vector3(0, -0.25 * sin(t * 0.5), 0), Vector3(0, 0.12 * sin(t * 1.1 + 1.4), 0))
