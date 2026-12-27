class_name LeviathanAnim
extends MonsterAnim
## The Relay Leviathan's moves (NpcModels.relay_beast). Presentation only.
## - Glide: wider, faster wing beats and the nose dipping as it moves.
## - Tail Lash (its basic attack): the tail coils to one side on the wind-up,
##   then whips across as the body twists into it.
## - Void Slam: it climbs with its wings raised and head thrown back, then
##   crashes down.
## - Wing Gust: the wings sweep back and up, then beat forward in one huge flap.
## - Abyssal Dive: it noses down and sinks out of sight, then bursts up out of
##   the floor at the warning ring.
## - Enrage: its core and eyes burn red.
## - Death: the wings fold and it rolls over as it falls.
##
## The basic attack's wind-up and strike come from MonsterAnim (the unit's
## wind-up flag and the "attack" event); the moves come from the beast's
## "npc_move" and "npc_impact" events (visuals/npc_move_fx.gd), offline and
## online alike.

## Seconds each impact pose takes to play out.
const IMPACT_TIME := {"slam": 0.5, "gust": 0.55, "dive": 0.7}
## Red of its enraged glow.
const ENRAGE := Color("FF4038")

var _move := ""             ## The move winding up, or "".
var _move_start := 0.0
var _move_dur := 1.0
var _impact := ""           ## The move whose impact is playing, or "".
var _impact_start := 0.0
var enraged := false


func _init() -> void:
	super()
	model_id = "relay_beast"
	_always = true


## A move winds up for `dur` seconds ("slam", "gust", "dive_sink", "dive"),
## or "enrage" turns it red.
func move(mv: String, dur: float) -> void:
	if mv == "enrage":
		enrage()
		return
	if _dying >= 0.0 or _rig == null:
		return
	if mv != "dive":
		_rig.visible = true
	_move = mv
	_move_start = _t
	_move_dur = maxf(dur, 0.05)
	_impact = ""


## The move lands now: play its impact.
func impact(mv: String) -> void:
	if _dying >= 0.0 or _rig == null:
		return
	_move = ""
	_impact = mv
	_impact_start = _t
	_rig.visible = true


## Burns red for the rest of the fight.
func enrage() -> void:
	if enraged or _rig == null:
		return
	enraged = true
	var core = _rig.find_child("Core", true, false)
	if core is MeshInstance3D:
		core.material_override = DarkRelay.glow_mat(ENRAGE, 4.5)


