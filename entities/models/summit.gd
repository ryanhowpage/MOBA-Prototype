extends ChampionModel
## Summit, Engage: the Highpoint Surveyor, a person from Home in a cream and
## gold climbing suit. A sealed helmet with an amber glacier visor and a
## breather over the chin (the sculpted mesh; the plain parts below still show
## the older open one), gold shoulder panels and a hip harness with
## carabiners, slate softshell legs and crampon boots.
## A tall alpine pack carries a red rope coil on top and a grapple launcher on
## its right side; an ice axe rides in the right hand and a blasting-charge
## pouch sits on the left hip. No thrusters, hull panels or glowing eyes.
##
## Animations (all in _pose, so they also play on online puppets):
## - Idle (2.6 s loop): weight on one leg, axe on the shoulder, glances up at
##   the sky and reaches back to check the rope coil. Walk: steady stride with
##   the rope coil swaying.
## - Basic attack, alternating: an overhead axe chop, then a side swing of the
##   pick (the hit lands at the end of the data wind-up, 20% of the attack).
## - Q Rockfall: pulls a charge from the pouch and lobs it underhand (0.25 s),
##   then recovers (0.25 s).
## - W Axe Drop: two-handed raise over the head for the 0.25 s wind-up, the axe
##   head glinting, then slams it into the ground in front (0.3 s recover).
## - E Bound: low crouch, spring with the knees tucked, 0.4 s in the air,
##   crampons-first landing with a skid.
## - R Peak Drop: fires the grapple straight up and is yanked out of frame
##   (0.3 s), stays out of sight while the unit's `jump_time` runs (1.5 s if
##   the unit has none), then drops in axe first and lands in a crouch.
## - Passive Second Wind: while the unit's `second_wind_active` is true the
##   outer pack shell is gone and the pack is smaller; when it turns on, the
##   shell drops off, bounces and fades, and the shoulders roll with a big
##   breath (upper body only).
## - Death: drops the axe, sinks to both knees, slumps sideways against the
##   pack, and the rope uncoils across the ground.

const CREAM := Color("f3e6c8")
const GOLD := Color("ffd27a")
const ROPE := Color("d9443a")
const SLATE := Color("4a4f57")
const SKIN := Color("b98a6c")
const AMBER := Color(1.0, 0.68, 0.22)
const STEEL := Color(0.72, 0.76, 0.82)

## Per-ability timings (seconds), from the design's animation table.
const Q_LOB := 0.25
const Q_TOTAL := 0.5
const W_WINDUP := 0.25
const W_SLAM := 0.08
const W_TOTAL := 0.55
const E_CROUCH := 0.08
const E_AIR := 0.4
const E_LAND := 0.22
const R_RISE := 0.3
const R_AWAY := 1.5
const R_DROP := 0.12
const R_LAND := 0.3
const R_HEIGHT := 30.0
const PASSIVE_LAYER := 0.4
const IDLE_LOOP := 2.6

var _cream: StandardMaterial3D
var _gold: StandardMaterial3D
var _rope_mat: StandardMaterial3D
var _slate: StandardMaterial3D
var _steel: StandardMaterial3D
var _axe_glint: StandardMaterial3D

var _axe: Node3D
var _pack: Node3D
var _shell: Node3D
var _coil: Node3D
var _launcher: Node3D
var _line: Node3D
var _charge: Node3D
var _drop_shell: Node3D
var _ground_axe: Node3D
var _ground_rope: Node3D
## Things that hang and swing, for the animators: the pennant over the beacon,
## the gear on each side of the harness, and the loose rope end on the back of
## the pack.
var _pennant: Node3D
var _rack_l: Node3D
var _rack_r: Node3D
var _rope_end: Node3D

## Which ability move is playing ("Q", "W", "E" or ""), and for how long.
var _act := ""
var _act_t := 0.0
## Peak Drop: 0 off, 1 rising, 2 out of sight, 3 dropping and landing.
var _r_phase := 0
var _r_t := 0.0
var _r_seen_jump := false
## Basic attack variants: the one that just struck, and the next wind-up.
var _swing := 0
var _next_swing := 0
## Second Wind: last seen state, the shell drop and the breath layer.
var _sw_known := false
var _sw_prev := false
var _sw_t := 9.0
var _drop_vel := Vector3.ZERO
var _drop_spin := Vector3.ZERO
var _death_hand := Vector3.ZERO
var _sw_drop_age := 9.0


