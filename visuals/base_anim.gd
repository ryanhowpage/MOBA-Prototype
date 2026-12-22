class_name BaseAnim
extends StructureAnim
## Poses the structures of a team's base (StructureModels): the Core, the
## lane gates and the fountain turret. Towers have their own TowerAnim.
##
## Kinds and pivots:
##   core             Petal0..Petal3 (armor petals hinged at the foot, +Z is
##                    out: a positive turn round X opens one), Gyro (ring
##                    round the light column), Crown (claws round the
##                    crystal), Crown/CrownRing. The petals stay shut while
##                    the Core can't be hit and open once its towers are down.
##   lane_gate        EmitterL, EmitterR (claws at the ends of the light bar;
##                    they spin round X), BarRing (floats round the bar)
##   fountain_turret  Crown (claws round the orb), Ring, Orb. charge runs 0 to
##                    1 while a shot winds up, "strike" plays as it leaves.

## Seconds the fountain turret's kick takes.
const STRIKE_TIME := 0.3
## Seconds the Core's petals take to open.
const OPEN_TIME := 1.4


static func attach(model: Node3D, called: String) -> BaseAnim:
	var a := BaseAnim.new()
	a.join(model, called)
	return a


## The fountain turret's shot leaves now. Offline this comes from
## FountainTurret._release_attack, online from the server's "attack" event.
func strike() -> void:
	play("strike", STRIKE_TIME)


func _pose() -> void:
	match kind:
		"core":
			_core()
		"lane_gate":
			_lane_gate()
		"fountain_turret":
			_fountain_turret()


func _core() -> void:
	var u := host() as Unit
	var bare := u != null and not u.targetable
	var open := ease_in_out(level("open", 0.0 if bare or u == null else 1.0, OPEN_TIME))
	# The lower its health, the harder the machine runs.
	var strain := 1.0 - u.hp / u.max_hp if u != null and u.max_hp > 0.0 else 0.0
	for i in 4:
		var breath := 0.02 * sin(t * 1.3 + i * PI * 0.5)
		pose("Petal%d" % i, Vector3(0.55 * open + breath * open + 0.08 * flinch, 0, 0))
	pose("Gyro", Vector3(0.12 * sin(t * 0.9) * (1.0 + strain), turn("gyro", 0.7 + 1.6 * open + 2.0 * strain), 0),
		Vector3(0, 0.08 * sin(t * 1.1), 0))
	pose("Crown", Vector3(0, turn("crown", -0.25 - 0.3 * open), 0.06 * flinch), Vector3(0, 0.1 * open + 0.04 * sin(t * 0.8), 0))
	pose("Crown/CrownRing", Vector3(0.12 * sin(t * 1.2), turn("ring", 0.9 + 1.4 * strain), 0))


func _lane_gate() -> void:
	var spin := turn("emitter", 0.8 + 3.0 * flinch)
	pose("EmitterL", Vector3(spin, 0, 0), Vector3(0.06 * flinch, 0, 0))
	pose("EmitterR", Vector3(-spin, 0, 0), Vector3(0.06 * flinch, 0, 0))
	pose("BarRing", Vector3(turn("ring", -0.5), 0, 0.06 * sin(t * 1.1)), Vector3(0.18 * sin(t * 0.6), 0, 0))


func _fountain_turret() -> void:
	var u := host() as Unit
	var charge := level("charge", 1.0 if u != null and u.alive and u.is_winding_up() else 0.0, 0.08)
	var kick := pulse("strike", 0.18)
	pose("Crown", Vector3(0, 0.4 * sin(t * 0.7), 0), Vector3(0, 0.05 * charge - 0.12 * kick, 0),
		Vector3.ONE * (1.0 + 0.06 * charge + 0.12 * kick))
	pose("Ring", Vector3(0.1 * sin(t * 1.4), turn("ring", 1.0 + 4.0 * kick), 0), Vector3(0, 0.05 * sin(t * 1.6) - 0.1 * kick, 0))
	pose("Orb", Vector3.ZERO, Vector3(0, 0.08 * sin(t * 2.0), 0), Vector3.ONE * (1.0 + 0.2 * charge - 0.25 * kick))
