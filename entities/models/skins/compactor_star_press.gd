extends "res://entities/models/compactor.gd"
## Star Press (Flagship), a skin for Compactor: a night shift bin, then a
## violet press with a galaxy in its mouth, then the Diamond Works. The pivots
## hold parts of the skin's mesh (tools/voyager_meshes/skins). What was there
## already carries something new:
##   _door_l/_door_r the doors; from form 2 on each has half a round window
##   _ram            the press plate, with _galaxy turning on its face
##   _cube           the cube in the top: scrap, two crushed planets, pressed starlight
##   hand_l/hand_r   the press plates it slaps with
##   _warn           the beacon, then a star on a pin; _can the oil can, then a star in a jar

var _halo: Node3D  ## The ring of star cubes above the hopper. rotation.y turns it. Form 3 only: empty before.
## The six star cubes on the halo, 0 in front, then round toward the left. Each
## turns about its own middle. Form 3 only.
var _stars: Array[Node3D] = []
var _hopper: Node3D  ## The flap over the back of the hopper, hinged at the rear. rotation.x 0 leans on the cube, 1.05 lies shut.
var _galaxy: Node3D  ## In front of the press plate, facing front: the galaxy (form 2), the furnace (form 3). rotation.z turns it. Empty in form 1.
## Draw it back (position.z 0.06) while someone is inside.


func _build() -> void:
	super()
	_halo = pivot(Vector3(0, 1.45, -0.04), torso)
	for i in 6:
		var a := TAU * i / 6.0
		_stars.append(pivot(Vector3(sin(a) * 0.5, 0, cos(a) * 0.46), _halo))
	_hopper = pivot(Vector3(0, 1.29, -0.4), torso)
	_galaxy = pivot(Vector3(0, 0, 0.2), _ram)
	_on_form()
	acts_recall = true
	motion_style({
		"breath_rate": 1.24, "breath": 0.9, "sway_rate": 0.7, "sway": 0.6,
		"fidget": "rock", "fidget_every": 7.4, "fidget_len": 2.6, "bounce": 0.55,
		"hip_roll": 0.62, "swagger": 0.5, "nod": 0.12, "tilt": 0.35, "crouch": 0.02,
		"atk_lean": 0.5, "atk_twist": 0.3, "atk_recoil": 0.1, "atk_follow": 2.7,
		"cast_snap": 2.0, "cast_accent": "recoil", "cast_amp": 0.2,
	})


## The lamps and the bay change color with the form.
func _on_form() -> void:
	var bay: Color = [Color(1.0, 0.86, 0.5), Color(0.78, 0.56, 1.0), Color(1.0, 0.92, 0.72)][form - 1]
	_bay_mat.albedo_color = bay
	_bay_mat.emission = bay


# The teeth close just after each boot lands. Only the upper works change
# cadence between forms, so the pistons keep the measured ground speed.
var _ring_height := 1.45
var _lid_start := 0.0


