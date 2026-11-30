extends ChampionModel
## Oort, Warden: a Drifter ice-hauler from the cold edge of the system. A
## broad, heavy frame in a layered hauling parka with a thick frost collar,
## a domed helmet with a pale frosted visor and a crest of icicles, a tow-ring
## harness on her back hung with frozen chain, and one huge crystal gauntlet
## on the right hand that she throws shards from. Her three orbiting shards
## are not part of the body: OrbitBelt draws them, wherever they are lent.
##
## Each spell has its own pose over the cast pulse: an overhand throw that
## flares the gauntlet (Q Fling Shard), an open-palmed sweep toward an ally
## (W Lend Belt), a low skating glide with both arms swept back (E Glide), and
## both arms raised wide while the collar ring spins up (R Heliopause). Her
## basic attack is a short flick of the gauntlet.

var _gauntlet: Node3D
var _gauntlet_mat: StandardMaterial3D
var _visor_mat: StandardMaterial3D
var _collar: Node3D
var _ring: Node3D
var _crest: Array[Node3D] = []
var _chains: Array[Node3D] = []


func _build() -> void:
	ability_anims = {"Q": "throw:r", "W": "sweep:l", "E": "lunge", "R": "raise"}
	death_style = "crumple"
	humanoid({"hip": 0.92, "hip_w": 0.17, "leg_w": 0.19, "torso_w": 0.58, "torso_h": 0.56, "torso_d": 0.36, "head_r": 0.0, "arm_w": 0.15, "arm_len": 0.6})
	stride = 0.5
	arm_swing = 0.3
	lean = 0.1
	var ice := glass_mat(Color(0.78, 0.93, 1.0), 0.6, 1.0)
	var frost := DarkRelay.hull_mat(Color(0.82, 0.88, 0.92))
	frost.roughness = 0.9
	# Parka: a longer skirt over the hips and quilted bands down the chest.
	part(box(0.62, 0.22, 0.4), mat_trim, Vector3(0, 0.06, 0), Vector3.ZERO, Vector3.ONE, torso)
	for i in 3:
		part(box(0.6, 0.03, 0.37), mat_trim, Vector3(0, 0.3 + i * 0.15, 0), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.6, 0.05, 0.38), mat_team, Vector3(0, 0.24, 0), Vector3.ZERO, Vector3.ONE, torso)
	# Toggle clasps.
	for i in 3:
		part(box(0.05, 0.03, 0.03), mat_tint, Vector3(0, 0.36 + i * 0.13, 0.19), Vector3.ZERO, Vector3.ONE, torso)
	# The frost collar: a thick ring of white fur-frost round the shoulders.
	_collar = pivot(Vector3(0, 0.72, 0), torso)
	part(torus(0.17, 0.33, 16), frost, Vector3.ZERO, Vector3.ZERO, Vector3(1, 1.3, 0.95), _collar)
	for i in 8:
		var ang := TAU * i / 8.0
		part(prism(0.06, 0.12, 0.05), ice, Vector3(cos(ang) * 0.29, -0.07, sin(ang) * 0.27), Vector3(180, -rad_to_deg(ang), 0), Vector3.ONE, _collar)
	# Helmet: a dome with a frosted visor and a crest of icicles.
	head = pivot(Vector3(0, 0.88, 0.02), torso)
	part(sphere(0.18, 14), mat_hull, Vector3.ZERO, Vector3.ZERO, Vector3(1, 1.05, 1.05), head)
	_visor_mat = DarkRelay.glow_mat(Color(0.75, 0.92, 1.0), 1.6)
	part(box(0.26, 0.09, 0.06), _visor_mat, Vector3(0, 0.0, 0.16), Vector3(-6, 0, 0), Vector3.ONE, head)
	for i in 4:
		var c := pivot(Vector3(0, 0.16, 0.06 - i * 0.07), head)
		part(prism(0.05, 0.16 + 0.05 * (i % 2), 0.05), ice, Vector3(0, 0.07, 0), Vector3(-10 - i * 8, 0, 0), Vector3.ONE, c)
		_crest.append(c)
	# Tow-ring harness on the back, hung with frozen chain links.
	_ring = pivot(Vector3(0, 0.5, -0.24), torso)
	part(torus(0.24, 0.29, 20), mat_tint, Vector3.ZERO, Vector3(90, 0, 0), Vector3.ONE, _ring)
	part(box(0.06, 0.06, 0.08), mat_trim, Vector3(0, 0, 0.06), Vector3.ZERO, Vector3.ONE, _ring)
	for s in [-1.0, 1.0]:
		var ch := pivot(Vector3(0.2 * s, -0.12, 0), _ring)
		for k in 3:
			part(torus(0.02, 0.04, 8), ice, Vector3(0, -k * 0.07, 0), Vector3(0, 0, 90 * (k % 2)), Vector3.ONE, ch)
		_chains.append(ch)
	# Shoulder ice and heavy boots.
	for s in [-1.0, 1.0]:
		part(prism(0.14, 0.2, 0.14), ice, Vector3(0.3 * s, 0.75, 0), Vector3(0, 0, -25 * s), Vector3.ONE, torso)
	for leg in [leg_l, leg_r]:
		part(box(0.23, 0.18, 0.3), frost, Vector3(0, -0.84, 0.03), Vector3.ZERO, Vector3.ONE, leg)
	# Left mitt, and the great crystal gauntlet on the right.
	part(sphere(0.1, 10), frost, Vector3(0, -0.04, 0), Vector3.ZERO, Vector3.ONE, hand_l)
	_gauntlet = pivot(Vector3(0, -0.02, 0), hand_r)
	_gauntlet_mat = glass_mat(Color(0.7, 0.9, 1.0), 0.75, 1.4)
	part(box(0.22, 0.2, 0.22), _gauntlet_mat, Vector3(0, -0.06, 0), Vector3(0, 30, 0), Vector3.ONE, _gauntlet)
	part(prism(0.1, 0.24, 0.1), _gauntlet_mat, Vector3(0.07, -0.2, 0.03), Vector3(180, 0, 15), Vector3.ONE, _gauntlet)
	part(prism(0.08, 0.2, 0.08), _gauntlet_mat, Vector3(-0.06, -0.19, -0.02), Vector3(180, 0, -12), Vector3.ONE, _gauntlet)
	part(sphere(0.05, 8), mat_core, Vector3(0, -0.07, 0.1), Vector3.ZERO, Vector3.ONE, _gauntlet)