func _build() -> void:
	acts_entrance = true
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "kneel"
	death_side = 1.0
	_cream = DarkRelay.hull_mat(CREAM.darkened(0.12))
	_cream.metallic = 0.05
	_cream.roughness = 0.85
	DarkRelay.add_rim(_cream, team_color, 0.04, 2.2)
	_slate = DarkRelay.hull_mat(SLATE)
	_slate.metallic = 0.05
	_slate.roughness = 0.9
	DarkRelay.add_rim(_slate, team_color, 0.035, 1.8)
	_gold = DarkRelay.glow_mat(GOLD, 0.5)
	_gold.roughness = 0.4
	_rope_mat = DarkRelay.glow_mat(ROPE, 0.35)
	_rope_mat.roughness = 0.9
	_steel = DarkRelay.hull_mat(STEEL)
	_steel.metallic = 0.9
	_steel.roughness = 0.3
	_axe_glint = DarkRelay.glow_mat(Color(0.91, 0.96, 1.0), 0.2)
	_axe_glint.metallic = 0.9
	_axe_glint.roughness = 0.2
	var skin := DarkRelay.hull_mat(SKIN)
	skin.metallic = 0.0
	skin.roughness = 0.8
	var dark := DarkRelay.hull_mat(Color(0.08, 0.07, 0.07))
	dark.metallic = 0.0

	# Legs and boots use slate (mat_hull), the jacket and arms cream.
	mat_hull = _slate
	humanoid({"hip": 0.92, "hip_w": 0.13, "leg_w": 0.15, "torso_w": 0.46, "torso_h": 0.55, "torso_d": 0.3, "head_r": 0.0, "arm_w": 0.125, "arm_len": 0.6})
	stride = 0.5
	arm_swing = 0.32
	# Motion: a climber's low, steady carriage, breathing deep like at
	# altitude; at rest she rolls her neck loose between pitches. The axe
	# chop throws her weight in and follows through, and every spell leans
	# her whole body into it.
	motion_style({
		"breath_rate": 2.0, "breath": 1.3, "sway_rate": 1.0, "sway": 1.2,
		"fidget": "stretch", "fidget_every": 9.0, "fidget_len": 2.0,
		"bounce": 0.25, "hip_roll": 0.3, "swagger": 0.9, "nod": 0.2, "crouch": 0.15,
		"atk_lean": 0.6, "atk_twist": 0.5, "atk_follow": 3.2,
		"cast_snap": 2.3, "cast_accent": "lean",
	})
	lean = 0.12
	for n in torso.get_children() + arm_l.get_children() + arm_r.get_children():
		if n is MeshInstance3D:
			n.material_override = _cream

	# Padded knees and crampon boots with steel teeth and a gold cuff.
	for leg in [leg_l, leg_r]:
		part(box(0.17, 0.1, 0.06), _cream, Vector3(0, -0.47, 0.08), Vector3.ZERO, Vector3.ONE, leg)
		part(box(0.19, 0.15, 0.3), _slate, Vector3(0, -0.85, 0.05), Vector3.ZERO, Vector3.ONE, leg)
		part(box(0.2, 0.04, 0.21), _gold, Vector3(0, -0.76, 0.0), Vector3.ZERO, Vector3.ONE, leg)
		for i in 3:
			for s in [-1.0, 1.0]:
				part(prism(0.03, 0.05, 0.03), _steel, Vector3(0.06 * s, -0.94, -0.06 + i * 0.1), Vector3(180, 0, 0), Vector3.ONE, leg)
		part(prism(0.12, 0.05, 0.04), _steel, Vector3(0, -0.9, 0.22), Vector3(-90, 0, 0), Vector3.ONE, leg)

	# Jacket: gold shoulder panels, a team stripe across the chest, a Home
	# mission patch on the left shoulder and a harness with carabiners.
	for s in [-1.0, 1.0]:
		part(box(0.16, 0.07, 0.3), _gold, Vector3(0.21 * s, 0.7, 0), Vector3(0, 0, -10 * s), Vector3.ONE, torso)
	part(box(0.47, 0.05, 0.31), mat_team, Vector3(0, 0.5, 0), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.14, 0.03, 0.02), _gold, Vector3(0.06, 0.6, 0.16), Vector3.ZERO, Vector3.ONE, torso)
	part(cyl(0.045, 0.045, 0.02, 10), _gold, Vector3(0.07, -0.12, 0), Vector3(0, 0, 90), Vector3.ONE, arm_l)
	part(box(0.48, 0.06, 0.32), _slate, Vector3(0, 0.12, 0), Vector3.ZERO, Vector3.ONE, torso)
	for s in [-1.0, 1.0]:
		part(box(0.05, 0.42, 0.02), _slate, Vector3(0.12 * s, 0.4, 0.155), Vector3.ZERO, Vector3.ONE, torso)
		part(torus(0.018, 0.034, 8), _steel, Vector3(0.2 * s, 0.06, 0.12), Vector3(90, 0, 0), Vector3.ONE, torso)
	# Blasting-charge pouch on the left hip (Rockfall).
	part(box(0.1, 0.12, 0.1), _rope_mat, Vector3(0.25, 0.08, 0.06), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.11, 0.03, 0.11), _gold, Vector3(0.25, 0.15, 0.06), Vector3.ZERO, Vector3.ONE, torso)

	# Head: a visible face under a close cream helmet, the amber glacier visor
	# folded up on the brim, and a loose breath mask at the neck.
	head = pivot(Vector3(0, 0.86, 0.01), torso)
	part(cyl(0.07, 0.08, 0.1, 8), skin, Vector3(0, -0.12, 0), Vector3.ZERO, Vector3.ONE, head)
	part(sphere(0.135, 12), skin, Vector3(0, 0, 0.01), Vector3.ZERO, Vector3(0.95, 1.05, 1.0), head)
	for s in [-1.0, 1.0]:
		part(sphere(0.018, 6), dark, Vector3(0.05 * s, 0.015, 0.128), Vector3.ZERO, Vector3.ONE, head)
		part(box(0.05, 0.012, 0.02), dark, Vector3(0.05 * s, 0.05, 0.13), Vector3(0, 0, -8 * s), Vector3.ONE, head)
	part(box(0.03, 0.04, 0.03), skin, Vector3(0, -0.02, 0.14), Vector3.ZERO, Vector3.ONE, head)
	part(sphere(0.155, 12), _cream, Vector3(0, 0.05, -0.02), Vector3.ZERO, Vector3(1.0, 0.82, 1.05), head)
	part(box(0.3, 0.025, 0.1), _cream, Vector3(0, 0.08, 0.1), Vector3(-6, 0, 0), Vector3.ONE, head)
	part(box(0.03, 0.04, 0.24), _gold, Vector3(0, 0.18, -0.02), Vector3.ZERO, Vector3.ONE, head)
	var visor := glass_mat(AMBER, 0.9, 1.3)
	visor.metallic = 0.8
	visor.roughness = 0.15
	part(box(0.29, 0.085, 0.035), visor, Vector3(0, 0.125, 0.14), Vector3(-30, 0, 0), Vector3.ONE, head)
	part(box(0.12, 0.06, 0.05), _slate, Vector3(0, -0.17, 0.1), Vector3(25, 0, 0), Vector3.ONE, head)

	# Gloves; the ice axe in the right hand. Handle along +Y from the grip,
	# pick toward +Z, adze toward -Z.
	part(sphere(0.075, 8), _slate, Vector3(0, -0.03, 0), Vector3.ZERO, Vector3.ONE, hand_l)
	part(sphere(0.075, 8), _slate, Vector3(0, -0.03, 0), Vector3.ZERO, Vector3.ONE, hand_r)
	_axe = pivot(Vector3(0, -0.04, 0), hand_r)
	_build_axe(_axe)
	# The charge Rockfall lobs, shown in the left hand while it's thrown.
	_charge = pivot(Vector3(0, -0.1, 0.02), hand_l)
	part(sphere(0.06, 8), _rope_mat, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, _charge)
	part(cyl(0.01, 0.01, 0.07, 5), _gold, Vector3(0, 0.07, 0), Vector3.ZERO, Vector3.ONE, _charge)
	_charge.visible = false

	# Tall alpine pack: the inner pack, the outer shell Second Wind drops, a
	# red rope coil on top, a beacon lamp and the grapple launcher on the right.
	_pack = pivot(Vector3(0, 0.44, -0.16), torso)
	part(box(0.3, 0.66, 0.17), _slate, Vector3(0, 0.02, -0.1), Vector3.ZERO, Vector3.ONE, _pack)
	part(box(0.31, 0.04, 0.18), _gold, Vector3(0, -0.2, -0.1), Vector3.ZERO, Vector3.ONE, _pack)
	_shell = pivot(Vector3.ZERO, _pack)
	_build_shell(_shell)
	_coil = pivot(Vector3(0, 0.4, -0.11), _pack)
	part(torus(0.1, 0.17, 18), _rope_mat, Vector3.ZERO, Vector3.ZERO, Vector3(1, 1.6, 1), _coil)
	part(torus(0.09, 0.15, 18), _rope_mat, Vector3(0, 0.06, 0), Vector3(0, 0, 6), Vector3(1, 1.6, 1), _coil)
	part(box(0.05, 0.12, 0.05), _slate, Vector3(0, -0.04, 0), Vector3.ZERO, Vector3.ONE, _coil)
	part(sphere(0.035, 8), mat_core, Vector3(0.1, 0.32, -0.02), Vector3.ZERO, Vector3.ONE, _pack)
	part(cyl(0.008, 0.008, 0.1, 5), _steel, Vector3(0.1, 0.25, -0.02), Vector3.ZERO, Vector3.ONE, _pack)
	_launcher = pivot(Vector3(-0.2, 0.05, -0.1), _pack)
	part(cyl(0.045, 0.05, 0.3, 8), _steel, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, _launcher)
	part(cyl(0.055, 0.055, 0.05, 8), _gold, Vector3(0, 0.16, 0), Vector3.ZERO, Vector3.ONE, _launcher)
	for i in 3:
		var a := TAU * i / 3.0
		part(prism(0.03, 0.08, 0.02), _steel, Vector3(cos(a) * 0.04, 0.22, sin(a) * 0.04), Vector3(0, -rad_to_deg(a), 0), Vector3.ONE, _launcher)
	# Grapple line, shot straight up from the launcher during Peak Drop.
	_line = pivot(Vector3(0, 0.2, 0), _launcher)
	part(cyl(0.012, 0.012, 1.0, 5), _rope_mat, Vector3(0, 0.5, 0), Vector3.ZERO, Vector3.ONE, _line)
	_line.visible = false

	# Death props, drawn in the world (top_level) once Summit falls: the axe
	# on the ground and the rope uncoiling across it.
	_ground_axe = pivot(Vector3.ZERO)
	_build_axe(_ground_axe)
	_ground_axe.top_level = true
	_ground_axe.visible = false
	_ground_rope = pivot(Vector3.ZERO)
	part(box(0.035, 0.03, 1.0), _rope_mat, Vector3(0, 0, 0.5), Vector3.ZERO, Vector3.ONE, _ground_rope)
	part(torus(0.06, 0.12, 14), _rope_mat, Vector3(0, 0, 0), Vector3.ZERO, Vector3(1, 1.5, 1), _ground_rope)
	_ground_rope.top_level = true
	_ground_rope.visible = false
	# The pack shell Second Wind drops, drawn in the world while it falls.
	_drop_shell = pivot(Vector3.ZERO)
	_build_shell(_drop_shell)
	_drop_shell.top_level = true
	_drop_shell.visible = false

	_pennant = pivot(Vector3(0.222, 0.7, -0.11), _pack)
	_rack_l = pivot(Vector3(0.25, 0.1, -0.03), hips)
	_rack_r = pivot(Vector3(-0.25, 0.1, 0.02), hips)
	_rope_end = pivot(Vector3(0.075, 0.0, -0.15), _coil)


