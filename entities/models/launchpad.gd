extends ChampionModel
## Launchpad, Engage (Star Command): an old launch platform that learned to
## walk. A square steel deck with yellow-and-black hazard edges and a glowing
## launch ring in the middle, standing on four hydraulic legs with wide foot
## pads. A lattice service tower rises at the back-left corner with a swing
## arm and a red beacon on top; the control cab with its lit window sits at
## the front-right corner, four countdown lamps run along the front edge and
## a flame-trench grate glows under the front lip.
## Idle: the exhaust vents breathe and the beacon blinks. Walk: a heavy
## diagonal trot (front-left with back-right). Attack: rears the front legs
## and stomps. Q Flame Trench pitches the deck forward and the trench roars;
## W Pad Down swings the tower arm out and lowers a pad; E Ignition squats and
## blasts the whole platform into a short hop; R Go for Launch lights the four
## countdown lamps one by one, then lifts off on a jet column.
## Death: the legs splay out, the deck slams down and every light dies.

const STEEL := Color(0.36, 0.3, 0.24)
const AMBER := Color(1.0, 0.82, 0.3)
const FLAME := Color(1.0, 0.5, 0.12)
const HAZARD := Color(0.95, 0.76, 0.1)
const BEACON := Color(1.0, 0.2, 0.15)
const HIP := 0.62
## Portrait framing (tools/champion_portraits): the whole deck, not a head crop.
var portrait_span := 2.3

var _deck: Node3D
## Legs in order front-left, front-right, back-left, back-right; the
## diagonals (0 with 3, 1 with 2) step together.
var _legs: Array[Node3D] = []
var _rods: Array[Node3D] = []
var _tower_arm: Node3D
var _pad: Node3D
var _ring_mat: StandardMaterial3D
var _trench_mat: StandardMaterial3D
var _vent_mat: StandardMaterial3D
var _beacon_mat: StandardMaterial3D
var _lamps: Array[StandardMaterial3D] = []
var _flames: Array[MeshInstance3D] = []
var _flame_mat: StandardMaterial3D
## Jet column under the deck on E and R.
var _jet: MeshInstance3D
var _jet_mat: StandardMaterial3D

const LEG_SPOTS := [Vector3(-0.62, 0, 0.52), Vector3(0.62, 0, 0.52), Vector3(-0.62, 0, -0.52), Vector3(0.62, 0, -0.52)]


