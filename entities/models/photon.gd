extends ChampionModel
## Photon, Marksman: a lighthouse gunner. Slim white armor with gold seams, a
## lens-shaped visor, a short lantern-cape, a long light rifle with a glass
## barrel and a lamp on its muzzle, and two hand mirrors that orbit her
## shoulders. The muzzle lamp brightens through a wind-up and flares on the
## shot. Each spell has its own hand-made pose over the cast pulse:
##   Q Place Mirror: an underhand toss off the left hand, stepping in; one
##                   orbiting mirror sails out and hangs where it lands.
##   W Focus: up on the balls of her feet, chest out, a hand to the visor
##            (it flares), the cape kicking up and the mirrors snapping
##            behind her like wings.
##   E Lightstep: snaps narrow and tall, arms pinned, rifle pointed down,
##                the two mirrors whirling one above and one below her.
##   R Laser: drops into a wide braced stance, rifle level, both mirrors
##            stacked in front of the muzzle as a lens, the barrel charging
##            from gold to white with a steady recoil tremor.

var _rifle: Node3D
var _barrel_mat: StandardMaterial3D
var _lamp_mat: StandardMaterial3D
var _mirrors: Array[Node3D] = []
var _mirror_mat: StandardMaterial3D
var _cape: Node3D
var _visor_mat: StandardMaterial3D
var _spin := 0.0
# Sculpted parts that hang and swing: the polishing cloth and the lamp keys.
var _cloth: Node3D
var _keys: Node3D