func _pose(_delta: float) -> void:
	pose_humanoid()
	# Attack: a short flick of the gauntlet.
	arm_r.rotation.x -= windup_blend * 1.3 + attack_kick * 0.6
	arm_r.rotation.z -= windup_blend * 0.2
	var glow := 1.4 + windup_blend * 1.5 + attack_kick * 2.0
	var visor := 1.6 + sin(time * 1.3) * 0.25
	var collar_spin := time * 0.4
	var crest_lift := 0.0
	var t := 1.0 - cast_pulse
	var env := ease01(cast_pulse * 2.5)
	var key := cast_key if cast_pulse > 0.0 else ""
	match key:
		"Q":
			# Fling Shard: rear back, then an overhand throw across the body.
			var throw := ease01((t - 0.15) * 4.0)
			arm_r.rotation = Vector3(lerpf(-2.6, -0.6, throw) * env, 0, lerpf(-0.3, 0.4, throw) * env)
			torso.rotation.y += lerpf(0.45, -0.35, throw) * env
			torso.rotation.x += 0.12 * throw * env
			glow += 4.0 * env * (1.0 - throw * 0.6)
		"W":
			# Lend Belt: turn and sweep an open palm out toward the ally.
			var sweep := ease01(t * 3.0)
			arm_l.rotation = Vector3(-1.4 * env, 0, lerpf(0.2, 1.1, sweep) * env)
			arm_r.rotation = Vector3(-0.5 * env, 0, -0.3 * env)
			torso.rotation.y += lerpf(-0.2, 0.5, sweep) * env
			head.rotation.y = 0.4 * sweep * env
			collar_spin += 2.5 * env
		"E":
			# Glide: drop low and skate, both arms swept back.
			hips.position.y -= 0.16 * env
			torso.rotation.x += 0.4 * env
			arm_l.rotation = Vector3(0.9 * env, 0, 0.35 * env)
			arm_r.rotation = Vector3(0.9 * env, 0, -0.35 * env)
			leg_l.rotation.x = -0.5 * env
			leg_r.rotation.x = 0.55 * env
		"R":
			# Heliopause: both arms rise wide, head tips back, the collar ring
			# spins up and the crest blazes.
			var rise := ease01(t * 2.5)
			arm_l.rotation = Vector3(-0.3 * env, 0, lerpf(0.3, 2.3, rise) * env)
			arm_r.rotation = Vector3(-0.3 * env, 0, -lerpf(0.3, 2.3, rise) * env)
			torso.rotation.x -= 0.15 * env
			head.rotation.x = -0.35 * env
			collar_spin += 9.0 * env
			crest_lift = 0.08 * env
			visor += 3.0 * env
			glow += 2.0 * env
	if key != "W":
		head.rotation.y = 0.0
	if key != "R":
		head.rotation.x = 0.0
	_collar.rotation.y = collar_spin
	_ring.rotation.z = sin(time * 0.8) * 0.08 + cast_pulse * 0.6
	for i in _crest.size():
		_crest[i].position.y = 0.16 + crest_lift * (1.0 + i * 0.3)
	for i in _chains.size():
		_chains[i].rotation.z = sin(time * 2.0 + i * 1.7) * 0.15 * (0.4 + move_blend)
	_gauntlet_mat.emission_energy_multiplier = glow
	_visor_mat.emission_energy_multiplier = visor
	if stunned:
		head.rotation.z = sin(time * 6.0) * 0.12
	else:
		head.rotation.z = 0.0
