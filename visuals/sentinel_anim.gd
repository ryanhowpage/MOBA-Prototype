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

var _pulse_start := 0.0
var _pulse := 0.0           ## 1 when a pulse starts, down to 0.


func _init() -> void:
	super()
	model_id = "sentinel"


## The Sentinel's monster is starting an Overclock pulse.
func pulse() -> void:
	if _dying >= 0.0 or _rig == null:
		return
	_pulse_start = _t
	_pulse = 1.0


## The SentinelAnim on monster `u`, or null.
static func of_sentinel(u) -> SentinelAnim:
	var a := MonsterAnim.of(u)
	return a as SentinelAnim


func _pose(c: float, k: float, w: float) -> void:
	# Use the same clock as MonsterAnim, including when previewed offscreen.
	_pulse = minf(_pulse, maxf(0.0, 1.0 - (_t - _pulse_start) / PULSE_TIME))
	var pp := 1.0 - _pulse
	var down := smoothstep(0.37, 0.5, pp)
	var lift := smoothstep(0.0, 0.32, pp) * (1.0 - down)
	var slam := down * (1.0 - smoothstep(0.67, 1.0, pp))
	var open := smoothstep(0.0, 0.23, pp) * (1.0 - smoothstep(0.76, 1.0, pp))
	# Keep the overhead pose through the first part of the downswing.
	var carry := (1.0 - c) if _strike > 0.7 else 0.0
	var raise := maxf(maxf(k, carry), lift)
	var hit := maxf(c, slam)
	var travel := w * (1.0 - maxf(raise, hit))
	var stomp := sin(_gait) * travel
	var load := absf(stomp)
	var idle := (1.0 - w) * (1.0 - maxf(raise, hit))
	var breath := 0.012 * (sin(_t * 2.2) - 1.0) * idle
	var sink := 0.047 * raise + 0.14 * hit + 0.054 * slam + 0.073 * load
	_rig.bob_offset = Vector3(0.024 * stomp, breath - sink, -0.09 * raise + 0.19 * hit)
	var body: Node3D = _parts.body
	body.position = Vector3(0.0, 1.05, 0.0) + _rig.bob_offset
	body.rotation = Vector3(-0.18 * raise + 0.39 * hit + 0.06 * load, 0.0, stomp * 0.07)
	_side(-1.0, raise, hit, open, stomp, slam, travel)
	_side(1.0, raise, hit, open, stomp, slam, travel)
	var head = _parts.get("head")
	if head != null:
		head.rotation.x = -0.15 * raise + 0.12 * hit + 0.075 * load
		head.rotation.y = 0.19 * sin(_t * 1.3) * idle
	var heat := clampf(0.6 * k + 0.5 * c + 1.2 * lift + 1.6 * slam, 0.0, 2.0)
	var core = _parts.get("core")
	if core != null:
		core.scale = Vector3.ONE * (1.0 + 0.08 * sin(_t * 5.0) + 0.35 * heat)
	var rings = _parts.get("rings")
	if rings != null:
		rings.rotation.z = _t * 0.5 + TAU * (smoothstep(0.03, 0.95, pp) - 1.0) + 0.55 * raise
		rings.scale = Vector3.ONE * (1.0 + 0.25 * slam)
	var vents = _parts.get("vents")
	if vents != null:
		vents.scale = Vector3(1.0, 1.0 + 0.3 * heat, 1.0)