func _pose(delta: float) -> void:
	if dying and death_t == 0.0:
		_ring_height = _halo.position.y
		_lid_start = _hopper.rotation.x
		hips.scale = Vector3.ONE
	if not dying and time > 0.0:
		hips.scale = Vector3.ONE
		foot_lift = 0.035 * form
	super(delta)
	if dying or time <= 0.0:
		return
	var run := minf(stride_scale, 1.0)
	var free := (1.0 - _hold_blend) * (1.0 - ease01(maxf(windup_blend, maxf(attack_kick, cast_pulse)) * 4.0))
	free *= ease01((_spit_t - 0.55) / 0.18) * ease01((_chew_t - 0.5) / 0.18)
	var tired := float(form == 1)
	var crown := float(form == 3)
	var cycle := time * 2.05 if form == 1 else (time * 3.05 if form == 2 else time * 3.8)
	var beat := pow(0.5 + 0.5 * sin(cycle), 4.0)
	var strike := pow(absf(sin(gait_phase - 0.23)), 6.0)
	var press := lerpf(beat, strike, run) * free
	var lag := gait_wave(-0.63)
	var swing := gait_wave(-0.15) * (0.13 + 0.16 * form)
	var inspect := ease01(flourish() * 2.3) * free
	var u := flourish_t()
	var lift := smoothstep(0.27, 0.5, u)
	var eat := smoothstep(0.61, 0.79, u)
	var raise_plate := lift - eat
	var rest := free * (1.0 - inspect)
	hips.position.y -= 0.032 * press
	torso.rotation.x += (0.19 * tired - 0.065 * crown + 0.09 * run) * rest + 0.095 * press
	torso.rotation.z += (0.09 * tired * cos(time * 1.13) - 0.065 * lag) * rest
	head.rotation.x += (0.21 * tired - 0.1 * crown) * rest - 0.15 * press
	var reach := -0.17 - 0.21 * (form - 1) - 0.26 * press
	var spread := 0.14 + 0.18 * crown + 0.19 * run - 0.13 * press
	_arm(arm_l, Vector3(reach - swing, -0.24 * press, spread), free)
	_arm(arm_r, Vector3(reach + swing - 0.23 * tired, 0.24 * press, -spread), free)
	hand_l.rotation.y = lerpf(hand_l.rotation.y, -0.72 * press, free)
	hand_r.rotation.y = lerpf(hand_r.rotation.y, 0.72 * press, free)
	# Pinch a bright chip between the plates, examine it, then feed it in.
	if inspect > 0.0:
		_arm(arm_l, Vector3(-1.32 + 0.71 * lift, -1.12 + 1.01 * lift, -0.12 + 0.28 * lift), inspect)
		_arm(arm_r, Vector3(-1.32 - 0.92 * raise_plate + 0.15 * eat, 1.12 - 0.9 * raise_plate, 0.12 - 0.22 * raise_plate), inspect)
		hand_l.rotation.y = lerpf(hand_l.rotation.y, -1.13, inspect)
		hand_r.rotation.y = lerpf(hand_r.rotation.y, 1.13, inspect)
		head.rotation = head.rotation.lerp(Vector3(0.38 - 0.63 * raise_plate, -0.48 * raise_plate, 0.15), inspect)
		torso.rotation = torso.rotation.lerp(Vector3(0.13 - 0.26 * raise_plate + 0.24 * eat, 0.16 * raise_plate, 0), inspect)
	var gap := 0.035 + (0.11 + 0.09 * tired) * (1.0 - press)
	_doors(lerpf(_door_l.rotation.y, gap + 0.14 * inspect * raise_plate, free))
	_ram.position.z = lerpf(_ram.position.z, -0.27 + 0.13 * press, free)
	_cube.position.y = lerpf(_cube.position.y, 1.35 - 0.18 * press + 0.04 * lag * lag, free)
	_cube.rotation.x *= 1.0 - inspect
	var recoil := attack_kick + (cast_env() if cast_pulse > 0.0 else 0.0)
	_hopper.rotation.x = -0.29 * recoil + 0.46 * press * press - 0.11 * run * lag
	_galaxy.position.z = 0.06 if holding != 0 else lerpf(0.2, 0.06, _hold_blend)
	_galaxy.rotation.z = time * 1.16 + 0.24 * press
	_halo.rotation = Vector3(0.09 * lag - 0.17 * recoil, time * 1.57 - 0.23 * lag, -0.14 * lag)
	_halo.position.y = 1.51 + 0.055 * sin(time * 3.8 - 0.7) + 0.09 * run - 0.09 * press + 0.12 * recoil
	_halo.scale = Vector3.ONE
	for i in 6:
		_stars[i].rotation = Vector3(time * 1.7 + i, time * 2.3, 0.4 * sin(time * 3.0 + i))
	_warn.rotation.y = time * 2.0 + 0.42 * press if _hold_blend == 0.0 and cast_pulse == 0.0 else _turn
	_lamp_mat.emission_energy_multiplier *= 1.0 - tired * free * pow(0.5 + 0.5 * sin(time * 19.0 + sin(time * 7.0)), 6.0)
	_bay_mat.emission_energy_multiplier += 1.7 * press
	_level_foot(leg_l, _foot_l)
	_level_foot(leg_r, _foot_r)


