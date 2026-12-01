class_name RaiderAnim
extends MonsterAnim
## The Raider's moves (visuals/raider_model.gd). Walk: a hunched, loping
## stride with the arms swinging. Wind-up: it crouches and hauls the cleaver
## back over its shoulder, visor flaring. Strike: a diagonal overhead chop
## with a step in. Death: the knees buckle, it drops to its knees and pitches
## face-first, the visor going dark. Pack Frenzy (frenzy()): the visor and
## chest burn brighter for each fallen pack-mate and it twitches between
## swings. Presentation only.

var _frenzy := 0
var _flare := 0.0           ## 1 when a frenzy stack lands, down to 0.


func _init() -> void:
	super()
	model_id = "raider"


## A pack-mate fell: burn hotter. `stacks` fallen pack-mates so far.
func frenzy(stacks: int) -> void:
	_frenzy = stacks
	_flare = 1.0


func _pose(c: float, k: float, w: float) -> void:
	_flare = maxf(0.0, _flare - get_process_delta_time() * 1.5)
	var stride := sin(_t * 7.5) * w
	var twitch := sin(_t * 31.0) * 0.04 * minf(2.0, float(_frenzy)) * (1.0 - k)
	_rig.bob_offset = Vector3(0, -0.12 * k + abs(stride) * 0.04, -0.12 * k + 0.4 * c)
	var body = _parts.get("body")
	if body != null:
		body.rotation = Vector3(0.18 * w + 0.15 * k - 0.05 * c + twitch, -0.35 * k + 0.5 * c, stride * 0.06)
	var head = _parts.get("head")
	if head != null:
		head.rotation.x = -0.25 * k + 0.2 * c
	var arm_r = _parts.get("arm_r")
	if arm_r != null:
		# Hauled back over the shoulder, then chopped down across.
		arm_r.rotation = Vector3(-stride * 0.5 - 2.3 * k + 3.2 * c, 0.0, 0.35 * k - 0.25 * c)
	var arm_l = _parts.get("arm_l")
	if arm_l != null:
		arm_l.rotation = Vector3(stride * 0.5 + 0.5 * k - 0.4 * c, 0.0, -0.2 * k)
	for key in ["leg_r", "leg_l"]:
		var leg = _parts.get(key)
		if leg == null:
			continue
		var sgn := 1.0 if key == "leg_r" else -1.0
		leg.rotation.x = stride * 0.55 * sgn - 0.25 * k * sgn + 0.3 * c * (1.0 if sgn > 0 else -0.4)
	var visor = _parts.get("visor")
	if visor != null:
		visor.scale = Vector3.ONE * (1.0 + 0.6 * k + 0.4 * c + 0.25 * minf(2.0, float(_frenzy)) + 0.8 * _flare)


func _on_strike() -> void:
	var world := _world()
	var arm_r = _parts.get("arm_r")
	if world == null or arm_r == null or not _rig.is_visible_in_tree():
		return
	var s: float = _rig.global_transform.basis.get_scale().x
	var fwd: Vector3 = -_rig.global_transform.basis.z.normalized()
	NpcFx.muzzle(world, _rig.global_position + fwd * 0.6 * s + Vector3(0, 0.6 * s, 0), RaiderModel.EMBER, s * 0.5, false)


func _death_pose(e: float, p: float) -> void:
	# Knees give (first half), then it pitches forward onto its face.
	var kneel := clampf(p / 0.45, 0.0, 1.0)
	var fall := clampf((p - 0.4) / 0.6, 0.0, 1.0)
	fall = 1.0 - pow(1.0 - fall, 3.0)
	_rig.bob_offset = Vector3(0, -0.45 * kneel - 0.3 * fall, 0.35 * fall)
	var body = _parts.get("body")
	if body != null:
		body.rotation = Vector3(0.3 * kneel + 1.1 * fall, 0.0, 0.15 * e)
	for key in ["leg_r", "leg_l"]:
		var leg = _parts.get(key)
		if leg != null:
			leg.rotation.x = -1.2 * kneel
	var arm_r = _parts.get("arm_r")
	if arm_r != null:
		arm_r.rotation = Vector3(0.6 * e, 0.0, 0.5 * e)
	var arm_l = _parts.get("arm_l")
	if arm_l != null:
		arm_l.rotation = Vector3(0.4 * e, 0.0, -0.5 * e)
	var visor = _parts.get("visor")
	if visor != null:
		visor.scale = Vector3.ONE * maxf(0.05, 1.0 - p)
