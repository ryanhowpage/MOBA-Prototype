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
	var travel := level("open", 0.0 if bare or u == null else 1.0, OPEN_TIME)
	var open := smoothstep(0.12, 0.83, travel)
	# The crown lifts the latch before opposite pairs swing clear.
	var unlock := smoothstep(0.0, 0.14, travel) * (1.0 - smoothstep(0.17, 0.48, travel))
	var impact := flinch * flinch
	var shake := sin((1.0 - flinch) * 13.0) * impact
	var strain := 1.0 - u.hp / u.max_hp if u != null and u.max_hp > 0.0 else 0.0
	for i in 4:
		var p := clampf((travel - 0.12 - 0.075 * (i % 2)) / 0.805, 0.0, 1.0)
		var swing := 0.79 * smoothstep(0.0, 0.67, p) - 0.095 * smoothstep(0.67, 0.9, p) + 0.014 * smoothstep(0.9, 1.0, p)
		var breath := 0.014 * sin(t * 1.3 + i * PI * 0.5) * open
		pose("Petal%d" % i, Vector3(swing + breath + open * (0.105 * impact - 0.14 * shake), 0, 0),
			Vector3(0, 0.065 * unlock, 0.065 * unlock))
	var lift := 0.19 * unlock + 0.13 * open - 0.16 * impact
	pose("Gyro", Vector3(0.09 * sin(t * 0.9) * (1.0 + strain), turn("gyro", 0.52 + 1.6 * open + 2.0 * strain), 0.22 * shake),
		Vector3(0, 0.07 * sin(t * 1.1) - 0.55 * lift, 0))
	pose("Crown", Vector3(0.09 * shake, turn("crown", -0.21 - 0.3 * open) - 0.29 * unlock, 0.08 * impact),
		Vector3(0, lift + 0.034 * sin(t * 0.8), 0))
	pose("Crown/CrownRing", Vector3(0.12 * sin(t * 1.2), turn("ring", 0.86 + 1.4 * strain) + 0.58 * unlock, -0.18 * shake))


func _lane_gate() -> void:
	# EmitterL's local X is reversed. Equal travel draws the pair apart.
	var spin := turn("emitter", 0.67 + 2.8 * flinch)
	var recoil := flinch * flinch
	var rattle := sin(17.0 * (1.0 - flinch)) * recoil
	var feed := 0.025 * sin(t * 1.7) + 0.105 * recoil - 0.072 * rattle
	pose("EmitterL", Vector3(spin + 0.28 * rattle, 0, 0), Vector3(feed, 0.044 * rattle, 0))
	pose("EmitterR", Vector3(-spin - 0.28 * rattle, 0, 0), Vector3(feed, -0.044 * rattle, 0))
	pose("BarRing", Vector3(turn("ring", -0.51) - 0.42 * rattle, 0, 0.05 * sin(t * 1.1) + 0.22 * rattle),
		Vector3(0.22 * sin(t * 0.78) + 0.15 * rattle, -0.045 * recoil, 0))


func _fountain_turret() -> void:
	var u := host() as Unit
	var charge := level("charge", 1.0 if u != null and u.alive and u.is_winding_up() else 0.0, 0.08)
	var p := progress("strike")
	var kick := smoothstep(0.0, 0.13, p) * (1.0 - smoothstep(0.13, 0.68, p))
	var settle := sin(PI * smoothstep(0.49, 1.0, p))
	var gather := ease_in_out(charge) * (1.0 - kick)
	# Draw inward around the orb. The claws release ahead of the ring.
	var yaw := 0.35 * sin(t * 0.7) - 0.27 * gather + 0.33 * kick
	var lift := 0.08 * gather - 0.17 * kick + 0.031 * settle
	pose("Crown", Vector3(0, yaw, 0), Vector3(0, lift, 0),
		Vector3.ONE * (1.0 - 0.09 * gather + 0.16 * kick))
	pose("Ring", Vector3(0.09 * sin(t * 1.4), turn("ring", 0.87 + 4.0 * kick), 0.17 * kick),
		Vector3(0, 0.045 * sin(t * 1.6) + 0.1 * gather - 0.14 * pulse("strike", 0.26), 0))
	pose("Orb", Vector3.ZERO, Vector3(0, 0.06 * sin(t * 2.0) + 0.13 * gather - 0.095 * kick, 0),
		Vector3.ONE * (1.0 + 0.26 * gather - 0.28 * kick + 0.046 * settle))
