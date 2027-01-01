class_name CreepAnim
extends Node
## Poses a lane creep's model (NpcModels.lane_creep) from what its minion is
## doing: a walk cycle while it moves, a wind-up while its attack winds up,
## a strike when the attack fires, and a short collapse when it dies.
## Presentation only: it reads the unit, never changes it.
##
## Lives as a child of the model's Rig and moves the parts the builder
## registered with Rig.pose_part. Offline the wind-up comes from the unit and
## the strike from Minion._release_attack; online the wind-up comes from the
## snapshot's wind-up flag and the strike from the server's "attack" event
## (FxDirector.play), so both look the same.
##
## Per kind:
## - melee (Bulwark): rears back and opens its blades, then lunges and
##   scissors the blades shut.
## - caster (Lancet): rises, its ring spins up and its lens swells, then it
##   kicks back with a flash at the lens.
## - cannon (Siege Crawler): squats and raises the barrel, then the barrel
##   recoils with a muzzle flash and a puff of smoke. Its legs step in
##   diagonal pairs while it walks.

## Seconds a strike takes to play out (lunge, recoil or kick and recover).
const STRIKE_TIME := 0.3
## Seconds the death collapse takes before the wreck shrinks away.
const DEATH_TIME := 0.55
## Seconds the wreck takes to shrink away after the collapse.
const VANISH_TIME := 0.15

## "melee", "caster" or "cannon" (Minion.kind).
var kind := "melee"
var team_color := Color.WHITE

var _rig = null
var _parts := {}
var _walk := 0.0
var _wind := 0.0
var _strike := 0.0          ## 1 when a strike starts, down to 0.
var _dying := -1.0          ## Seconds into the death collapse, or -1.
var _t := randf() * 10.0
var _last_pos = null        ## Vector3 of the unit last frame, or null.
var _base_scale := Vector3.ONE
var _missed := 0.0          ## Seconds it rested out of view (Offstage).
var _end: MinionDeath = null  ## How it dies, if not by the plain collapse.


func _ready() -> void:
	_rig = get_parent()
	_parts = _rig.parts if _rig != null and "parts" in _rig else {}
	set_process(Game.presentation)


## The CreepAnim on minion `u`'s model, or null (no model on a headless server).
static func of(u) -> CreepAnim:
	if u == null or not is_instance_valid(u):
		return null
	for ch in u.get_children():
		var a = ch.get_node_or_null("CreepAnim")
		if a is CreepAnim:
			return a
	return null


## The attack fires now: play the strike and its flash.
func strike() -> void:
	if _dying >= 0.0 or _rig == null:
		return
	_strike = 1.0
	_wind = 0.0
	# Flashes go in the match world, so they stay where they fired.
	var world = _rig.get_parent()
	if world is Unit:
		world = world.get_parent()
	if world == null or not _rig.is_visible_in_tree():
		return
	var s: float = _rig.global_transform.basis.get_scale().x
	match kind:
		"cannon":
			var m = _parts.get("muzzle")
			if m != null:
				NpcFx.muzzle(world, m.global_position, team_color, s, true)
		"caster":
			var e = _parts.get("eye")
			if e != null:
				NpcFx.muzzle(world, e.global_position, team_color, s * 0.6, false)


## Detaches the model from its dying unit into `world` and plays the
## collapse there, then frees it. The unit can be freed at once. `how` is what
## the killing hit was (MinionDeath.read).
func die_in(world: Node, how := {}) -> void:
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
	# The idle particles (thruster glow, sparks) die with it, and so does
	# its team ring (NpcLook.minion_ring).
	for p in _rig.find_children("*", "CPUParticles3D", true, false):
		p.emitting = false
	var ring = _rig.get_node_or_null("TeamRing")
	if ring != null:
		ring.visible = false
	_end = MinionDeath.begin(self, _rig, world, how)
	if _end != null:
		# Nothing bobs or spins on a wreck that is thrown or frozen stiff.
		_rig.set_process(_end.way == MinionDeath.BURNED and _end.fling == null)
	set_process(true)


## The model part posed under `key`, or null.
func part(key: String) -> Node3D:
	return _parts.get(key)


