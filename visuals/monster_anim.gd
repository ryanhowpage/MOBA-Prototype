class_name MonsterAnim
extends Node
## Poses a jungle monster's model (NpcModels.jungle) from what its Monster is
## doing: a walk cycle while it moves, a wind-up while its attack winds up, a
## strike when the attack lands, and a collapse when it dies. Presentation
## only: it reads the unit, never changes it.
##
## Lives as a child of the model's Rig, named "MonsterAnim". The base class
## gives every monster a generic pose (it rears back on the wind-up, lunges on
## the strike and slumps over on death) using the "Body" pivot. A monster with
## its own moves subclasses it in its own file (visuals/raider_anim.gd) and
## overrides `_pose`, `_on_strike` and `_death_pose`; its model builder adds
## the subclass itself, and NpcModels.jungle adds the base one to any model
## that has none.
##
## On top of each creature's own poses, the base adds the beats every
## neutral shares (animation principles common to MOBA objectives, in our
## creatures' own style): an entrance when it spawns (ground creatures rise
## out of the floor, fliers drop in from above), a resting state while
## nobody fights it (settled low, slow breathing) that snaps awake when it
## takes damage, glinting repair motes while it heals after a reset, and a
## longer death for the big ones. These read only what a puppet also has
## (health, wind-up, movement), so online matches offline.
##
## Offline the wind-up comes from the unit and the strike from
## Monster._release_attack; online the wind-up comes from the snapshot's
## wind-up flag, the strike from the server's "attack" event and the death
## from its "monster_died" event (FxDirector.play), so both look the same.

## Seconds a strike takes to play out (lunge and recover).
const STRIKE_TIME := 0.32
## Seconds the death collapse takes before the wreck shrinks away.
const DEATH_TIME := 0.6
## Seconds the wreck takes to shrink away after the collapse.
const VANISH_TIME := 0.18

## The model id it was built for (CampData.model_id).
var model_id := ""

var _rig = null
var _parts := {}
var _walk := 0.0
var _wind := 0.0
var _strike := 0.0          ## 1 when a strike starts, down to 0.
var _dying := -1.0          ## Seconds into the death collapse, or -1.
var _t := randf() * 10.0
var _last_pos = null        ## Vector3 of the unit last frame, or null.
var _base_scale := Vector3.ONE
var _enter := -1.0          ## Seconds into the spawn entrance, or -1.
var _awake := 0.0           ## 0 resting, 1 fighting.
var _calm := 0.0            ## Seconds since it last looked busy.
var _last_hp := -1.0
var _mend_cd := 0.0
var _gait := 0.0            ## Walk cycle phase (radians), runs with speed.

## Seconds the entrance takes.
const ENTER_TIME := 0.9
const BIG_IDS := ["relay_beast", "salvage_hauler", "major", "sentinel"]
const FLIER_IDS := ["relay_beast", "salvage_hauler", "salvage_drone", "minor_b"]


func _init() -> void:
	name = "MonsterAnim"


func _ready() -> void:
	_rig = get_parent()
	_parts = _rig.parts if _rig != null and "parts" in _rig else {}
	if _rig != null and not _parts.has("body"):
		var b = _rig.get_node_or_null("Body")
		if b != null:
			_parts["body"] = b
	if _rig != null and not _parts.has("head"):
		var h = _rig.find_child("Head", true, false)
		if h != null:
			_parts["head"] = h
	set_process(Game.presentation)
	# The spawn's motes and flash come from the "monster_spawn" event
	# (NpcFx.spawn); here the model makes its entrance.
	var u = _rig.get_parent() if _rig != null else null
	if Game.presentation and u is Unit and u.alive:
		_enter = 0.0


## Seconds the death collapse takes for this creature (big ones go slower).
func death_time() -> float:
	return DEATH_TIME * (2.0 if model_id in BIG_IDS else 1.0)


## The MonsterAnim on monster `u`'s model, or null (no model on a headless server).
static func of(u) -> MonsterAnim:
	if u == null or not is_instance_valid(u):
		return null
	for ch in u.get_children():
		var a = ch.get_node_or_null("MonsterAnim")
		if a is MonsterAnim:
			return a
	return null


## The attack lands now: play the strike.
func strike() -> void:
	if _dying >= 0.0 or _rig == null:
		return
	_strike = 1.0
	_wind = 0.0
	_on_strike()


