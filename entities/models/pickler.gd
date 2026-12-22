extends ChampionModel
## The Pickler, Goobler's pet: a four-legged star-probe the size of a large dog.
## Dark hull plates, a glowing team-colored reactor core in its chest, a
## sensor ring slowly turning round its head, and short thruster fins. It
## crouches while winding up (and before Intercept Course), lunges on each
## ram, and its core flares on Solar Flare and swells red on Red Giant (the
## pet scales the whole model up for that).

var _body: Node3D
var _legs: Array = []
var _ring: Node3D
var _core_mat: StandardMaterial3D
var _core: MeshInstance3D
var _eye_mat: StandardMaterial3D
var _dish: Node3D
var _wing_l: Node3D
var _wing_r: Node3D
var _whip_l: Node3D
var _whip_r: Node3D
var _flag: Node3D


func _build() -> void:
	_body = pivot(Vector3(0, 0.55, 0))
	# Hull: a long armored body with a raised spine plate.
	part(box(0.46, 0.3, 0.86), mat_hull, Vector3(0, 0, 0), Vector3.ZERO, Vector3.ONE, _body)
	part(box(0.3, 0.08, 0.7), mat_trim, Vector3(0, 0.19, -0.02), Vector3.ZERO, Vector3.ONE, _body)
	part(box(0.48, 0.04, 0.5), mat_team, Vector3(0, -0.04, 0.02), Vector3.ZERO, Vector3.ONE, _body)
	# Reactor core glowing through a chest port, in the team's color.
	_core_mat = DarkRelay.glow_mat(team_color.lerp(Color.WHITE, 0.25), 3.0)
	part(cyl(0.16, 0.16, 0.06, 16), mat_trim, Vector3(0, -0.02, 0.44), Vector3(90, 0, 0), Vector3.ONE, _body)
	_core = part(sphere(0.12, 14), _core_mat, Vector3(0, -0.02, 0.45), Vector3.ZERO, Vector3.ONE, _body)
	# Thruster fins at the back.
	for s in [-1.0, 1.0]:
		part(prism(0.04, 0.22, 0.26), mat_trim, Vector3(0.2 * s, 0.14, -0.4), Vector3(0, 0, 20 * s), Vector3.ONE, _body)
		part(cyl(0.05, 0.03, 0.1, 8), mat_tint, Vector3(0.12 * s, 0.0, -0.47), Vector3(90, 0, 0), Vector3.ONE, _body)
	# Head: a rounded sensor pod with a visor slit and a turning ring.
	head = pivot(Vector3(0, 0.16, 0.5), _body)
	part(sphere(0.18, 14), mat_hull, Vector3.ZERO, Vector3.ZERO, Vector3(1, 0.85, 1.15), head)
	_eye_mat = DarkRelay.glow_mat(tint.lerp(DarkRelay.SIGNAL, 0.5), 2.6)
	part(box(0.22, 0.04, 0.04), _eye_mat, Vector3(0, 0.02, 0.18), Vector3.ZERO, Vector3.ONE, head)
	_ring = pivot(Vector3(0, 0.0, 0.0), head)
	part(torus(0.24, 0.27, 24), mat_tint, Vector3.ZERO, Vector3(90, 0, 0), Vector3(1, 1, 0.5), _ring)
	for i in 3:
		var a := TAU * i / 3.0
		part(sphere(0.03, 6), mat_core, Vector3(cos(a) * 0.255, sin(a) * 0.255, 0), Vector3.ZERO, Vector3.ONE, _ring)
	hip_height = 0.47
	stride = 0.6
	# Four legs, front and back, each with a padded foot.
	for z in [0.3, -0.3]:
		for s in [-1.0, 1.0]:
			var leg := pivot(Vector3(0.22 * s, -0.08, z), _body)
			part(cyl(0.06, 0.05, 0.3, 8), mat_trim, Vector3(0, -0.15, 0), Vector3.ZERO, Vector3.ONE, leg)
			part(cyl(0.045, 0.04, 0.22, 8), mat_hull, Vector3(0, -0.36, 0.03), Vector3(12, 0, 0), Vector3.ONE, leg)
			part(box(0.1, 0.05, 0.14), mat_team, Vector3(0, -0.47, 0.05), Vector3.ZERO, Vector3.ONE, leg)
			_legs.append(leg)
	# What moves, for the sculpted body: the dish on its mast, the two solar
	# wings at their hinges, the whip antennas and the pennant tied to one.
	_dish = pivot(Vector3(0, 0.13, -0.19), _body)
	_wing_l = pivot(Vector3(0.24, 0.075, 0), _body)
	_wing_r = pivot(Vector3(-0.24, 0.075, 0), _body)
	_whip_l = pivot(Vector3(0.16, 0.1, -0.29), _body)
	_whip_r = pivot(Vector3(-0.16, 0.1, -0.29), _body)
	_flag = pivot(Vector3(-0.075, 0.235, -0.12), _whip_r)


