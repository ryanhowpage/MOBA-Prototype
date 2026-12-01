class_name SentinelAnim
extends MonsterAnim
## The Overclock Sentinel's moves (visuals/sentinel_model.gd). Walk: a heavy
## stomping gait, the torso rocking side to side. Wind-up: it rears back and
## hauls both fists overhead while its core and vents heat up. Strike: a
## double-fisted hammer blow with a step in and an amber flash at the fists.
## Overclock pulse (pulse()): it drives both fists into the deck, the core
## flares white-hot and the cooling rings spin up. Death: it overheats, the
## core flickers and dies, the knees fold and it slumps forward onto its
## fists, the rings dropping to the floor. Presentation only.

## Seconds the pulse slam takes to play out.
const PULSE_TIME := 0.7

var _pulse := 0.0           ## 1 when a pulse starts, down to 0.


func _init() -> void:
	super()
	model_id = "sentinel"


## The Sentinel's monster is starting an Overclock pulse.
func pulse() -> void:
	if _dying >= 0.0 or _rig == null:
		return
	_pulse = 1.0


## The SentinelAnim on monster `u`, or null.
static func of_sentinel(u) -> SentinelAnim:
	var a := MonsterAnim.of(u)
	return a as SentinelAnim


func _pose(c: float, k: float, w: float) -> void:
	var dt := get_process_delta_time()
	_pulse = maxf(0.0, _pulse - dt / PULSE_TIME)
	# The pulse: up fast (first 35%), slam, hold, recover.
	var pp := 1.0 - _pulse if _pulse > 0.0 else 0.0
	var lift := smoothstep(0.0, 0.35, pp) * (1.0 - smoothstep(0.35, 0.45, pp)) if _pulse > 0.0 else 0.0
	var slam := smoothstep(0.35, 0.45, pp) * (1.0 - smoothstep(0.7, 1.0, pp)) if _pulse > 0.0 else 0.0
	var raise := maxf(k, lift)
	var hit := maxf(c, slam)
	var stomp := sin(_t * 5.0) * w
	_rig.bob_offset = Vector3(0, absf(stomp) * 0.05 + 0.08 * raise - 0.18 * slam, -0.12 * raise + 0.3 * hit)
	var body = _parts.get("body")
	if body != null:
		body.rotation = Vector3(-0.22 * raise + 0.38 * hit, 0.0, stomp * 0.07)
	var head = _parts.get("head")
	if head != null:
		head.rotation.x = -0.15 * raise + 0.12 * hit
	for key in ["arm_l", "arm_r"]:
		var arm = _parts.get(key)
		if arm == null:
			continue
		var sgn := -1.0 if key == "arm_l" else 1.0
		# Walking: arms swing opposite each other. Wind-up: both overhead.
		# Strike: hammered down in front.
		arm.rotation = Vector3(stomp * 0.35 * sgn - 2.7 * raise - 1.1 * hit, 0.0, sgn * (0.25 * raise - 0.15 * hit))
	var heat := clampf(0.6 * k + 0.5 * c + 1.2 * lift + 1.6 * slam, 0.0, 2.0)
	var core = _parts.get("core")
	if core != null:
		core.scale = Vector3.ONE * (1.0 + 0.08 * sin(_t * 5.0) + 0.35 * heat)
	var rings = _parts.get("rings")
	if rings != null:
		rings.rotation.z += dt * (0.5 + 9.0 * heat)
		rings.scale = Vector3.ONE * (1.0 + 0.25 * slam)
	var vents = _parts.get("vents")
	if vents != null:
		vents.scale = Vector3(1.0, 1.0 + 0.3 * heat, 1.0)


func _on_strike() -> void:
	var world := _world()
	if world == null or not _rig.is_visible_in_tree():
		return
	var s: float = _rig.global_transform.basis.get_scale().x
	var fwd: Vector3 = _rig.global_transform.basis.z.normalized()
	NpcFx.muzzle(world, _rig.global_position + fwd * 0.9 * s + Vector3(0, 0.2 * s, 0), SentinelModel.OVERCLOCK, s * 0.6, true)


func _death_pose(e: float, p: float) -> void:
	# Overheat flicker (first 35%), then the knees fold and it slumps forward.
	var fold := clampf((p - 0.3) / 0.7, 0.0, 1.0)
	fold = 1.0 - pow(1.0 - fold, 3.0)
	var shake := sin(_t * 47.0) * 0.04 * (1.0 - fold)
	_rig.bob_offset = Vector3(shake, -0.55 * fold, 0.3 * fold)
	var body = _parts.get("body")
	if body != null:
		body.rotation = Vector3(0.75 * fold, 0.0, shake * 2.0 + 0.12 * e)
	var head = _parts.get("head")
	if head != null:
		head.rotation.x = 0.4 * fold
	for key in ["arm_l", "arm_r"]:
		var arm = _parts.get(key)
		if arm != null:
			var sgn := -1.0 if key == "arm_l" else 1.0
			arm.rotation = Vector3(-0.9 * fold, 0.0, sgn * 0.3 * fold)
	var core = _parts.get("core")
	if core != null:
		var flicker := 1.0 if p < 0.35 and sin(_t * 60.0) > 0.0 else maxf(0.05, 1.0 - p * 1.4)
		core.scale = Vector3.ONE * flicker
	var rings = _parts.get("rings")
	if rings != null:
		rings.position.y -= get_process_delta_time() * 1.4 * fold
		rings.rotation.x = 1.2 * fold
	var vents = _parts.get("vents")
	if vents != null:
		vents.scale = Vector3(1.0, maxf(0.2, 1.0 - 0.8 * p), 1.0)
