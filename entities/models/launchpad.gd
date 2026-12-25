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
	step_scale = 1.55
	stride = 0.54
	foot_lift = 0.145
	motion_style({
		"breath_rate": 1.25, "breath": 0.2, "sway_rate": 0.64, "sway": 0.28,
		"fidget": "scan", "fidget_every": 11.6, "fidget_len": 1.6,
		"bounce": 0.1, "hip_roll": 0.15, "swagger": 0.75, "nod": -0.45,
		"atk_lean": 0.5, "atk_recoil": 0.45, "atk_follow": 2.35,
		"cast_snap": 2.1, "cast_accent": "recoil", "cast_amp": 0.5,
	})
	var steel := mat_hull  # paint and trim come from ArtDirection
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


## The upper ram aims at the head of the vertical piston. Express the lower
## assembly in deck space first so the sculpted foot never inherits a tilt.
func _jack(i: int, socket: Vector3, foot: Vector3) -> void:
	var pin := foot.lerp(Vector3(foot.x, socket.y, foot.z), 0.28 / HIP)
	var axis := (socket - pin) / 0.34
	var z := Vector3.RIGHT.cross(axis).normalized()
	var upper := Transform3D(Basis(axis.normalized().cross(z), axis, z), socket)
	_legs[i].transform = upper
	var piston := Basis.from_scale(Vector3(1, (socket.y - foot.y) / HIP, 1))
	_rods[i].transform = upper.affine_inverse() * Transform3D(piston, pin)


## Swing pad and cable as a single plumb line from the moving arm tip.
func _hoist(sway: float, drop: float) -> void:
	var frame: Transform3D = _deck.transform * _tower_arm.get_parent().transform * _tower_arm.transform
	var tip: Vector3 = frame * Vector3(0, -0.03, 0.6)
	var line := Basis(Vector3.BACK, sway * (1.0 - drop))
	line.y *= lerpf(1.0, tip.y / 0.325, drop)
	_pad.transform = Transform3D(frame.basis.inverse() * line, Vector3(0, -0.03, 0.6))


