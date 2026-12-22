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
	var punch := -windup_blend * 0.3 - attack_kick * 0.9
	if _punch_left:
		arm_l.rotation.x += punch
	else:
		arm_r.rotation.x += punch
	# Each spell has its own pose, played over the cast pulse (t runs 0 to 1).
	var t := 1.0 - cast_pulse
	var env := ease01(cast_pulse * 2.5)
	if cast_pulse > 0.0 and cast_key == "Q":
		# Magnet Spin: arms flung out wide, the body whirls one full turn,
		# fast at first and easing out, leaning into the spin.
		hips.rotation.y += TAU * ease01(t * 1.6)
		arm_l.rotation = Vector3(-1.35 * env, 0, 1.25 * env)
		arm_r.rotation = Vector3(-1.35 * env, 0, -1.25 * env)
		torso.rotation.z += 0.18 * env
		torso.rotation.x -= 0.1 * env
	elif cast_pulse > 0.0 and cast_key == "W":
		# Polar Slam: both gauntlets hoisted overhead for the wind-up (the
		# first quarter second), then driven down into the floor with a
		# crouch, held while the shield settles.
		# The pulse lasts about 0.45 s, so t = 0.55 is the 0.25 s landing.
		var up := ease01(t * 2.2)
		var down := ease01((t - 0.5) * 7.0)
		var arm_x := lerpf(lerpf(0.0, -2.9, up), -0.9, down)
		arm_l.rotation = Vector3(arm_x * env - (1.0 - env) * 0.7, 0, 0.18)
		arm_r.rotation = Vector3(arm_x * env - (1.0 - env) * 0.7, 0, -0.18)
		torso.rotation.x += (lerpf(-0.25 * up, 0.55, down)) * env
		hips.position.y -= 0.16 * down * env
		leg_l.rotation.x -= 0.3 * down * env
		leg_r.rotation.x += 0.25 * down * env
	elif cast_pulse > 0.0 and cast_key == "E":
		# Charged Fist: the right fist chambered back at the hip, the body
		# wound away from the target, while the left gauntlet sweeps over
		# it to charge it; the right coil rings spin up.
		var wind := ease01(t / 0.07)
		var sweep := ease01((t - 0.03) / 0.1)
		_arm(arm_r, Vector3(0.55, 0.0, -0.8), wind * env)
		# The sweep stays in front of the chest so the big gauntlet never
		# passes through the body.
		_arm(arm_l, Vector3(lerpf(-1.3, -1.35, sweep), 0.0, lerpf(0.2, 0.0, sweep)), wind * env)
		hand_r.rotation.y = TAU * 2.0 * ease01(t / 0.6) * env
		torso.rotation.y += 0.5 * wind * env
		torso.rotation.x += 0.12 * wind * env
		leg_l.rotation.x -= 0.32 * wind * env
		leg_r.rotation.x += 0.3 * wind * env
		hips.position.y -= 0.06 * wind * env
	elif cast_pulse > 0.0 and cast_key == "R":
		# Magnetic Collapse: curls in tight with the forearms crossed over
		# the chest, then bursts open into a wide X, up on its toes with the
		# chest out and head back as the field throws everything out.
		var curl := ease01(t / 0.06) * (1.0 - ease01((t - 0.08) / 0.06))
		var burst := ease01((t - 0.08) / 0.08)
		var k := env
		# The curl crosses the forearms out in front of the chest, not
		# through it.
		_arm(arm_l, Vector3(lerpf(-1.75, -2.45, burst), 0.0, lerpf(-0.35, 1.15, burst)), maxf(curl, burst) * k)
		_arm(arm_r, Vector3(lerpf(-1.75, -2.45, burst), 0.0, lerpf(0.35, -1.15, burst)), maxf(curl, burst) * k)
		torso.rotation.x += (0.4 * curl - 0.32 * burst) * k
		head.rotation.x += (0.35 * curl - 0.45 * burst) * k
		hips.position.y += (0.07 * burst - 0.1 * curl) * k
		leg_l.rotation.z = 0.16 * burst * k
		leg_r.rotation.z = -0.16 * burst * k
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
	var hop := absf(sin(TAU * 3.0 * (motion.fidget_t(time) if motion != null else 0.0))) * (motion.fidget_env(time) if motion != null else 0.0) * idle_weight() * (1.0 - minf(cast_pulse * 3.0, 1.0)) * (1.0 - windup_blend)
	for i in _rings.size():
		_rings[i].position.y += 0.025 * hop * (1.0 + i % 3)
	_arc_mat.emission_energy_multiplier += 2.5 * hop
	# Stretch the arc between the fists.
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
	_arc.visible = d < 0.2 or (d < 0.6 and fmod(d * 14.0, 1.0) < 0.4)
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
