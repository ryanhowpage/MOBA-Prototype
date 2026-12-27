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


func _process(delta: float) -> void:
	_flare = maxf(0.0, _flare - delta * 1.5)
	super(delta)


func _pose(c: float, k: float, w: float) -> void:
	# The larger captain covers more ground with each stride.
	var phase := _gait * (1.96 if _parts.has("flag") else 2.45)
	var stride := sin(phase) * w
	var twitch := sin(_t * 31.0) * 0.04 * minf(2.0, float(_frenzy)) * (1.0 - k)
	var breath := sin(_t * 3.4)
	var sniff := pow(maxf(0.0, sin(_t * 4.8)), 6.0) * (1.0 - w) * (1.0 - k) * (1.0 - c)
	var lunge := 0.25 * c - 0.08 * k
	_rig.bob_offset = Vector3(0.045 * stride, -0.075 * k - 0.07 * c + 0.018 * breath - 0.12 * w, lunge)
	_turn("body", Vector3(0, 0.18 * k - 0.19 * c, 0.04 * stride))
	_turn("torso", Vector3(0.23 + 0.12 * w - 0.16 * k + 0.34 * c + twitch,
			0.43 * k - 0.54 * c - 0.14 * stride, -0.12 * k + 0.11 * c))
	_turn("head", Vector3(-0.19 - 0.11 * w - 0.14 * c + 0.16 * sniff, -0.36 * k + 0.44 * c + 0.2 * sniff, twitch))
	_turn("jaw", Vector3(0.12 + 0.25 * sniff + 0.08 * breath + 0.2 * k, 0, 0))
	# The blade extends down the forearm. At contact the shoulder drives
	# forward while the elbow opens and the edge cuts across the centre.
	_turn("arm_r", Vector3(-0.34 + 0.45 * stride - 1.76 * k - 0.98 * c, 0.34 * k + 0.14 * c, 0.19 + 0.52 * k - 0.3 * c))
	_turn("fore_r", Vector3(-0.46 - 0.67 * k + 0.35 * c, 0, 0))
	_turn("arm_l", Vector3(-0.53 - 0.41 * stride - 0.79 * k + 1.04 * c, 0, -0.27 - 0.58 * c))
	_turn("fore_l", Vector3(-0.77 - 0.34 * sniff + 0.42 * c, 0, 0))
	_turn("claw", Vector3(0.35 * sniff + 0.33 * k, 0, 0))
	_turn("antenna", Vector3(-0.3 * w + 0.36 * c, 0, 0.19 * sniff))
	_turn("flag", Vector3(0.19 * breath + 0.49 * w, 0.39 * c - 0.3 * k, 0.13 * stride))
	_turn("cloak_r", Vector3(0.43 * w + 0.33 * c, 0, 0.18 + 0.21 * stride))
	_turn("cloak_l", Vector3(0.38 * w + 0.45 * c, 0, -0.18 + 0.21 * stride))
	_turn("tabard", Vector3(-0.25 * absf(stride) - 0.56 * c, 0, -0.12 * stride))
	_leg("leg_r", "knee_r", "foot_r", phase, w, lunge, c, k)
	_leg("leg_l", "knee_l", "foot_l", phase + PI, w, lunge, -c, k)
	var visor = _parts.get("visor")
	if visor != null:
		visor.scale = Vector3.ONE * (1.0 + 0.6 * k + 0.4 * c + 0.25 * minf(2.0, float(_frenzy)) + 0.8 * _flare)


func _turn(key: String, angles: Vector3) -> void:
	var joint: Node3D = _parts.get(key)
	if joint != null:
		joint.rotation = angles


