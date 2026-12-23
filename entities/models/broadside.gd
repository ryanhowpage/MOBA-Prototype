extends ChampionModel
## Broadside, Marksman (Castellan): a tall gunnery officer in a long navy
## greatcoat over a sealed pressure suit, with gold epaulettes and a helmet
## shaped like a two-pointed admiral's hat. She carries a short brass ship's
## cannon at the hip on a shoulder strap and five shells in a rack across her
## back; every shell she has fired is missing from the rack.
## Idle: the cannon low at her right hip, both hands on it. Walk: a level,
## unhurried stride with the coat swinging. Attack: the cannon slams back and
## the muzzle climbs. Reload: the breech opens and her left hand feeds it from
## the rack. Q Both Sides turns side-on with the cannon across the aim;
## W Fresh Rack swings the rack round to the breech and slams it in; E Hard To
## Port is a low sideways slide; R Rolling Barrage plants her feet and drops
## one arm for every row. Death: she goes down on her back and the cannon
## rolls off beside her.

const GOLD := Color(1.0, 0.71, 0.18)
## Half an arm, shoulder to elbow and elbow to wrist (m).
const HALF_ARM := 0.32
## The cannon's place on her hip (torso space); its barrel runs along +Z.
const GUN_AT := Vector3(-0.285, 0.12, 0.02)
## Where the hands hold it (gun space): the upright bar of the rear handle
## and the bar of the carrying handle on top.
const GRIP_R := Vector3(0.0, 0.0, -0.43)
const GRIP_L := Vector3(0.0, 0.185, 0.29)
## The wrist sits this far from the middle of each fist (gun space).
const WRIST_R := Vector3(0.0, 0.03, -0.085)
const WRIST_L := Vector3(0.045, 0.075, -0.035)
## Which way each elbow points when the hands are on the cannon.
const ELBOW_R := Vector3(-0.75, 0.1, -0.7)
const ELBOW_L := Vector3(0.85, -0.45, -0.25)
## How far side-on she stands (radians): right shoulder back.
const BLADE := 0.42
const RACK_AT := Vector3(0.0, 0.43, -0.215)
const SHELLS := 5
## Seconds between two rows of Rolling Barrage, and how long she calls it.
const ROW_TIME := 0.333
const CALL_LEN := 2.0

var _gun: Node3D
var _breech: Node3D
var _rack: Node3D
var _shells: Array[Node3D] = []
## A shell in her left hand while she loads.
var _loader: Node3D
var _coat_l: Node3D
var _coat_r: Node3D
var _coat_b: Node3D
## The sculpted arms bend at the elbow (hold_gun): each sleeve hangs from
## _reach_*, each forearm from _fore_* and each glove from _palm_*, all in
## torso space.
var _reach_l: Node3D
var _fore_l: Node3D
var _palm_l: Node3D
var _reach_r: Node3D
var _fore_r: Node3D
var _palm_r: Node3D
var _muzzle_mat: StandardMaterial3D
## How far each arm is off the cannon (0 on it, 1 free), and the free pose.
var _loose_l := 0.0
var _loose_r := 0.0
var _free_l := Vector3.ZERO
var _free_r := Vector3.ZERO
## Shells in the rack and the reload (0..1, or -1 when she isn't loading). The
## kit sets both every frame through show_rack(); on a model without a kit
## (menus, art tools) the rack stays full.
var _loaded := SHELLS
var _reload := -1.0
## The breech's heat after a shot, for the glow in the muzzle.
var _heat := 0.0
## Fresh Rack's glow in the muzzle, 0 to 1.
var _hot := 0.0
## Which way she slides on Hard To Port: 1 to her left, -1 to her right.
var _slide := 1.0
var _last_at := Vector3.INF
## Wide feet and a low body while Rolling Barrage lasts (0..1).
var _calling := 0.0
## Seconds between two rows of the barrage (the kit sets it: more rows, shorter).
var row_time := ROW_TIME


