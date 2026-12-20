extends ChampionModel
## Oort, Warden: a Drifter ice-hauler from the cold edge of the system. A
## broad, heavy frame in a layered hauling parka with a thick frost collar,
## a domed helmet with a pale frosted visor and a crest of icicles, a tow-ring
## harness on her back hung with frozen chain, and one huge crystal gauntlet
## on the right hand that she throws shards from. Her three orbiting shards
## are not part of the body: OrbitBelt draws them, wherever they are lent.
##
## Each spell has its own hand-made pose:
##   Q Fling Shard: a low, crouched sidearm skip, the gauntlet whipped flat
##                  from behind her hip out at the target, mitt out for
##                  balance.
##   W Lend Belt: both hands cupped and offered out low in front, a small
##                bow, the collar spinning up as the shards go.
##   E Glide: a skater's push-off, crouched, one leg pushed out wide to the
##            side, gauntlet swinging across, mitt back.
##   R Heliopause: a split stance, chest arched back, arms thrown out wide and
##                 level, palms up, the tow-ring on her back swelling, collar whirling and the
##                 crest lifting.
## Her basic attack is a short flick of the gauntlet. Death: the collar spins
## down, the crest icicles snap off and drop and the chains swing loose.

var _gauntlet: Node3D
var _gauntlet_mat: StandardMaterial3D
var _visor_mat: StandardMaterial3D
var _collar: Node3D
var _ring: Node3D
var _crest: Array[Node3D] = []
var _chains: Array[Node3D] = []