# Borrow the sky's loose gems for the inspection and the last spill.
# Save their cloth coordinates once, including the slim flattened bases.
var _cloth: Array[Transform3D] = []
var _loose := false
var _shine_home := Transform3D.IDENTITY
var _packed := false


func _scatter(active: bool) -> void:
	if active == _loose:
		return
	var net: Node3D = props["sky/net"]
	if _cloth.is_empty():
		for i in net.get_child_count():
			_cloth.append(net.get_child(i).transform)
	for i in _cloth.size():
		var piece: Node3D = net.get_child(i)
		piece.visible = not active
		piece.transform = _cloth[i]
	_loose = active


func _gem_at(i: int, at: Vector3, size: float, spin: float) -> void:
	var gem: Node3D = props["sky/net"].get_child(i)
	gem.visible = size > 0.01
	gem.transform = Transform3D(Basis(Vector3.UP, spin).scaled(Vector3.ONE * maxf(size, 0.001)), at)


func _recall_pose(w: float) -> void:
	if not props.has("sky"):
		return
	var sky: Node3D = props["sky"]
	var net: Node3D = props["sky/net"]
	if fx != null:
		fx.visible = true
	if _packed:
		net.get_child(1).transform = _shine_home
		_packed = false
	if dying:
		return
	if w <= 0.0:
		var u := flourish_t()
		var chip := flourish() * smoothstep(0.14, 0.25, u) * (1.0 - smoothstep(0.73, 0.81, u)) * (1.0 - _hold_blend)
		sky.visible = chip > 0.001
		_scatter(sky.visible)
		if sky.visible:
			sky.transform = Transform3D.IDENTITY
			net.transform = Transform3D.IDENTITY
			var plate := arm_r.transform * hand_r.transform * Vector3(0, -0.14, 0.11)
			var feed := plate.lerp(Vector3(0, 0.56, 0.4), smoothstep(0.65, 0.79, u))
			_gem_at(1, hips.transform * torso.transform * feed, 4.8 * chip, time * 6.0)
		return
	_scatter(false)
	sky.visible = true
	var t := recall_t
	var end := maxf(0.0, 1.5 - recall_left)
	var scoop := smoothstep(0.03, 0.48, t)
	var up := smoothstep(0.47, 1.05, t)
	var left := smoothstep(1.02, 1.72, t)
	var right := smoothstep(1.83, 2.54, t)
	var tuck := smoothstep(2.63, 3.35, t)
	var wait := sin(t * 4.1) * tuck * (1.0 - smoothstep(0.0, 0.5, end))
	var hop := sin(PI * smoothstep(0.0, 0.61, end))
	var inside := smoothstep(0.19, 0.69, end)
	var shut := smoothstep(0.49, 0.83, end)
	var pack := smoothstep(0.8, 1.12, end)
	var shoot := smoothstep(1.16, 1.5, end)
	var bend := scoop - 0.82 * up + 0.37 * tuck - 0.42 * hop
	var size := 1.0 - 0.999 * inside * w
	hips.scale = Vector3.ONE * size
	hips.position = hips.position.lerp(Vector3(0, (0.56 - 0.12 * bend) * size + 0.38 * hop + 0.05, -0.13 * bend), w)
	torso.rotation = torso.rotation.lerp(Vector3(0.73 * bend + 0.075 * wait, 0.34 * (left - right), 0.16 * (right - left)), w)
	head.rotation = head.rotation.lerp(Vector3(0.35 - 0.32 * up, -0.45 * (left - right), 0.16 * wait), w)
	var pull := -0.29 - 0.82 * scoop + 0.6 * up
	var fold_l := sin(PI * left)
	var fold_r := sin(PI * right)
	_arm(arm_l, Vector3(pull - 0.46 * fold_l - 0.23 * tuck - 0.42 * hop, -0.88 * fold_l, 0.04 + 0.18 * left), w)
	_arm(arm_r, Vector3(pull - 0.46 * fold_r - 0.36 * tuck - 0.42 * hop, 0.88 * fold_r, -0.04 - 0.14 * right), w)
	leg_l.rotation.x -= 0.93 * hop * w
	leg_r.rotation.x += 0.55 * hop * w
	if fx != null:
		fx.visible = size > 0.45
	sky.position = Vector3(0, 0.035 + 0.12 * pack + 0.97 * shoot, 0.09 * (1.0 - tuck))
	sky.rotation.y = 0.12 * wait + 0.79 * pack + 2.1 * shoot
	sky.scale = Vector3.ONE * maxf(0.001, w * (0.36 + 0.64 * scoop - 0.61 * pack))
	net.position = Vector3(0, 0.02 + 0.09 * (up - right), 0)
	if pack > 0.0:
		var shine: Node3D = net.get_child(1)
		_shine_home = shine.transform
		_packed = true
		shine.position = _shine_home.origin.lerp(Vector3(0, 0.76, 0), pack)
		shine.scale = _shine_home.basis.get_scale().lerp(Vector3.ONE * 25.0, pack)
	for i in 4:
		var side: Node3D = props["sky/side_%d" % i]
		var fold := left if i == 1 else right
		if i == 0:
			fold = shut
		elif i == 2:
			fold = tuck
		var lip := 1.32 * (up - fold) + 0.13 * wait * (1.0 - fold)
		side.basis = Basis(Vector3.UP, i * PI * 0.5) * Basis(Vector3.RIGHT, -lerpf(lip + 3.1 * fold, PI * 0.5, pack))
		side.scale = Vector3(1.0 - 0.5 * pack if i % 2 == 0 else 1.0, 1, 1.0 + pack)