func _build() -> void:
	acts_entrance = true
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "side"
	humanoid({"hip": 1.0, "hip_w": 0.11, "leg_w": 0.13, "torso_w": 0.38, "torso_h": 0.56, "torso_d": 0.26,
		"head_r": 0.0, "arm_w": 0.1, "arm_len": 0.64})
	# Motion: a lighthouse keeper's watch, light on her feet with her head held
	# steady; now and then she looks round like a sweeping beam, visor flaring.
	# The rifle kicks her back; every spell knocks her back a touch.
	motion_style({
		"breath_rate": 2.4, "breath": 0.8, "sway_rate": 1.2, "sway": 0.7,
		"fidget": "look", "fidget_every": 6.0, "fidget_len": 2.0,
		"bounce": 0.3, "hip_roll": 0.1, "swagger": 1.1, "nod": -0.2, "crouch": 0.2,
		"atk_lean": 0.1, "atk_recoil": 0.8, "atk_follow": 4.8,
		"cast_snap": 2.8, "cast_accent": "recoil", "cast_amp": 0.9,
	})
	stride = 0.55
	var white := DarkRelay.hull_mat(Color(0.86, 0.86, 0.8))
	DarkRelay.add_rim(white, team_color, 0.04, 2.0)
	var gold := DarkRelay.glow_mat(tint.lerp(Color(1.0, 0.8, 0.3), 0.4), 1.4)
	# Chest plate with a gold seam down the middle and across the waist.
	part(box(0.4, 0.42, 0.29), white, Vector3(0, 0.5, 0), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.03, 0.4, 0.02), gold, Vector3(0, 0.5, 0.15), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.42, 0.04, 0.3), mat_team, Vector3(0, 0.22, 0), Vector3.ZERO, Vector3.ONE, torso)
	# Shoulder lamps.
	for s in [-1.0, 1.0]:
		part(sphere(0.09, 10), white, Vector3(0.24 * s, 0.72, 0), Vector3.ZERO, Vector3(1, 0.8, 1), torso)
		part(sphere(0.035, 8), gold, Vector3(0.28 * s, 0.76, 0.05), Vector3.ZERO, Vector3.ONE, torso)
	# Helmet: a rounded shell with a lens visor and a little lighthouse fin.
	part(sphere(0.16, 14), white, Vector3.ZERO, Vector3.ZERO, Vector3(1, 1.05, 1.05), head)
	_visor_mat = glass_mat(Color(1.0, 0.86, 0.35), 0.8, 2.2)
	part(cyl(0.11, 0.11, 0.05, 12), _visor_mat, Vector3(0, 0.0, 0.13), Vector3(90, 0, 0), Vector3(1, 1, 0.6), head)
	part(box(0.03, 0.12, 0.14), gold, Vector3(0, 0.16, -0.02), Vector3.ZERO, Vector3.ONE, head)
	# A short cape that sways behind her.
	_cape = pivot(Vector3(0, 0.74, -0.15), torso)
	part(box(0.34, 0.5, 0.02), mat_trim, Vector3(0, -0.25, 0), Vector3.ZERO, Vector3.ONE, _cape)
	part(box(0.34, 0.03, 0.025), gold, Vector3(0, -0.5, 0), Vector3.ZERO, Vector3.ONE, _cape)
	# The rifle: dark stock, glass barrel, lamp at the muzzle.
	_rifle = pivot(Vector3(0, -0.1, 0.05), hand_r)
	_rifle.rotation.x = PI * 0.5
	part(box(0.1, 0.14, 0.55), mat_trim, Vector3(0, 0, 0.12), Vector3.ZERO, Vector3.ONE, _rifle)
	part(box(0.05, 0.14, 0.06), white, Vector3(0, -0.07, -0.08), Vector3.ZERO, Vector3.ONE, _rifle)
	_barrel_mat = glass_mat(tint, 0.7, 1.6)
	part(cyl(0.065, 0.065, 0.5, 12), _barrel_mat, Vector3(0, 0.02, 0.6), Vector3(90, 0, 0), Vector3.ONE, _rifle)
	# Butt stock, scope, foregrip and a gold muzzle crown.
	part(box(0.1, 0.24, 0.2), white, Vector3(0, -0.04, -0.22), Vector3.ZERO, Vector3.ONE, _rifle)
	part(cyl(0.05, 0.05, 0.3, 10), mat_trim, Vector3(0, 0.13, 0.18), Vector3(90, 0, 0), Vector3.ONE, _rifle)
	part(box(0.05, 0.12, 0.05), white, Vector3(0, -0.08, 0.32), Vector3(10, 0, 0), Vector3.ONE, _rifle)
	part(torus(0.06, 0.09, 12), gold, Vector3(0, 0.02, 0.83), Vector3(90, 0, 0), Vector3.ONE, _rifle)
	part(torus(0.06, 0.085, 12), gold, Vector3(0, 0.02, 0.4), Vector3(90, 0, 0), Vector3.ONE, _rifle)
	_lamp_mat = DarkRelay.glow_mat(Color(1.0, 0.95, 0.7), 2.5)
	part(sphere(0.05, 10), _lamp_mat, Vector3(0, 0.02, 0.87), Vector3.ZERO, Vector3.ONE, _rifle)
	# Two hand mirrors orbiting her shoulders, hexagon panes in gold frames.
	_mirror_mat = glass_mat(Color(1.0, 0.97, 0.75), 0.55, 1.3)
	_mirror_mat.metallic = 1.0
	_mirror_mat.roughness = 0.05
	for i in 2:
		var m := pivot(Vector3.ZERO, torso)
		part(cyl(0.13, 0.13, 0.015, 6), _mirror_mat, Vector3.ZERO, Vector3(90, 0, 0), Vector3.ONE, m)
		part(torus(0.13, 0.155, 6), gold, Vector3.ZERO, Vector3(90, 0, 0), Vector3.ONE, m)
		_mirrors.append(m)
	_cloth = pivot(Vector3(-0.185, 0.115, -0.03), torso)
	_keys = pivot(Vector3(0.125, 0.115, 0.125), torso)


