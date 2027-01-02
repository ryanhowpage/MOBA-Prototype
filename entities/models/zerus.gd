extends ChampionModel
## Zerus, Mage / Assassin: a lean Drifter skimmer pilot in a patched pressure
## suit (own palette: sun-worn khaki canvas, rust patches, black straps) and a scoop-intake mask, breathing the Shroud's violet dust. One rig
## with two shapes, swapped on the champion's `zerus_form` ("shroud" or
## "condensed") with a 0.25 s blend under a burst ring.
##
## Shroud Form: tall and floating a hand-width off the floor, violet haze
## pouring from the suit seams into a long trailing coat, haze puffs drifting
## round him. Idle: a slow drift, the coat billowing. Walk: a glide with the
## legs trailing and the coat streaming back over a dust trail. Attack: a
## right-hand flick of a dust bolt. Q Dust Bank is an underhand lob, W Veil
## Ring sweeps both arms outward, E Inversion yanks a fist to the chest.
## Death: the suit crumples as the haze drifts off.
##
## Condensed Form: the haze snaps in to compact black faceted plates with
## violet light in the cracks and a glassy blade along each forearm. Idle: a
## low wide crouch, weight shifting, blades low. Walk: a low run with the
## blades swept back. Attack: forearm slashes, alternating arms. Q Wick points
## and draws the hand back, W Seep dissolves low and reforms, E Crystallize
## clenches both fists overhead. Death: the plates shatter to dust.
##
## R Phase Change: the haze snaps in (to Condensed) or bursts out (to Shroud).
## Cast keys: Q/W/E in Shroud, CQ/CW/CE in Condensed (a plain Q/W/E cast
## while condensed plays the Condensed move too), R in both.

## Seconds the form swap takes.
const BLEND_TIME := 0.25
const LILAC := Color(0.86, 0.76, 1.0)
const PLATE_BLACK := Color(0.045, 0.035, 0.07)
const HAZE_PUFFS := 10

## 0 Shroud, 1 Condensed; eases toward _target over BLEND_TIME.
var _form := 0.0
var _target := 0.0
## Form at the last cast, so Q/W/E pick the right move.
var _cast_condensed := false
## Form when death began (picks the death).
var _death_condensed := false
## Which arm slashes next in Condensed Form, and which slashed last.
var _next_right := true
var _last_right := false
## Seconds since the last form change, for the burst ring.
var _burst_t := 9.0
var _burst_in := true

## Per-joint roots for each shape, scaled by the blend.
var _s_roots: Array[Node3D] = []
var _c_roots: Array[Node3D] = []
var _coat: Node3D
## The scarf tails hang from this at the back of his neck: turn it to stream them.
var _scarf: Node3D
var _burst: Node3D
var _burst_mesh: MeshInstance3D
var _bolt: MeshInstance3D
var _blade_l: Node3D
var _blade_r: Node3D
var _haze: Array[MeshInstance3D] = []
## Condensed plates and their rest transforms, for the shatter.
var _plates: Array[MeshInstance3D] = []
var _plate_rest: Array = []

var _haze_mat: StandardMaterial3D
var _haze_soft: StandardMaterial3D
var _seam_mat: StandardMaterial3D
var _crack_mat: StandardMaterial3D
var _plate_mat: StandardMaterial3D
var _blade_mat: StandardMaterial3D
var _burst_mat: StandardMaterial3D