func _pose(_delta: float) -> void:
	# The parked pose is also the sculpt binding pose.
	if time <= 0.0:
		for leg in _legs:
			leg.rotation.x = 0.0
			leg.position.y = -0.08
		_body.position = Vector3(0, 0.55, 0)
		_body.rotation.x = 0.0
		head.rotation.x = -windup_blend * 0.2
		_ring.rotation.z = 0.0
	else:
		var t := cast_t()
		var pulse := ease01(t / 0.14) * cast_env()
		var leap := pulse if cast_kind == "pet_leap" else 0.0
		var frenzy := pulse if cast_kind == "pet_frenzy" else 0.0
		var grow := pulse if cast_kind == "pet_grow" else 0.0
		# Intercept fires after 0.25 s. Compress the suspension first,
		# then deploy the panels as the struts tuck up for travel.
		var launch := 0.0
		if cast_kind == "pet_leap":
			launch = ease01((t - 0.5) / 0.16) * ease01((1.0 - t) / 0.25)
		var load_up := maxf(windup_blend, leap) * (1.0 - launch)
		var ram := ease01(attack_kick * 1.4)
		var recoil := sin(PI * attack_kick)
		var sweep := fmod(time, 3.6) / 3.6
		var scan := ease01((sweep - 0.08) / 0.16) - 2.0 * ease01((sweep - 0.42) / 0.19) + ease01((sweep - 0.76) / 0.12)
		scan *= idle_weight() * (1.0 - pulse) * (1.0 - ram) * (1.0 - load_up)
		var strobe := sin(4.0 * PI * t) * frenzy
		_body.position = Vector3(0, 0.55 - 0.105 * load_up - 0.042 * absf(gait_wave())
			+ 0.16 * launch + 0.075 * grow, -0.09 * load_up + 0.28 * ram + 0.14 * launch)
		_body.rotation.x = 0.09 * load_up - 0.12 * ram + 0.12 * launch - 0.14 * grow
		head.rotation.x = -_body.rotation.x - 0.09 * grow
		head.rotation.y = 0.33 * scan + 0.15 * strobe
		_dish.rotation = Vector3(0.14 * scan + 0.45 * load_up - 0.47 * grow,
			1.12 * scan + 0.52 * strobe, -0.12 * recoil)
		# A full indexed turn returns to exactly the tracking angle.
		var turn := ease01(t / 0.86) if cast_kind == "pet_frenzy" else 0.0
		_ring.rotation.z = time * 1.2 + TAU * turn + 0.68 * ram + 0.42 * scan
		var fold := 0.72 * load_up - 0.82 * launch + 0.87 * frenzy - 0.55 * grow
		var bank := 0.11 * gait_wave(-0.45) + 0.38 * strobe
		_wing_l.rotation = Vector3(0, 0.66 * ram + 0.54 * launch, fold + bank)
		_wing_r.rotation = Vector3(0, -0.66 * ram - 0.54 * launch, -fold + bank)
		var tick := sin(TAU * 12.0 * sweep) * pow(maxf(0.0, sin(TAU * 3.0 * sweep)), 6.0)
		var lag := 0.12 * gait_wave(-0.9) + 0.27 * recoil - 0.23 * launch
		_whip_l.rotation = Vector3(lag, 0, 0.18 * tick + 0.28 * frenzy)
		_whip_r.rotation = Vector3(lag * 0.8, 0, -0.13 * tick - 0.28 * frenzy)
		_flag.rotation = Vector3(0.17 * gait_wave(-1.3) + 0.36 * recoil, -0.21 * tick, -lag)
		_struts(launch, grow, ram)
	var flare := 3.0 + sin(time * 3.0) * 0.4 + cast_pulse * 4.0
	if cast_kind == "pet_grow" and cast_pulse > 0.0:
		_core_mat.emission = team_color.lerp(Color(1.0, 0.35, 0.15), cast_pulse)
	else:
		_core_mat.emission = team_color.lerp(Color.WHITE, 0.25)
	_core_mat.emission_energy_multiplier = flare
	if stunned:
		head.rotation.z = sin(time * 6.0) * 0.15
	else:
		head.rotation.z = 0.0


## Drive the telescoping struts from the height of each hip. The pad
## center sits 0.472 below the hinge and 0.085 toward its end of the hull.
func _struts(launch: float, grow: float, ram: float) -> void:
	for i in _legs.size():
		var leg: Node3D = _legs[i]
		var front := 1.0 if i < 2 else -1.0
		var lp := leg_pose(0.0 if i == 0 or i == 3 else PI)
		var swing := lp.x * (1.0 - launch) - front * (0.18 * grow + 0.21 * ram)
		var y := (_body.transform * leg.position).y - 0.09 * lp.y
		var reach := (y - 0.085 * front * sin(swing) - 0.07 * absf(sin(swing))) / (0.472 * cos(swing))
		leg.rotation.x = lerpf(swing, front * 0.68, launch) - _body.rotation.x
		leg.scale.y = lerpf(clampf(reach, 0.6, 1.35), 0.72, launch)
