extends ChampionModel
## Coil, Fighter: a heavy brawler with oversized magnetic gauntlets wrapped in
## stacked cobalt coil rings, a live arc of force jumping between the fists,
## and scrap stuck to the armor. Punches alternate fists; an item or spell
## cast claps the gauntlets together and the arc blazes. Each ability has
## its own pose:
##   Q Magnet Spin: arms flung wide, one full whirl.
##   W Polar Slam: both gauntlets hoisted overhead and driven into the floor.
##   E Charged Fist: the right fist chambered back at the hip while the left
##                   gauntlet sweeps over it, its coil rings spinning up.
##   R Magnetic Collapse: curls in tight with the arms crossed, then bursts
##                        open into a wide X up on its toes, arc blazing.
## on_attack flips the side at contact, so load the opposite fist beforehand.
func _box() -> void:
	var hit := ease01(attack_kick * 1.55)
	var follow := sin(PI * attack_kick)
	var load_up := windup_blend * (1.0 - ease01(attack_kick * 3.0))
	var side := 1.0 if _strike_variant() else -1.0
	var striking := arm_l if _strike_variant() else arm_r
	var chamber := arm_r if _strike_variant() else arm_l
	_arm(chamber, Vector3(0.18, 0, -0.57 * side), load_up)
	_arm(striking, Vector3(-1.29, 0, 0.11 * side), load_up)
	_arm(striking, Vector3(-1.78 + 0.26 * follow, 0, -0.34 * side), hit)
	_arm(chamber, Vector3(-0.29, 0, -0.62 * side), hit)
	torso.rotation.y -= side * (0.42 * load_up + 0.56 * hit)
	torso.rotation.x += 0.29 * hit - 0.13 * load_up
	head.rotation.y += side * (0.35 * hit + 0.3 * load_up)
	hips.position.z += 0.13 * hit - 0.055 * load_up


func _loose_parts() -> void:
	var walk := minf(stride_scale, 1.0)
	var t := cast_t()
	var snap := sin(TAU * (1.0 - attack_kick)) * attack_kick
	var wave := sin(TAU * t) * cast_pulse
	var flare := ease01(t / 0.2) * cast_env()
	var spin := flare if cast_key == "Q" else 0.0
	_flap.rotation = Vector3(0.32 * walk + 0.16 * sin(2.0 * gait_phase - 0.9) * walk
			+ 0.52 * spin + 0.36 * snap + 0.38 * wave, -0.69 * spin, 0)
	_chain.rotation = Vector3(0.44 * sin(gait_phase - 0.94) * walk + 0.5 * snap,
			0.26 * wave, -0.66 * spin - 0.29 * wave)
	_tails.rotation = Vector3(-0.3 * sin(gait_phase - 0.6) * walk - 0.4 * flare,
			0.32 * snap, 0.68 * spin + 0.28 * wave)
	var orbit := TAU * ease01(t) if cast_pulse > 0.0 else 0.0
	var rattle := 0.12 * sin(2.0 * gait_phase) * walk + 0.38 * snap + 0.24 * wave
	_scrap_l.rotation = Vector3(rattle, orbit, -rattle)
	_scrap_r.rotation = Vector3(-rattle, -orbit, rattle)


## Fit the bolt in model space, including the fist offsets as the wrists turn.
func _fit_bolt() -> void:
	if not is_inside_tree():
		return
	var center := Vector3(0, -0.1, 0.02)
	var left := to_local(hand_l.to_global(center))
	var right := to_local(hand_r.to_global(center))
	var span := left - right
	if span.length_squared() < 0.0001:
		_arc.visible = false
		return
	var axis := span.normalized()
	var ref := Vector3.UP if absf(axis.y) < 0.98 else Vector3.FORWARD
	var normal := axis.cross(ref).normalized()
	var thickness := 1.0 + sin(time * 50.0) * 0.5
	_arc.transform = Transform3D(Basis(span, normal.cross(axis) * thickness, normal), (left + right) * 0.5)


## Death: the arc sputters out and the coil rings slide off the gauntlets.

## Leg width passed to humanoid(); _leg_reach() sizes the foot block from it.
const FOOT_LEG_W := 0.18

var _arc: MeshInstance3D
var _arc_mat: StandardMaterial3D
var _coil_mat: StandardMaterial3D
var _punch_left := false
## The coil rings on each gauntlet, three per hand (left first).
var _rings: Array[MeshInstance3D] = []
## Loose things on the sculpted body, each on its own pivot so a pose can
## swing it: the patched cloth flap behind the hips, the sash ends over the
## left thigh, the dock chain with its catch on the right hip, and the scrap
## stuck round each gauntlet's cuff.
var _flap: Node3D
var _tails: Node3D
var _chain: Node3D
var _scrap_l: Node3D
var _scrap_r: Node3D