func _leg(thigh: String, knee: String, foot: String, phase: float, walk: float, advance: float, step_in: float, wind: float) -> void:
	var leg: Node3D = _parts.get(thigh)
	if leg == null:
		return
	# The sole travels backwards at constant speed through stance.
	# On the return, fold the knee and tip the toes before planting.
	var u := fposmod(phase, TAU) / TAU
	var lift := sin(PI * minf(1.0, u * 2.0)) * walk
	var track := lerpf(-0.45, 0.45, smoothstep(0.0, 0.5, u)) if u < 0.5 else 0.45 - 1.8 * (u - 0.5)
	leg.position.z = advance
	leg.position.y = 0.92 - 0.12 * walk - 0.07 * wind - 0.05 * absf(step_in)
	# Solve the two links in the YZ plane from the model's actual knee
	# and ankle offsets. The resting ankle is 0.30 above the sole.
	var down := leg.position.y - 0.30 - 0.115 * lift
	var forward := track * walk - 0.06 * (1.0 - walk) + 0.29 * step_in * (1.0 - walk)
	var thigh_len := Vector2(0.32, 0.2).length()
	var shin_len := Vector2(0.3, 0.26).length()
	var cosine := (down * down + forward * forward - thigh_len * thigh_len - shin_len * shin_len) / (2.0 * thigh_len * shin_len)
	var rest := atan2(0.2, 0.32) + atan2(0.26, 0.3)
	var bend := clampf(acos(clampf(cosine, -1.0, 1.0)) - rest, -0.4, 0.9)
	var chain := Vector2(0.32, -0.2) + Vector2(0.3, 0.26).rotated(bend)
	var swing := atan2(-forward, down) - chain.angle()
	leg.rotation.x = swing
	_turn(knee, Vector3(bend, 0, 0))
	_turn(foot, Vector3(-swing - bend + 0.28 * lift, 0, 0))


func _on_strike() -> void:
	var world := _world()
	var arm_r = _parts.get("arm_r")
	if world == null or arm_r == null or not _rig.is_visible_in_tree():
		return
	var s: float = _rig.global_transform.basis.get_scale().x
	var fwd: Vector3 = _rig.global_transform.basis.z.normalized()
	NpcFx.muzzle(world, _rig.global_position + fwd * 0.6 * s + Vector3(0, 0.6 * s, 0), RaiderModel.EMBER, s * 0.5, false)


func _death_pose(e: float, p: float) -> void:
	# The hips and both legs are siblings. Lower all three together,
	# then let the shins trail back as the torso hits the ground.
	var kneel := smoothstep(0.0, 0.43, p)
	var fall := smoothstep(0.35, 0.88, p)
	var jolt := sin(PI * clampf((p - 0.83) / 0.17, 0.0, 1.0))
	var drop := 0.45 * kneel + 0.17 * fall
	_rig.bob_offset = Vector3(0, -drop + 0.035 * jolt, 0.27 * fall)
	_turn("body", Vector3(0.19 * kneel + 1.2 * fall, 0, 0))
	_turn("torso", Vector3(0.25 * (1.0 - fall), 0, 0))
	_turn("head", Vector3(-0.18 * kneel - 0.24 * fall, 0.42 * fall, 0))
	_turn("jaw", Vector3(0.29 * (1.0 - fall), 0, 0))
	_fold_leg("leg_r", "knee_r", "foot_r", drop, kneel, fall)
	_fold_leg("leg_l", "knee_l", "foot_l", drop, kneel, fall)
	_turn("arm_r", Vector3(-0.63 * kneel, 0, 0.22 + 1.32 * fall))
	_turn("arm_l", Vector3(-0.81 * kneel, 0, -0.25 - 1.28 * fall))
	_turn("fore_r", Vector3(-0.51 * (1.0 - fall), 0, 0))
	_turn("fore_l", Vector3(-0.67 * (1.0 - fall), 0, 0))
	_turn("cloak_l", Vector3(0.28 * e, 0, -0.35 * e))
	_turn("cloak_r", Vector3(0.33 * e, 0, 0.34 * e))
	_turn("tabard", Vector3(-1.15 * kneel, 0, 0))
	_turn("antenna", Vector3(-0.45 * e, 0, 0))
	_turn("flag", Vector3(-0.45 * fall, 0, 0.39 * jolt))
	_turn("claw", Vector3(0.14 * kneel, 0, 0))
	var visor = _parts.get("visor")
	if visor != null:
		visor.scale = Vector3.ONE * maxf(0.05, 1.0 - p)


func _fold_leg(thigh: String, knee: String, foot: String, drop: float, kneel: float, fall: float) -> void:
	var leg: Node3D = _parts.get(thigh)
	if leg == null:
		return
	leg.position.y = 0.92 - drop
	leg.position.z = 0.27 * fall
	leg.rotation.x = 0.28 * kneel + 1.03 * fall
	_turn(knee, Vector3(0.88 * kneel - 0.69 * fall, 0, 0))
	_turn(foot, Vector3(-0.24 * kneel, 0, 0))