func _build() -> void:
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "back"
	humanoid({"hip": 1.0, "hip_w": 0.105, "leg_w": 0.13, "torso_w": 0.40, "torso_h": 0.48, "torso_d": 0.25, "head_r": 0.15, "arm_w": 0.11, "arm_len": HALF_ARM * 2.0})
	stride = 0.5
	lean = 0.08
	motion_style({
		"breath_rate": 1.9, "breath": 0.9, "sway_rate": 0.9, "sway": 0.5,
		"fidget": "chest", "fidget_every": 8.0, "fidget_len": 2.4, "bounce": 0.25,
		"hip_roll": 0.15, "swagger": 0.8, "nod": -0.3, "crouch": 0.1, "atk_lean": 0.0,
		"atk_recoil": 0.9, "atk_twist": 0.0, "atk_follow": 2.8, "cast_snap": 3.0, "cast_accent": "lean",
		"cast_amp": 0.4,
	})
	var brass := DarkRelay.hull_mat(Color("C9923A"))
	_muzzle_mat = DarkRelay.glow_mat(GOLD, 0.9)
	# Block version, drawn only without the sculpted mesh.
	part(cyl(0.3, 0.38, 0.62, 12), mat_hull, Vector3(0, -0.3, -0.02), Vector3.ZERO, Vector3.ONE, hips)
	part(box(0.36, 0.05, 0.27), mat_team, Vector3(0, 0.02, 0), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.62, 0.2, 0.08), mat_hull, Vector3(0, 0.22, 0.0), Vector3.ZERO, Vector3.ONE, head)
	part(sphere(0.12, 12), _muzzle_mat, Vector3(0, 0, 0.07), Vector3.ZERO, Vector3.ONE, head)
	_gun = pivot(GUN_AT, torso)
	part(cyl(0.1, 0.12, 1.16, 14), brass, Vector3(0, 0, 0.27), Vector3(90, 0, 0), Vector3.ONE, _gun)
	part(cyl(0.07, 0.07, 0.02, 14), _muzzle_mat, Vector3(0, 0, 0.85), Vector3(90, 0, 0), Vector3.ONE, _gun)
	_rack = pivot(RACK_AT, torso)
	part(box(0.62, 0.05, 0.05), mat_trim, Vector3(0, 0.05, 0), Vector3.ZERO, Vector3.ONE, _rack)
	for i in SHELLS:
		var shell := pivot(Vector3(-0.25 + 0.125 * i, 0, -0.04), _rack)
		shell.rotation.z = (2 - i) * 0.07
		part(cyl(0.02, 0.042, 0.32, 10), brass, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, shell)
		_shells.append(shell)
	_breech = pivot(Vector3(0, 0.095, -0.24), _gun)
	_coat_l = pivot(Vector3(0.15, 0.0, 0.0), hips)
	_coat_r = pivot(Vector3(-0.15, 0.0, 0.0), hips)
	_coat_b = pivot(Vector3(0, 0.0, -0.13), hips)
	_reach_l = pivot(Vector3.ZERO, torso)
	_fore_l = pivot(Vector3.ZERO, torso)
	_palm_l = pivot(Vector3.ZERO, torso)
	_reach_r = pivot(Vector3.ZERO, torso)
	_fore_r = pivot(Vector3.ZERO, torso)
	_palm_r = pivot(Vector3.ZERO, torso)
	_loader = pivot(Vector3(0, -0.02, 0.0), _palm_l)
	_loader.visible = false


## The kit's state: shells in the rack, and the reload from 0 to 1 (below 0
## when she isn't loading). `hot`: Fresh Rack is on, and the barrel glows.
func show_rack(count: int, reload: float, hot := false) -> void:
	_loaded = count
	_reload = reload
	_hot = move_toward(_hot, float(hot), 0.05)


func on_attack() -> void:
	super.on_attack()
	_heat = 1.0


func on_cast(kind: String) -> void:
	super.on_cast(kind)
	if dying:
		return
	if cast_key == "R":
		cast_len = CALL_LEN
	elif cast_key == "Q":
		_heat = 1.0


## Rolling Barrage ended early.
func stop_calling() -> void:
	if cast_key == "R" and cast_pulse > 0.12:
		cast_pulse = 0.12


func on_revive() -> void:
	super.on_revive()
	_reload = -1.0
	_loaded = SHELLS
	_heat = 0.0
	_hot = 0.0
	_calling = 0.0
	_last_at = Vector3.INF