func _death_extra(d: float) -> void:
	super(d)
	var burst := ease01(d / 0.26)
	_settle(_door_l, Vector3(0, 1.72 + 0.21 * sin(18.0 * d) * (1.0 - d), 0), burst)
	_settle(_door_r, Vector3(0, -1.68, 0), ease01((d - 0.04) / 0.26))
	_halo.scale = Vector3.ONE * (1.0 - 0.999 * ease01(d / 0.45))
	_halo.position.y = lerpf(_ring_height, 1.29, burst)
	_hopper.rotation.x = lerpf(_lid_start, 0.35, ease01(d / 0.54))
	_galaxy.position.z = 0.2 - 0.14 * burst
	_bay_mat.emission_energy_multiplier = 2.6 * (1.0 - smoothstep(0.2, 0.7, d))
	if not props.has("sky"):
		return
	_scatter(true)
	var sky: Node3D = props["sky"]
	sky.visible = true
	sky.transform = Transform3D.IDENTITY
	props["sky/net"].transform = Transform3D.IDENTITY
	for i in range(2, 15):
		var p := smoothstep(0.09 + 0.019 * i, 0.62 + 0.023 * i, d)
		var side := 1.0 if i % 2 == 0 else -1.0
		var at := Vector3(side * (0.82 + 0.31 * sin(i * 4.3)) * sin(1.9 * p), 0.93 + p * (1.18 + 0.35 * cos(i)), 0.45 + 0.39 * sin(PI * p + i * 0.4))
		_gem_at(i, at, (4.2 + sin(i)) * sin(PI * p), d * 8.0 + i)
	var drop := clampf((d - 0.53) / 0.26, 0.0, 1.0)
	var bounce := sin(PI * smoothstep(0.79, 0.94, d))
	_gem_at(1, Vector3(0.14 * drop, 0.76 - 0.69 * drop * drop + 0.12 * bounce, 0.53 + 0.45 * drop), 5.6 * smoothstep(0.4, 0.54, d), 4.0 * drop + bounce)


func on_revive() -> void:
	super()
	if props.has("sky"):
		_scatter(false)
		props["sky"].visible = false
	if fx != null:
		fx.visible = true