func _build() -> void:
	acts_entrance = true
	custom_casts = ["Q", "W", "E", "R", "CQ", "CW", "CE"]
	death_style = "crumple"
	# Own palette (ArtDirection.OWN): the pressure suit is sun-worn khaki
	# canvas (the setup paint) with rust-red patches and near-black frames,
	# so the violet dust stands out against it.
	var patch := paint2()
	humanoid({"hip": 0.95, "hip_w": 0.1, "leg_w": 0.11, "torso_w": 0.34, "torso_h": 0.52, "torso_d": 0.2, "head_r": 0.13, "arm_w": 0.08, "arm_len": 0.6})
	stride = 0.6
	arm_swing = 0.25
	lean = 0.2
	# Drifting in his own dust: a wide, slow float side to side, looking about
	# the haze, a gliding walk with no footfall and the head steady, leaning into
	# each spell.
	motion_style({
		"breath_rate": 2.1, "breath": 1.2, "sway_rate": 1.5, "sway": 1.9,
		"fidget": "look", "fidget_every": 9.0, "fidget_len": 2.0,
		"hip_roll": 0.8, "swagger": 0.6, "nod": -0.9, "crouch": 0.1, "tilt": 0.7,
		"atk_lean": 0.2, "atk_twist": 0.6, "atk_recoil": 0.5, "atk_follow": 4.0,
		"cast_snap": 2.6, "cast_accent": "lean", "cast_amp": 0.7,
	})
	_haze_mat = glass_mat(tint.lightened(0.1), 0.42, 1.4)
	_haze_soft = glass_mat(tint.lerp(LILAC, 0.35), 0.22, 0.9)
	_seam_mat = DarkRelay.glow_mat(tint.lerp(LILAC, 0.3), 2.2)
	_crack_mat = DarkRelay.glow_mat(tint.lightened(0.2), 3.2)
	_plate_mat = DarkRelay.hull_mat(PLATE_BLACK)
	DarkRelay.add_rim(_plate_mat, team_color, 0.03, 1.8)
	_blade_mat = glass_mat(tint.darkened(0.55), 0.85, 1.6)
	_burst_mat = glass_mat(tint.lerp(LILAC, 0.5), 0.6, 3.0)
	# Patched suit and the scoop-intake mask, shared by both forms.
	part(box(0.1, 0.09, 0.02), patch, Vector3(0.08, 0.5, 0.104), Vector3(0, 0, 12), Vector3.ONE, torso)
	part(box(0.07, 0.06, 0.02), patch, Vector3(-0.1, 0.33, 0.104), Vector3(0, 0, -8), Vector3.ONE, torso)
	part(box(0.12, 0.1, 0.02), patch, Vector3(-0.06, 0.55, -0.104), Vector3(0, 0, 6), Vector3.ONE, torso)
	part(box(0.118, 0.09, 0.125), patch, Vector3(0, -0.3, 0), Vector3(0, 0, 10), Vector3.ONE, leg_l)
	part(box(0.088, 0.08, 0.088), patch, Vector3(0, -0.22, 0), Vector3(0, 0, -6), Vector3.ONE, arm_r)
	# Harness straps and boots in the near-black frame color.
	part(box(0.05, 0.5, 0.215), mat_trim, Vector3(-0.07, 0.42, 0), Vector3(0, 0, -18), Vector3.ONE, torso)
	for leg in [leg_l, leg_r]:
		part(box(0.12, 0.2, 0.125), mat_trim, Vector3(0, -0.82, 0.005), Vector3.ZERO, Vector3.ONE, leg)
	part(box(0.35, 0.04, 0.21), mat_team, Vector3(0, 0.2, 0), Vector3.ZERO, Vector3.ONE, torso)
	part(cyl(0.05, 0.065, 0.09, 10), mat_trim, Vector3(0, -0.04, 0.12), Vector3(90, 0, 0), Vector3.ONE, head)
	part(torus(0.04, 0.058, 14), mat_core, Vector3(0, -0.04, 0.168), Vector3(90, 0, 0), Vector3.ONE, head)
	part(box(0.2, 0.045, 0.04), glass_mat(LILAC, 0.7, 1.6), Vector3(0, 0.035, 0.11), Vector3(-6, 0, 0), Vector3.ONE, head)
	for j in [hips, torso, head, arm_l, arm_r, leg_l, leg_r]:
		_s_roots.append(pivot(Vector3.ZERO, j))
		_c_roots.append(pivot(Vector3.ZERO, j))
	_build_shroud()
	_build_condensed()
	# Burst ring for the form change, on the floor around him.
	_burst = pivot(Vector3(0, 0.9, 0))
	_burst_mesh = part(torus(0.5, 0.6, 28), _burst_mat, Vector3.ZERO, Vector3.ZERO, Vector3(1, 0.4, 1), _burst)
	_scarf = pivot(Vector3(-0.08, 0.66, -0.1), torso)
	_burst_mesh.visible = false
	# Haze puffs that drift round him in Shroud Form.
	for i in HAZE_PUFFS:
		_haze.append(part(sphere(0.09 + 0.03 * (i % 3), 8), _haze_soft if i % 2 == 0 else _haze_mat))
	var u = get_parent()
	_target = _form_of(u)
	_form = _target
	_apply_form()