func _pose(_delta: float) -> void:
	motion_body = head
	var still := idle_weight()
	var sc := minf(stride_scale, 1.0)
	var ring := 1.6 + 0.3 * sin(time * 2.0) * still
	var trench := 1.0
	var vent := 0.6 + 0.35 * sin(time * 1.7) * still
	var beacon := 2.6 if fposmod(time, 1.2) < 0.25 else 0.3
	var flames := 0.0
	var jet := 0.0
	for lm in _lamps:
		lm.emission_energy_multiplier = 0.15
	head.rotation = Vector3.ZERO
	head.position = Vector3(0.56, 0.17, 0.46)
	# Pressure moves around the four corners. The crane sweeps past the cab
	# on its inspection, and the load trails the change of direction.
	var check := flourish()
	var scan := sin(TAU * flourish_t()) * check
	var sway := sin(time * 1.42)
	var rock := sin(gait_phase - 0.28) * sc
	var dip := (0.5 - 0.5 * cos(2.0 * gait_phase - 0.52)) * sc
	var pitch := (0.012 * sway - 0.04 * check) * still
	var roll := -0.035 * rock + 0.018 * cos(time * 1.42) * still
	var height := HIP + 0.012 * sin(time * 2.84) * still - 0.052 * dip
	var forward := 0.0
	var shimmy := 0.0
	var crane := (0.12 * sway + 0.84 * scan) * still - 0.115 * sin(gait_phase - 0.65) * sc
	var boom := 0.065 * sin(time * 1.42 - 0.6) * still
	var load_swing := 0.11 * sin(time * 1.42 - 1.1) * still + 0.19 * sin(gait_phase - 1.05) * sc - 0.22 * scan
	var drop := 0.0
	var air := 0.0
	var hang := 0.0
	var brace := 0.0
	var t := cast_t()
	var w := cast_env() if cast_pulse > 0.0 and not dying else 0.0
	# The back pair holds the load through the rear. At release the pads
	# plant ahead of the lip and the suspension takes a second, smaller dip.
	var kick := attack_kick
	# Cast weight starts at full strength. Give the whole stomp 0.16 seconds
	# to yield, even on short casts, and let the gait take over when moving.
	var stomp := (1.0 - ease01(t * cast_len / 0.16) * w) * (1.0 - move_blend)
	var wind := ease01(windup_blend) * (1.0 - ease01(kick / 0.32)) * stomp
	var hit := ease01(kick / 0.78) * stomp
	var recoil := sin((1.0 - kick) * 2.6 * PI) * hit
	var rear := ease01((wind - 0.08) / 0.92)
	pitch += -0.46 * rear + 0.14 * hit + 0.095 * recoil
	height += 0.23 * rear - 0.085 * hit - 0.065 * recoil
	forward += 0.19 * rear + 0.88 * hit
	crane -= 0.36 * rear + 0.58 * recoil
	boom += 0.20 * rear + 0.38 * recoil
	load_swing += 0.37 * rear - 0.52 * recoil
	vent += 0.8 * sin(PI * kick) * stomp
	if w > 0.0:
		match cast_key:
			"Q":
				var fire := ease01(t / 0.16) * w
				brace = 0.105 * fire
				pitch += (0.43 + 0.025 * sin(time * 43.0)) * fire
				height -= 0.11 * fire
				forward -= 0.075 * fire
				shimmy = sin(time * 40.0) * 0.015 * fire
				crane -= 0.54 * ease01(t / 0.27) * w
				load_swing += 0.18 * sin(t * 15.0) * w
				trench += 4.0 * fire
				vent += w
			"W":
				# Clear the left rail before paying out cable. Take the load
				# back up before the arm crosses the rail on the return.
				var out := ease01(t / 0.14) * (1.0 - ease01((t - 0.73) / 0.27))
				drop = ease01((t - 0.10) / 0.11) * (1.0 - ease01((t - 0.46) / 0.25))
				crane = lerpf(crane, -1.38, out)
				boom += 0.65 * drop
				roll += 0.115 * out - 0.045 * drop
				height -= 0.07 * out
				load_swing += 0.34 * sin(t * 15.0) * out
				ring += 1.5 * drop
			"E":
				var squat := ease01(t / 0.10) * (1.0 - ease01((t - 0.10) / 0.11))
				var land := ease01((t - 0.72) / 0.10) * (1.0 - ease01((t - 0.82) / 0.18))
				var flight := clampf((t - 0.16) / 0.60, 0.0, 1.0)
				# Ease into thrust while the deck is still drawing back.
				air = 0.31 * (1.0 - cos(TAU * flight))
				hang = 0.105 * sin(PI * flight)
				brace = 0.13 * squat + 0.105 * land
				height += air - 0.19 * squat - 0.16 * land
				pitch += -0.18 * sin(TAU * flight) + 0.13 * land
				crane -= 0.52 * sin(PI * t) * w
				boom += 0.38 * sin(TAU * t) * w
				load_swing += 0.45 * sin(3.0 * PI * t) * w
				var burn := sin(PI * clampf((t - 0.2) / 0.75, 0.0, 1.0))
				flames = burn
				jet = burn * 0.8
				vent += 2.5 * burn
			"R":
				for k in 4:
					_lamps[k].emission_energy_multiplier = 0.15 + 2.85 * ease01((t - 0.07 - k * 0.115) / 0.045) * (1.0 - ease01((t - 0.85) / 0.15))
				var clear := ease01(t / 0.36) * (1.0 - ease01((t - 0.7) / 0.3))
				var squat := ease01(t / 0.23) * (1.0 - ease01((t - 0.42) / 0.13))
				var launch := ease01((t - 0.48) / 0.23) * (1.0 - ease01((t - 0.71) / 0.17))
				var land := ease01((t - 0.83) / 0.06) * (1.0 - ease01((t - 0.89) / 0.11))
				crane = lerpf(crane, -1.87, clear)
				boom += 0.32 * sin(t * TAU * 2.0) * clear
				load_swing += 0.53 * sin(t * 10.0) * clear
				shimmy = 0.022 * sin(time * 55.0) * squat
				air = 0.96 * launch
				hang = 0.155 * launch
				height += air - 0.215 * squat - 0.17 * land
				brace = 0.19 * squat + 0.13 * land
				roll += 0.13 * sin(TAU * t) * launch
				flames = ease01((t - 0.4) / 0.25)
				jet = ease01((t - 0.68) / 0.25)
				vent += 3.0 * ease01((t - 0.4) / 0.3)
				ring += 3.0 * jet
				beacon = 3.0 if fposmod(time, 0.3) < 0.15 else 0.4
	if stunned:
		head.rotation.z = sin(time * 6.0) * 0.08
		roll += sin(time * 6.0) * 0.03
	_deck.position = Vector3(shimmy, height, forward)
	_deck.rotation = Vector3(pitch, 0, roll)
	_tower_arm.rotation = Vector3(boom, crane, 0)
	_hoist(load_swing, drop)
	for i in 4:
		var spot: Vector3 = LEG_SPOTS[i]
		var front := i < 2
		var side := signf(spot.x)
		var lp := leg_pose(0.0 if i == 0 or i == 3 else PI)
		var lift := lp.y * foot_lift
		var socket := _deck.transform * spot
		# The two diagonals share one walking height; their cylinders slide
		# in the deck sockets as the deck rolls above them.
		socket.y += 0.035 * rock * spot.x + 0.76 * lift
		socket.y -= 0.032 * pow(0.5 + 0.5 * cos(time * 2.84 - i * PI * 0.5), 6.0) * still
		var travel := -sin(lp.x) * HIP * step_scale
		var track := 1.0 if front else -1.0
		# Front pads run on the outer track, clear of the returning back pair.
		socket.z += travel * 0.68 - track * 0.18 * sc
		socket.x += side * track * 0.125 * sc
		var foot := spot + Vector3(side * (brace + track * 0.17 * sc), lift, travel - track * 0.18 * sc)
		foot.y += maxf(0.0, air - hang)
		foot.z += signf(spot.z) * (0.45 * brace + 0.45 * hang)
		if front:
			foot.y += 0.48 * wind + 0.16 * sin(PI * hit)
			foot.z += 1.06 * wind + 1.89 * hit
			foot.x -= side * (0.24 * wind + 0.42 * hit)
		_jack(i, socket, foot)
	# Preserve the hidden effect anchors and the original bind pose.
	if time == 0.0 and not dying and windup_blend == 0.0 and kick == 0.0 and w == 0.0:
		_rest_pose()
	for fl in _flames:
		fl.visible = flames > 0.02 and not dying
	_flame_mat.albedo_color.a = 0.75 * flames
	_jet.visible = jet > 0.02 and not dying
	_jet_mat.albedo_color.a = 0.45 * jet
	_ring_mat.emission_energy_multiplier = ring
	_trench_mat.emission_energy_multiplier = trench
	_vent_mat.emission_energy_multiplier = vent
	_beacon_mat.emission_energy_multiplier = beacon