func _build() -> void:
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "power_down"
	hip_height = HIP
	stride = 0.42
	step_scale = 1.35
	var steel := DarkRelay.hull_mat(STEEL)
	DarkRelay.add_rim(steel, team_color, 0.04, 2.0)
	mat_hull = steel
	mat_trim = DarkRelay.hull_mat(Color(0.1, 0.09, 0.08))
	var plate := DarkRelay.hull_mat(STEEL.darkened(0.35))
	var hazard := DarkRelay.hull_mat(HAZARD.darkened(0.15))
	_ring_mat = DarkRelay.glow_mat(AMBER, 1.6)
	_trench_mat = DarkRelay.glow_mat(FLAME, 1.0)
	_vent_mat = DarkRelay.glow_mat(FLAME, 0.8)
	_beacon_mat = DarkRelay.glow_mat(BEACON, 2.0)
	# Four hydraulic legs: a fat cylinder from the hip, a bright piston rod
	# below it and a wide foot pad.
	for i in 4:
		var leg := pivot(LEG_SPOTS[i] + Vector3(0, HIP, 0))
		part(sphere(0.11, 10), mat_trim, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, leg)
		part(cyl(0.085, 0.085, 0.34, 10), steel, Vector3(0, -0.19, 0), Vector3.ZERO, Vector3.ONE, leg)
		part(torus(0.08, 0.1, 12), mat_team, Vector3(0, -0.34, 0), Vector3.ZERO, Vector3.ONE, leg)
		var rod := pivot(Vector3(0, -0.34, 0), leg)
		part(cyl(0.04, 0.04, 0.24, 8), DarkRelay.hull_mat(Color(0.75, 0.75, 0.72)), Vector3(0, -0.12, 0), Vector3.ZERO, Vector3.ONE, rod)
		part(box(0.3, 0.05, 0.3), mat_trim, Vector3(0, -HIP + 0.34 + 0.025, 0), Vector3.ZERO, Vector3.ONE, rod)
		part(box(0.32, 0.015, 0.32), hazard, Vector3(0, -HIP + 0.34 + 0.055, 0), Vector3.ZERO, Vector3.ONE, rod)
		_legs.append(leg)
		_rods.append(rod)
	_deck = pivot(Vector3(0, HIP, 0))
	# The deck: a thick steel slab, a team band round its waist and hazard
	# stripes along the top edges.
	part(box(1.55, 0.2, 1.35), steel, Vector3(0, 0.04, 0), Vector3.ZERO, Vector3.ONE, _deck)
	part(box(1.58, 0.04, 1.38), mat_team, Vector3(0, -0.04, 0), Vector3.ZERO, Vector3.ONE, _deck)
	part(box(1.45, 0.03, 1.25), plate, Vector3(0, 0.155, 0), Vector3.ZERO, Vector3.ONE, _deck)
	for k in 9:
		var x := -0.68 + k * 0.17
		var m := hazard if k % 2 == 0 else mat_trim
		part(box(0.17, 0.035, 0.07), m, Vector3(x, 0.16, 0.64), Vector3.ZERO, Vector3.ONE, _deck)
		part(box(0.17, 0.035, 0.07), m, Vector3(-x, 0.16, -0.64), Vector3.ZERO, Vector3.ONE, _deck)
	# The launch ring and its blast plate in the middle of the deck.
	part(cyl(0.38, 0.38, 0.02, 24), mat_trim, Vector3(0, 0.175, 0.05), Vector3.ZERO, Vector3.ONE, _deck)
	part(torus(0.34, 0.4, 32), _ring_mat, Vector3(0, 0.18, 0.05), Vector3.ZERO, Vector3.ONE, _deck)
	for k in 4:
		part(box(0.05, 0.02, 0.5), _ring_mat, Vector3(0, 0.185, 0.05), Vector3(0, 45 * k, 0), Vector3(1, 1, 1), _deck)
	# Flame trench: a glowing grate under the front lip.
	for k in 6:
		part(box(0.16, 0.05, 0.04), _trench_mat, Vector3(-0.4 + k * 0.16, -0.02, 0.69), Vector3.ZERO, Vector3.ONE, _deck)
	# Exhaust vents under the deck corners, with flame tongues for the casts.
	_flame_mat = glass_mat(FLAME.lightened(0.2), 0.0, 2.2)
	for spot: Vector3 in [Vector3(-0.45, -0.07, 0.35), Vector3(0.45, -0.07, 0.35), Vector3(-0.45, -0.07, -0.35), Vector3(0.45, -0.07, -0.35)]:
		part(cyl(0.1, 0.13, 0.08, 10), mat_trim, spot, Vector3.ZERO, Vector3.ONE, _deck)
		part(cyl(0.08, 0.08, 0.01, 10), _vent_mat, spot + Vector3(0, -0.045, 0), Vector3.ZERO, Vector3.ONE, _deck)
		var fl := part(cyl(0.02, 0.08, 0.3, 8), _flame_mat, spot + Vector3(0, -0.22, 0), Vector3.ZERO, Vector3.ONE, _deck)
		fl.visible = false
		_flames.append(fl)
	# Countdown lamps along the front edge, left to right.
	for k in 4:
		var lm := DarkRelay.glow_mat(AMBER, 0.15)
		part(box(0.07, 0.06, 0.03), mat_trim, Vector3(-0.27 + k * 0.18, 0.06, 0.685), Vector3.ZERO, Vector3.ONE, _deck)
		part(sphere(0.03, 8), lm, Vector3(-0.27 + k * 0.18, 0.06, 0.7), Vector3.ZERO, Vector3.ONE, _deck)
		_lamps.append(lm)
	# Control cab at the front-right corner: the "head" the camera and stun
	# effects find, with a lit wraparound window.
	head = pivot(Vector3(0.56, 0.17, 0.46), _deck)
	part(box(0.3, 0.26, 0.26), steel, Vector3(0, 0.13, 0), Vector3.ZERO, Vector3.ONE, head)
	part(box(0.26, 0.08, 0.02), mat_core, Vector3(0, 0.17, 0.131), Vector3.ZERO, Vector3.ONE, head)
	part(box(0.02, 0.08, 0.2), mat_core, Vector3(0.151, 0.17, 0), Vector3.ZERO, Vector3.ONE, head)
	part(box(0.34, 0.03, 0.3), mat_trim, Vector3(0, 0.275, 0), Vector3.ZERO, Vector3.ONE, head)
	part(cyl(0.008, 0.008, 0.22, 4), mat_trim, Vector3(-0.1, 0.39, -0.08), Vector3.ZERO, Vector3.ONE, head)
	# Service tower at the back-left corner: four posts, cross braces, a red
	# beacon on top and a swing arm that reaches out over the pad.
	var tower := pivot(Vector3(-0.58, 0.17, -0.48), _deck)
	for px: float in [-0.07, 0.07]:
		for pz: float in [-0.07, 0.07]:
			part(box(0.03, 1.0, 0.03), hazard, Vector3(px, 0.5, pz), Vector3.ZERO, Vector3.ONE, tower)
	for k in 5:
		var y := 0.12 + k * 0.2
		part(box(0.17, 0.02, 0.02), mat_trim, Vector3(0, y, 0.07), Vector3(0, 0, 35 if k % 2 == 0 else -35), Vector3(1.15, 1, 1), tower)
		part(box(0.02, 0.02, 0.17), mat_trim, Vector3(0.07, y, 0), Vector3(35 if k % 2 == 0 else -35, 0, 0), Vector3(1, 1, 1.15), tower)
	part(box(0.2, 0.04, 0.2), steel, Vector3(0, 1.02, 0), Vector3.ZERO, Vector3.ONE, tower)
	part(sphere(0.05, 8), _beacon_mat, Vector3(0, 1.09, 0), Vector3.ZERO, Vector3.ONE, tower)
	_tower_arm = pivot(Vector3(0.07, 0.86, 0.07), tower)
	part(box(0.06, 0.06, 0.62), steel, Vector3(0, 0, 0.31), Vector3.ZERO, Vector3.ONE, _tower_arm)
	part(box(0.07, 0.015, 0.62), hazard, Vector3(0, 0.035, 0.31), Vector3.ZERO, Vector3.ONE, _tower_arm)
	# The pad it lowers on W hangs from the arm's tip on a cable.
	_pad = pivot(Vector3(0, -0.03, 0.6), _tower_arm)
	part(cyl(0.006, 0.006, 0.3, 4), mat_trim, Vector3(0, -0.15, 0), Vector3.ZERO, Vector3.ONE, _pad)
	part(cyl(0.12, 0.12, 0.03, 14), hazard, Vector3(0, -0.31, 0), Vector3.ZERO, Vector3.ONE, _pad)
	part(torus(0.09, 0.12, 14), _ring_mat, Vector3(0, -0.29, 0), Vector3.ZERO, Vector3.ONE, _pad)
	# Jet column (E hop and R liftoff), hidden until needed.
	_jet_mat = glass_mat(AMBER.lightened(0.3), 0.0, 2.0)
	_jet = part(cyl(0.55, 0.25, 1.0, 18), _jet_mat, Vector3(0, -0.6, 0), Vector3.ZERO, Vector3.ONE, _deck)
	_jet.visible = false