func _build_shroud() -> void:
	var s_torso: Node3D = _s_roots[1]
	var s_head: Node3D = _s_roots[2]
	# Glowing seams where the dust leaks out.
	for x in [-0.12, 0.12]:
		part(box(0.014, 0.46, 0.012), _seam_mat, Vector3(x, 0.42, 0.104), Vector3.ZERO, Vector3.ONE, s_torso)
		part(box(0.014, 0.46, 0.012), _seam_mat, Vector3(x, 0.42, -0.104), Vector3.ZERO, Vector3.ONE, s_torso)
	part(torus(0.1, 0.17, 18), _haze_mat, Vector3(0, 0.7, 0), Vector3.ZERO, Vector3(1, 0.6, 1), s_torso)
	# The long haze coat, hung from the shoulders, trailing behind.
	_coat = pivot(Vector3(0, 0.66, -0.07), s_torso)
	part(box(0.42, 1.25, 0.03), _haze_mat, Vector3(0, -0.6, -0.04), Vector3.ZERO, Vector3.ONE, _coat)
	part(box(0.5, 1.0, 0.03), _haze_soft, Vector3(0, -0.72, -0.1), Vector3(6, 0, 0), Vector3.ONE, _coat)
	for side in [-1.0, 1.0]:
		part(box(0.03, 1.05, 0.22), _haze_soft, Vector3(0.2 * side, -0.55, 0.06), Vector3(0, 0, 4 * side), Vector3.ONE, _coat)
	# A soft hood of haze round the head.
	part(sphere(0.18, 12), _haze_soft, Vector3(0, 0.02, -0.03), Vector3.ZERO, Vector3(1, 1.05, 1.0), s_head)
	# Flared haze sleeves and leg wraps.
	for k in [3, 4]:
		var a: Node3D = _s_roots[k]
		part(cyl(0.11, 0.055, 0.34, 10), _haze_mat, Vector3(0, -0.45, 0), Vector3.ZERO, Vector3.ONE, a)
	_bolt = part(sphere(0.1, 8), DarkRelay.glow_mat(tint.lerp(LILAC, 0.4), 4.0), Vector3(0, -0.64, 0), Vector3.ZERO, Vector3.ONE, _s_roots[4])
	_bolt.visible = false
	for k in [5, 6]:
		var l: Node3D = _s_roots[k]
		part(cyl(0.09, 0.03, 0.85, 10), _haze_soft, Vector3(0, -0.52, 0), Vector3.ZERO, Vector3.ONE, l)


func _build_condensed() -> void:
	var c_torso: Node3D = _c_roots[1]
	var c_head: Node3D = _c_roots[2]
	# Faceted chest and back plates, violet light in the cracks.
	_plate(box(0.2, 0.26, 0.06), Vector3(0.085, 0.53, 0.115), Vector3(8, 18, -6), c_torso)
	_plate(box(0.2, 0.26, 0.06), Vector3(-0.085, 0.53, 0.115), Vector3(8, -18, 6), c_torso)
	_plate(prism(0.3, 0.2, 0.06), Vector3(0, 0.3, 0.11), Vector3(180, 0, 0), c_torso)
	_plate(box(0.36, 0.42, 0.06), Vector3(0, 0.45, -0.115), Vector3(-6, 0, 0), c_torso)
	_plate(prism(0.36, 0.22, 0.12), Vector3(0, 0.74, -0.06), Vector3(-20, 0, 0), c_torso)
	part(box(0.012, 0.3, 0.07), _crack_mat, Vector3(0, 0.52, 0.12), Vector3.ZERO, Vector3.ONE, c_torso)
	part(box(0.2, 0.012, 0.07), _crack_mat, Vector3(0, 0.39, 0.12), Vector3(0, 0, 14), Vector3.ONE, c_torso)
	part(box(0.012, 0.36, 0.07), _crack_mat, Vector3(0.05, 0.45, -0.12), Vector3(0, 0, -10), Vector3.ONE, c_torso)
	# Angular helm over the mask, a crack-light slit for eyes.
	_plate(box(0.22, 0.2, 0.22), Vector3(0, 0.05, -0.02), Vector3(0, 45, 0), c_head, Vector3(1, 1, 0.9))
	_plate(prism(0.24, 0.14, 0.22), Vector3(0, 0.19, -0.02), Vector3.ZERO, c_head)
	part(box(0.17, 0.018, 0.02), _crack_mat, Vector3(0, 0.05, 0.13), Vector3.ZERO, Vector3.ONE, c_head)
	# Pauldrons and forearm plates, with a glass blade along each forearm.
	for k in [3, 4]:
		var a: Node3D = _c_roots[k]
		var side := 1.0 if k == 3 else -1.0
		_plate(prism(0.17, 0.12, 0.17), Vector3(0.02 * side, 0.03, 0), Vector3(0, 0, -20 * side), a)
		_plate(box(0.11, 0.24, 0.11), Vector3(0, -0.44, 0), Vector3(0, 45, 0), a, Vector3(1, 1, 0.8))
		part(box(0.115, 0.012, 0.09), _crack_mat, Vector3(0, -0.4, 0), Vector3.ZERO, Vector3.ONE, a)
		# Along the outside of the forearm, elbow to just past the fist.
		var blade := pivot(Vector3(0.06 * side, -0.3, 0), a)
		part(box(0.014, 0.55, 0.075), _blade_mat, Vector3(0, -0.175, -0.01), Vector3(6, 0, 0), Vector3.ONE, blade)
		part(prism(0.075, 0.1, 0.014), _blade_mat, Vector3(0, -0.5, -0.03), Vector3(180, 90, 0), Vector3.ONE, blade)
		part(box(0.016, 0.45, 0.01), _crack_mat, Vector3(0, -0.17, 0.03), Vector3(6, 0, 0), Vector3.ONE, blade)
		if k == 3:
			_blade_l = blade
		else:
			_blade_r = blade
	# Hip and shin plates.
	_plate(box(0.38, 0.12, 0.24), Vector3(0, -0.02, 0), Vector3(0, 0, 0), _c_roots[0])
	for k in [5, 6]:
		var l: Node3D = _c_roots[k]
		_plate(box(0.13, 0.3, 0.07), Vector3(0, -0.68, 0.06), Vector3(-6, 0, 0), l)
		_plate(prism(0.14, 0.12, 0.13), Vector3(0, -0.2, 0.02), Vector3(0, 0, 180), l)
		part(box(0.014, 0.2, 0.075), _crack_mat, Vector3(0.02, -0.68, 0.065), Vector3(0, 0, 8), Vector3.ONE, l)