func _build_axe(p: Node3D) -> void:
	part(cyl(0.022, 0.026, 0.78, 6), _rope_mat, Vector3(0, 0.27, 0), Vector3.ZERO, Vector3.ONE, p)
	part(cyl(0.028, 0.028, 0.12, 6), _gold, Vector3(0, 0.0, 0), Vector3.ZERO, Vector3.ONE, p)
	part(prism(0.03, 0.08, 0.03), _steel, Vector3(0, -0.15, 0), Vector3(180, 0, 0), Vector3.ONE, p)
	var head_n := pivot(Vector3(0, 0.66, 0), p)
	if p == _axe:
		head_n.name = "AxeHead"
	part(box(0.045, 0.06, 0.12), _steel, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, head_n)
	part(box(0.035, 0.05, 0.22), _axe_glint, Vector3(0, -0.04, 0.15), Vector3(-22, 0, 0), Vector3.ONE, head_n)
	part(box(0.1, 0.035, 0.1), _axe_glint, Vector3(0, 0.0, -0.11), Vector3.ZERO, Vector3.ONE, head_n)


func _build_shell(p: Node3D) -> void:
	part(box(0.36, 0.7, 0.08), _cream, Vector3(0, 0.03, -0.22), Vector3.ZERO, Vector3.ONE, p)
	for s in [-1.0, 1.0]:
		part(box(0.05, 0.7, 0.2), _cream, Vector3(0.17 * s, 0.03, -0.12), Vector3.ZERO, Vector3.ONE, p)
	part(box(0.37, 0.05, 0.09), _gold, Vector3(0, 0.12, -0.23), Vector3.ZERO, Vector3.ONE, p)
	part(box(0.2, 0.18, 0.05), _cream, Vector3(0, -0.12, -0.28), Vector3.ZERO, Vector3.ONE, p)