func on_revive() -> void:
	super.on_revive()
	_jet.visible = false
	for fl in _flames:
		fl.visible = false
	_beacon_mat.emission_energy_multiplier = 2.0


func _pose(_delta: float) -> void:
	var still := idle_weight()
	var hip := gait_hip()
	# Diagonal trot: front-left with back-right, front-right with back-left.
	var a := leg_pose(0.0)
	var b := leg_pose(PI)
	var poses := [a, b, b, a]
	for i in 4:
		var lp: Vector2 = poses[i]
		_legs[i].position = LEG_SPOTS[i] + Vector3(0, hip + lp.y * 0.07, 0)
		_legs[i].rotation = Vector3(lp.x, 0, 0)
		_rods[i].position.y = -0.34
	_deck.position = Vector3(0, hip + sin(time * 1.4) * 0.01 * still, 0)
	_deck.rotation = Vector3(0, 0, -cos(gait_phase) * 0.025 * minf(stride_scale, 1.0))
	head.rotation = Vector3.ZERO
	_tower_arm.rotation = Vector3(0, sin(time * 0.5) * 0.12 * still, 0)
	_pad.position.y = -0.03
	var ring := 1.6 + 0.3 * sin(time * 2.0) * still
	var trench := 1.0
	var vent := 0.6 + 0.35 * sin(time * 1.7) * still
	var beacon := 2.6 if fposmod(time, 1.2) < 0.25 else 0.3
	var flames := 0.0
	var jet := 0.0
	for lm in _lamps:
		lm.emission_energy_multiplier = 0.15
	# Attack: the front legs rear on the windup and stomp on the release.
	var rear := windup_blend * (1.0 - attack_kick)
	var stomp := sin(PI * attack_kick)
	for i in 2:
		_legs[i].position.y += 0.12 * rear
		_legs[i].rotation.x -= 0.35 * rear
	_deck.rotation.x -= 0.14 * rear - 0.08 * stomp
	_deck.position.y += 0.04 * rear - 0.04 * stomp
	vent += 0.8 * stomp
	# Abilities.
	if cast_pulse > 0.0 and not dying:
		var t := cast_t()
		var w := cast_env()
		match cast_key:
			"Q":
				# Flame Trench: the deck pitches forward and the trench roars.
				# The front legs fold so the whole deck tips its nose down at
				# the ground, the back legs push up, and it shudders as the
				# trench roars.
				var dip := ease01(t / 0.15)
				var roar := sin(time * 40.0) * 0.012 * dip
				_deck.rotation.x += 0.38 * dip * w
				_deck.position.y -= 0.1 * dip * w
				_deck.position.x += roar * w
				for i in 2:
					_legs[i].position.y -= 0.16 * dip * w
					_legs[i].rotation.x -= 0.35 * dip * w
					_rods[i].position.y += 0.1 * dip * w
				for i in [2, 3]:
					_legs[i].position.y += 0.06 * dip * w
					_rods[i].position.y -= 0.06 * dip * w
				trench += 4.0 * dip * w
				vent += 1.0 * w
			"W":
				# Pad Down: the tower arm swings out front and lowers its pad.
				var swing := ease01(t / 0.35)
				var drop := ease01((t - 0.3) / 0.3)
				_tower_arm.rotation.y = lerpf(_tower_arm.rotation.y, 0.9, swing * w)
				_pad.position.y = -0.03 - 0.25 * drop * w
				ring += 1.5 * drop * w
				# The deck leans toward the tower side to counter the load,
				# then the front-left leg lifts and stamps the pad down.
				var stamp := sin(PI * clampf((t - 0.35) / 0.3, 0.0, 1.0))
				_deck.rotation.z += 0.22 * swing * w
				_deck.rotation.x -= 0.12 * stamp * w
				_deck.position.y -= 0.05 * swing * w
				_legs[0].position.y += 0.22 * stamp * w
				_legs[0].rotation.x -= 0.5 * stamp * w
				_legs[0].rotation.z = -0.3 * stamp * w
			"E":
				# Ignition: squat on all four legs, then blast off into a hop.
				var squat := 1.0 - ease01((t - 0.15) / 0.1)
				var air := sin(PI * clampf((t - 0.2) / 0.75, 0.0, 1.0))
				_deck.position.y += -0.14 * squat * ease01(t / 0.12) * w + 0.6 * air
				for i in 4:
					_legs[i].position.y += -0.14 * squat * ease01(t / 0.12) * w + 0.6 * air
					_rods[i].position.y += 0.12 * air
				flames = maxf(flames, air)
				jet = maxf(jet, air * 0.8)
				vent += 2.5 * air
			"R":
				# Go for Launch: four lamps light one by one, then liftoff.
				for k in 4:
					_lamps[k].emission_energy_multiplier = 3.0 if t > 0.1 + k * 0.14 else 0.15
				var lift := ease01((t - 0.68) / 0.25)
				var squat := ease01(t / 0.25) * (1.0 - lift)
				var shake := sin(time * 60.0) * 0.03 * ease01((t - 0.3) / 0.35) * (1.0 - lift)
				# Squats low on all four legs through the countdown, legs
				# splayed and shaking, the tower swung in tight; then lifts off.
				_deck.position.x = shake
				_deck.position.y += (-0.18 * squat + 0.7 * lift) * w
				_tower_arm.rotation.y = lerpf(_tower_arm.rotation.y, -1.2, squat * w)
				for i in 4:
					var sx := -1.0 if i % 2 == 0 else 1.0
					var sz := 1.0 if i < 2 else -1.0
					_legs[i].position.y += (-0.18 * squat + 0.7 * lift) * w
					_legs[i].rotation.x = _legs[i].rotation.x * (1.0 - lift) + 0.3 * sz * squat * w
					_legs[i].rotation.z = -0.3 * sx * squat * w
					_rods[i].position.y += 0.1 * squat * w
				flames = maxf(flames, ease01((t - 0.4) / 0.25))
				jet = maxf(jet, lift)
				vent += 3.0 * ease01((t - 0.4) / 0.3)
				ring += 3.0 * lift
				beacon = 3.0 if fposmod(time, 0.3) < 0.15 else 0.4
	if stunned:
		head.rotation.z = sin(time * 6.0) * 0.08
		_deck.rotation.z += sin(time * 6.0) * 0.03
	# Flames and jet.
	for k in _flames.size():
		var fl := _flames[k]
		fl.visible = flames > 0.02 and not dying
		fl.scale = Vector3(1.0, (0.6 + 0.4 * sin(time * 30.0 + k)) * flames * 1.6 + 0.01, 1.0)
		fl.position.y = -0.07 - 0.045 - 0.15 * fl.scale.y
	_flame_mat.albedo_color.a = 0.75 * flames
	_jet.visible = jet > 0.02 and not dying
	_jet.scale = Vector3(1.0, 0.3 + 0.9 * jet, 1.0)
	_jet.position.y = -0.12 - 0.5 * _jet.scale.y
	_jet_mat.albedo_color.a = 0.45 * jet
	_ring_mat.emission_energy_multiplier = ring
	_trench_mat.emission_energy_multiplier = trench
	_vent_mat.emission_energy_multiplier = vent
	_beacon_mat.emission_energy_multiplier = beacon


## Death: the legs splay out, the deck slams to the ground and goes dark
## (no tip-over; a platform just drops).
func _death_extra(d: float) -> void:
	var splay := ease01(d / 0.4)
	rotation = Vector3(0.04 * splay, 0, 0.03 * splay * death_side)
	scale = Vector3.ONE
	position.y = -0.4 * splay
	for i in 4:
		var sx := -1.0 if i % 2 == 0 else 1.0
		var sz := 1.0 if i < 2 else -1.0
		_legs[i].rotation = Vector3(0.9 * splay * sz, 0, -0.9 * splay * sx)
	_jet.visible = false
	for fl in _flames:
		fl.visible = false
	var dark := 1.0 - ease01(d / 0.5)
	_ring_mat.emission_energy_multiplier = 1.6 * dark
	_trench_mat.emission_energy_multiplier = dark
	_vent_mat.emission_energy_multiplier = 0.6 * dark
	_beacon_mat.emission_energy_multiplier = 2.0 * dark
	for lm in _lamps:
		lm.emission_energy_multiplier = 0.15 * dark