## Snapshot only at an interruption. The new pose takes over in a fixed
## interval, including the free hand if a shell or a signal was cut short.
var _parts: Array[Node3D] = []
var _from_pose: Array[Transform3D] = []
var _previous_cast := ""
var _previous_pulse := 0.0
var _was_loading := false
var _fade_left := 0.0
var _old_hand: Transform3D
var _old_loose := 0.0
var _target_loose := 0.0
var _hand_mix := 0.0
var _round_at := Vector3.ZERO
var _round_turn := Basis.IDENTITY
var _feeding := false


func _transition(delta: float) -> void:
	if _parts.is_empty():
		_parts.assign([hips, torso, head, leg_l, leg_r, _gun, _rack, _breech, _coat_l, _coat_r, _coat_b])
		_from_pose.resize(_parts.size())
	var casting := cast_pulse > 0.0 and not dying
	var loading := _reload >= 0.0 and not casting and not dying
	var cut := _previous_pulse > 0.0 and (cast_key != _previous_cast or cast_pulse > _previous_pulse or _previous_pulse - cast_pulse > delta / cast_len + 0.01)
	if delta <= 0.0:
		_fade_left = 0.0
	elif (dying and death_t == 0.0) or cut or (_was_loading and not loading and _loose_l > 0.0) \
			or (loading and not _was_loading and _reload > 0.05):
		for i in _parts.size():
			_from_pose[i] = _parts[i].transform
		_old_hand = _palm_l.transform
		_old_loose = _loose_l
		_fade_left = 0.12
	_previous_cast = cast_key
	_previous_pulse = cast_pulse
	_was_loading = loading
	_fade_left = maxf(0.0, _fade_left - delta)
	_hand_mix = ease01(_fade_left / 0.12)


func _crossfade() -> void:
	_target_loose = _loose_l
	if _hand_mix > 0.0:
		_loose_l = lerpf(_target_loose, _old_loose, _hand_mix)
		for i in _parts.size():
			var n := _parts[i]
			n.transform = n.transform.interpolate_with(_from_pose[i], _hand_mix)


func _pose(delta: float) -> void:
	_transition(delta)
	_feeding = false
	pose_humanoid()
	_heat = move_toward(_heat, 0.0, delta * 1.6)
	_watch_slide()
	var run := minf(stride_scale, 1.0)
	var still := idle_weight()
	var breath := sin(time * 1.9) * still
	_loose_l = 0.0
	_loose_r = 0.0
	_free_l = Vector3(-0.35, 0.0, 0.18)
	_free_r = Vector3(0.1, 0.0, -0.15)
	_rack.position = RACK_AT
	_rack.rotation = Vector3.ZERO
	_breech.rotation = Vector3.ZERO
	_loader.visible = false
	_gun.position = GUN_AT
	_gun.rotation = Vector3.ZERO
	# She stands side-on behind the cannon, eyes level and ahead.
	var yield_to_cast := 1.0 - ease01(cast_t() * cast_len / 0.14) * cast_env() if cast_pulse > 0.0 else 1.0
	var aim := ease01(windup_blend)
	var age := (1.0 - attack_kick) / (motion.atk_follow if motion != null else 4.0)
	aim = maxf(aim, 1.0 - ease01((age - 0.16) / 0.25)) if attack_kick > 0.0 else aim
	aim *= yield_to_cast
	var blade := lerpf(BLADE, BLADE + 0.12, aim)
	torso.rotation.y -= blade
	head.rotation.y += blade * 0.95
	head.rotation.x -= torso.rotation.x * 0.7
	# Low at the hip; level to fire. The kick comes once the shell is out.
	var kick := ease01((age - 0.06) / 0.05) * (1.0 - ease01((age - 0.12) / 0.24)) if attack_kick > 0.0 else 0.0
	kick *= yield_to_cast * (1.0 - 0.7 * move_blend)
	var pitch := lerpf(0.10 + 0.05 * run + 0.012 * breath, 0.0, aim) - 0.38 * kick
	_gun.rotation = Vector3(pitch, blade, 0.0)
	_gun.position += Vector3(0.0, 0.006 * breath + 0.012 * gait_wave(), 0.0) + Basis(Vector3.UP, blade) * Vector3(0, 0.045 * kick, -0.125 * kick)
	torso.rotation.x -= 0.10 * kick
	hips.position.z -= 0.05 * kick
	var flap := ease01((age - 0.09) / 0.07) * (1.0 - ease01((age - 0.17) / 0.18)) * yield_to_cast
	_coat(run, flap)
	if time > 0.0 and not dying:
		var inspect := motion.fidget_env(time) * still * (1.0 - windup_blend) * yield_to_cast if motion != null else 0.0
		if _reload >= 0.0:
			inspect *= 1.0 - ease01(_reload / 0.12)
		inspect *= 1.0 - aim
		var scan := ease01((flourish_t() - 0.14) / 0.28)
		head.rotation.y += (1.27 - 0.32 * scan) * inspect
		head.rotation.x += 0.31 * inspect - 0.065 * still
		torso.rotation.y += 0.46 * inspect
		_rack.rotation.z += 0.22 * inspect
		_gun.rotation.x += 0.17 * inspect
		torso.rotation.x -= 0.045 * run
		_gun.position.y += 0.034 * aim + 0.022 * run
		hips.position.z -= 0.038 * kick
		head.rotation.x += 0.13 * kick
		_coat_b.rotation.x += 0.31 * flap
		_coat_l.rotation.z += 0.17 * flap
		_coat_r.rotation.z -= 0.21 * flap
	if not dying:
		if _was_loading:
			_feeding = true
			_loading()
		if cast_pulse > 0.0:
			_cast_pose(blade)
		else:
			_calling = 0.0
	for i in _shells.size():
		_shells[i].visible = i < _loaded
	_muzzle_mat.emission_energy_multiplier = 0.9 + 3.2 * _heat * _heat + 0.6 * aim + 1.8 * _hot
	if not dying:
		_crossfade()
	if stunned:
		head.rotation.z = sin(time * 6.0) * 0.1
	hold_gun()