func on_cast(kind: String) -> void:
	if dying:
		return
	# Online puppets also send a "dash" cast when a dash starts; don't let it
	# restart the move the ability itself already started (or start a rise).
	if kind == "dash" and (cast_key == "R" or _r_phase != 0 or (_act == cast_key and _act_t < 0.6)):
		return
	super.on_cast(kind)
	match cast_key:
		"Q", "W", "E":
			_act = cast_key
			_act_t = 0.0
		"R":
			_act = ""
			if _r_phase == 0:
				_r_phase = 1
				_r_t = 0.0
				_r_seen_jump = false


func _strike_variant() -> bool:
	return (_next_swing if _preview_hit else _swing) == 0


func on_attack() -> void:
	super.on_attack()
	_swing = _next_swing
	_next_swing = 1 - _next_swing


func on_death() -> void:
	if dying:
		return
	_end_peak_drop()
	_act = ""
	_death_hand = hand_r.global_position if is_inside_tree() else Vector3.ZERO
	super.on_death()


func on_revive() -> void:
	if not dying:
		return
	# Before super, which poses and syncs the body: everything is back at once.
	_axe.visible = true
	_ground_axe.visible = false
	_ground_rope.visible = false
	_drop_shell.visible = false
	_coil.visible = true
	_act = ""
	_end_peak_drop()
	super.on_revive()


func _end_peak_drop() -> void:
	_r_phase = 0
	_r_t = 0.0
	hips.visible = true
	position = Vector3.ZERO
	_line.visible = false


func _unit():
	var c = get_parent()
	return c if c != null and is_instance_valid(c) else null


func _pose(delta: float) -> void:
	pose_humanoid()
	var c = _unit()
	var t := time
	var still := idle_weight()
	var busy := _act != "" or _r_phase != 0
	_act_t += delta

	# ---- carry pose: axe on the shoulder at rest, lower while walking.
	var carry_x := lerpf(-0.95, -0.45, minf(stride_scale, 1.0)) + step * 0.12
	arm_r.rotation = Vector3(carry_x, 0, -0.12)
	_axe.rotation = Vector3(lerpf(0.25, 1.1, minf(stride_scale, 1.0)), 0, 0)
	_axe_glint.emission_energy_multiplier = 0.2

	# ---- idle (2.6 s loop): weight on one leg, glance up, check the rope.
	if not busy and still > 0.01:
		var ph := fposmod(t, IDLE_LOOP) / IDLE_LOOP
		hips.position.x += 0.035 * still
		torso.rotation.z -= 0.04 * still
		leg_r.rotation.z = -0.06 * still
		leg_l.rotation.z = 0.02 * still
		var look := sin(PI * ease01((ph - 0.12) / 0.3))
		head.rotation = Vector3(-0.38 * look * still, 0.15 * look * still, 0)
		var reach := sin(PI * ease01((ph - 0.5) / 0.28))
		_arm(arm_l, Vector3(-2.96, 0.25, -0.39), reach * still * windup_free())
		if time > 0.0:
			var scan := flourish()
			head.rotation.y += (0.52 * look + 0.62 * reach) * still + 0.48 * scan
			torso.rotation.y += (0.18 * look - 0.26 * reach) * still * windup_free()
			arm_l.rotation.z += 0.23 * scan

	else:
		head.rotation = Vector3.ZERO
		leg_r.rotation.z = 0.0
		leg_l.rotation.z = 0.0

	# ---- rope coil sways with the step and breathes at rest.
	_coil.rotation = Vector3(0, 0, gait_wave(0.6) * 0.14 + sin(t * 1.3) * 0.02 * still)
	_coil.position.y = 0.4 + absf(gait_wave()) * 0.02

	# ---- basic attack: overhead chop and a side swing of the pick, alternating.
	_attack_pose()

	# A different cast can interrupt the throw before its release.
	_charge.visible = false
	# ---- abilities.
	match _act:
		"Q":
			_pose_q(_act_t)
		"W":
			_pose_w(_act_t)
		"E":
			_pose_e(_act_t, c)
	_pose_r(delta, c)
	if time > 0.0:
		_climbing_gear(still)
		torso.rotation.z -= 0.05 * gait_wave(PI * 0.5)
		head.rotation.y -= 0.09 * gait_wave(-0.35)


	# ---- passive: pack shell and the breath layer.
	_pose_passive(delta, c)

	if stunned:
		head.rotation.z = sin(t * 6.0) * 0.12
	else:
		head.rotation.z = 0.0