## Detaches the model from its dying unit into `world` and plays the
## collapse there, then frees it. The unit can be freed at once.
func die_in(world: Node) -> void:
	if _dying >= 0.0 or _rig == null or world == null:
		return
	var xf: Transform3D = _rig.global_transform
	if _rig.get_parent() != null:
		_rig.get_parent().remove_child(_rig)
	world.add_child(_rig)
	_rig.global_transform = xf
	_base_scale = _rig.scale
	_dying = 0.0
	_strike = 0.0
	_wind = 0.0
	for p in _rig.find_children("*", "CPUParticles3D", true, false):
		p.emitting = false
	set_process(true)


func _process(delta: float) -> void:
	if _rig == null:
		return
	_t += delta
	if _dying >= 0.0:
		_dying += delta
		var dt := death_time()
		var p := clampf(_dying / dt, 0.0, 1.0)
		_death_pose(1.0 - pow(1.0 - p, 3.0), p)
		if _dying >= dt:
			var q := clampf((_dying - dt) / VANISH_TIME, 0.0, 1.0)
			_rig.scale = _base_scale * maxf(0.01, 1.0 - q)
			if q >= 1.0:
				_rig.queue_free()
				set_process(false)
		return
	var u = _rig.get_parent()
	if not (u is Unit):
		return
	var pos: Vector3 = u.global_position
	var speed := 0.0
	if _last_pos != null and delta > 0.0:
		speed = Game.flat_dist(pos, _last_pos) / delta
	_last_pos = pos
	_walk = move_toward(_walk, clampf(speed / 2.5, 0.0, 1.0), delta * 5.0)
	_gait += delta * (1.2 + 8.0 * _walk)
	if u.is_winding_up() and u.alive:
		if _wind <= 0.0 and model_id in NpcFx.CAMP_IDS:
			_glint(u)
		_wind = move_toward(_wind, 1.0, delta / 0.2)
	else:
		_wind = move_toward(_wind, 0.0, delta / 0.12)
	_strike = maxf(0.0, _strike - delta / STRIKE_TIME)
	_pose(_strike_curve(), _wind, _walk)
	_beats(u, delta)


## The shared beats: entrance, rest/awake and mending (see the class doc).
## They move only the model's root, which no creature's own pose uses.
func _beats(u, delta: float) -> void:
	var hurt: bool = u.hp < u.max_hp - 0.5
	if hurt or _wind > 0.0 or _walk > 0.2:
		_calm = 0.0
	else:
		_calm += delta
	_awake = move_toward(_awake, 1.0 if _calm < 2.5 else 0.0, delta / (0.15 if _calm < 2.5 else 1.2))
	# Resting: settled a little lower, breathing slowly.
	var y := -(1.0 - _awake) * (0.08 + 0.03 * sin(_t * 1.6))
	if _enter >= 0.0:
		_enter += delta
		var e := clampf(_enter / ENTER_TIME, 0.0, 1.0)
		y += pow(1.0 - e, 3.0) * (4.0 if model_id in FLIER_IDS else -1.6)
		if e >= 1.0:
			_enter = -1.0
	_rig.position.y = y
	# Mending: healing back up after a reset glints with rising motes.
	_mend_cd -= delta
	if _last_hp >= 0.0 and u.hp > _last_hp + 0.01 and hurt and _mend_cd <= 0.0 and _wind <= 0.0:
		_mend_cd = 0.35
		var world = u.get_parent()
		if world != null:
			var root := Node3D.new()
			NpcFx._emit(root, {"pos": Vector3(0, 0.4, 0), "col": Color(DarkRelay.HEAL_TEXT, 0.85), "amount": 6, "life": 0.8,
				"ring": [0.5, 0.9], "dir": Vector3.UP, "spread": 8.0, "speed": 1.6, "size": 0.12, "tex": "spark", "once": true})
			NpcFx._drop(world, root, u.global_position, u.radius)
	_last_hp = u.hp


## 0 to 1 and back over a strike: a fast hit (first 30%), a slower recovery.
func _strike_curve() -> float:
	if _strike <= 0.0:
		return 0.0
	var p := 1.0 - _strike
	if p < 0.3:
		return smoothstep(0.0, 1.0, p / 0.3)
	return smoothstep(0.0, 1.0, 1.0 - (p - 0.3) / 0.7)