func _build() -> void:
	acts_entrance = true
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "crumple"
	death_side = -1.0
	humanoid({"hip": 0.88, "hip_w": 0.16, "leg_w": 0.18, "torso_w": 0.6, "torso_h": 0.55, "torso_d": 0.36, "head_r": 0.14, "arm_w": 0.15, "arm_len": 0.5})
	# Two-tone livery in the own palette's second paint (ArtDirection.OWN).
	livery(["chest", "thighs", "shins"])
	lean = 0.22
	# A brawler: steady boxer's breathing, shoulders rolling hard against
	# the hips as he stalks in, head nodding with each step, bouncing on his
	# toes between fights. Punches lean in; spells set his feet wide.
	motion_style({
		"breath_rate": 2.0, "breath": 1.4, "sway_rate": 0.9, "sway": 1.4,
		"fidget": "bounce", "fidget_every": 8.5, "fidget_len": 1.8,
		"bounce": 0.6, "hip_roll": 0.4, "swagger": 1.6, "nod": 0.4, "crouch": 0.15, "tilt": 0.2,
		"atk_lean": 0.7, "atk_twist": 0.5, "atk_follow": 3.4,
		"cast_snap": 2.2, "cast_accent": "brace", "cast_amp": 1.4,
	})
	head.position += Vector3(0, -0.04, 0.04)
	part(box(0.18, 0.04, 0.05), mat_core, Vector3(0, 0.02, 0.12), Vector3.ZERO, Vector3.ONE, head)
	for s in [-1.0, 1.0]:
		part(box(0.26, 0.2, 0.4), mat_hull, Vector3(0.3 * s, 0.68, 0), Vector3(0, 0, -15 * s), Vector3.ONE, torso)
	part(box(0.62, 0.05, 0.37), mat_team, Vector3(0, 0.36, 0), Vector3.ZERO, Vector3.ONE, torso)
	# Scrap stuck to the armor.
	part(box(0.1, 0.06, 0.04), mat_trim, Vector3(0.12, 0.52, 0.19), Vector3(0, 0, 25), Vector3.ONE, torso)
	part(box(0.07, 0.09, 0.04), mat_trim, Vector3(-0.15, 0.42, 0.19), Vector3(0, 0, -15), Vector3.ONE, torso)
	_coil_mat = DarkRelay.glow_mat(tint, 1.4)
	for hand in [hand_l, hand_r]:
		part(box(0.3, 0.3, 0.32), mat_hull, Vector3(0, -0.1, 0.02), Vector3.ZERO, Vector3.ONE, hand)
		for i in 3:
			_rings.append(part(torus(0.12, 0.16, 12), _coil_mat, Vector3(0, 0.12 + i * 0.11, 0), Vector3.ZERO, Vector3(1, 0.6, 1), hand))
	_arc_mat = DarkRelay.glow_mat(tint.lerp(DarkRelay.SIGNAL, 0.5), 3.0)
	_arc = part(box(1.0, 0.03, 0.03), _arc_mat, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, self)
	_flap = pivot(Vector3(0, 0.12, -0.18), hips)
	_tails = pivot(Vector3(-0.01, 0.06, 0.17), leg_l)
	_chain = pivot(Vector3(-0.26, 0.08, 0.07), hips)
	_scrap_l = pivot(Vector3(0, 0.36, 0), hand_l)
	_scrap_r = pivot(Vector3(0, 0.36, 0), hand_r)


func _strike_variant() -> bool:
	return _punch_left != _preview_hit


func on_attack() -> void:
	super.on_attack()
	_punch_left = not _punch_left