# Phase offsets keep the metal racks close to the belt. The loose rope
# and the cloth pennant carry on swinging after the heavy pack stops.
func _climbing_gear(still: float) -> void:
	var trail := gait_wave(-0.72)
	var sway := gait_wave(0.84)
	var breath := sin(time * 2.0 - 0.64) * still
	var lag := sin(PI * attack_kick) * ease01(attack_kick * 2.0)
	var lift := 0.0
	var snap := 0.0
	match _act:
		"Q":
			lift = sin(TAU * _act_t / Q_TOTAL) * 0.46
		"W":
			lift = sin(TAU * _act_t / W_TOTAL)
			snap = sin(PI * clampf((_act_t - W_WINDUP) / 0.24, 0.0, 1.0))
		"E":
			lift = sin(TAU * _act_t / (E_CROUCH + E_AIR + E_LAND))
			snap = sin(PI * clampf((_act_t - E_CROUCH - E_AIR) / E_LAND, 0.0, 1.0))
	if _r_phase == 1:
		lift = ease01(_r_t / 0.22)
	elif _r_phase == 3:
		snap = sin(PI * clampf((_r_t - R_DROP) / R_LAND, 0.0, 1.0))
	var swing := 0.24 * lift - 0.34 * snap - 0.25 * lag
	_rack_l.rotation = Vector3(0.33 * trail + swing, 0, 0.14 * sway)
	_rack_r.rotation = Vector3(-0.33 * trail + swing, 0, -0.12 * sway)
	_rope_end.rotation = Vector3(0.37 * gait_wave(-1.05) + 1.3 * swing, 0, 0.29 * sway + 0.14 * breath)
	_pennant.rotation = Vector3(0.19 * breath + 0.42 * sway, 0.52 * move_blend, -0.22 * trail + swing)
	_coil.rotation.x = 0.34 * swing
	_coil.rotation.z += 0.08 * lag + 0.07 * lift


## 1 when no attack wind-up is holding the arms, easing to 0 while one is.
func windup_free() -> float:
	return 1.0 - maxf(windup_blend, attack_kick)


func _attack_pose() -> void:
	if windup_blend <= 0.0 and attack_kick <= 0.0:
		return
	var wb := ease01(windup_blend) * (1.0 - ease01(attack_kick * 3.0))
	var k := ease01(attack_kick * 1.4)
	var follow := sin(attack_kick * PI) * k
	if _next_swing == 0:
		# Overhead chop: the axe hoisted high behind the head.
		_arm(arm_r, Vector3(-2.73, -0.18, -0.36), wb)
		_axe.rotation.x = lerpf(_axe.rotation.x, 1.89, wb)
		_arm(arm_l, Vector3(-0.92, 0.0, 0.86), wb)
		torso.rotation.x -= 0.12 * wb
	else:
		# Side swing: drawn back and out to the right, pick facing forward.
		_arm(arm_r, Vector3(-0.85, -0.45, -1.21), wb)
		_axe.rotation = _axe.rotation.lerp(Vector3(2.4, -1.57, 0), wb)
		torso.rotation.y -= 0.5 * wb
	if k > 0.0:
		if _strike_variant():
			_arm(arm_r, Vector3(-1.12 + 0.24 * follow, -0.5 + 0.42 * follow, -0.16), k)
			_axe.rotation.x = lerpf(_axe.rotation.x, 3.16 - 0.24 * follow, k)
			torso.rotation.x += 0.33 * k + 0.09 * follow
			hips.position.y -= 0.05 * k
		else:
			_arm(arm_r, Vector3(-1.42, 0.18 + 0.86 * follow, 0.28), k)
			_axe.rotation = _axe.rotation.lerp(Vector3(2.6, -1.57, 0), k)
			torso.rotation.y += 0.45 * k
		_arm(arm_l, Vector3(0.43, 0, 0.96), k)


