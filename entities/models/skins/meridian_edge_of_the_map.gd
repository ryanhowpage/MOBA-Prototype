extends "res://entities/models/meridian.gd"
## Edge Of The Map, a skin for Meridian: a mapmaker, the monsters in the ink, and
## the giant the map was drawn on. The pivots hold parts of the skin's mesh
## (tools/voyager_meshes/skins/meridian_edge_of_the_map.py). A pivot is empty in
## the forms that have no part for it.

var _serpent: Node3D  ## Forms 2 and 3: the ink serpent that swims round their waist. Turns about Y.
var _jaw: Node3D  ## Its lower jaw. Opens about X (positive).
var _kraken: Node3D  ## Form 2: ink arms rising behind the shoulders. Sways about Z.
var _rose: Node3D  ## Form 3: the compass rose behind their head. Turns about Z.
var _mantle_low: Node3D  ## The lower half of the mantle. Swings about X.

const HEAD_AT := Vector3(0.0, 0.10, 0.47)


func _build() -> void:
	super()
	_serpent = pivot(Vector3(0, 0.12, 0), hips)
	_jaw = pivot(HEAD_AT, _serpent)
	_kraken = pivot(Vector3(0, 0.50, -0.20), torso)
	_rose = pivot(Vector3(0, 0.05, -0.21), head)
	_mantle_low = pivot(Vector3(0, -0.62, -0.12), _mantle)
	acts_recall = true
	death_style = "crumple"
	stride = 0.5


func _pose(delta: float) -> void:
	if time > 0.0:
		hips.scale = Vector3.ONE
		_staff.scale = Vector3.ONE
		_staff.position = Vector3(0, -0.04, 0)
		_mantle.scale = Vector3.ONE
	super(delta)
	if time <= 0.0:
		return
	var spell := cast_env() if cast_pulse > 0.0 else 0.0
	var calm := 1.0 - ease01(3.0 * maxf(spell, maxf(attack_kick, windup_blend)))
	var rest := idle_weight() * calm
	var run := minf(stride_scale, 1.0)
	var wave := sin(time * 1.65)
	var lag := gait_wave(-0.79)
	var f := flourish_t()
	var wet := flourish() * (1.0 - smoothstep(0.23, 0.41, f))
	var wind := flourish() * smoothstep(0.21, 0.42, f) * (1.0 - smoothstep(0.56, 0.74, f))
	var draw := sin(PI * smoothstep(0.55, 0.97, f)) * flourish()
	var peer := smoothstep(-0.32, 0.69, sin(time * 2.6)) * rest if form == 2 else 0.0
	var shoo := 4.0 * peer * (1.0 - peer) * maxf(0.0, -cos(time * 2.6))
	var gaze := 0.5 + 0.5 * sin(time * 2.1)
	# A compass held high on the march. The other hand sweeps the nib.
	_arm(arm_l, Vector3(-1.28 + 0.11 * lag, -0.19, -0.12), run * calm)
	head.rotation += Vector3(0.18 + 0.32 * gaze, 0.34 * gaze, -0.11 * lag) * run * calm
	torso.rotation.y += 0.16 * lag * calm
	match form:
		1:
			_arm(arm_l, Vector3(-1.36 + 0.08 * wave, -0.16, -0.29), rest)
			torso.rotation += Vector3(0.24, 0.26 + 0.09 * wave, 0.15) * rest
			head.rotation += Vector3(0.31, 0.13 + 0.31 * wave, -0.22) * rest
			_grid.position += Vector3(0, 0.19, 0.22) * rest
		2:
			_arm(arm_l, Vector3(-0.61 - 1.34 * peer - 1.48 * shoo, 0, 0.24 + 1.12 * shoo), rest)
			head.rotation += Vector3(-0.16 * peer, 0.93 * peer, -0.27 * shoo) * rest
			torso.rotation.z += 0.21 * (peer - shoo) * rest
		3:
			_arm(arm_l, Vector3(-0.34, 0, 0.71 + 0.12 * wave), rest)
			torso.rotation.x -= 0.13 * rest
			head.rotation += Vector3(-0.17, 0.43 * sin(time * 0.77), 0) * rest
	_arm(arm_l, Vector3(-1.99, -0.19, -0.42), wet)
	_arm(arm_l, Vector3(-2.87, 0, 0.39), wind)
	head.rotation.x += 0.17 * wet - 0.64 * wind
	_arm(arm_r, Vector3(-0.65 - 0.17 * draw, 0, -0.17), draw)
	var stroke := Vector3(0.54, 0, lerpf(0.38, -0.53, smoothstep(0.56, 0.93, f)))
	_aim_pole((hips.basis * torso.basis).inverse() * Basis.from_euler(Vector3(0.08 - 0.22 * lag, 0, 0.13).lerp(stroke, draw)), calm)
	_serpent.position = Vector3(0, 0.12 + 0.69 * peer + 0.08 * lag, 0)
	_serpent.rotation = Vector3(-0.24 * peer + 0.12 * lag, 1.71 * peer + 0.64 * wave - 0.81 * shoo - 1.5 * spell, 0.17 * lag)
	_serpent.scale = Vector3.ONE
	_jaw.rotation.x = 0.12 + 0.39 * peer + 0.35 * maxf(spell, attack_kick)
	_kraken.rotation = Vector3(0.14 * wave + 0.25 * run, 0.16 * lag, 0.21 * wave - 0.4 * shoo)
	_kraken.scale = Vector3.ONE
	_rose.rotation.z = 0.49 * sin(time * 0.67) + spell * 0.8
	_rose.scale = Vector3.ONE
	_mantle.scale.x = 1.0 + (0.24 + 0.07 * wave if form == 3 else 0.0)
	_mantle.rotation.x += 0.26 * rest if form == 3 else 0.0
	_mantle_low.rotation = Vector3(0.29 * run + 0.14 * sin(time * 1.65 - 0.9) + 0.23 * spell, 0.17 * lag, 0.18 * gait_wave(-1.45))