## It was stopped for `seconds` while its minion was parked (Minion._park).
func rested(seconds: float) -> void:
	_t += seconds
	_missed += seconds


func _process(delta: float) -> void:
	if _rig == null:
		return
	_t += delta
	if _dying >= 0.0:
		_tick_death(delta)
		return
	var u = _rig.get_parent()
	if not (u is Unit):
		return
	# Walk: how fast it actually moved (puppets glide between snapshots too).
	var pos: Vector3 = u.global_position
	if Offstage.away(pos) and Offstage.in_match(self) or Offstage.skips_turn(self):
		_missed += delta
		return
	delta += _missed
	_missed = 0.0
	var speed := 0.0
	if _last_pos != null and delta > 0.0:
		speed = Game.flat_dist(pos, _last_pos) / delta
	_last_pos = pos
	var walk_goal := clampf(speed / 2.5, 0.0, 1.0)
	_walk = move_toward(_walk, walk_goal, delta * 5.0)
	# Wind-up: builds while the attack winds up (a quarter of the attack
	# period), drops fast when it is canceled.
	if u.is_winding_up() and u.alive:
		_wind = move_toward(_wind, 1.0, delta / 0.2)
	else:
		_wind = move_toward(_wind, 0.0, delta / 0.12)
	_strike = maxf(0.0, _strike - delta / STRIKE_TIME)
	_pose(_strike_curve())


## 0 to 1 and back over a strike: a fast hit (first 30%), a slower recovery.
func _strike_curve() -> float:
	if _strike <= 0.0:
		return 0.0
	var p := 1.0 - _strike
	if kind == "melee" or kind == "caster":
		# Contact is on release. Keep the impulse through the first few frames.
		return 1.0 - smoothstep(0.16, 1.0, p)
	if kind == "cannon":
		# Hold the bore still until the shot clears, then hit the stops.
		var age := p * STRIKE_TIME
		return smoothstep(0.05, 0.105, age) * (1.0 - smoothstep(0.105, STRIKE_TIME, age))
	if p < 0.3:
		return smoothstep(0.0, 1.0, p / 0.3)
	return smoothstep(0.0, 1.0, 1.0 - (p - 0.3) / 0.7)