func _pose(_delta: float) -> void:
	pose_humanoid()
	hand_r.rotation = Vector3.ZERO
	_arc.visible = true
	for i in _rings.size():
		_rings[i].position = Vector3(0, 0.12 + (i % 3) * 0.11, 0)
		_rings[i].scale = Vector3(1, 0.6, 1)
	# Fists held low and forward, ready.
	arm_l.rotation = Vector3(-0.7 - step * 0.2, 0, 0.25)
	arm_r.rotation = Vector3(-0.7 + step * 0.2, 0, -0.25)
	if time > 0.0 and not dying:
		var bob := flourish() * sin(TAU * 3.0 * flourish_t())
		var guard := 0.12 * sin(time * 2.0) * idle_weight() + 0.29 * bob
		arm_l.rotation.x -= guard + 0.22 * flourish()
		arm_r.rotation.x += guard - 0.22 * flourish()
		torso.rotation.z += 0.1 * bob - 0.065 * cos(gait_phase) * stride_scale
		head.rotation.y -= 0.18 * bob
		_box()
		_loose_parts()
	# Each spell has its own pose, played over the cast pulse (t runs 0 to 1).
	var t := 1.0 - cast_pulse
	var env := ease01(cast_pulse * 2.5)
	if cast_pulse > 0.0 and cast_key == "Q":
		# Magnet Spin: arms flung out wide, the body whirls one full turn,
		# fast at first and easing out, leaning into the spin.
		var open := ease01(t / 0.16) * env
		var spin := ease01(t / 0.78)
		hips.rotation.y += TAU * spin
		torso.rotation.y += 0.42 * sin(TAU * spin)
		_arm(arm_l, Vector3(-1.56 - 0.45 * sin(TAU * spin), 0, 1.26), open)
		_arm(arm_r, Vector3(-1.56 + 0.45 * sin(TAU * spin), 0, -1.26), open)
		torso.rotation.z += 0.26 * open
		torso.rotation.x -= 0.14 * open
	elif cast_pulse > 0.0 and cast_key == "W":
		# Short overhead lift, then both heavy cuffs drive down and rebound.
		var up := ease01(t / 0.09)
		var down := ease01((t - 0.09) / 0.11)
		var rebound := sin(PI * clampf((t - 0.2) / 0.46, 0.0, 1.0))
		var slam := down * env
		var arm_x := lerpf(-2.92, -0.97 - 0.33 * rebound, down)
		_arm(arm_l, Vector3(arm_x, 0, 0.26 - 0.46 * down), up * env)
		_arm(arm_r, Vector3(arm_x, 0, -0.26 + 0.46 * down), up * env)
		torso.rotation.x += (-0.21 * up + (1.16 - 0.24 * rebound) * down) * env
		head.rotation.x -= 0.38 * slam
		hips.position.y -= 0.23 * slam
		leg_l.rotation.z += 0.78 * slam
		leg_r.rotation.z -= 0.78 * slam
	elif cast_pulse > 0.0 and cast_key == "E":
		# Charged Fist: the right fist chambered back at the hip, the body
		# wound away from the target, while the left gauntlet sweeps over
		# it to charge it; the right coil rings spin up.
		var wind := ease01(t / 0.14)
		var sweep := ease01((t - 0.04) / 0.16)
		var charge := sin(PI * t)
		_arm(arm_r, Vector3(0.22 + 0.33 * charge, 0.0, -0.58), wind * env)
		# The sweep stays in front of the chest so the big gauntlet never
		# passes through the body.
		_arm(arm_l, Vector3(-1.28 - 0.46 * charge, 0.0, lerpf(0.2, -0.72, sweep)), wind * env)
		hand_r.rotation.y = TAU * 2.0 * ease01(t)
		torso.rotation.y += (0.45 + 0.33 * charge) * wind * env
		torso.rotation.x += 0.12 * wind * env
		leg_l.rotation.x -= 0.32 * wind * env
		leg_r.rotation.x += 0.3 * wind * env
		hips.position.y -= 0.06 * wind * env
	elif time > 0.0 and cast_pulse > 0.0 and cast_key == "R":
		# Gather the field between staggered cuffs. The chest opens first,
		# then both heavy fists sweep out level and carry past the shoulders.
		var secs := t * cast_len
		var gather := ease01(secs / 0.085) * env
		var release := ease01((secs - 0.075) / 0.21)
		var spread := ease01((secs - 0.095) / 0.205)
		var settle := ease01((secs - 0.3) / 0.16)
		var reach := lerpf(-0.35, 1.5 - 0.26 * settle, spread)
		var lift := -1.92 + 0.44 * settle
		_arm(arm_l, Vector3(lerpf(-1.31, lift, spread), 0, reach), gather)
		_arm(arm_r, Vector3(lerpf(-2.08, lift, spread), 0, -reach), gather)
		torso.rotation.x += (0.38 - 0.69 * release + 0.18 * settle) * gather
		head.rotation.x -= (0.18 - 0.32 * release) * gather
		var plant := (0.42 - 0.24 * release) * gather * idle_weight()
		leg_l.rotation.z += plant
		leg_r.rotation.z -= plant
		hips.position.y -= hip_height * (1.0 - cos(plant))
	else:
		var clap := ease01(cast_pulse * 1.5)
		arm_l.rotation.z -= clap * 0.45
		arm_r.rotation.z += clap * 0.45
		arm_l.rotation.x -= clap * 0.5
		arm_r.rotation.x -= clap * 0.5
	if cast_pulse > 0.0:
		_plant_feet()
	_arc_mat.emission_energy_multiplier = 1.5 + (6.0 * cast_pulse if cast_key == "R" else 0.0) + windup_blend * 2.0 + cast_pulse * 5.0 + absf(sin(time * 23.0)) * 1.5
	_coil_mat.emission_energy_multiplier = 1.2 + cast_pulse * 3.0
	# Bounce flourish: the coil rings jump on the gauntlets and the arc
	# crackles with every hop.
	var hop := pow(sin(TAU * 3.0 * flourish_t()), 2.0) * (motion.fidget_env(time) if motion != null else 0.0) * idle_weight() * (1.0 - minf(cast_pulse * 3.0, 1.0)) * (1.0 - windup_blend)
	for i in _rings.size():
		_rings[i].position.y += 0.025 * hop * (1.0 + i % 3)
	_arc_mat.emission_energy_multiplier += 2.5 * hop
	if time > 0.0:
		_fit_bolt()
		return
	# Keep the original export transform at time zero.
	if not is_inside_tree():
		return
	var a := hand_l.global_position
	var b := hand_r.global_position
	var mid := (a + b) * 0.5 + Vector3(0, -0.1, 0)
	_arc.global_position = mid
	var flat := b - a
	var span := flat.length()
	if span > 0.01:
		_arc.look_at_from_position(mid, b + Vector3(0, -0.1, 0), Vector3.UP)
		_arc.rotate_object_local(Vector3.UP, PI * 0.5)
	_arc.scale = Vector3(span, 1.0 + sin(time * 50.0) * 0.5, 1.0)