func _recall_pose(w: float) -> void:
	if fx != null:
		fx.visible = true
	if not props.has("map"):
		return
	var paper: Node3D = props["map"]
	paper.visible = w > 0.0
	props["page"].visible = false
	if w <= 0.0:
		return
	var t := recall_t
	var left := recall_left
	var unroll := smoothstep(0.07, 0.97, t)
	var turn := smoothstep(0.57, 1.54, t) * smoothstep(1.91, 3.05, left)
	var scan := sin(4.2 * t) * (1.0 - smoothstep(1.93, 2.35, t))
	var tap := sin(PI * smoothstep(2.18, 2.56, t)) + sin(PI * smoothstep(2.67, 3.05, t))
	var back := 1.0 - smoothstep(1.58, 2.64, left)
	var flat := 1.0 - smoothstep(1.5, 2.11, left)
	var shut := 1.0 - smoothstep(0.61, 1.5, left)
	var rise := 1.0 - smoothstep(0.0, 0.67, left)
	var width := 0.075 + 0.925 * unroll * (1.0 - shut)
	paper.scale = Vector3(width, 1.26 - 0.39 * rise, 1.0) * maxf(0.001, w)
	paper.position = Vector3(0, 0.038 * tap + 1.04 * rise, -0.09)
	paper.rotation = Vector3(-0.12 * (1.0 - back), 0, 0.05 * tap - 0.23 * rise)
	for side: float in [-1.0, 1.0]:
		var roll: Node3D = props["map/roll_l" if side > 0 else "map/roll_r"]
		roll.position.x = 0.76 * side
		roll.basis = Basis(Vector3.UP, side * TAU * (unroll - shut)).scaled(Vector3(1.0 / width, 1, 1))
	hips.position.z -= 0.472 * back * w
	hips.rotation = hips.rotation.lerp(Vector3(0, 2.62 * turn, 0), w)
	torso.rotation = torso.rotation.lerp(Vector3(0.18 * turn - 0.11 * back, 0.22 * scan, -0.11 * tap), w)
	head.rotation = head.rotation.lerp(Vector3(0.19 * turn + 0.18 * scan, 0.48 * turn + 0.35 * scan, -0.16 * tap), w)
	_arm(arm_l, Vector3(-0.58 - 0.47 * turn - 0.37 * tap, 0, 1.29 * (1.0 - turn) + 0.26 * scan), w)
	_arm(arm_r, Vector3(-0.35, 0, -0.37 - 0.32 * back), w)
	_aim_pole(Basis(Vector3.BACK, 0.12 + 0.19 * turn), w)
	leg_r.rotation.x += 0.46 * sin(PI * back) * w
	leg_l.rotation.x -= 0.28 * sin(PI * back) * w
	_serpent.position.y = lerpf(_serpent.position.y, 0.16, w)
	_serpent.rotation.y = lerpf(_serpent.rotation.y, 0.33 * sin(t * 2.0), w)
	_mantle.rotation.x *= 1.0 - w
	# Press into a thin ink silhouette before the spindles meet.
	var erase := smoothstep(0.08, 0.62, shut) * w
	hips.scale = Vector3(1, 1, 1.0 - 0.90 * flat * w) * (1.0 - 0.999 * erase)
	if fx != null:
		fx.visible = flat * w < 0.81