func _build() -> void:
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "crumple"
	humanoid({"hip": 0.92, "hip_w": 0.17, "leg_w": 0.19, "torso_w": 0.58, "torso_h": 0.56, "torso_d": 0.36, "head_r": 0.0, "arm_w": 0.15, "arm_len": 0.6})
	stride = 0.5
	arm_swing = 0.3
	lean = 0.1
	# A heavy hauler in a thick parka: slow, deep breaths, weight rolling from hip
	# to hip, a lumbering waddle, and she sinks into every cast like hauling a load.
	motion_style({
		"breath_rate": 1.3, "breath": 1.4, "sway_rate": 0.6, "sway": 1.3,
		"fidget": "shift", "fidget_every": 10.0, "fidget_len": 2.8,
		"bounce": 0.8, "hip_roll": 0.5, "swagger": 1.2, "nod": 0.3, "tilt": 0.6,
		"atk_lean": 0.4, "atk_twist": 0.8, "atk_recoil": 0.2, "atk_follow": 2.6,
		"cast_snap": 1.9, "cast_accent": "dip", "cast_amp": 1.3,
	})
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
	var ring_scale := 1.0
	head.rotation = Vector3.ZERO
	var t := cast_t()
	var w := cast_env()
	match cast_key if cast_pulse > 0.0 else "":
		"Q":
			# Fling Shard: a low, crouched sidearm skip; the gauntlet whips
			# flat from behind her hip out at the target, the mitt out wide.
			var whip := ease01(t / 0.1)
			hips.position.y -= (0.05 * w) * (1.0 - move_blend)
			torso.rotation.x += 0.25 * w
			torso.rotation.y += lerpf(0.7, -0.45, whip) * w
			_arm(arm_r, Vector3(-1.25, lerpf(-1.4, 0.15, whip), 0.0), w)
			_arm(arm_l, Vector3(-0.4, 0.0, 1.0), w)
			leg_r.rotation.x -= 0.4 * w
			leg_l.rotation.x += 0.3 * w
			head.rotation.y = -0.3 * whip * w
			glow += 4.0 * w * (1.0 - whip * 0.5)
		"W":
			# Lend Belt: both hands cupped and offered out low in front, a
			# small bow, the collar spinning up as the shards go.
			var offer := ease01(t / 0.1)
			_arm(arm_l, Vector3(-0.95, 0.0, -0.38), offer * w)
			_arm(arm_r, Vector3(-0.95, 0.0, 0.38), offer * w)
			torso.rotation.x += 0.25 * offer * w
			head.rotation.x = 0.25 * offer * w
			hips.position.y -= (0.04 * offer * w) * (1.0 - move_blend)
			collar_spin += 2.5 * w
			glow += 1.5 * w
		"E":
			# Glide: a skater's push-off, crouched, the left leg pushed out
			# wide to the side, the gauntlet swinging across her body and the
			# mitt thrown back.
			var push := ease01(t / 0.1)
			hips.position.y -= (0.05 * push * w) * (1.0 - move_blend)
			hips.position.x -= 0.06 * push * w
			torso.rotation.x += 0.45 * push * w
			torso.rotation.y += 0.3 * push * w
			leg_l.rotation.z = 0.55 * push * w
			leg_r.rotation.x = lerpf(leg_r.rotation.x, -0.35, push * w)
			_arm(arm_r, Vector3(-1.1, 0.0, 0.75), push * w)
			_arm(arm_l, Vector3(0.85, 0.0, 0.4), push * w)
			head.rotation.x = -0.35 * push * w
		"R":
			# Heliopause: a split stance, chest arched back and both arms
			# thrown out wide and level, palms up, pushing the edge of the
			# system outward; the tow-ring on her back swells, the collar
			# whirls and the crest lifts.
			var sink := ease01(t / 0.12)
			var grow := ease01(t / 0.6)
			hips.position.y -= (0.04 * sink * w) * (1.0 - move_blend)
			leg_l.rotation.x -= 0.32 * sink * w
			leg_r.rotation.x += 0.26 * sink * w
			torso.rotation.x -= 0.28 * sink * w
			_arm(arm_l, Vector3(-0.35, 0.0, 1.45), sink * w)
			_arm(arm_r, Vector3(-0.35, 0.0, -1.45), sink * w)
			head.rotation.x = -0.4 * sink * w
			collar_spin += 9.0 * w
			crest_lift = 0.08 * w
			ring_scale = 1.0 + (0.4 + 0.5 * grow) * sink * w
			visor += 3.0 * w
			glow += 2.0 * w
	_collar.rotation.y = collar_spin
	_collar.position.y = 0.72
	_ring.rotation.z = sin(time * 0.8) * 0.08 + cast_pulse * 0.6
	_ring.scale = Vector3.ONE * ring_scale
	for i in _crest.size():
		_crest[i].position.y = 0.16 + crest_lift * (1.0 + i * 0.3)
		_crest[i].rotation = Vector3.ZERO
	# Idle flourish: the frozen chains swing as she shifts her weight.
	var fw := _fw()
	for i in _chains.size():
		_chains[i].rotation.z = sin(time * 2.0 + i * 1.7) * 0.15 * (0.4 + move_blend) + 0.3 * sin(TAU * 2.0 * _ft() + i) * fw
	_gauntlet_mat.emission_energy_multiplier = glow
	_visor_mat.emission_energy_multiplier = visor
	if stunned:
		head.rotation.z = sin(time * 6.0) * 0.12
	else:
		head.rotation.z = 0.0


## The collar spins down and sags, the crest icicles snap off and drop and
## the chains swing loose (the glow fade dims the gauntlet).
func _death_extra(d: float) -> void:
	_collar.rotation.y += 3.0 * (1.0 - ease01(d))
	_collar.position.y = 0.72 - 0.06 * ease01(d / 0.6)
	for i in _crest.size():
		var fall := ease01((d - 0.1 * i) / 0.35)
		_crest[i].position.y = 0.16 - 0.35 * fall
		_crest[i].rotation.z = (0.8 + 0.3 * i) * fall * (1.0 if i % 2 == 0 else -1.0)
	for i in _chains.size():
		_chains[i].rotation.z = sin(d * 14.0 + i * 1.7) * 0.5 * (1.0 - d)


## Idle flourish weight (0 with no motion style, and while moving, winding
## up, attacking or casting, like the layer's own flourish) and how far
## through it the model is; for the bespoke touch in _pose().
func _fw() -> float:
	if motion == null:
		return 0.0
	var cast_w := cast_env() if cast_pulse > 0.0 else 0.0
	return motion.fidget_env(time) * idle_weight() * (1.0 - windup_blend) * (1.0 - cast_w) * (1.0 - attack_kick)


func _ft() -> float:
	return motion.fidget_t(time) if motion != null else 0.0
