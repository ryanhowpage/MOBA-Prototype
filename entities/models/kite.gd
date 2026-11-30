extends ChampionModel
## Kite, Marksman: a small, quick figure with one arm always raised to steer,
## a drone rack on the back and three diamond drones with mint eyes circling.
## Mint afterburn streaks flare at the heels when moving. On an attack one
## drone darts forward; on a cast the swarm whirls fast and wide.

var _drones: Array[Node3D] = []
var _streaks: Array[MeshInstance3D] = []
var _orbit := 0.0
var _dart := 0


func _build() -> void:
	# Each ability has its own move (ChampionModel._ability_pose) and
	# the death its own fall.
	ability_anims = {"Q": "aim:r", "W": "power", "E": "thrust", "R": "raise"}
	death_style = "side"
	humanoid({"hip": 0.82, "hip_w": 0.11, "leg_w": 0.12, "torso_w": 0.36, "torso_h": 0.48, "torso_d": 0.22, "head_r": 0.14, "arm_w": 0.09, "arm_len": 0.52})
	part(box(0.18, 0.04, 0.05), mat_core, Vector3(0, 0.02, 0.12), Vector3.ZERO, Vector3.ONE, head)
	part(box(0.37, 0.04, 0.23), mat_team, Vector3(0, 0.26, 0), Vector3.ZERO, Vector3.ONE, torso)
	# Drone rack on the back: three empty cradles.
	part(box(0.4, 0.45, 0.08), mat_trim, Vector3(0, 0.45, -0.16), Vector3.ZERO, Vector3.ONE, torso)
	for i in 3:
		part(box(0.08, 0.02, 0.06), mat_tint, Vector3(-0.12 + i * 0.12, 0.62, -0.21), Vector3.ZERO, Vector3.ONE, torso)
	# Afterburn streaks at the heels.
	var streak_mat := DarkRelay.glow_mat(tint, 2.0)
	for leg in [leg_l, leg_r]:
		_streaks.append(part(cyl(0.035, 0.0, 0.3, 6), streak_mat, Vector3(0, -0.78, -0.18), Vector3(-80, 0, 0), Vector3.ONE, leg))
	# Three diamond drones.
	for i in 3:
		var d := pivot(Vector3(0, 1.3, 0))
		var body := pivot(Vector3(0.75, 0, 0), d)
		part(sphere(0.13, 4), mat_hull, Vector3.ZERO, Vector3.ZERO, Vector3(1, 0.7, 1.3), body)
		part(sphere(0.035, 6), mat_core, Vector3(0, 0, 0.14), Vector3.ZERO, Vector3.ONE, body)
		_drones.append(d)


func on_attack() -> void:
	super.on_attack()
	_dart = (_dart + 1) % 3


func _pose(delta: float) -> void:
	pose_humanoid()
	# Left arm raised, steering the swarm.
	arm_l.rotation = Vector3(-2.4 - windup_blend * 0.3, 0, 0.3)
	for s in _streaks:
		var f := move_blend * (0.8 + sin(time * 30.0) * 0.2)
		s.scale = Vector3(1, maxf(f, 0.01), 1)
		s.visible = move_blend > 0.05
	_orbit += delta * (1.4 + cast_pulse * 7.0 + move_blend * 0.8)
	for i in _drones.size():
		var d := _drones[i]
		d.rotation.y = _orbit + TAU * i / 3.0
		d.position.y = 1.3 + sin(time * 3.0 + i * 2.0) * 0.1
		var r := 1.0 + cast_pulse * 0.5
		d.scale = Vector3(r, 1, r)
		if i == _dart and attack_kick > 0.0:
			# The attacking drone dives toward the front.
			d.rotation.y = lerp_angle(d.rotation.y, -PI * 0.5, attack_kick)
			d.scale = Vector3.ONE * (1.0 + attack_kick * 0.8)