## Override: pose the model. `c` the strike (0..1..0), `k` the wind-up (0..1),
## `w` the walk (0..1). The classic camps each get their own attack: a clear
## anticipation pose while the attack winds up, then a fast strike with a
## squash on contact. Anything else rears back, then lunges forward.
func _pose(c: float, k: float, w: float) -> void:
	var body = _parts.get("body")
	var head = _parts.get("head")
	# The legs carry the walk now, so the body only dips a little per step.
	var step := absf(sin(_gait * 2.0)) * 0.015 * w
	var sway := sin(_gait) * 0.04 * w
	_limbs(c, k, w)
	match model_id:
		"minor_a":
			# Shardback: rears its front and pincers up, then snaps down and
			# forward, squashing flat as it hits.
			_rig.bob_offset = Vector3(0, 0.14 * k + step, -0.25 * k + 0.6 * c)
			if body != null:
				body.rotation = Vector3(-0.5 * k + 0.35 * c, 0.0, sway)
				body.scale = Vector3(1.0 + 0.1 * c, 1.0 - 0.15 * c, 1.0 + 0.1 * c)
		"minor_b":
			# Drift jelly: draws its bell in tall and thin, then flares wide
			# and pulses forward.
			_rig.bob_offset = Vector3(0, 0.2 * k, -0.15 * k + 0.5 * c)
			if body != null:
				body.scale = Vector3(1.0 - 0.18 * k + 0.28 * c, 1.0 + 0.22 * k - 0.2 * c, 1.0 - 0.18 * k + 0.28 * c)
		"minor_c":
			# Scrap hound: crouches low with its head pulled back, then
			# lunges and snaps its jaw forward.
			_rig.bob_offset = Vector3(0, -0.12 * k + step, -0.3 * k + 0.75 * c)
			if body != null:
				body.rotation = Vector3(0.18 * k - 0.2 * c, 0.0, sway)
			if head != null:
				head.rotation.x = -0.55 * k + 0.65 * c
		"major":
			# Hollow warden: rears up high on its back legs, then slams its
			# horns down in front of it.
			_rig.bob_offset = Vector3(0, 0.4 * k - 0.15 * c + step, -0.3 * k + 0.5 * c)
			if body != null:
				body.rotation = Vector3(-0.6 * k + 0.5 * c, 0.0, sway * 0.5)
			if head != null:
				head.rotation.x = -0.35 * k + 0.55 * c
		_:
			_rig.bob_offset = Vector3(0, 0.06 * k + step, -0.2 * k + 0.45 * c)
			if body != null:
				body.rotation = Vector3(-0.25 * k + 0.35 * c, 0.0, sway)


## How wide a biter's jaw (or pincer) is open: wide through the wind-up,
## still open as the lunge starts, then it snaps shut just before contact.
func _bite(k: float) -> float:
	var snap := 0.0
	if _strike > 0.0:
		snap = 1.0 - smoothstep(0.08, 0.24, 1.0 - _strike)
	return maxf(k, snap)


