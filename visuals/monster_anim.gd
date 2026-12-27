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
var _unposed := false       ## Not posed last frame: nobody could see it.
## Posed out of sight too: for a _pose that remembers something of its own or
## sets how fast the rig's parts spin.
var _always := false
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
	_catch_up()
	_strike = 1.0
	_wind = 0.0
	_on_strike()


## Detaches the model from its dying unit into `world` and plays the
## collapse there, then frees it. The unit can be freed at once.
func die_in(world: Node) -> void:
	if _dying >= 0.0 or _rig == null or world == null:
		return
	_catch_up()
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
	var seen: bool = _always or _rig.is_visible_in_tree()
	if seen:
		_catch_up()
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
	_unposed = not seen
	if seen:
		_pose(_strike_curve(), _wind, _walk)
	_beats(u, delta)


## Poses the model as it stood last frame if nobody saw it then, for whatever
## goes on from there.
func _catch_up() -> void:
	if _unposed:
		_unposed = false
		_pose(_strike_curve(), _wind, _walk)
		_rig.place()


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
	if _last_hp >= 0.0 and u.hp > _last_hp + 0.01 and hurt and _mend_cd <= 0.0 and _wind <= 0.0 and u.is_visible_in_tree():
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
			# Lift the leading edge, twist into the pinch and compress.
			var tuck := k * (1.0 - c)
			_rig.bob_offset = Vector3(0.075 * sin(_gait * 1.6) * w, 0.18 * tuck + step + 0.04 * c, -0.21 * tuck + 0.56 * c)
			if body != null:
				body.rotation = Vector3(-0.34 * tuck + 0.18 * c, -0.14 * tuck + 0.12 * c, sway)
				body.scale = Vector3(1.0 + 0.07 * c, 1.0 - 0.12 * c, 1.0 + 0.06 * c)
		"minor_b":
			# The rim contracts before the bell rises. Bank into travel
			# without changing the phase when the jelly starts swimming.
			var beat := sin(_t * 3.6)
			var pulse := beat * (0.045 + 0.055 * w)
			var width := 1.0 - pulse - 0.18 * k + 0.28 * c
			_rig.bob_offset = Vector3(0.08 * sin(_t * 1.8) * w,
				0.09 * sin(_t * 3.6 - 0.82) + 0.23 * k - 0.08 * c, -0.16 * k + 0.52 * c)
			if body != null:
				body.rotation = Vector3(0.22 * w - 0.12 * k + 0.2 * c, 0, 0.075 * sin(_t * 1.8) * w)
				body.scale = Vector3(width, 1.0 + pulse * 1.3 + 0.22 * k - 0.2 * c, width)
		"minor_c":
			# Load the haunches, spring, and lower the muzzle into the bite.
			var load_up := k * (1.0 - c)
			var stride := 0.36 * sin(_gait * 1.4) * w
			var dip := 0.58 * (1.0 - cos(stride))
			_rig.bob_offset = Vector3(0.035 * sin(_gait * 1.4) * w,
				0.012 - dip - 0.13 * load_up + 0.05 * c, -0.27 * load_up + 0.73 * c)
			if body != null:
				body.rotation = Vector3(0.05 * load_up - 0.09 * c, 0.055 * sin(_gait * 1.4) * w, 0.0)
			if head != null:
				head.rotation.x = -0.42 * load_up + 0.39 * c + 0.055 * sin(_gait * 2.8) * w
		"major":
			# Rear over the hind feet, then let the front knees take the
			# slam. The lowest level pad sets the height, even mid-stride.
			var rear := k * (1.0 - c)
			var height := 1.0
			if body != null:
				body.rotation = Vector3(-0.65 * rear + 0.29 * c, 0.07 * sin(_gait) * w, 0)
				const FEET := ["fl", "fr", "bl", "br"]
				var low := 0.0
				for key in FEET:
					var leg = _parts.get("leg_" + key)
					var knee = _parts.get("knee_" + key)
					var foot = _parts.get("foot_" + key)
					if leg != null and knee != null and foot != null:
						var ankle: Vector3 = body.basis * (leg.transform * (knee.transform * foot.position))
						low = minf(low, ankle.y)
				if low < 0.0:
					height = 0.1 - low
				# Apply now too: the rig may have bobbed before this frame's slam.
				body.position.y = height
			_rig.bob_offset = Vector3(0.055 * sin(_gait) * w,
				height - 1.0 - 0.04 * sin(_rig._t * 1.4), -0.32 * rear + 0.55 * c)
			if head != null:
				head.rotation.x = -0.32 * rear + 0.26 * c + 0.055 * sin(_t * 1.4) * (1.0 - w)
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
			# Alternating tripods. A ripple lifts the three crystal plates
			# from front to back before they clap shut on the strike.
			const SIDES := ["l", "r"]
			for i in 3:
				var plate = _parts.get("plate_%d" % i)
				if plate != null:
					var open := smoothstep(0.12 * i, 0.68 + 0.12 * i, k)
					plate.rotation.x = (0.045 + 0.035 * sin(_t * 2.6 - 0.68 * i) + 0.4 * open) * (1.0 - c)
				for side in SIDES:
					var sg := 1.0 if side == "r" else -1.0
					var ph := _gait * 1.6 + (0.0 if (i % 2 == 0) == (side == "r") else PI)
					var lift := maxf(0.0, cos(ph)) * w
					var leg = _parts.get("leg_%s%d" % [side, i])
					if leg != null:
						leg.rotation.y = sin(ph) * 0.45 * w + sin(_t * 1.3 + i) * 0.04 * idle
						leg.rotation.z = sg * (0.32 * lift + 0.13 * k + 0.05 * c)
					var knee = _parts.get("knee_%s%d" % [side, i])
					if knee != null:
						knee.rotation.z = sg * (0.31 * lift - 0.2 * k)
			var tail = _parts.get("tail")
			if tail != null:
				tail.rotation.x = 0.13 + 0.08 * sin(_t * 2.6 - 1.4) + 0.35 * k - 0.18 * c
			for side in SIDES:
				var sg := 1.0 if side == "r" else -1.0
				var pincer = _parts.get("pincer_" + side)
				if pincer != null:
					pincer.rotation = Vector3(-0.52 * k + 0.19 * c, sg * (0.41 * k - 0.27 * c) + sin(_t * 2.0 + sg) * 0.065 * idle, 0.0)
				var finger = _parts.get("finger_" + side)
				if finger != null:
					finger.rotation.y = sg * 0.7 * b
				var feeler = _parts.get("antenna_" + side)
				if feeler != null:
					feeler.rotation.x = -0.21 - 0.16 * sin(_t * 3.8 + sg) - 0.34 * k + 0.41 * c
				var hook = _parts.get("mandible_" + side)
				if hook != null:
					hook.rotation.y = sg * (0.1 + 0.07 * sin(_t * 5.2) + 0.45 * b)
		"minor_b":
			var skirt = _parts.get("skirt")
			if skirt != null:
				var edge := 1.0 - 0.075 * sin(_t * 3.6 + 0.62) - 0.08 * k + 0.1 * c
				skirt.scale = Vector3(edge, 1.0 + 0.12 * sin(_t * 3.6), edge)
			for i in 3:
				var a := TAU * (i + 0.25) / 3.0
				var arm = _parts.get("arm%d" % i)
				var end = _parts.get("armtip%d" % i)
				var wave := _t * 3.6 - a * 0.23
				if arm != null:
					arm.rotation = Vector3(0.32 * w * cos(a), -a,
						0.17 + 0.14 * sin(wave) - 0.32 * w * sin(a) - 0.26 * k + 0.58 * c)
				if end != null:
					end.rotation = Vector3(0.14 * cos(wave - 0.92), 0, 0.29 * sin(wave - 0.92) - 0.45 * k + 0.34 * c)
			var n := 0
			while _parts.has("tendril%d" % n):
				n += 1
			for i in n:
				var a := TAU * i / n
				var root = _parts.get("tendril%d" % i)
				var tip = _parts.get("tip%d" % i)
				var wave := _t * 2.2 + a
				var trail := 0.48 * w
				var flare := 0.18 * sin(wave) - 0.45 * k + 0.94 * c
				root.rotation = Vector3(trail * cos(a) + 0.12 * sin(wave), -a, -trail * sin(a) + flare)
				if tip != null:
					tip.rotation = Vector3(0.32 * sin(wave - 0.8) + 0.26 * w * cos(a), 0.0, -0.84 * k + 0.5 * c - 0.28 * w * sin(a))
		"minor_c":
			# Opposite legs share a beat. Fold the knee on the return
			# stroke and undo both joint angles at the paw.
			var load_up := k * (1.0 - c)
			var pitch := 0.05 * load_up - 0.09 * c
			const PAWS := ["fl", "fr", "bl", "br"]
			for key in PAWS:
				var front: bool = key[0] == "f"
				var sign_k := 1.0 if front else -1.0
				var ph := _gait * 1.4 + (0.0 if key == "fl" or key == "br" else PI)
				var lift := maxf(0.0, cos(ph)) * w
				var fold := sign_k * (1.15 * lift + 1.28 * load_up + 0.2 * c)
				var swing := -0.36 * sin(ph) * w - 0.45 * fold - sign_k * 0.48 * c
				var leg = _parts.get("leg_" + key)
				var knee = _parts.get("knee_" + key)
				var paw = _parts.get("paw_" + key)
				if leg != null:
					leg.rotation.x = swing
				if knee != null:
					knee.rotation.x = fold
				if paw != null:
					paw.rotation.x = -pitch - swing - fold
			var jaw = _parts.get("jaw")
			if jaw != null:
				jaw.rotation.x = 0.82 * b + 0.055 * sin(_t * 3.0) * idle
			for i in 3:
				var fin = _parts.get("hackle%d" % i)
				if fin != null:
					fin.rotation.x = (0.52 - 0.07 * i) * load_up - 0.23 * c + 0.04 * sin(_t * 3.2 - i)
			const EARS := ["l", "r"]
			for side in EARS:
				var ear = _parts.get("ear_" + side)
				if ear != null:
					ear.rotation.x = -0.53 * load_up + 0.18 * c + 0.19 * pow(maxf(0.0, sin(_t * 3.1 + (0.0 if side == "l" else 0.6))), 8.0)
			var tip = _parts.get("tail_tip")
			if tip != null:
				tip.rotation = Vector3(-0.43 * load_up + 0.32 * c, 0.46 * sin(_t * 2.5 - 0.85), 0.0)
			var chain = _parts.get("chain")
			if chain != null:
				chain.rotation = Vector3(0.32 * sin(_gait * 2.8 - 0.9) * w - 0.38 * load_up + 0.74 * c, 0, 0.19 * sin(_gait - 0.7))
		"major":
			var rear := k * (1.0 - c)
			var pitch := -0.65 * rear + 0.29 * c
			const FEET := ["fl", "fr", "bl", "br"]
			for key in FEET:
				var front: bool = key[0] == "f"
				var ph := _gait + (0.0 if key == "fl" or key == "br" else PI)
				var lift := maxf(0.0, cos(ph)) * w
				var fold := (0.87 * lift + 0.72 * rear + 1.6 * c) if front else (-0.76 * lift - 0.34 * rear)
				var swing := -sin(ph) * 0.38 * w - 0.55 * fold + (-0.45 if front else 0.48) * rear - 0.28 * c
				var leg = _parts.get("leg_" + key)
				var knee = _parts.get("knee_" + key)
				var foot = _parts.get("foot_" + key)
				if leg != null:
					leg.rotation.x = swing
				if knee != null:
					knee.rotation.x = fold
				if foot != null:
					foot.rotation.x = -pitch - swing - fold
			const SIDES := ["l", "r"]
			for side in SIDES:
				var sg := 1.0 if side == "r" else -1.0
				var m = _parts.get("mandible_" + side)
				if m != null:
					m.rotation.y = sg * (0.6 * b - 0.25 * c)
				var shell = _parts.get("case_" + side)
				if shell != null:
					var flare := rear + 0.065 * (1.0 - rear) * (1.0 + sin(_t * 1.4))
					shell.rotation = Vector3(0.35, -0.75 * sg, -0.35 * sg) * flare
				var feeler = _parts.get("antenna_" + side)
				if feeler != null:
					feeler.rotation.x = -0.28 * rear + 0.47 * c + 0.14 * sin(_t * 2.1 + sg)
			var jaw = _parts.get("jaw")
			if jaw != null:
				jaw.rotation.x = 0.5 * b + 0.04 * (1.0 + sin(_t * 2.1))
			var chain = _parts.get("chain")
			if chain != null:
				chain.rotation = Vector3(0.27 * sin(_gait - 0.9) * w - 0.43 * rear + 0.68 * c, 0, -0.24 * rear)
			var tail = _parts.get("tail")
			if tail != null:
				tail.rotation.x = 0.12 * sin(_t * 1.4 - 0.8) + 0.37 * rear - 0.27 * c