func _pose(c: float, k: float, w: float) -> void:
	var breath := 0.5 + 0.5 * sin(_t * 1.65)
	var beat := sin(_t * 3.2)
	var load_tail := k * (1.0 - c)
	var bob := Vector3(0, 0.08 * breath + 0.13 * beat * w, -0.32 * load_tail + 0.49 * c)
	var gape := 0.065 * breath + 0.12 * load_tail + 0.21 * c
	var flare := 0.19 * breath + 0.26 * w + 0.42 * c
	var tip := 0.12 * sin(_t * 1.65 - 0.74) + 0.29 * sin(_t * 3.2 - 0.92) * w
	var fins := 0.16 * breath + 0.48 * load_tail + 0.68 * c
	var wake := 0.0
	var body_rot := Vector3(0.13 * w + 0.045 * beat, 0.28 * load_tail - 0.41 * c, 0.14 * load_tail - 0.23 * c)
	var wing_z := beat * 0.28 * w + 0.23 * load_tail - 0.19 * c    # added on top of the idle beat (raise = +)
	var wing_y := 0.0                          # sweep back = +
	var wing_x := 0.0
	var tail_y := 0.33 * load_tail - 0.46 * c
	var tail_x := -0.082 * load_tail + 0.045 * c
	var head_x := -0.05 * sin(_t * 1.65 - 0.4) - 0.1 * load_tail + 0.12 * c
	if _move != "":
		var p := clampf((_t - _move_start) / _move_dur, 0.0, 1.0)
		var e := smoothstep(0.0, 1.0, p)
		match _move:
			"slam":
				var hang := smoothstep(0.0, 0.78, p)
				bob.y += 1.42 * hang - 0.46 * smoothstep(0.81, 1.0, p)
				gape += 0.35 * hang
				flare += 0.73 * e
				tip += 0.48 * smoothstep(0.22, 0.97, p)
				fins += 0.67 * hang
				body_rot.x -= 0.45 * e
				head_x -= 0.35 * e
				wing_z += 0.6 * e
				tail_x += 0.105 * e
			"gust":
				bob.y += 0.35 * e
				bob.z -= 0.3 * e
				body_rot.x -= 0.2 * e
				wing_y += 0.68 * e
				tip -= 0.61 * sin(PI * p) - 0.37 * e
				gape += 0.26 * e
				flare += 0.78 * e
				head_x += 0.14 * e
				wing_z += 0.7 * e
			"dive_sink":
				bob.y -= 3.5 * e
				wing_y += 0.72 * e
				tip -= 0.82 * e
				tail_x -= 0.13 * e
				fins += 0.48 * sin(PI * p)
				body_rot.x += 0.6 * e
				wing_z -= 0.3 * e
				if p >= 1.0:
					_rig.visible = false
			"dive":
				_rig.visible = false
		if _t - _move_start > _move_dur + 3.0:
			# Never stuck hidden if the impact event got lost.
			_move = ""
			_rig.visible = true
	if _impact != "":
		var q := clampf((_t - _impact_start) / float(IMPACT_TIME.get(_impact, 0.5)), 0.0, 1.0)
		var r := 1.0 - q
		wake = sin(TAU * q) * r
		gape += 0.36 * r
		flare += 0.84 * r
		fins += 0.68 * r
		match _impact:
			"slam":
				bob.y += -0.84 * r * r + 0.19 * sin(PI * q) * r
				body_rot.x += 0.35 * r
				wing_z -= 0.41 * r
				tip += 0.51 * r - 0.97 * wake
				head_x += 0.19 * r
				tail_x -= 0.11 * wake
			"gust":
				bob.z += 0.6 * r
				wing_y -= 0.71 * r
				tip += 0.48 * r - 1.43 * wake
				wing_x -= 0.31 * r
				head_x -= 0.16 * r
				wing_z -= 0.6 * r
				body_rot.x += 0.15 * r
			"dive":
				var up := 1.0 - pow(1.0 - q, 3.0)
				bob.y += lerpf(-3.0, 0.0, up) + sin(q * PI) * 0.9
				body_rot.x -= 0.6 * r
				wing_z += 0.59 * r
				tip -= 0.82 * r - 0.71 * wake
				tail_x += 0.12 * wake
				head_x += 0.16 * wake
		if q >= 1.0:
			_impact = ""
	_rig.bob_offset = bob
	var body = _parts.get("body")
	if body != null:
		body.rotation = body_rot
	var head = _parts.get("head")
	if head != null:
		head.rotation = Vector3(head_x, -0.48 * body_rot.y, -0.22 * body_rot.z)
	_fins(gape, tip, flare, fins, 0.035 * sin(_t * 2.1))
	for key in ["wing_l", "wing_r"]:
		var wing = _parts.get(key)
		if wing == null:
			continue
		var s := -1.0 if key == "wing_l" else 1.0
		# The Rig sets rotation.z (its idle beat) every frame before this.
		wing.rotation.z = s * (0.18 * sin(_t * 0.8) + wing_z)
		wing.rotation.y = s * wing_y
		wing.rotation.x = wing_x
	for i in 7:
		var seg = _parts.get("tail%d" % i)
		if seg == null:
			break
		# The Rig sets rotation.y (its idle sway) every frame before this.
		var trail := float(i) / 6.0
		seg.rotation.y = 0.13 * sin(_t * 1.1 - i * 0.6) + tail_y * (0.86 - 0.47 * trail) + 0.11 * k * trail
		seg.rotation.x = tail_x + 0.041 * sin(_t * 2.1 - i * 0.5) - 0.053 * trail * wake


func _fins(gape: float, tip: float, flare: float, fins: float, ripple: float) -> void:
	_parts["jaw"].rotation.x = clampf(gape, 0.0, 0.45)
	for i in 2:
		var side := "l" if i == 0 else "r"
		var sign_side := -1.0 if i == 0 else 1.0
		_parts["wingtip_" + side].rotation.z = sign_side * clampf(tip, -0.9, 0.6)
		_parts["lobe_" + side].rotation.y = sign_side * (0.42 * flare + ripple)
		_parts["gill_" + side].rotation.x = -clampf(0.29 * flare + ripple, 0.0, 0.3)
		_parts["fluke_" + side].rotation.y = sign_side * 0.52 * fins
	for i in 3:
		_parts["plate_%d" % i].rotation.x = -clampf(0.32 * fins + ripple * (1 - i), 0.0, 0.35)


func _death_pose(e: float, p: float) -> void:
	_rig.visible = true
	var roll := smoothstep(0.14, 0.86, p)
	var fall := smoothstep(0.06, 0.79, p)
	var recoil := sin(PI * smoothstep(0.74, 1.0, p))
	_rig.bob_offset = Vector3(-0.39 * roll, -1.48 * fall + 0.12 * recoil, 0.19 * e)
	_parts["body"].rotation = Vector3(0.27 * e - 0.2 * fall, -0.18 * roll, 1.36 * roll - 0.08 * recoil)
	_parts["head"].rotation = Vector3(0.29 * e - 0.11 * recoil, 0.13 * roll, 0)
	_fins(0.41 * e - 0.33 * fall, -0.88 * e, 0.58 * (1.0 - fall), 0.14 * e, 0.0)
	for i in 2:
		var side := "l" if i == 0 else "r"
		var s := -1.0 if i == 0 else 1.0
		var fold := smoothstep(0.03 + 0.09 * i, 0.7, p)
		_parts["wing_" + side].rotation = Vector3(0.14 * fold, s * 0.94 * fold, s * (-0.47 * fold + 0.13 * recoil))
	for i in 7:
		var curl := smoothstep(0.06 * i, 0.61 + 0.055 * i, p)
		_parts["tail%d" % i].rotation = Vector3(-0.06 * curl, 0.19 * curl - 0.07 * recoil, 0)