func _pose(c: float) -> void:
	var body = _parts.get("body")
	var w := _walk
	var k := _wind
	match kind:
		"melee":
			# Brace behind the shield, then drive through the target. The jaws
			# finish closing just after the shield makes contact.
			var brace := smoothstep(0.0, 1.0, k)
			var drive := c * smoothstep(0.0, 0.24, 1.0 - _strike)
			var sway := sin(_t * 5.6) * w
			var stomp := sway * sway
			var guard := sin(_t * 2.6) * (1.0 - w) * (1.0 - brace) * (1.0 - c)
			_rig.bob_offset = Vector3(0.12 * sway, -0.14 * brace + 0.08 * (c - drive) - 0.1 * stomp,
					-0.32 * brace + 0.56 * c + 0.18 * drive)
			if body != null:
				body.rotation = Vector3(0.21 * w + 0.055 * guard - 0.31 * brace + 0.25 * c + 0.12 * drive,
						0.12 * sway - 0.19 * brace + 0.12 * drive, -0.14 * sway)
			var open := 0.75 * brace - 0.19 * c - 0.38 * drive + 0.15 * guard + 0.22 * w
			var bl = _parts.get("blade_l")
			var br = _parts.get("blade_r")
			if br != null:
				br.rotation = Vector3(0.2 * sway - 0.14 * brace, open, 0)
			if bl != null:
				bl.rotation = Vector3(-0.2 * sway - 0.14 * brace, -open, 0)
		"caster":
			# Gather the charge at the lens. Let the expanding ring trail
			# the flash as the spindle kicks back and unwinds.
			var charge := smoothstep(0.0, 1.0, k)
			var recoil := c * smoothstep(0.0, 0.29, 1.0 - _strike)
			var bank := sin(_t * 3.8) * w
			var drift := sin(_t * 2.1) * (1.0 - w) * (1.0 - charge) * (1.0 - c)
			_rig.spin_boost = 1.0 + 0.8 * w + 6.5 * charge * charge + 7.0 * c
			_rig.bob_offset = Vector3(0.24 * bank + 0.08 * drift, 0.35 * charge + 0.36 * c - 0.3 * recoil,
					0.12 * charge - 0.48 * recoil)
			if body != null:
				body.rotation = Vector3(0.32 * w - 0.28 * (charge + c) + 0.62 * recoil,
						0.17 * drift + 0.13 * bank, -0.29 * bank - 0.1 * drift - 0.33 * (charge + c) + 0.63 * recoil)
			var eye = _parts.get("eye")
			if eye != null:
				eye.scale = Vector3.ONE * (1.0 + 0.74 * charge + c - 0.85 * recoil)
			var ring = _parts.get("ring")
			if ring != null:
				ring.scale = Vector3.ONE * (1.0 + 0.09 * drift + 0.28 * (charge + c) + 0.34 * recoil)
		"cannon":
			# Strike clears _wind on release. Keep the spade down and the
			# suspension loaded until the gun starts returning to battery.
			var brace := maxf(smoothstep(0.0, 1.0, k), smoothstep(0.0, 0.65, _strike))
			var stride := w * (1.0 - brace)
			var phase := _t * 18.0
			var sway := sin(phase)
			var heave := 0.022 * sin(_t * 5.0) * (1.0 - brace)
			_rig.bob_offset = Vector3(0, heave - 0.085 * brace + 0.035 * absf(sway) * stride, -0.065 * c)
			if body == null:
				return
			body.position = Vector3(0.0, 0.75, 0.0) + _rig.bob_offset
			body.rotation = Vector3(-0.055 * brace - 0.025 * c, 0.0, sway * 0.038 * stride)
			var turret = _parts.get("turret")
			if turret != null:
				turret.rotation.y = 0.21 * sin(_t * 1.65) * (1.0 - smoothstep(0.0, 0.8, brace)) * (1.0 - stride)
			var barrel = _parts.get("barrel")
			if barrel != null:
				barrel.rotation.x = -body.rotation.x - 0.15 * c - 0.09 * sin(PI * k)
				barrel.position.z = 0.1 - 0.4 * c
			var core = _parts.get("core")
			if core != null:
				core.scale = Vector3.ONE * (1.0 + 0.5 * maxf(k, smoothstep(0.62, 1.0, _strike)))
			var spade = _parts.get("spade")
			if spade != null:
				spade.rotation.x = -0.54 * smoothstep(0.0, 0.9, brace)
			# Each knee starts 0.86 above the claw tips. Aim the fixed length
			# thigh at that height and undo its turn at the shin, so all four
			# feet stay level even while the chassis sinks and rocks back.
			for i in 4:
				var front := i == 0 or i == 2
				var right := i == 0 or i == 3
				var leg: Node3D = _parts.get(("leg_rf" if front else "leg_rb") if right else ("leg_lf" if front else "leg_lb"))
				var knee: Node3D = _parts.get(("knee_rf" if front else "knee_rb") if right else ("knee_lf" if front else "knee_lb"))
				if leg == null or knee == null:
					continue
				var pair := 1.0 if i < 2 else -1.0
				var lift := maxf(0.0, cos(phase) * pair)
				var hip: Vector3 = body.transform * leg.position
				var rest := knee.position
				var y := 0.86 + 0.11 * lift * lift * stride - hip.y
				var z := leg.position.z + rest.z + 0.22 * sway * pair * stride - hip.z
				var length_sq := rest.length_squared()
				var limit := sqrt(maxf(0.0, length_sq - y * y - 0.01))
				z = clampf(z, -limit, limit)
				var x := signf(rest.x) * sqrt(maxf(0.0, length_sq - y * y - z * z))
				var thigh := Basis(Quaternion(rest.normalized(), Vector3(x, y, z).normalized()))
				leg.basis = body.basis.transposed() * thigh
				knee.basis = thigh.transposed()