## One shatterable plate.
func _plate(mesh: Mesh, pos: Vector3, rot_deg: Vector3, parent: Node3D, scl := Vector3.ONE) -> MeshInstance3D:
	var p := part(mesh, _plate_mat, pos, rot_deg, scl, parent)
	_plates.append(p)
	_plate_rest.append([pos, p.rotation, scl])
	return p


## 1.0 when the unit is condensed, 0.0 in Shroud Form (or no unit).
static func _form_of(u) -> float:
	if u == null:
		return 0.0
	var f = u.get("zerus_form")
	return 1.0 if f != null and str(f) == "condensed" else 0.0


func _apply_form() -> void:
	var f := ease01(_form)
	# Haze snaps in toward the joints; plates grow out with a small overshoot.
	var s_scale := lerpf(1.0, 0.05, f)
	var c_scale := lerpf(0.55, 1.0, f) + 0.12 * sin(PI * f)
	for r in _s_roots:
		r.scale = Vector3.ONE * s_scale
		r.visible = f < 0.96
	for r in _c_roots:
		r.scale = Vector3.ONE * c_scale
		r.visible = f > 0.04


func _update_form(delta: float) -> void:
	var u = get_parent()
	if u != null and u.get("zerus_form") != null:
		var want := _form_of(u)
		if want != _target:
			_set_target(want)
	_form = move_toward(_form, _target, delta / BLEND_TIME)
	_burst_t += delta
	_apply_form()


var _condensed_windup := 0.0


func _setup_attack(data: ChampionData) -> void:
	_condensed_windup = data.windup_fraction / (data.attack_speed * (1.0 + data.form_attack_speed_pct))


func _set_target(want: float) -> void:
	if want == _target:
		return
	_target = want
	melee_windup = _condensed_windup if want > 0.5 else 0.0
	_burst_t = 0.0
	_burst_in = want > 0.5


func _strike_variant() -> bool:
	return _next_right if _preview_hit else _last_right


func on_attack() -> void:
	super.on_attack()
	if _target > 0.5:
		_last_right = _next_right
		_next_right = not _next_right


func on_cast(kind: String) -> void:
	super.on_cast(kind)
	if dying:
		return
	_cast_condensed = _target > 0.5
	if cast_key == "R":
		# Without a kit to read (previews, tests), the model swaps itself.
		var u = get_parent()
		if u == null or u.get("zerus_form") == null:
			_set_target(1.0 - _target)


func on_death() -> void:
	if dying:
		return
	_death_condensed = _form > 0.5
	death_style = "forward" if _death_condensed else "crumple"
	super.on_death()


func on_revive() -> void:
	for i in _plates.size():
		_plates[i].position = _plate_rest[i][0]
		_plates[i].rotation = _plate_rest[i][1]
		_plates[i].scale = _plate_rest[i][2]
		_plates[i].visible = true
	for b in [_blade_l, _blade_r]:
		b.scale = Vector3.ONE
	super.on_revive()