## The classic camps' limbs, jaws and pincers (parts from NpcModels): a
## gait while they move (legs swing in their real pattern, knees lift on
## the forward swing), a small weight shift at rest, and each one's own
## wind-up and strike. Parts a model doesn't have are skipped.
func _limbs(c: float, k: float, w: float) -> void:
	var b := _bite(k)
	var idle := 1.0 - w
	match model_id:
		"minor_a":
			# Shardback: alternating tripods scuttle; pincers open on the
			# wind-up and clack shut on the hit; legs brace wide to strike.
			for i in 3:
				for side in ["l", "r"]:
					var sg := 1.0 if side == "r" else -1.0
					var ph := _gait * 1.6 + (0.0 if (i % 2 == 0) == (side == "r") else PI)
					var leg = _parts.get("leg_%s%d" % [side, i])
					if leg != null:
						leg.rotation.y = sin(ph) * 0.45 * w + sin(_t * 1.3 + i) * 0.04 * idle
						leg.rotation.z = sg * (maxf(0.0, cos(ph)) * 0.35 * w + 0.15 * k - 0.1 * c)
					var knee = _parts.get("knee_%s%d" % [side, i])
					if knee != null:
						knee.rotation.z = sg * (maxf(0.0, cos(ph)) * 0.3 * w - 0.2 * k)
			for side in ["l", "r"]:
				var sg := 1.0 if side == "r" else -1.0
				var pincer = _parts.get("pincer_" + side)
				if pincer != null:
					pincer.rotation = Vector3(-0.5 * k + 0.4 * c, sg * (0.35 * k - 0.2 * c) + sin(_t * 2.0 + sg) * 0.05 * idle, 0.0)
				var finger = _parts.get("finger_" + side)
				if finger != null:
					finger.rotation.y = sg * 0.7 * b
		"minor_b":
			# Drift jelly: tendrils drift, trail behind as it moves, curl up
			# under the bell on the wind-up and lash out wide on the pulse.
			var n := 0
			while _parts.has("tendril%d" % n):
				n += 1
			for i in n:
				var a := TAU * i / n
				var root = _parts.get("tendril%d" % i)
				var tip = _parts.get("tip%d" % i)
				var wave := sin(_t * 2.2 + a)
				var trail := 0.55 * w
				var flare := 0.25 * wave * idle - 0.55 * k + 1.0 * c
				root.rotation = Vector3(trail * cos(a) + 0.15 * wave, -a, -trail * sin(a) + flare)
				if tip != null:
					tip.rotation = Vector3(0.3 * sin(_t * 2.2 + a + 1.0) + 0.3 * w, 0.0, -0.9 * k + 0.5 * c)
		"minor_c":
			# Scrap hound: a diagonal trot; crouches on bent legs to spring,
			# front legs reach out as it lunges; the jaw gapes and bites.
			for key in ["fl", "fr", "bl", "br"]:
				var front: bool = key[0] == "f"
				var ph := _gait * 1.4 + (0.0 if key in ["fl", "br"] else PI)
				var leg = _parts.get("leg_" + key)
				if leg != null:
					leg.rotation.x = -sin(ph) * 0.55 * w + (0.35 * k - 0.7 * c if front else -0.3 * k + 0.4 * c)
				var knee = _parts.get("knee_" + key)
				if knee != null:
					var lift := maxf(0.0, cos(ph)) * 0.6 * w
					knee.rotation.x = (lift if front else -lift) + (0.6 * k if front else -0.5 * k) + sin(_t * 1.1) * 0.03 * idle
			var jaw = _parts.get("jaw")
			if jaw != null:
				jaw.rotation.x = 0.75 * b + 0.06 * sin(_t * 3.0) * idle
		"major":
			# Hollow warden: a slow, heavy walk; rears onto its back legs
			# with the front ones pawing the air, then stamps them down;
			# its mandibles spread and scissor shut.
			for key in ["fl", "fr", "bl", "br"]:
				var front: bool = key[0] == "f"
				var ph := _gait + (0.0 if key in ["fl", "br"] else PI)
				var leg = _parts.get("leg_" + key)
				if leg != null:
					leg.rotation.x = -sin(ph) * 0.35 * w + (-0.9 * k - 0.2 * c if front else 0.5 * k - 0.3 * c)
				var knee = _parts.get("knee_" + key)
				if knee != null:
					knee.rotation.x = (maxf(0.0, cos(ph)) * 0.45 * w if front else -maxf(0.0, cos(ph)) * 0.45 * w) + (0.6 * k + 0.25 * k * sin(_t * 9.0) if front else 0.0)
			for side in ["l", "r"]:
				var m = _parts.get("mandible_" + side)
				if m != null:
					m.rotation.y = (1.0 if side == "r" else -1.0) * (0.6 * b - 0.25 * c)


## A glint at the eyes as a classic camp's attack starts winding up, so
## the hit can be read before it lands.
func _glint(u) -> void:
	var world = u.get_parent()
	if world == null:
		return
	var root := Node3D.new()
	NpcFx._emit(root, {"pos": Vector3(0, 1.1, 0.8), "col": DarkRelay.NEBULA.lightened(0.5), "amount": 1, "life": 0.2,
		"speed": 0.0, "size": 0.9, "grow_out": true, "once": true})
	var fwd := Vector3(sin(u.rotation.y), 0.0, cos(u.rotation.y))
	NpcFx._drop(world, root, u.global_position, u.radius)
	root.look_at(u.global_position + fwd, Vector3.UP, true)


## Override: a flash or pose kick when the strike starts.
func _on_strike() -> void:
	pass


## Override: pose the collapse. `e` eased progress, `p` linear (both 0..1).
## The base slumps onto its side.
func _death_pose(e: float, _p: float) -> void:
	_rig.bob_offset = Vector3(0, -0.5 * e, 0)
	var body = _parts.get("body")
	if body != null:
		body.rotation = Vector3(0.3 * e, 0.0, 1.1 * e)


## Where effects should go (the match world, not the unit, so they stay put).
func _world() -> Node:
	var world = _rig.get_parent() if _rig != null else null
	if world is Unit:
		world = world.get_parent()
	return world