## Rockfall: hand to the hip pouch, underhand lob forward, recover.
func _pose_q(at: float) -> void:
	if at >= Q_TOTAL:
		_act = ""
		_charge.visible = false
		return
	var w := 1.0 - ease01((at - Q_LOB) / (Q_TOTAL - Q_LOB))
	var grab := ease01(at / 0.055)
	var lob := ease01((at - 0.05) / 0.14)
	var arc := ease01((at - 0.17) / 0.13)
	var x := lerpf(0.51, -1.67 - 0.47 * arc, lob)
	_arm(arm_l, Vector3(x, 0.64 - 0.14 * arc, 0.14 + 0.56 * sin(PI * lob)), grab * w)
	_arm(arm_r, Vector3(0.36, 0, -0.54), lob * w)
	_axe.rotation.x = lerpf(_axe.rotation.x, 0.74, lob * w)
	torso.rotation.y += lerpf(0.32 * grab, -0.41, lob) * w
	torso.rotation.x += lerpf(0.18 * grab, -0.12, lob) * w
	head.rotation.x -= 0.28 * arc * w
	hips.position.y -= 0.05 * grab * (1.0 - lob) * w
	leg_l.rotation.x -= 0.32 * lob * w
	leg_r.rotation.x += 0.18 * lob * w
	_charge.visible = at > 0.05 and at < Q_LOB - 0.02


## Axe Drop: two-handed raise for the wind-up (axe head glints), slam, recover.
func _pose_w(at: float) -> void:
	if at >= W_TOTAL:
		_act = ""
		return
	# Set the grip early. The cone connects at W_WINDUP, so finish
	# the downswing there and let the shoulders follow the pick.
	var up := ease01(at / (W_WINDUP - W_SLAM))
	var down := ease01((at - W_WINDUP + W_SLAM) / W_SLAM)
	var settle := ease01((at - W_WINDUP) / 0.075)
	var w := 1.0 - ease01((at - W_WINDUP - W_SLAM) / (W_TOTAL - W_WINDUP - W_SLAM))
	var grip := ease01(at / 0.07) * w
	var x := lerpf(lerpf(-1.02, -2.94, up), -1.12 + 0.08 * settle, down)
	_arm(arm_r, Vector3(x, 0.0, 0.38), grip)
	_arm(arm_l, Vector3(x - 0.08, 0.0, -0.43), grip)
	_axe.rotation.x = lerpf(_axe.rotation.x, lerpf(1.05, 2.74 + 0.31 * down, up) - 0.15 * settle, grip)
	torso.rotation.x += (-0.21 * up + 0.78 * down + 0.07 * settle) * w
	head.rotation.x += (-0.26 * up + 0.48 * down) * w
	hips.position.y -= 0.18 * down * w
	leg_l.rotation.x -= 0.78 * down * w
	leg_r.rotation.x += 0.72 * down * w
	_axe_glint.emission_energy_multiplier = 0.2 + 4.5 * up * (1.0 - down) + 2.0 * down * w


## Bound: crouch, 0.4 s in the air with the knees tucked, crampons-first
## landing with a skid.
func _pose_e(at: float, _c) -> void:
	var total := E_CROUCH + E_AIR + E_LAND
	if at >= total:
		_act = ""
		return
	var crouch := ease01(at / E_CROUCH) * (1.0 - ease01((at - E_CROUCH) / 0.06))
	var u := clampf((at - E_CROUCH) / E_AIR, 0.0, 1.0)
	var air := sin(PI * u) if at > E_CROUCH and at < E_CROUCH + E_AIR else 0.0
	var land_t := at - E_CROUCH - E_AIR
	var land := 0.0
	if land_t > 0.0:
		land = (1.0 - ease01(land_t / E_LAND)) * ease01(land_t / 0.04)
	hips.position.y += 0.75 * air - 0.12 * crouch - 0.16 * land
	leg_l.rotation.x -= 0.69 * crouch
	leg_r.rotation.x += 0.67 * crouch
	var tuck := sin(PI * u) if air > 0.0 else 0.0
	leg_l.rotation.x = lerpf(leg_l.rotation.x, -1.22, tuck)
	leg_r.rotation.x = lerpf(leg_r.rotation.x, -0.52, tuck)
	leg_l.position.y += 0.18 * tuck
	leg_r.position.y += 0.12 * tuck
	torso.rotation.x += 0.35 * crouch + 0.18 * air + 0.4 * land
	_arm(arm_l, Vector3(-1.3 * air + 0.5 * crouch - 0.6 * land, 0, 0.5 + 0.6 * land), maxf(maxf(air, crouch), land))
	_arm(arm_r, Vector3(-1.57, -0.72, -0.38), air)
	_arm(arm_l, Vector3(0.64, 0.0, 1.12), air)
	_axe.rotation.x = lerpf(_axe.rotation.x, 0.74, air)
	torso.rotation.y += 0.33 * air - 0.28 * land
	head.rotation.x -= 0.21 * air
	hips.position.z -= 0.11 * land
	# The skid: front foot planted ahead, back leg long.
	leg_l.rotation.x -= 0.8 * land
	leg_r.rotation.x += 0.76 * land