## A glint at the eyes as a classic camp's attack starts winding up, so
## the hit can be read before it lands.
func _glint(u) -> void:
	if not u.is_visible_in_tree():
		return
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
	var body = _parts.get("body")
	match model_id:
		"major":
			# The horn dips, the rear sinks and the cases fall closed
			# a beat apart. Fold the legs out from under the shell.
			var drop := smoothstep(0.08, 0.74, _p)
			var dip := 0.18 * sin(PI * drop)
			_rig.bob_offset = Vector3(0, -0.32 * drop - 0.04 * sin(_rig._t * 1.4), 0.12 * e)
			if body != null:
				body.rotation = Vector3(dip, -0.12 * e, 0)
			var head = _parts.get("head")
			if head != null:
				head.rotation = Vector3(0.22 * drop, 0.14 * e, 0)
			const FEET := ["fl", "fr", "bl", "br"]
			for key in FEET:
				var bend := (1.0 if key[0] == "f" else -1.0) * drop
				var leg = _parts.get("leg_" + key)
				var knee = _parts.get("knee_" + key)
				var foot = _parts.get("foot_" + key)
				if leg != null:
					leg.rotation.x = -bend
				if knee != null:
					knee.rotation.x = 2.0 * bend
				if foot != null:
					foot.rotation.x = -dip - bend
			const SIDES := ["l", "r"]
			for side in SIDES:
				var sg := 1.0 if side == "r" else -1.0
				var shell = _parts.get("case_" + side)
				if shell != null:
					var close := smoothstep(0.32, 0.76 + 0.11 * sg, _p)
					shell.rotation = Vector3(0.35, -0.75 * sg, -0.35 * sg) * e * (1.0 - close)
				var feeler = _parts.get("antenna_" + side)
				if feeler != null:
					feeler.rotation.x = 0.45 * e
			var chain = _parts.get("chain")
			if chain != null:
				chain.rotation = Vector3(0.55 * sin(_p * 14.0) * (1.0 - _p), 0, 0)
			return
		"minor_b":
			# Lose buoyancy, then spread the strands as the bell flattens.
			var sink := smoothstep(0.04, 0.83, _p)
			var land := smoothstep(0.38, 0.93, _p)
			var spool := smoothstep(0.22, 0.78, _p)
			_rig.spin_boost = 1.0 - e
			_rig.bob_offset = Vector3(0, 0.1 * sin(PI * sink) - 1.14 * sink - 0.15 * sin(_rig._t * 1.6) * sink, 0)
			if body != null:
				body.rotation = Vector3(0.13 * sin(PI * sink), 0.18 * e, 0.08 * sin(PI * e))
				body.scale = Vector3(1.0 + 0.16 * land, 1.0 - 0.65 * land, 1.0 + 0.16 * land)
			var skirt = _parts.get("skirt")
			if skirt != null:
				skirt.scale = Vector3(1.0 + 0.09 * land, 1.0 - 0.32 * land, 1.0 + 0.09 * land)
			for i in 3:
				var arm = _parts.get("arm%d" % i)
				var end = _parts.get("armtip%d" % i)
				if arm != null:
					arm.rotation = Vector3(0, -TAU * (i + 0.25) / 3.0, 1.02 * spool)
				if end != null:
					end.rotation = Vector3(0, 0, 0.46 * land)
			var n := 0
			while _parts.has("tendril%d" % n):
				n += 1
			for i in n:
				var root = _parts.get("tendril%d" % i)
				var tip = _parts.get("tip%d" % i)
				root.rotation = Vector3(0, -TAU * i / n, 1.08 * spool)
				if tip != null:
					tip.rotation = Vector3(0.18 * sin(PI * land), 0, 0.42 * land)
			return
		"minor_a":
			# The legs buckle outwards. Keep the crystal bed upright.
			var fold := smoothstep(0.05, 0.84, _p)
			var kick := sin(PI * fold)
			_rig.bob_offset = Vector3(0, 0.08 * kick - 0.135 * fold - 0.03 * sin(_rig._t * 4.0), -0.08 * e)
			if body != null:
				body.scale = Vector3.ONE
				body.rotation = Vector3(0.06 * fold, -0.17 * e, 0.09 * kick)
			const SIDES := ["l", "r"]
			for i in 3:
				var plate = _parts.get("plate_%d" % i)
				if plate != null:
					plate.rotation.x = 0.42 * sin(PI * smoothstep(i * 0.08, 0.72 + i * 0.1, _p))
				for side in SIDES:
					var sg := 1.0 if side == "r" else -1.0
					var leg = _parts.get("leg_%s%d" % [side, i])
					var knee = _parts.get("knee_%s%d" % [side, i])
					if leg != null:
						leg.rotation = Vector3(0, sg * (i - 1) * 0.37 * fold, sg * 0.12 * fold)
					if knee != null:
						knee.rotation.z = sg * 0.25 * fold
			for side in SIDES:
				var sg := 1.0 if side == "r" else -1.0
				var pincer = _parts.get("pincer_" + side)
				var feeler = _parts.get("antenna_" + side)
				if pincer != null:
					pincer.rotation = Vector3(0.14 * fold, sg * 0.66 * e, sg * 0.15 * fold)
				if feeler != null:
					feeler.rotation.x = 0.44 * fold
			return
		"minor_c":
			# Forelegs give first. Fold the shins under the chest and
			# leave all four paws level as the hindquarters follow.
			var drop := smoothstep(0.0, 0.78, _p)
			var nod := sin(PI * drop)
			_rig.bob_offset = Vector3(0, -0.41 * drop - 0.04 * sin(_rig._t * 3.2), 0.16 * e)
			if body != null:
				body.rotation = Vector3(0.21 * nod, 0, 0)
			const PAWS := ["fl", "fr", "bl", "br"]
			for key in PAWS:
				var front: bool = key[0] == "f"
				var reach := smoothstep(0.0 if front else 0.18, 0.65 if front else 0.83, _p)
				var bend := (1.25 if front else -1.25) * reach
				var leg = _parts.get("leg_" + key)
				var knee = _parts.get("knee_" + key)
				var paw = _parts.get("paw_" + key)
				if leg != null:
					leg.rotation.x = -bend
				if knee != null:
					knee.rotation.x = 2.0 * bend
				if paw != null:
					paw.rotation.x = -bend - 0.21 * nod
			var head = _parts.get("head")
			if head != null:
				head.rotation = Vector3(0.48 * e, -0.23 * e, 0.17 * e)
			const REST := ["ear_l", "ear_r", "hackle0", "hackle1", "hackle2", "tail", "tail_tip", "chain", "jaw"]
			for key in REST:
				var part = _parts.get(key)
				if part != null:
					part.rotation = Vector3(0.22 * e if key == "jaw" else (-0.48 * e if key != "chain" else 1.2 * e), 0, 0)
			return
	_rig.bob_offset = Vector3(0, -0.5 * e, 0)
	if body != null:
		body.rotation = Vector3(0.3 * e, 0.0, 1.1 * e)


## Where effects should go (the match world, not the unit, so they stay put).
func _world() -> Node:
	var world = _rig.get_parent() if _rig != null else null
	if world is Unit:
		world = world.get_parent()
	return world