## Death: the arc sputters and goes out, and the coil rings slide down off
## the ends of the gauntlets, shrinking as they drop.
func _death_extra(d: float) -> void:
	# The shared crumple runs after _pose. Follow the final hands on every flash.
	var drop := ease01(d / 0.54)
	_flap.rotation = Vector3(0.85 * drop, 0, 0)
	_tails.rotation = Vector3(-0.45 * drop, 0, 0.21 * drop)
	_chain.rotation = Vector3(-0.55 * drop, 0, -0.28 * drop)
	_scrap_l.rotation = Vector3(0, 1.4 * drop, 0)
	_scrap_r.rotation = Vector3(0, -1.4 * drop, 0)
	var buckle := sin(PI * clampf(d / 0.55, 0.0, 1.0))
	arm_l.rotation.x -= 0.55 * buckle
	arm_r.rotation.z -= 0.46 * buckle
	torso.rotation.y = 0.22 * buckle
	_arc.visible = d < 0.2 or (d < 0.6 and fmod(d * 14.0, 1.0) < 0.4)
	if _arc.visible:
		_fit_bolt()
	for i in _rings.size():
		var k := i % 3
		var slide := ease01((d - 0.15 - 0.08 * k) / 0.4)
		_rings[i].position = Vector3(0, 0.12 + k * 0.11 - (0.45 + 0.1 * k) * slide, 0)
		_rings[i].scale = Vector3(1, 0.6, 1) * (1.0 - 0.5 * slide)


## Keeps both feet on or above the floor: the legs have no knees, so a
## crouch has to come from spreading them; this lifts the hips back up by
## however far the lowest straight leg would reach below the ground.
func _plant_feet() -> void:
	hips.position.y = maxf(hips.position.y, maxf(_leg_reach(leg_l), _leg_reach(leg_r)))


## The hip height that keeps this leg's whole foot block on or above the
## floor: every corner of it (toe, heel and both sides, from the humanoid()
## foot size), not just the ankle, so a leg swung forward or out never
## sinks its toe into the floor.
func _leg_reach(leg: Node3D) -> float:
	var b := leg.basis
	var lowest := 0.0
	for i in 4:
		var c := Vector3((0.525 if i & 1 else -0.525) * FOOT_LEG_W, -hip_height, (1.25 if i & 2 else -0.55) * FOOT_LEG_W)
		lowest = minf(lowest, (b * c).y)
	return -lowest - leg.position.y


func _entrance_pose(w: float) -> void:
	# Draw the magnets together, then prise them apart into a high guard.
	var pull := ease01((entrance_t - 0.17) / 0.37)
	var recoil := sin(PI * pull)
	var plant := 0.45 * w
	leg_l.rotation.z += plant
	leg_r.rotation.z -= plant
	hips.position.y -= hip_height * (1.0 - cos(plant))
	if w > 0.0:
		_plant_feet()
	torso.rotation += Vector3(0.26 - 0.37 * pull, 0.34 * pull, -0.12 * pull) * w
	head.rotation.y -= 0.32 * pull * w
	_arm(arm_l, Vector3(-1.44 + 1.18 * pull, 0, -0.36 + 0.94 * pull), w)
	_arm(arm_r, Vector3(-1.46 - 0.76 * pull - 0.18 * recoil, 0, 0.36 - 1.27 * pull), w)
	if w > 0.0 and _arc.visible:
		_fit_bolt()