## The move for the current cast: Q/W/E/R, or CQ/CW/CE in Condensed Form.
func _move_key() -> String:
	if cast_key in ["CQ", "CW", "CE"]:
		return cast_key
	if cast_key in ["Q", "W", "E"] and _cast_condensed:
		return "C" + cast_key
	return cast_key


func _pose(delta: float) -> void:
	_update_form(delta)
	pose_humanoid()
	var f := ease01(_form)
	var s := 1.0 - f
	var run := minf(stride_scale, 1.0)
	var still := idle_weight()
	var settle := 1.0 - ease01(death_t / 0.5) if dying else 1.0
	# --- Shroud: floats a hand-width up, legs dangle, coat billows.
	var hover := (0.13 + 0.035 * sin(time * 1.7)) * settle
	# Shroud legs pace softly under the coat in the air (each foot keeps
	# still against the ground while the body glides over it, like a walk)
	# and hang loose, toes down, when he stops.
	var dangle := sin(time * 1.3) * 0.03 * still
	var drift_l := Vector3(leg_l.rotation.x + dangle, 0, 0.05)
	var drift_r := Vector3(leg_r.rotation.x - dangle, 0, -0.05)
	# --- Condensed: low wide crouch, weight shifting, or a low run.
	var splay := 0.2 * still + 0.05
	var crouch := hip_height * (1.0 - cos(splay))
	var shift := sin(time * 2.4) * 0.04 * still
	hips.position.y = lerpf(hips.position.y - crouch, hip_height + hover, s)
	hips.position.x = lerpf(hips.position.x + shift, 0.0, s)
	# pose_humanoid only sets rotation.x, so the sideways splay is set whole.
	leg_l.rotation = Vector3(lerpf(leg_l.rotation.x, drift_l.x, s), 0, lerpf(splay, drift_l.z, s))
	leg_r.rotation = Vector3(lerpf(leg_r.rotation.x, drift_r.x, s), 0, lerpf(-splay, drift_r.z, s))
	# Softer foot lift while floating.
	leg_l.position.y *= lerpf(0.6, 1.0, f)
	leg_r.position.y *= lerpf(0.6, 1.0, f)
	torso.rotation.x += 0.28 * f - 0.08 * s * run
	torso.rotation.z += sin(time * 0.9) * 0.04 * s * still
	head.rotation = Vector3(-torso.rotation.x * 0.7, 0, 0)
	var bob := gait_wave() * 0.08
	var s_arm_l := Vector3(-0.2 + 0.45 * run + sin(time * 1.4) * 0.06, 0, 0.32 + 0.1 * run)
	var s_arm_r := Vector3(-0.2 + 0.45 * run + sin(time * 1.4 + 0.8) * 0.06, 0, -0.32 - 0.1 * run)
	var c_arm_l := Vector3(lerpf(-0.55, 0.75, run) - bob, 0, lerpf(0.2, 0.14, run) + shift)
	var c_arm_r := Vector3(lerpf(-0.55, 0.75, run) + bob, 0, lerpf(-0.2, -0.14, run) + shift)
	arm_l.rotation = s_arm_l.lerp(c_arm_l, f)
	arm_r.rotation = s_arm_r.lerp(c_arm_r, f)
	if _coat != null:
		_coat.rotation = Vector3(0.12 + 0.07 * sin(time * 1.9) + 0.65 * run, 0, sin(time * 1.3) * 0.06)
		_coat.scale = Vector3.ONE
	if time > 0.0:
		_drift_pose(f, run, settle)
	# At contact, separate the arm completing a cut from the next draw.
	_bolt.visible = false
	var draw := windup_blend * (1.0 - ease01(attack_kick * 3.0))
	var strike := ease01(attack_kick * 1.65)
	var arc := sin(PI * attack_kick)
	if f < 0.5:
		_arm(arm_r, Vector3(-2.42, 0, -0.65), draw)
		_arm(arm_r, Vector3(-1.56 + 0.48 * arc, 0, 0.16), strike)
		_arm(arm_l, Vector3(0.33, 0, 0.93), strike)
		torso.rotation.y += 0.36 * strike - 0.26 * draw
		torso.rotation.x += 0.16 * arc - 0.13 * draw
		_bolt.visible = windup_blend > 0.3 or attack_kick > 0.7
	else:
		var cock := arm_r if _next_right else arm_l
		var cs := -1.0 if _next_right else 1.0
		var arm := arm_r if _strike_variant() else arm_l
		var side := -1.0 if _strike_variant() else 1.0
		_arm(cock, Vector3(-1.35, 0, -0.88 * cs), draw)
		_arm(arm, Vector3(-1.68 + 0.48 * arc, 0, (0.08 + 1.18 * arc) * side), strike)
		torso.rotation.y += 0.38 * (side * arc - cs * draw)
		torso.rotation.x += 0.18 * arc
		head.rotation.y -= 0.24 * (side * arc - cs * draw)
	# --- Ability poses.
	var crack := 3.2 + 0.6 * sin(time * 3.0)
	if cast_pulse > 0.0 and not dying:
		crack += _cast_pose()
	_crack_mat.emission_energy_multiplier = crack
	_seam_mat.emission_energy_multiplier = 2.2 + 0.5 * sin(time * 2.1)
	_pose_burst()
	_pose_haze(f, run, settle)
	if stunned:
		head.rotation.z = sin(time * 6.0) * 0.12