## Sweep the lighthouse panes around the shoulders into a diagonal pair.
func _entrance_pose(w: float) -> void:
	var t := entrance_t
	var sweep := smoothstep(0.13, 0.48, t)
	var drift := 0.04 * sin(5.5 * (t - 0.5))
	leg_l.rotation = leg_l.rotation.lerp(Vector3(-0.34, 0, 0.22), w)
	leg_r.rotation = leg_r.rotation.lerp(Vector3(0.17, 0, -0.37), w)
	hips.position.y -= hip_height * (1.0 - cos(0.4 * w))
	torso.rotation += Vector3(0.18 - 0.29 * sweep, -0.36 * sweep, 0.21 * sweep) * w
	head.rotation += Vector3(-0.21 * sweep, 0.58 * sweep, -0.16) * w
	# Fold the stock into the crook of the arm. GunAim keeps the other grip.
	_arm(arm_r, Vector3(-0.56, 0.86, -0.13), sweep * w)
	_rifle.rotation.x -= 0.78 * sweep * w
	_cape.rotation.z += 0.57 * sweep * w
	for i in _mirrors.size():
		var pane := _mirrors[i]
		var side := 1.0 if i == 0 else -1.0
		var align := smoothstep(0.14 + i * 0.12, 0.46 + i * 0.12, t) * w
		var start := (time - t) * 1.4 + i * PI
		var turn := angle_difference(start, side * PI * 0.5) - 1.4 * t
		var angle := _spin + i * PI + turn * align
		var base := _spin + i * PI
		pane.position.x += sin(angle) * (0.55 + 0.18 * align) - sin(base) * 0.55
		pane.position.z += (cos(angle) - cos(base)) * 0.33
		pane.position.y = lerpf(pane.position.y, 0.77 + side * (0.37 + drift), align)
		pane.rotation.y += (angle_difference(start + (time - t) * 2.8, 0.32 * side) - 4.2 * t) * align


func _pose(_delta: float) -> void:
	pose_humanoid()
	_spin = time * 1.4
	# Keep the cradle fixed against the forearm. Bring the muzzle to
	# level for the flash and let the shoulder take the recoil.
	var aim := ease01(windup_blend)
	var kick := ease01((0.8 - attack_kick) / 0.26) * ease01(attack_kick / 0.55)
	arm_r.rotation = Vector3(-1.15, 0, 0.05)
	arm_l.rotation = Vector3(-1.05, 0, 0.45)
	_rifle.rotation.x = PI * 0.5
	if time > 0.0:
		# GunAim turns the torso into a two-handed stance after this pose.
		# Follow that yaw with the shoulder, keeping the grip in reach
		# throughout recovery as the shared aim correction releases.
		var hold := 1.0
		if cast_pulse > 0.0 and cast_key != "R":
			hold -= cast_env()
		var scan := (0.0 if dying else flourish()) * sin(TAU * flourish_t())
		head.rotation.y += 0.16 * scan
		torso.rotation.y = lerpf(torso.rotation.y, 0.055 * scan, hold)
		torso.rotation.x *= 1.0 - hold
		var rise := 0.19 * kick + 0.085 * stride_scale + 0.04 * (1.0 - aim)
		# GunAim stops on death. Ease its stance out with the shoulder
		# so the barrel stays forward as the torso unwinds.
		var blade := 0.72
		if dying:
			blade *= 1.0 - ease01(death_t / 0.32)
			torso.rotation.y -= blade
			head.rotation.y += blade
		_arm(arm_r, Vector3(-PI * 0.5 - rise, blade, 0.0), hold)
		_arm(arm_l, Vector3(-1.42, 0.0, -0.14), hold)
		hips.position.z -= 0.065 * kick
	var glow := 2.5 + windup_blend * 2.0 + attack_kick * 6.0
	_lamp_mat.emission_energy_multiplier = glow
	_barrel_mat.emission_energy_multiplier = 1.6 + windup_blend * 1.5 + attack_kick * 3.0
	_visor_mat.emission_energy_multiplier = 2.2
	# Idle flourish (look): a lighthouse sweep, the visor flaring and the
	# mirrors tipping to catch the light.
	var fw := 0.0 if dying else flourish()
	_visor_mat.emission_energy_multiplier += 2.5 * fw
	_cape.rotation.x = 0.15 + move_blend * 0.35 + sin(time * 2.0) * 0.04
	if time > 0.0:
		var flutter := sin(time * 3.2 - 0.7)
		var gust := sin(PI * cast_t()) * cast_env() if cast_pulse > 0.0 else 0.0
		_cape.rotation.x += 0.15 * gait_wave(-1.1) + 0.18 * kick + 0.08 * fw
		_cape.rotation.z = 0.09 * flutter + 0.14 * gait_wave(-0.75)
		_cloth.rotation = Vector3(0.12 + 0.4 * stride_scale + 0.32 * gait_wave(-0.9)
			+ 0.55 * gust + 0.25 * kick, 0.0, -0.14 - 0.09 * flutter)
		_keys.rotation = Vector3(-0.15 - 0.27 * gait_wave(-0.48) - 0.32 * kick,
			0.12 * flutter, 0.12 + 0.21 * gait_wave(-1.2) + 0.45 * gust)
	var mirror_r := 0.55
	var mirror_y := 0.95 + sin(time * 2.0) * 0.04
	for i in _mirrors.size():
		var m := _mirrors[i]
		var ang := _spin + i * PI
		m.position = Vector3(sin(ang) * mirror_r, mirror_y + sin(time * 2.6 + i) * 0.03, cos(ang) * mirror_r * 0.6 - 0.05)
		m.rotation = Vector3(0.0, ang + _spin * 2.0, 0.0)
		m.scale = Vector3.ONE
		m.visible = true
	for m in _mirrors:
		m.rotation.x += 0.6 * fw
	if cast_pulse > 0.0:
		_cast_pose()
	_mirror_mat.emission_energy_multiplier = 1.3 + cast_pulse * 2.0