## Peak Drop: grapple up out of frame, away while the unit is airborne, then
## an axe-first drop and a heavy landing.
func _pose_r(delta: float, c) -> void:
	var jumping: bool = c != null and c.get("jump_time") != null and c.jump_time > 0.0 and c.get("jump_origin") != Champion.JumpOrigin.CARRIED
	if _r_phase == 0:
		if not jumping:
			return
		# A puppet may receive its airborne snapshot before its cast event.
		_r_phase = 1
		_r_t = 0.0
	_r_t += delta
	if jumping:
		_r_seen_jump = true
	match _r_phase:
		1:
			# Fire the grapple straight up, grab the line, get yanked away.
			var shoot := ease01(_r_t / 0.1)
			var yank := clampf((_r_t - 0.1) / (R_RISE - 0.1), 0.0, 1.0)
			_line.visible = true
			_line.scale = Vector3(1, maxf(R_HEIGHT * shoot, 0.01), 1)
			_arm(arm_l, Vector3(-3.0, 0, -0.15), ease01(_r_t / 0.08))
			_arm(arm_r, Vector3(-0.3, 0, -0.4), shoot)
			position.y = R_HEIGHT * yank * yank * yank
			leg_l.rotation.x = 0.15 * yank
			leg_r.rotation.x = -0.1 * yank
			torso.rotation.x -= 0.19 * shoot
			head.rotation.x -= 0.56 * shoot
			arm_r.rotation.z -= 0.61 * yank
			leg_l.rotation.z += 0.34 * yank
			leg_r.rotation.z -= 0.27 * yank
			if _r_t >= R_RISE:
				_r_phase = 2
				_r_t = 0.0
		2:
			# Out of sight until the unit lands (or R_AWAY with no jump state).
			hips.visible = false
			_line.visible = false
			position.y = R_HEIGHT
			var done := (_r_seen_jump and not jumping) or (not _r_seen_jump and _r_t >= R_AWAY - R_RISE)
			if done:
				_r_phase = 3
				_r_t = 0.0
		3:
			hips.visible = true
			var fall := ease01(_r_t / R_DROP)
			var land_t := _r_t - R_DROP
			position.y = 9.0 * (1.0 - fall * fall) if land_t < 0.0 else 0.0
			# Axe first: hoisted overhead in the fall, driven down on impact.
			var hit := ease01((_r_t - R_DROP * 0.36) / (R_DROP * 0.64))
			var rec := ease01((land_t - 0.12) / (R_LAND - 0.12)) if land_t > 0.0 else 0.0
			var w := 1.0 - rec
			_arm(arm_r, Vector3(lerpf(-2.9, -1.14, hit), 0, 0.36), w)
			_arm(arm_l, Vector3(lerpf(-2.9, -1.22, hit), 0, -0.43), w)
			_axe.rotation.x = lerpf(_axe.rotation.x, lerpf(3.07, 2.92, hit), w)
			hips.position.y -= 0.24 * hit * w
			torso.rotation.x += lerpf(-0.15, 0.65, hit) * w
			leg_l.rotation.x -= lerpf(0.5, 0.96, hit) * w
			leg_r.rotation.x += lerpf(-0.4, 0.87, hit) * w
			if _r_t >= R_DROP + R_LAND:
				_end_peak_drop()


## Second Wind: smaller pack (no outer shell) while the unit's
## `second_wind_active` is true; the shell drops when it turns on.
func _pose_passive(delta: float, c) -> void:
	var on := false
	if c != null:
		var v = c.get("second_wind_active")
		on = v != null and bool(v)
	if not _sw_known:
		_sw_known = true
		_sw_prev = on
	if on and not _sw_prev and not dying:
		_sw_t = 0.0
		_start_shell_drop()
	_sw_prev = on
	_shell.visible = not on
	var s := 0.84 if on else 1.0
	_pack.scale = _pack.scale.lerp(Vector3(s, s, s), minf(1.0, delta * 10.0)) if delta > 0.0 else Vector3(s, s, s)
	_sw_t += delta
	if _sw_t < PASSIVE_LAYER:
		# Unbuckle, roll the shoulders, big breath in (upper body only).
		var u := _sw_t / PASSIVE_LAYER
		var roll := sin(u * TAU)
		var breath := sin(PI * u)
		arm_l.rotation.z += 0.35 * roll * breath
		arm_r.rotation.z -= 0.35 * roll * breath
		arm_l.rotation.x += 0.25 * breath
		torso.rotation.x -= 0.18 * breath
		head.rotation.x -= 0.2 * breath
	_tick_shell_drop(delta)


func _start_shell_drop() -> void:
	if not is_inside_tree():
		return
	_drop_shell.global_transform = _shell.global_transform
	_drop_shell.scale = _pack.scale
	PlacedGear.dress(_drop_shell, "summit_shell", team_color)
	_drop_shell.visible = true
	var back := -global_transform.basis.z.normalized()
	_drop_vel = back * 1.2 + Vector3(0, 1.0, 0)
	_drop_spin = Vector3(-4.0, randf_range(-1.5, 1.5), randf_range(-1.0, 1.0))
	_sw_drop_age = 0.0


func _tick_shell_drop(delta: float) -> void:
	if not _drop_shell.visible:
		return
	_sw_drop_age += delta
	if not _drop_shell.is_inside_tree():
		return
	var p := _drop_shell.global_position
	_drop_vel.y -= 14.0 * delta
	p += _drop_vel * delta
	if p.y < 0.1:
		# Bounce once, then rest.
		p.y = 0.1
		_drop_vel = Vector3(_drop_vel.x * 0.4, absf(_drop_vel.y) * 0.3, _drop_vel.z * 0.4)
		_drop_spin *= 0.4
	_drop_shell.global_position = p
	_drop_shell.rotation += _drop_spin * delta
	# Fades by shrinking away after it lands.
	var fade := 1.0 - ease01((_sw_drop_age - 0.9) / 0.6)
	_drop_shell.scale = Vector3.ONE * 0.84 * maxf(fade, 0.001)
	if _sw_drop_age > 1.5:
		_drop_shell.visible = false