## The coat's three panels swing behind the walk and fly up on a kick.
func _coat(run: float, kick: float) -> void:
	var swish := sin(gait_phase - 0.86) * run
	var air := sin(time * 1.3) * 0.02 if not dying else 0.0
	_coat_l.rotation = Vector3(0.10 * run + 0.17 * swish + 0.10 * kick, 0.0, 0.05 * run + air + 0.05 * kick)
	_coat_r.rotation = Vector3(0.10 * run - 0.17 * swish + 0.10 * kick, 0.0, -0.05 * run + air - 0.05 * kick)
	_coat_b.rotation = Vector3(0.20 * run + 0.05 * absf(swish) + 0.16 * kick, 0.0, 0.21 * swish + air)


## Two passes. Lift the cannon across the belt so the open port is
## within reach, then carry the round outside the shoulder and across.
func _loading() -> void:
	if _reload < 0.0:
		return
	var t := clampf(_reload, 0.0, 1.0)
	var trip := fposmod(t * 2.0, 1.0)
	var open := ease01(t / 0.12) * (1.0 - ease01((t - 0.86) / 0.08))
	var ram := sin(PI * clampf((t - 0.86) / 0.09, 0.0, 1.0))
	var reach := ease01(trip / 0.30) * (1.0 - ease01((trip - 0.38) / 0.40))
	_breech.rotation.x = -1.5 * open + 0.24 * ram
	_gun.position += Vector3(0.14, 0.11, 0.23) * open + Vector3(0, -0.045, 0.02) * ram
	_gun.rotation.x -= 0.26 * open
	_gun.rotation.y -= 0.28 * open
	_rack.rotation.z = -0.18 * reach
	_rack.position += Vector3(0.065, 0.12, 0.015) * reach
	head.rotation.y += (0.90 * reach - 0.56) * open
	head.rotation.x += 0.28 * open
	torso.rotation.y += (0.18 - 0.48 * reach) * open
	torso.rotation.x += 0.09 * open + 0.065 * ram
	_coat_b.rotation.x += 0.16 * ram
	_loose_l = ease01(t / 0.09) * (1.0 - ease01((t - 0.875) / 0.085))
	_loader.visible = trip >= 0.32 and trip < 0.82
	# Pause at either end so contact survives the faster reload upgrade.
	var fetch := ease01(trip / 0.30)
	var feed := ease01((trip - 0.36) / 0.41)
	var u := fetch - feed
	var rack := _rack.transform * _shells[SHELLS - 1].position
	var port := _gun.transform * _breech.position
	var over := Vector3(0.58, 0.30, 0.38) if trip < 0.32 else Vector3(0.41, 0.69, 0.48)
	_round_at = port.bezier_interpolate(over, Vector3(0.58, 0.78, 0.04), rack, u)
	_round_turn = Basis(Vector3.RIGHT, 1.45 * (1.0 - u))