## The ability poses, over the walk and idle. Mirror positions are in torso
## space; the muzzle sits about (-0.24, 0.6, 1.6) with the rifle level.
func _cast_pose() -> void:
	var t := cast_t()
	var w := ease01(t / 0.075) * cast_env()
	match cast_key:
		"Q":
			# Place Mirror: an underhand toss off the left hand, stepping in;
			# one mirror sails out ahead and hangs there, then drifts home.
			var toss := ease01((t - 0.045) / 0.135)
			_arm(arm_l, Vector3(lerpf(0.45, -1.85, toss), 0.0, 0.28 + 0.46 * sin(PI * toss)), w)
			leg_l.rotation.x -= 0.35 * w
			leg_r.rotation.x += 0.2 * w
			torso.rotation.x += lerpf(0.25, 0.05, toss) * w
			torso.rotation.y -= 0.36 * toss * w
			var m := _mirrors[0]
			var out := toss * w
			m.position = m.position.lerp(Vector3(0.46, 0.35 + 0.44 * (1.0 - toss), 2.4), out)
			m.rotation = Vector3(0.0, lerp_angle(m.rotation.y, 0.0, out), 0.0)
			m.scale = Vector3.ONE * (1.0 + 0.5 * out)
		"W":
			# Focus: up on the balls of her feet, chest out, left hand to the
			# visor (it flares), cape kicking up, mirrors snapping behind her
			# shoulders like a pair of wings.
			var snap := ease01(t / 0.1)
			hips.position.y += 0.04 * snap * w
			torso.rotation.x -= 0.18 * snap * w
			head.rotation.x -= 0.075 * snap * w
			_arm(arm_l, Vector3(-2.55, 0.0, -0.45), snap * w)
			_arm(arm_r, Vector3(-0.75, 0.0, 0.1), snap * w)
			_cape.rotation.x += (0.62 + 0.25 * sin(PI * t)) * snap * w
			_visor_mat.emission_energy_multiplier = 2.2 + 5.0 * snap * w
			for i in _mirrors.size():
				var m := _mirrors[i]
				var side := 1.0 if i == 0 else -1.0
				var flap := sin(t * TAU * 1.5) * 0.12
				m.position = m.position.lerp(Vector3((0.61 + flap * 0.5) * side, 0.95 + flap, -0.32), snap * w)
				m.rotation = Vector3(0.0, lerp_angle(m.rotation.y, side * (0.9 + flap), snap * w), 0.0)
		"E":
			# Lightstep: snaps narrow and tall, arms pinned to her sides and
			# the rifle pointing at the floor; one mirror whirls above her
			# head and the other at her feet.
			var snap := ease01(t / 0.1)
			hips.position.y += 0.05 * snap * w
			leg_l.rotation.x = lerpf(leg_l.rotation.x, 0.0, snap * w)
			leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.0, snap * w)
			torso.rotation = torso.rotation.lerp(Vector3.ZERO, snap * w)
			_arm(arm_l, Vector3(0.0, 0.0, 0.05), snap * w)
			_arm(arm_r, Vector3(0.0, 0.0, -0.05), snap * w)
			_rifle.rotation.x = PI * 0.5   # barrel along the hanging arm: down
			_cape.rotation.x = lerpf(_cape.rotation.x, 0.0, snap * w)
			_visor_mat.emission_energy_multiplier = 2.2 + 3.0 * snap * w
			for i in _mirrors.size():
				var m := _mirrors[i]
				var ang := _spin + t * TAU * 1.8 + i * PI
				var y := 1.3 if i == 0 else -0.85
				m.position = m.position.lerp(Vector3(sin(ang) * 0.3, y, cos(ang) * 0.3), snap * w)
				m.rotation = Vector3(PI * 0.5 * snap * w, lerp_angle(m.rotation.y, ang, snap * w), 0.0)
		"R":
			# Laser: a wide braced stance, rifle level and dead steady, both
			# mirrors stacked in front of the muzzle as a lens; the barrel
			# charges gold to white under a steady recoil tremor.
			var brace := ease01(t / 0.12)
			var tremor := sin(time * 50.0) * 0.02 * brace
			var plant := brace * w * idle_weight()
			hips.position.y -= hip_height * (1.0 - cos(0.4 * plant) * cos(0.14 * plant))
			leg_l.rotation.x -= 0.4 * plant
			leg_r.rotation.x += 0.4 * plant
			leg_l.rotation.z = 0.14 * plant
			leg_r.rotation.z = -0.14 * plant
			torso.rotation = torso.rotation.lerp(Vector3(-0.04 + tremor, 0.0, 0.0), brace * w)
			_arm(arm_r, Vector3(-PI * 0.5 + 0.04 - tremor, 0.72, 0.0), brace * w)
			_arm(arm_l, Vector3(-1.5, 0.0, 0.55), brace * w)
			_rifle.rotation.x = lerpf(_rifle.rotation.x, PI * 0.5, brace * w)
			_cape.rotation.x += 0.4 * brace * w
			var charge := ease01(t * 1.25)
			_barrel_mat.emission_energy_multiplier = 1.6 + 6.0 * charge * w
			_lamp_mat.emission_energy_multiplier = 2.5 + 10.0 * charge * w
			for i in _mirrors.size():
				var m := _mirrors[i]
				m.position = m.position.lerp(Vector3(-0.24, 0.6, 1.9 + 0.35 * i), brace * w)
				m.rotation = Vector3(0.0, lerp_angle(m.rotation.y, 0.0, brace * w), sin(time * 9.0 + i * PI) * 0.4 * brace * w)
				m.scale = Vector3.ONE * (1.0 + (0.25 - 0.15 * i) * brace * w)


## Fold the rifle along the fall and let the mirrors lose their light
## one after the other. Both settle before the body stops.
func _death_extra(d: float) -> void:
	var fall := ease01((d - 0.18) / 0.5)
	_visor_mat.emission_energy_multiplier = 2.2 * (1.0 - fall)
	# Roll the lower wrist clear of the floor on the shared side fall.
	var roll := 0.15 if death_side > 0.0 else 0.19
	_arm(arm_r, Vector3(-1.38, 0.0, roll), fall)
	_cape.rotation *= 1.0 - fall
	_cloth.rotation *= 1.0 - fall
	_keys.rotation *= 1.0 - fall
	for i in _mirrors.size():
		var fade := ease01((d - 0.12 * i) / 0.54)
		var m := _mirrors[i]
		m.position = m.position.lerp(Vector3(0.0, 0.33, 0.0), fade)
		m.rotation = m.rotation.lerp(Vector3(PI * 0.5, 0.0, 0.0), fade)
		m.scale = Vector3.ONE * maxf(1.0 - fade, 0.001)
		m.visible = fade < 1.0
	_lamp_mat.emission_energy_multiplier = 2.5 * (1.0 - fall)