# ------------------------------------------------------------------ death

## Sinks to both knees, then slumps sideways against the pack.
func _death_pose(d: float) -> void:
	var a := ease01(d / 0.35)
	var b := ease01((d - 0.4) / 0.4)
	hips.position.y -= hip_height * 0.45 * a
	leg_l.rotation.x = -1.35 * a
	leg_r.rotation.x = -1.35 * a
	torso.rotation.x = 0.3 * a * (1.0 - b) - 0.25 * b
	torso.rotation.z = sin(d * 9.0) * 0.06 * (1.0 - b)
	_arm(arm_l, Vector3(0.1, 0, 0.3 + 0.5 * b), a)
	_arm(arm_r, Vector3(0.1, 0, -0.2), a)
	head.rotation.x = 0.45 * a * (1.0 - b)
	head.rotation.z = 0.35 * b * death_side
	rotation.z = 1.25 * b * death_side
	rotation.x = -0.25 * b
	position.y = -0.05 * ease01((d - 0.8) / 0.2)


## Drops the axe and lets the rope uncoil across the ground.
func _death_extra(d: float) -> void:
	if not is_inside_tree():
		return
	var settle := ease01((d - 0.42) / 0.43)
	var rock := sin(PI * settle)
	_pennant.rotation = Vector3(0.45 * rock, 0.0, 0.72 * settle * death_side)
	_rack_l.rotation = Vector3(0.36 * rock, 0.0, -0.82 * settle * death_side)
	_rack_r.rotation = Vector3(-0.24 * rock, 0.0, -0.94 * settle * death_side)
	_rope_end.rotation = Vector3(-0.7 * ease01(d / 0.5), 0, 0)
	hips.position.y = lerpf(hips.position.y, hip_height * 0.55, settle)
	torso.rotation.y *= 1.0 - settle
	head.rotation.y *= 1.0 - settle
	var base: Transform3D = global_transform
	if get_parent() is Node3D:
		base = (get_parent() as Node3D).global_transform
	var fwd := base.basis.z.normalized()
	var side := base.basis.x.normalized()
	# The axe slips from the hand and lands beside the body.
	if d > 0.08:
		_axe.visible = false
		PlacedGear.dress(_ground_axe, "summit_axe")
		_ground_axe.visible = true
		var u := ease01((d - 0.08) / 0.18)
		var rest := base.origin + fwd * 0.55 - side * 0.35 + Vector3(0, 0.04, 0)
		var start: Vector3 = _death_hand if _death_hand != Vector3.ZERO else rest + Vector3(0, 1.0, 0)
		var bounce := sin(PI * clampf((d - 0.26) / 0.11, 0.0, 1.0))
		_ground_axe.global_position = start.lerp(rest, u) + Vector3.UP * 0.09 * bounce
		_ground_axe.global_basis = Basis.looking_at(fwd, Vector3.UP).rotated(fwd, PI * 0.5 * u)
	# The rope slides off the pack and runs out across the ground.
	if d > 0.5:
		var r := ease01((d - 0.5) / 0.5)
		PlacedGear.dress(_ground_rope, "summit_rope")
		_ground_rope.visible = true
		_ground_rope.global_position = base.origin + side * 0.5 * death_side - fwd * 0.2 + Vector3(0, 0.03, 0)
		_ground_rope.global_basis = Basis.looking_at(-side * death_side + fwd * 0.4, Vector3.UP)
		_ground_rope.scale = Vector3(1, 1, maxf(1.4 * r, 0.01))
	_coil.visible = d < 0.55


## Raise the pick as a summit marker and shade the visor to survey the horizon.
func _entrance_pose(w: float) -> void:
	var t := entrance_t
	var rise := ease01((t - 0.11) / 0.34)
	var shade := ease01((t - 0.27) / 0.29)
	var scan := ease01((t - 0.49) / 0.64)
	var flutter := sin(PI * ease01((t - 0.32) / 0.36))
	var breath := 0.028 * sin(6.0 * t)
	leg_l.rotation.x -= 0.38 * w
	leg_l.rotation.z += 0.23 * w
	leg_r.rotation.z -= 0.42 * w
	hips.position.y -= 0.078 * w * w
	torso.rotation.x += (0.26 - 0.39 * rise + breath) * w
	torso.rotation.y -= 0.24 * rise * w
	head.rotation.y += (0.44 - 0.41 * scan) * w
	head.rotation.x -= 0.12 * rise * w
	_arm(arm_r, Vector3(-0.91 - 0.98 * rise + 0.48 * sin(PI * w), 0.0, -0.49 - 0.54 * rise), w)
	_axe.rotation = _axe.rotation.lerp(Vector3(1.87 * rise, 0.0, 0.23 * rise), w)
	_arm(arm_l, Vector3(-0.42 - 2.09 * shade, -0.18, 0.54 - 0.86 * shade), w)
	_pennant.rotation.z += (0.58 * flutter - 0.17 * scan) * w
	_rope_end.rotation.x += 0.45 * sin(PI * shade) * w
