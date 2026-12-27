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
var _feed_path := ""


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


# A short lift, then a single hard downstroke. Both mechanisms settle
# before the next long, quiet held state.
func _strike() -> float:
	var p := progress("captured")
	return smoothstep(0.06, 0.15, p) * (1.0 - smoothstep(0.15, 0.38, p))


func _reactor() -> void:
	var ready := ease_in_out(open)
	var work := ease_in_out(busy) * ready
	var charge := ease_in_out(fill)
	var lift := pulse("opened", 0.32)
	var hit := _strike()
	var pump := turn("pump", 2.0 + 4.0 * work + 4.0 * work * charge)
	var stroke := sin(pump) * work
	for i in 3:
		var vent := 0.035 * sin(pump + TAU * i / 3.0) * work
		var spread := 0.34 * ready + 0.12 * lift - 0.13 * charge * ready + vent
		pose("Fin%d" % i, Vector3(0, 0, -spread + 0.17 * hit))
	var rise := (0.42 + 0.045 * sin(t * 1.7)) * ready + 0.17 * lift
	rise += 0.095 * stroke + 0.11 * charge * ready - 0.36 * hit
	var spin := turn("cap", 0.24 * ready + work * (0.64 + 1.1 * charge))
	pose("Cap", Vector3(0, spin, 0), Vector3.UP * rise)
	var rod := -0.17 * charge - 0.13 * stroke - 0.13 * hit
	pose("Cap/Injector", Vector3.ZERO, Vector3.UP * rod)
	var rate := 0.08 + 0.72 * ready + work * (0.84 + 2.1 * charge) + 0.26 * held
	var bank := 0.04 + 0.26 * ready + 0.17 * work
	pose("CageA", Vector3(bank * sin(t * 1.3), turn("cage_a", rate), 0))
	pose("CageB", Vector3(0, -turn("cage_b", rate * 1.28), bank * sin(t * 1.6)))


func _beacon() -> void:
	var ready := ease_in_out(open)
	var work := ease_in_out(busy) * ready
	var charge := ease_in_out(fill)
	var lift := pulse("opened", 0.3)
	var hit := _strike()
	var rate := 0.065 + 0.67 * ready + work * (0.9 + 1.95 * charge) + 0.23 * held
	var spin := turn("halo", rate)
	var wave := turn("wave", 1.6 + 3.2 * work + 2.0 * work * charge)
	for i in 2:
		# Move around the vertical mast, retaining the two opposing rest tilts.
		var path := "Halo%d" % i
		var halo := part(path)
		if halo != null:
			var rest: Transform3D = _rest[path]
			var side := 1.0 if i == 0 else -1.0
			var yaw := spin if i == 0 else -1.3 * spin
			var tilt := (0.21 * ready + 0.14 * work) * sin(wave) - 0.24 * hit
			var height := 0.20 * hit - 0.18 * lift + 0.075 * ready * sin(wave)
			halo.basis = Basis(Vector3.UP, yaw) * rest.basis * Basis(Vector3.RIGHT, tilt * side)
			halo.position = rest.origin + Vector3.UP * height * side
	for i in 4:
		var ripple := (0.045 * ready + 0.09 * work) * sin(wave - i * PI * 0.5)
		var spread := 0.42 * ready + 0.17 * lift + ripple - 0.13 * charge * ready
		pose("Hold%d/Claw%d" % [i, i], Vector3(spread - 0.24 * hit, 0, 0))


func _jammer() -> void:
	var m := get_parent() as JammerModel
	if m == null:
		return
	var on := ease_in_out(level("on", 1.0 if m._active and not m._captured else 0.0, 0.8))
	var dead := ease_in_out(level("dead", 1.0 if m._captured else 0.0, 1.2))
	var fight := level("fight", 1.0 if m._contested or m._progress > 0.0 else 0.0, 0.3) * on
	var phase := turn("tune", 5.0 + 10.0 * fight)
	var hum := (0.055 + 0.075 * fight) * sin(phase) * on
	var bend := (0.19 + 0.15 * fight) * on + hum
	var droop := dead + 0.3 * sin(PI * dead)
	pose("Body/ForkL", Vector3(0.56 * droop, 0, -bend - 0.52 * droop))
	pose("Body/ForkR", Vector3(0.24 * droop, 0, bend + 0.36 * droop))
	for i in 4:
		var breath := 0.11 * sin(t * 2.5 - i * PI * 0.5)
		var flare := (0.47 + breath + 0.2 * fight + hum * 0.45) * on
		pose("Body/Flap%d" % i, Vector3(-flare - (0.12 + 0.05 * i) * dead, 0, 0))
	if m._feed != null:
		if _feed_path.is_empty():
			_feed_path = str(m.get_path_to(m._feed))
		var throw_z := 0.07 * sin(phase - 0.6) * on + 0.08 * fight - 0.055 * dead
		pose(_feed_path, Vector3.ZERO, Vector3(0, 0, throw_z))


func _relay_gate() -> void:
	var phase := t * 1.1
	var drift := 0.12 * sin(phase) + 0.025 * sin(phase * 2.0)
	var sway := 0.19 * sin(phase * 0.5)
	pose("Body/Ring/Dial", Vector3(0, 0, turn("dial", 0.24) + 0.055 * sin(phase)))
	pose("Body/SpireL", Vector3(0, sway, 0), Vector3.UP * drift)
	pose("Body/SpireR", Vector3(0, -sway, 0), Vector3.UP * (0.12 * sin(phase + 1.4) - 0.045 * sin(phase)))