## Long, floating arcs in Shroud, a compact guard and shorter stride echoes in Condensed.
func _drift_pose(f: float, run: float, settle: float) -> void:
	var live := ease01(time / 0.35) * settle
	var drift := sin(time * 1.85) * (1.0 - f) * live
	var guard := f * live
	var reach := 0.22 * drift + 0.32 * guard + 0.12 * flourish() * live
	hips.position.x += 0.072 * drift
	torso.rotation.z -= 0.11 * drift
	torso.rotation.x += 0.13 * guard
	head.rotation.x -= 0.1 * guard
	arm_l.rotation.z += reach
	arm_r.rotation.z += 0.22 * drift - 0.32 * guard
	arm_l.rotation.x -= 0.19 * guard * cos(time * 3.1) * idle_weight()
	arm_r.rotation.x += 0.19 * guard * cos(time * 3.1) * idle_weight()
	_coat.rotation.z += 0.17 * sin(time * 1.85 - 0.8) * live * (1.0 - f)
	var lag := sin(time * 2.6 - 0.7) * (0.16 + 0.12 * run)
	var snap := sin(PI * attack_kick)
	var stream := 0.18 + 0.78 * run + 0.19 * f + 0.36 * snap
	var twist := 0.24 * drift + 0.26 * gait_wave(-0.8) * f
	if cast_pulse > 0.0:
		var trail := ease01((cast_t() - 0.05) / 0.24) * cast_env()
		stream += (0.14 if cast_key == "R" or _move_key() == "CW" else 0.54) * trail
		twist += 0.56 * sin(TAU * cast_t()) * trail
	_scarf.rotation = Vector3(minf(stream + lag, 1.34 - torso.rotation.x), twist, lag - twist) * live


## The ring that bursts out or snaps in.
func _pose_burst() -> void:
	var k := _burst_t / 0.45
	_burst_mesh.visible = k < 1.0 and not dying
	if not _burst_mesh.visible:
		_burst.scale = Vector3.ONE
		return
	var r := lerpf(1.6, 0.2, ease01(k)) if _burst_in else lerpf(0.3, 2.2, ease01(k))
	_burst.scale = Vector3(r, 1.0, r)
	_burst_mat.emission_energy_multiplier = 3.0 * (1.0 - k)


## Haze puffs: circle the body in Shroud Form, trail behind while gliding,
## pull into the body when condensed, drift off when he dies.
func _pose_haze(f: float, run: float, settle: float) -> void:
	for i in _haze.size():
		var p := _haze[i]
		var a := time * (0.6 + 0.07 * i) + i * TAU / HAZE_PUFFS
		var r := 0.32 + 0.06 * sin(time * 1.1 + i)
		var y := 0.25 + 1.4 * float(i) / HAZE_PUFFS + 0.05 * sin(time * 1.5 + i * 2.0)
		var pos := Vector3(cos(a) * r, y, sin(a) * r * 0.7 - 0.08)
		# Dust trail on the glide: puffs stream back and low behind him.
		var trail := Vector3(sin(a) * 0.15, 0.15 + 0.08 * (i % 4), -0.4 - 0.18 * (i % 5))
		pos = pos.lerp(trail, run * 0.8)
		var grow := 1.0
		if dying and not _death_condensed:
			# The haze drifts off as the suit collapses.
			var d := ease01(death_t / 0.9)
			pos += Vector3(cos(a) * 0.6, 0.6 + 0.1 * i, sin(a) * 0.6) * d
			grow = 1.0 + 1.5 * d
		elif dying:
			# Plates shatter to dust: a puff burst at the chest.
			var d := ease01(death_t / 0.7)
			pos = Vector3(0, 1.1, 0).lerp(Vector3(cos(a) * 1.0, 0.3 + 0.12 * i, sin(a) * 1.0), d)
			grow = 1.4 * sin(PI * clampf(death_t / 0.9, 0.0, 1.0))
		p.position = pos
		var shown := (1.0 - f) * (0.6 + 0.4 * settle) if not (dying and _death_condensed) else 1.0
		p.scale = Vector3.ONE * maxf(shown * grow, 0.0)
		p.visible = p.scale.x > 0.03