func _rest_pose() -> void:
	var hip := gait_hip()
	for i in 4:
		var lp := leg_pose(0.0 if i == 0 or i == 3 else PI)
		_legs[i].transform = Transform3D.IDENTITY
		_legs[i].position = LEG_SPOTS[i] + Vector3(0, hip + lp.y * 0.07, 0)
		_legs[i].rotation = Vector3(lp.x, 0, 0)
		_rods[i].transform = Transform3D(Basis.IDENTITY, Vector3(0, -0.34, 0))
	_deck.position = Vector3(0, hip, 0)
	_deck.rotation = Vector3(0, 0, -cos(gait_phase) * 0.025 * minf(stride_scale, 1.0))
	_tower_arm.rotation = Vector3.ZERO
	_pad.transform = Transform3D(Basis.IDENTITY, Vector3(0, -0.03, 0.6))


## One corner loses pressure, then the other three. The arm folds outboard
## after the deck hits so the hanging pad comes to rest beside the wreck.
func _death_extra(d: float) -> void:
	transform = Transform3D.IDENTITY
	var buckle := ease01(d / 0.35)
	var slam := ease01((d - 0.32) / 0.15)
	var bounce := sin(PI * clampf((d - 0.47) / 0.15, 0.0, 1.0))
	var fall := ease01((d - 0.53) / 0.31)
	var lean := buckle * (1.0 - slam)
	_deck.position = Vector3(-0.055 * buckle, HIP - 0.15 * buckle - 0.345 * slam + 0.046 * bounce, 0.045 * buckle)
	_deck.rotation = Vector3(0.13 * lean, 0, 0.19 * lean - 0.028 * bounce)
	for i in 4:
		var spot: Vector3 = LEG_SPOTS[i]
		var splay := ease01((d - i * 0.078) / 0.25)
		var foot := spot + Vector3(signf(spot.x) * 0.45, 0.0, signf(spot.z) * 0.34) * splay
		_jack(i, _deck.transform * spot, foot)
	_tower_arm.rotation = Vector3(1.14 * fall + 0.16 * bounce, -1.66 * ease01((d - 0.16) / 0.48), 0)
	_hoist(0.42 * sin(d * 16.0) * (1.0 - fall), fall)
	head.rotation = Vector3(0.09 * slam, 0, -0.08 * slam)
	var dark := 1.0 - ease01(d / 0.5)
	_ring_mat.emission_energy_multiplier = 1.6 * dark
	_trench_mat.emission_energy_multiplier = dark
	_vent_mat.emission_energy_multiplier = 0.6 * dark
	_beacon_mat.emission_energy_multiplier = 2.0 * dark
	for lm in _lamps:
		lm.emission_energy_multiplier = 0.15 * dark