## The ability poses, over the walk and idle.
func _cast_pose(blade: float) -> void:
	var t := cast_t()
	match cast_key:
		"Q":
			# Pivot about the lead heel. The second broadside checks the
			# first one's kick along the same transverse axis.
			var turn := ease01(t / 0.20) * (1.0 - ease01((t - 0.53) / 0.47))
			var volley := ease01((t - 0.12) / 0.10) * (1.0 - ease01((t - 0.22) / 0.25))
			var rock := volley - 0.68 * sin(PI * clampf((t - 0.36) / 0.39, 0, 1))
			hips.rotation.y -= 0.87 * turn
			torso.rotation.y -= (PI * 0.5 - 0.87) * turn
			hips.position.x += 0.13 * rock
			torso.rotation.x -= 0.17 * rock
			head.rotation.y += 1.13 * turn
			leg_l.rotation.x -= 0.36 * turn
			leg_r.rotation.x += 0.36 * turn
			hips.position.y -= 0.064 * turn
			_gun.rotation.x = lerpf(_gun.rotation.x, 0.0, turn) - 0.10 * volley
			_gun.position += Basis(Vector3.UP, blade) * Vector3(0, 0.06 * turn, -0.115 * rock)
			_coat_l.rotation.z += 0.42 * volley
			_coat_r.rotation.z -= 0.42 * volley
			_coat_b.rotation.z -= 0.41 * rock
		"W":
			# The outside slot comes around the right shoulder, catches
			# the open port and kicks the weight down through her knees.
			var out := ease01(t / 0.20) * (1.0 - ease01((t - 0.54) / 0.43))
			var slam := sin(PI * clampf((t - 0.19) / 0.23, 0.0, 1.0))
			_gun.rotation.x += -0.22 * out + 0.28 * slam
			_gun.position.y += 0.08 * out - 0.06 * slam
			_breech.rotation.x = -1.5 * out * (1.0 - ease01((t - 0.30) / 0.16))
			_rack.rotation = Vector3(0.0, 0.76 * out, -1.18 * out)
			var seat := _gun.transform * _breech.position - _rack.basis * _shells[4].position
			_rack.position = RACK_AT.lerp(seat, out) + Vector3(-0.33, 0.10, -0.16) * sin(PI * out)
			torso.rotation.y += 0.38 * out - 0.44 * slam
			hips.position.y -= 0.047 * slam
			head.rotation.y -= 0.70 * out
			head.rotation.x += 0.28 * out
			_coat_b.rotation.x += 0.36 * slam
		"E":
			var low := ease01(t / 0.18) * (1.0 - ease01((t - 0.58) / 0.42))
			var trail := ease01((t - 0.045) / 0.21) * (1.0 - ease01((t - 0.67) / 0.33))
			hips.position.x += 0.12 * _slide * low
			hips.position.y += cos(0.72 * low) - 1.0
			torso.rotation.z += 0.32 * _slide * low
			head.rotation.z -= 0.31 * _slide * low
			var lead := leg_l if _slide > 0 else leg_r
			var trail_leg := leg_r if _slide > 0 else leg_l
			lead.rotation.z += 0.72 * _slide * low
			trail_leg.rotation.z -= 0.34 * _slide * low
			trail_leg.rotation.x += acos(clampf(cos(0.72 * low) / cos(0.34 * low), 0, 1))
			_gun.rotation.x -= 0.16 * low
			_coat_l.rotation.z += (0.86 if _slide < 0.0 else 0.32) * trail
			_coat_r.rotation.z -= (0.86 if _slide > 0.0 else 0.32) * trail
			_coat_b.rotation.z -= 0.55 * _slide * trail
			_coat_b.rotation.x += 0.36 * trail
		"R":
			# Each order is a high preparation, a cut and a shorter recovery.
			# Use the kit's interval for both the six and eight row versions.
			var rows := t * cast_len / row_time
			var beat := fposmod(rows, 1.0)
			var force := floorf(rows) * row_time / cast_len
			_calling = ease01(t / 0.05) * (1.0 - ease01((t - 0.93) / 0.07))
			var drop := ease01((beat - 0.20) / 0.36) * (1.0 - ease01((beat - 0.59) / 0.41))
			_loose_l = _calling
			_free_l = Vector3(-2.92 + (1.40 + 0.55 * force) * drop, 0.22, 0.42 - 0.34 * drop)
			leg_l.rotation.x -= 0.33 * _calling
			leg_r.rotation.x += 0.33 * _calling
			leg_l.rotation.z += 0.15 * _calling
			leg_r.rotation.z -= 0.15 * _calling
			hips.position.y = lerpf(hips.position.y, cos(0.33 * _calling) * cos(0.15 * _calling), _calling)
			var order := drop * _calling * (0.66 + 0.55 * force)
			torso.rotation.y += 0.30 * order
			torso.rotation.x += 0.22 * order - 0.12 * _calling
			head.rotation.x += 0.04 * _calling - 0.12 * order
			_gun.rotation.x -= 0.24 * _calling
			_coat_b.rotation.x += 0.14 * _calling + 0.29 * order
			_coat_l.rotation.z += 0.20 * _calling
			_coat_r.rotation.z -= 0.20 * _calling