## The ability poses, over the walk and idle. Returns extra crack glow.
func _cast_pose() -> float:
	var t := cast_t()
	var w := cast_env() * ease01(t / 0.065)
	match _move_key():
		"Q":
			# Dust Bank: an underhand lob, low and back, then up and out.
			var swing := ease01((t - 0.05) / 0.14)
			_arm(arm_r, Vector3(lerpf(0.7, -1.9, swing), 0, -0.15), w)
			_arm(arm_l, Vector3(-0.5, 0, 0.5), w * 0.7)
			torso.rotation.x += lerpf(0.25, -0.15, swing) * w
			torso.rotation.y += lerpf(0.3, -0.2, swing) * w
			hips.position.y += 0.08 * swing * w
			_bolt.visible = ease01(t / 0.4) < 0.8
			return 0.0
		"W":
			# Veil Ring: arms crossed low in front, swept outward wide.
			var sweep := ease01((t - 0.04) / 0.16)
			_arm(arm_l, Vector3(lerpf(-0.9, -1.35, sweep), 0, lerpf(-0.6, 1.5, sweep)), w)
			_arm(arm_r, Vector3(lerpf(-0.9, -1.35, sweep), 0, lerpf(0.6, -1.5, sweep)), w)
			torso.rotation.x -= 0.15 * sweep * w
			hips.position.y += 0.12 * sweep * w
			if _coat != null:
				_coat.rotation.x += 0.6 * sweep * w
			return 0.0
		"E":
			# Inversion: right arm thrust out, then the fist yanked to the chest.
			var yank := ease01((t - 0.07) / 0.13)
			_arm(arm_r, Vector3(lerpf(-1.6, -0.9, yank), 0, lerpf(-0.1, 1.1, yank)), w)
			_arm(arm_l, Vector3(-0.8, 0, -0.6 * yank), w)
			torso.rotation.x += 0.35 * yank * w
			head.rotation.x += 0.25 * yank * w
			hips.position.y -= 0.1 * yank * w
			if _coat != null:
				_coat.scale = Vector3(1.0 - 0.4 * yank * w, 1.0 - 0.3 * yank * w, 1.0)
			return 0.0
		"CQ":
			# Wick: the left hand points, then draws back as if pulling a thread.
			var draw := ease01((t - 0.15) / 0.31)
			_arm(arm_l, Vector3(lerpf(-1.6, -0.6, draw), 0, lerpf(0.05, 0.3, draw)), w)
			_arm(arm_r, Vector3(0.4, 0, -0.4), w)
			torso.rotation.y += (0.35 - 0.6 * draw) * w
			torso.rotation.x -= 0.15 * draw * w
			return 1.5 * cast_env()
		"CW":
			# Seep: drops low and pitches forward, dissolving, then reforms.
			var dis := sin(PI * clampf(t / 0.7, 0.0, 1.0))
			# Widen into the dive so both boots support the drop. Keep the
			# existing dissolve curve on the plates and crack light.
			var dive := ease01(t / 0.18) * (1.0 - ease01((t - 0.32) / 0.42)) * w
			var spread := 0.43 * dive * idle_weight()
			var start := leg_l.rotation.z
			leg_l.rotation.z += spread
			leg_r.rotation.z -= spread
			hips.position.y -= hip_height * (cos(start) - cos(start + spread))
			torso.rotation.x += 0.93 * dive
			torso.rotation.y += 0.24 * sin(TAU * t) * dive
			_arm(arm_l, Vector3(0.92, 0, 0.84), dive)
			_arm(arm_r, Vector3(0.92, 0, -0.84), dive)
			for r in _c_roots:
				r.scale *= 1.0 - 0.55 * dis * cast_env()
			return 2.5 * dis * cast_env()
		"CE":
			# Crystallize: both fists clenched overhead, cracks blazing.
			var up := ease01(t / 0.17)
			_arm(arm_l, Vector3(-2.78, 0, 0.64 - 0.42 * t), up * w)
			_arm(arm_r, Vector3(-2.78, 0, -0.64 + 0.42 * t), up * w)
			torso.rotation.x -= 0.4 * up * w
			head.rotation.x -= 0.3 * up * w
			hips.position.y += 0.05 * up * w
			return 5.0 * ease01(t / 0.3) * cast_env()
		"R":
			# Phase Change. To Condensed: arms crossed tight to the chest and
			# a hunch as the haze snaps in. To Shroud: flung wide, head back.
			var go := ease01(t / 0.18)
			if _target > 0.5:
				_arm(arm_l, Vector3(-1.3, 0, -1.2), go * w)
				_arm(arm_r, Vector3(-1.3, 0, 1.2), go * w)
				torso.rotation.x += 0.4 * go * w
				hips.position.y -= 0.05 * go * w * (1.0 - ease01(_form))
			else:
				_arm(arm_l, Vector3(-1.0, 0, 1.9), go * w)
				_arm(arm_r, Vector3(-1.0, 0, -1.9), go * w)
				torso.rotation.x -= 0.35 * go * w
				head.rotation.x -= 0.4 * go * w
				hips.position.y += 0.1 * go * w
			return 3.0 * ease01(t / 0.25) * cast_env()
	return 0.0