## The guards open ahead of the arms. The furnace clears the core before
## the hot part of the pulse, then stays open through the impact.
func _side(sign_x: float, lift: float, hit: float, open: float, stomp: float, slam: float, travel: float) -> void:
	var right := sign_x > 0.0
	var arm: Node3D = _parts.arm_r if right else _parts.arm_l
	var fore: Node3D = _parts.fore_r if right else _parts.fore_l
	var plate: Node3D = _parts.pauldron_r if right else _parts.pauldron_l
	var door: Node3D = _parts.cage_r if right else _parts.cage_l
	plate.rotation.z = sign_x * (0.4 * smoothstep(0.0, 0.7, lift) + 0.08 * hit)
	door.rotation.y = sign_x * 1.66 * maxf(open, maxf(smoothstep(0.0, 0.56, lift) * 0.63, 0.58 * hit))
	arm.rotation = Vector3(stomp * 0.35 * sign_x - 2.47 * lift - 0.92 * hit + 0.17 * slam, 0.0, sign_x * (0.36 * lift - 0.11 * hit))
	fore.rotation.x = -0.42 * lift - 0.09 * hit - 0.24 * absf(stomp)
	# Solve in the pitch plane for a flat sole. The upper link has a
	# 2 cm forward offset at the knee. Take the body roll out of the hip.
	var leg: Node3D = _parts.leg_r if right else _parts.leg_l
	var knee: Node3D = _parts.knee_r if right else _parts.knee_l
	var foot: Node3D = _parts.foot_r if right else _parts.foot_l
	var body: Node3D = _parts.body
	var hip := body.transform * leg.position
	var swing := maxf(0.0, -cos(_gait) * sign_x) * travel
	var ankle_z := 0.02 + 0.18 * stomp * sign_x + (0.13 * hit if right else 0.0)
	var down := hip.y - (0.15 + 0.1 * swing)
	var ahead := ankle_z - hip.z
	var upper := knee.position.length()
	var lower := foot.position.length()
	var span := clampf(Vector2(down, ahead).length(), 0.03, upper + lower)
	var incline := atan2(-ahead, down)
	var thigh := incline - acos(clampf((span * span + upper * upper - lower * lower) / (2.0 * span * upper), -1.0, 1.0)) + atan2(knee.position.z, -knee.position.y)
	var shin := incline + acos(clampf((span * span + lower * lower - upper * upper) / (2.0 * span * lower), -1.0, 1.0))
	leg.basis = body.basis.inverse() * Basis(Vector3.RIGHT, thigh)
	knee.rotation.x = shin - thigh
	foot.rotation.x = -shin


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
	var shake := sin(p * 47.0) * 0.04 * (1.0 - fold)
	_rig.bob_offset = Vector3(shake, -0.55 * fold, 0.3 * fold)
	var body = _parts.get("body")
	if body != null:
		body.position = Vector3(0, 1.05, 0) + _rig.bob_offset
		body.rotation = Vector3(0.75 * fold, 0.0, shake * 2.0 + 0.12 * e)
	var head = _parts.get("head")
	if head != null:
		head.rotation = Vector3(0.4 * fold, 0.0, 0.0)
	_fold_side(-1.0, fold, p)
	_fold_side(1.0, fold, p)
	_rig.spin_boost = 1.0 - fold
	var core = _parts.get("core")
	if core != null:
		var flicker := 1.0 if p < 0.35 and sin(p * 60.0) > 0.0 else maxf(0.05, 1.0 - p * 1.4)
		core.scale = Vector3.ONE * flicker
	var rings = _parts.get("rings")
	if rings != null:
		var deck: Vector3 = body.transform.affine_inverse() * Vector3(0.0, 0.08, 0.87)
		rings.position = Vector3(0.0, 0.2, 0.3).lerp(deck, fold)
		rings.rotation = Vector3(0.82 * fold, 0.0, 1.3 * fold)
		rings.scale = Vector3.ONE
	var vents = _parts.get("vents")
	if vents != null:
		vents.scale = Vector3(1.0, maxf(0.2, 1.0 - 0.8 * p), 1.0)


func _fold_side(sign_x: float, fold: float, p: float) -> void:
	var right := sign_x > 0.0
	var arm: Node3D = _parts.arm_r if right else _parts.arm_l
	var fore: Node3D = _parts.fore_r if right else _parts.fore_l
	var plate: Node3D = _parts.pauldron_r if right else _parts.pauldron_l
	var door: Node3D = _parts.cage_r if right else _parts.cage_l
	var leg: Node3D = _parts.leg_r if right else _parts.leg_l
	var knee: Node3D = _parts.knee_r if right else _parts.knee_l
	var foot: Node3D = _parts.foot_r if right else _parts.foot_l
	arm.rotation = Vector3(-1.29 * fold, 0.0, sign_x * 0.39 * fold)
	fore.rotation.x = -0.29 * fold
	plate.rotation.z = sign_x * 0.32 * sin(PI * fold)
	door.rotation.y = sign_x * 1.4 * smoothstep(0.0, 0.19, p) * (1.0 - fold)
	leg.rotation = Vector3(-1.87 * fold, 0.0, 0.13 * sign_x * fold)
	knee.rotation.x = 2.17 * fold
	foot.rotation.x = -0.77 * fold