## Which side she is moving to, from the ground she covers.
func _watch_slide() -> void:
	if not is_inside_tree():
		return
	var at := global_position
	if _last_at != Vector3.INF:
		var moved := global_basis.orthonormalized().inverse() * (at - _last_at)
		if absf(moved.x) > 0.02 and absf(moved.x) > absf(moved.z) * 0.7 and moved.length() < 2.0:
			_slide = signf(moved.x)
	_last_at = at


## Puts both hands on the cannon where it is now; an arm that is loose hangs
## in its free pose instead. GunAim calls this again after it levels the gun.
func hold_gun() -> void:
	if time > 0.0 and _loose_r == 0.0:
		# Recoil stops against her shoulder before the rear hand runs
		# out of reach. Preserve the barrel direction set by GunAim.
		var limit := HALF_ARM * 1.99 + 0.059
		var right := _gun.transform * (GRIP_R + WRIST_R) - arm_r.position
		_gun.position += right.limit_length(limit) - right
		if _loose_l == 0.0:
			var left := _gun.transform * (GRIP_L + WRIST_L) - arm_l.position
			_gun.position += left.limit_length(limit) - left
	_hold(arm_l, hand_l, _reach_l, _fore_l, _palm_l, GRIP_L, WRIST_L, ELBOW_L, _loose_l, _free_l, _grip_basis_l())
	_hold(arm_r, hand_r, _reach_r, _fore_r, _palm_r, GRIP_R, WRIST_R, ELBOW_R, _loose_r, _free_r, _grip_basis_r())


## A fist on a bar: its Z runs along the bar and its Y back to the wrist.
static func _fist_basis(bar: Vector3, wrist: Vector3) -> Basis:
	var z := bar.normalized()
	var y := (wrist - z * wrist.dot(z)).normalized()
	return Basis(y.cross(z), y, z)


func _grip_basis_l() -> Basis:
	return _fist_basis(Vector3(0, 0, -1), WRIST_L)


func _grip_basis_r() -> Basis:
	return _fist_basis(Vector3(0, 1, 0), WRIST_R)