func _tick_death(delta: float) -> void:
	_dying += delta
	if _end != null:
		if not _end.tick(delta):
			_end.finish()
			_end = null
			_rig.queue_free()
			set_process(false)
		return
	collapse(clampf(_dying / DEATH_TIME, 0.0, 1.0))
	if _dying >= DEATH_TIME:
		var q := clampf((_dying - DEATH_TIME) / VANISH_TIME, 0.0, 1.0)
		_rig.scale = _base_scale * maxf(0.01, 1.0 - q)
		if q >= 1.0:
			_rig.queue_free()
			set_process(false)


## The plain death at `p` (0 standing, 1 down): buckling where it stands.
func collapse(p: float) -> void:
	var body = _parts.get("body")
	match kind:
		"melee":
			# Pitch onto the shield, rock back once, then let the shears fall open.
			var fall := smoothstep(0.0, 0.46, p)
			var bounce := maxf(0.0, 1.0 - absf(p - 0.59) / 0.13)
			var spill := smoothstep(0.22, 0.83, p)
			_rig.bob_offset = Vector3(0, -0.47 * fall + 0.11 * bounce, 0.37 * fall)
			if body != null:
				body.rotation = Vector3(1.27 * fall - 0.24 * bounce, 0.12 * spill, 0.12 * spill)
			var bl = _parts.get("blade_l")
			var br = _parts.get("blade_r")
			if br != null:
				br.rotation = Vector3(-0.33 * fall, 1.12 * spill, 0)
			if bl != null:
				bl.rotation = Vector3(-0.33 * fall, -0.94 * spill, 0)
		"caster":
			# The lens goes dark first. Roll off the dying gyroscope and coast to a stop.
			var tip := smoothstep(0.06, 0.83, p)
			var drop := smoothstep(0.17, 0.76, p)
			_rig.spin_boost = 7.0 * (1.0 - smoothstep(0.0, 0.8, p))
			_rig.bob_offset = Vector3(-0.42 * tip, 0.13 * sin(PI * p) - 0.77 * drop, 0)
			if body != null:
				body.rotation = Vector3(0.35 * tip, -0.66 * tip, 1.55 * tip)
			var eye = _parts.get("eye")
			if eye != null:
				eye.scale = Vector3.ONE * (1.0 - 0.95 * smoothstep(0.0, 0.47, p))
			var ring = _parts.get("ring")
			if ring != null:
				ring.scale = Vector3.ONE * (1.0 + 0.29 * sin(PI * p) - 0.42 * tip)
		"cannon":
			# Front suspension breaks first. The turret and gun settle a beat
			# behind the chassis, with the spade folded clear of the deck.
			var slam := smoothstep(0.0, 0.53, p)
			var settle := smoothstep(0.28, 0.86, p)
			var bounce := sin(PI * smoothstep(0.5, 0.79, p))
			_rig.bob_offset = Vector3(0, -0.38 * slam + 0.056 * bounce, 0)
			if body != null:
				body.position = Vector3(0, 0.75, 0) + _rig.bob_offset
				body.rotation = Vector3(0.11 * slam - 0.07 * settle, 0, -0.056 * slam)
			var barrel = _parts.get("barrel")
			if barrel != null:
				barrel.rotation.x = 0.34 * settle - 0.09 * bounce
				barrel.position.z = 0.1 - 0.18 * slam
			var turret = _parts.get("turret")
			if turret != null:
				turret.rotation.y = -0.31 * settle
			var core = _parts.get("core")
			if core != null:
				core.scale = Vector3.ONE * (1.0 - 0.33 * settle)
			var spade = _parts.get("spade")
			if spade != null:
				spade.rotation.x = 0.66 * slam
			for i in 4:
				var front := i == 0 or i == 2
				var right := i == 0 or i == 3
				var leg: Node3D = _parts.get(("leg_rf" if front else "leg_rb") if right else ("leg_lf" if front else "leg_lb"))
				var knee: Node3D = _parts.get(("knee_rf" if front else "knee_rb") if right else ("knee_lf" if front else "knee_lb"))
				if leg == null or knee == null:
					continue
				var side := signf(leg.position.x)
				var fold := slam if leg.position.z > 0.0 else smoothstep(0.07, 0.54, p)
				leg.rotation = Vector3(0, 0, side * 0.24 * fold)
				knee.rotation = Vector3(0, 0, side * (0.71 * fold - 0.08 * bounce))