## Shroud: the coat sags away with the haze. Condensed: the plates fly off
## and shrink to dust; the blades shatter with them.
func _death_extra(d: float) -> void:
	var drop := ease01((d - 0.12) / 0.56)
	_scarf.rotation = _scarf.rotation.lerp(Vector3(0.24, 0.32, -0.68), drop)
	if _coat != null:
		_coat.rotation = _coat.rotation.lerp(Vector3(0.4, 0, -0.2), drop)
	if not _death_condensed:
		if _coat != null:
			_coat.scale = Vector3(1.0, 1.0 - 0.75 * ease01(d / 0.6), 1.0)
		return
	for i in _plates.size():
		var k := ease01((d - 0.08 - 0.03 * (i % 4)) / 0.43)
		var rest: Array = _plate_rest[i]
		var out: Vector3 = rest[0]
		var dir := Vector3(out.x, 0.25, out.z + 0.02).normalized()
		_plates[i].position = out + dir * 0.45 * k
		_plates[i].rotation = rest[1] + Vector3(2.0, 1.4, 0.8) * k * (1.0 if i % 2 == 0 else -1.0)
		# Keep the sculpt transforms invertible after the fragments disappear.
		_plates[i].scale = rest[2] * maxf(0.001, 1.0 - ease01((d - 0.35) / 0.45))
		_plates[i].visible = d < 0.8
	for b in [_blade_l, _blade_r]:
		b.scale = Vector3.ONE * maxf(0.001, 1.0 - ease01((d - 0.1) / 0.3))


## Bank out of the glide and pull the drifting Shroud into a spiral around one hand.
func _entrance_pose(w: float) -> void:
	var t := entrance_t
	var bank := smoothstep(0.09, 0.39, t)
	var draw := smoothstep(0.18, 0.59, t)
	var drift := sin(5.3 * t)
	var sail := bank * w * (1.0 - ease01(_form))
	hips.rotation.y += 0.59 * bank * w
	# Leave the floating hat and the bees room above the bank.
	hips.position.y += (0.026 * drift - 0.055) * sail
	if skin_id == "zerus_smoke_and_mirrors" and form == 3:
		hips.position.y -= (0.33 - 0.17 * draw) * w
		head.rotation.x += 0.64 * (1.0 - draw) * w
	leg_l.rotation.x -= 0.84 * sail
	leg_l.rotation.z += 0.39 * sail
	leg_r.rotation.x += 0.53 * sail
	leg_r.rotation.z -= 0.32 * sail
	torso.rotation.y -= 0.84 * draw * w
	torso.rotation.z += (0.32 * bank + 0.03 * drift) * w
	head.rotation.y -= 0.27 * draw * w
	# Give the doctor's long cane room to swing toward the viewer.
	var reach := 0.61 if skin_id == "zerus_plague_doctor" else 1.09
	_arm(arm_r, Vector3(-1.02 - 1.14 * draw, 0.0, 0.23 - reach * draw), w)
	_arm(arm_l, Vector3(-1.37 + 1.79 * bank, 0.0, 0.31 + 0.78 * draw), w)
	_coat.rotation.x += 0.68 * sail
	_coat.rotation.z -= 0.56 * sail
	_scarf.rotation.z += (0.87 * draw + 0.13 * drift) * w
	for i in _haze.size():
		var a := TAU * i / _haze.size() + 4.0 * t
		var swirl := Vector3(-0.82 + 0.31 * cos(a), 1.41 + 0.24 * sin(a), 0.46 + 0.14 * sin(2.0 * a))
		_haze[i].position = _haze[i].position.lerp(swirl, draw * w)