func _hold(arm: Node3D, hand: Node3D, reach: Node3D, fore: Node3D, palm: Node3D, grip: Vector3, wrist_off: Vector3, out: Vector3, loose: float, free: Vector3, fist: Basis) -> void:
	var from := arm.position
	var gun := _gun.transform
	# On the cannon.
	var held := Transform3D(gun.basis * fist, gun * grip)
	var wrist := gun * (grip + wrist_off)
	var pole := out
	if palm == _palm_l and _hand_mix > 0.0:
		loose = _target_loose
	if palm == _palm_l and _feeding:
		var carry := Transform3D(_round_turn, _round_at - _round_turn * _loader.position)
		held = held.interpolate_with(carry, loose)
		wrist = wrist.lerp(carry * Vector3(0, 0.065, 0), loose)
		pole = out.lerp(Vector3(1, -0.42, 0.1), loose)
	elif loose > 0.0:
		# Free: the straight arm's line, the elbow relaxed a little.
		var turn := Basis.from_euler(free)
		var hang := from + turn * Vector3(0, -HALF_ARM * 1.93, 0)
		var open := Transform3D(turn, hang + turn * Vector3(0, -0.07, 0))
		held = held.interpolate_with(open, loose)
		wrist = wrist.lerp(hang, loose)
		pole = out.lerp(turn * Vector3(0, 0, -1), loose)
	if palm == _palm_l and _old_loose > 0.0 and _hand_mix > 0.0:
		held = held.interpolate_with(_old_hand, _hand_mix)
		wrist = wrist.lerp(_old_hand * Vector3(0, 0.065, 0), _hand_mix)
	var full := HALF_ARM * 1.99
	var d := maxf(from.distance_to(wrist), 0.08)
	var dir := (wrist - from) / d
	if d > full:
		# The shoulder gives a little, then the hand comes off the bar.
		from += dir * minf(d - full, 0.06)
		if d - full > 0.06:
			var short := dir * (d - full - 0.06)
			wrist -= short
			held.origin -= short
		d = full
	var side := (pole - dir * pole.dot(dir)).normalized()
	var elbow := from + dir * d * 0.5 + side * sqrt(maxf(HALF_ARM * HALF_ARM - d * d * 0.25, 0.0))
	reach.transform = Transform3D(_limb_basis(from - elbow, side), from)
	fore.transform = Transform3D(_limb_basis(elbow - wrist, side), elbow)
	palm.transform = held
	# The plain arm follows, for whatever else asks where the hand is.
	arm.basis = Basis(Quaternion(Vector3.DOWN, (held.origin - arm.position).normalized()))
	hand.position = Vector3(0, -(held.origin - arm.position).length(), 0)


## +Y up the limb, +Z toward the side the elbow points to.
static func _limb_basis(up: Vector3, side: Vector3) -> Basis:
	var y := up.normalized()
	var x := y.cross(side).normalized()
	return Basis(x, y, x.cross(y))


## Release first, then a short free fall and a roll on the barrel hoops.
func _death_extra(d: float) -> void:
	var release := ease01((d - 0.09) / 0.15)
	var fall := ease01((d - 0.16) / 0.34)
	var remaining := 1.0 - clampf((d - 0.50) / 0.36, 0, 1)
	var roll := 1.0 - remaining * remaining
	var land := ease01((d - 0.25) / 0.45)
	var bounce := sin(PI * clampf((d - 0.50) / 0.12, 0, 1))
	# Leave clearance for the shell rack and the back of the helmet.
	rotation.x = -PI * 0.5 * land
	position.y = 0.30 * land
	hips.position.y = 1.0 - 0.10 * ease01(d / 0.40) * (1.0 - land)
	torso.rotation = Vector3(-0.09 * land, -BLADE * (1.0 - fall), 0)
	head.rotation = Vector3(0.14 * land, BLADE * (1.0 - fall) + 0.23 * land, 0)
	# The heels settle below the rack, which props up her shoulders.
	leg_l.rotation.x = lerpf(leg_l.rotation.x, 0.23, land)
	leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.24, land)
	leg_l.rotation.z = 0.17 * land
	leg_r.rotation.z = -0.24 * land
	_loose_l = release
	_loose_r = release
	_free_l = Vector3(0.18, 0, 1.24 - 0.27 * land)
	_free_r = Vector3(0.23, 0, -0.48 - 0.39 * land)
	var chest := hips.transform * torso.transform
	var spin := Basis(Vector3.UP, -0.22 + 0.30 * roll) * Basis(Vector3.BACK, 0.20 - 1.38 * roll)
	var rest := Transform3D(spin, Vector3(-0.48 - 0.22 * roll, 0.155 + 0.065 * bounce, -0.74 - 0.33 * roll))
	var root := Transform3D(basis, Vector3(0, position.y, 0))
	var held := root * chest * _gun.transform
	var at := held.interpolate_with(rest, fall)
	at.origin.x -= 0.075 * sin(PI * fall)
	_gun.transform = (root * chest).affine_inverse() * at
	_coat_l.rotation = Vector3(0, 0, 0.36 * fall)
	_coat_r.rotation = Vector3(0, 0, -0.32 * fall)
	_coat_b.rotation = Vector3(-0.1 * fall, 0, 0)
	_muzzle_mat.emission_energy_multiplier = 0.9 * (1.0 - fall)
	_crossfade()
	hold_gun()
