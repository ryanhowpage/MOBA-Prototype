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
	var bob := Vector3(0, 0, -0.25 * k + 0.4 * c)
	var body_rot := Vector3(0.12 * w, 0.15 * k - 0.25 * c, 0.0)
	var wing_z := sin(_t * 3.2) * 0.22 * w    # added on top of the idle beat (raise = +)
	var wing_y := 0.0                          # sweep back = +
	var wing_x := 0.0
	var tail_y := 0.5 * k - 0.9 * c
	var tail_x := -0.15 * k
	var head_x := 0.0
	if _move != "":
		var p := clampf((_t - _move_start) / _move_dur, 0.0, 1.0)
		var e := smoothstep(0.0, 1.0, p)
		match _move:
			"slam":
				bob.y += 1.3 * e
				body_rot.x -= 0.45 * e
				head_x -= 0.35 * e
				wing_z += 0.6 * e
				tail_x += 0.25 * e
			"gust":
				bob.y += 0.35 * e
				bob.z -= 0.3 * e
				body_rot.x -= 0.2 * e
				wing_y += 0.6 * e
				wing_z += 0.7 * e
			"dive_sink":
				bob.y -= 3.5 * e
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
		match _impact:
			"slam":
				bob.y += lerpf(-0.5, 0.0, smoothstep(0.0, 1.0, q))
				body_rot.x += 0.35 * r
				wing_z -= 0.45 * r
			"gust":
				bob.z += 0.6 * r
				wing_y -= 0.5 * r
				wing_z -= 0.6 * r
				body_rot.x += 0.15 * r
			"dive":
				var up := 1.0 - pow(1.0 - q, 3.0)
				bob.y += lerpf(-3.0, 0.0, up) + sin(q * PI) * 0.9
				body_rot.x -= 0.6 * r
				wing_z += 0.5 * r
		if q >= 1.0:
			_impact = ""
	_rig.bob_offset = bob
	var body = _parts.get("body")
	if body != null:
		body.rotation = body_rot
	var head = _parts.get("head")
	if head != null:
		head.rotation.x = head_x
	for key in ["wing_l", "wing_r"]:
		var wing = _parts.get(key)
		if wing == null:
			continue
		var s := -1.0 if key == "wing_l" else 1.0
		# The Rig sets rotation.z (its idle beat) every frame before this.
		wing.rotation.z += s * wing_z
		wing.rotation.y = s * wing_y
		wing.rotation.x = wing_x
	for i in 7:
		var seg = _parts.get("tail%d" % i)
		if seg == null:
			break
		# The Rig sets rotation.y (its idle sway) every frame before this.
		seg.rotation.y += tail_y * (0.4 + i * 0.12)
		seg.rotation.x = tail_x


func _death_pose(e: float, _p: float) -> void:
	_rig.visible = true
	_rig.bob_offset = Vector3(0, -1.6 * e, 0)
	var body = _parts.get("body")
	if body != null:
		body.rotation = Vector3(0.4 * e, 0.0, 1.3 * e)
	for key in ["wing_l", "wing_r"]:
		var wing = _parts.get(key)
		if wing != null:
			var s := -1.0 if key == "wing_l" else 1.0
			wing.rotation.z = s * -0.7 * e