func _death_extra(d: float) -> void:
	var snap := smoothstep(0.04, 0.14, d)
	var reel := sin(PI * smoothstep(0.09, 0.43, d))
	var buckle := smoothstep(0.25, 0.63, d)
	var spill := smoothstep(0.4, 0.73, d)
	var settle := smoothstep(0.63, 0.84, d)
	hips.position = Vector3(0.19 * reel, 1.02 - 0.73 * buckle, -0.09 * spill)
	hips.rotation = Vector3(1.49 * spill, 0, -0.24 * reel)
	torso.rotation = Vector3(-0.23 * reel + 0.57 * buckle - 0.46 * spill, 0, 0.19 * reel)
	head.rotation = Vector3(0.61 * buckle - 0.52 * settle, 0.27 * spill, 0)
	leg_l.rotation = Vector3(-0.66 * buckle + 0.68 * spill, 0, 0.21 * buckle)
	leg_r.rotation = Vector3(0.12 * reel, 0, -0.27 * buckle)
	arm_l.rotation = Vector3(-0.87 - 0.81 * reel + 0.74 * spill, 0, 0.61 + 0.55 * reel)
	arm_r.rotation = Vector3(-0.41 - 0.87 * snap + 1.17 * spill, 0, -0.38 - 0.62 * reel)
	# The nib and shaft share a pivot. Snap short and drop the stub.
	_aim_pole(Basis(Vector3.BACK, 0.21 + 0.97 * snap), 1.0)
	_staff.scale = Vector3(1, 1.0 - 0.68 * snap, 1)
	var hand := hips.transform * torso.transform * arm_r.transform * hand_r.transform
	var stub := Transform3D(Basis.from_euler(Vector3(PI / 2, 0.51, 0)).scaled(Vector3.ONE * 0.37), Vector3(-0.77, 0.1, 0.01))
	_staff.transform = hand.affine_inverse() * (hand * _staff.transform).interpolate_with(stub, buckle)
	_serpent.scale = Vector3.ONE * (1.0 - 0.999 * spill)
	_kraken.scale = _serpent.scale
	_rose.scale = _serpent.scale
	_grid.scale = _serpent.scale
	_mantle.rotation = Vector3(0.17 * buckle - 0.23 * settle, 0, 0.14 * reel)
	_mantle_low.rotation = Vector3(0.32 * buckle - 0.39 * settle, 0, 0)
	_mantle.scale = Vector3(1, 1, 1.0 - 0.56 * spill)
	if props.has("page"):
		var page: Node3D = props["page"]
		var flutter := smoothstep(0.5, 0.98, d)
		var sway := sin(3.0 * PI * flutter) * (1.0 - flutter)
		page.visible = d > 0.5
		page.position = Vector3(0.37 * sway, (0.683 if form == 1 else 0.58) + 1.38 * (1.0 - flutter), 0.29 + 0.21 * sway)
		page.rotation = Vector3(0.48 * sway, 0.23 + 0.58 * sway, 0.95 * sway)
		page.scale = Vector3.ONE * maxf(0.001, smoothstep(0.5, 0.59, d))


func on_revive() -> void:
	super()
	if props.has("page"):
		props["page"].visible = false
		props["map"].visible = false
	if fx != null:
		fx.visible = true
