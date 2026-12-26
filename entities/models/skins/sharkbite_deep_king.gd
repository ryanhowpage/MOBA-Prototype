extends "res://entities/models/sharkbite.gd"
## Deep King, a skin for Sharkbite: a reef shark with a crew of two, armored war
## sharks under a banner, then the old king with wrecks for a crown. Jarvis and
## the javelins are part of this skin's own mesh (tools/voyager_meshes/skins),
## on the default rig's pivots, so they move as they always did.

const CREW_AT := [Vector3(0.62, 0.42, 0.1), Vector3(-0.6, 0.18, -0.16)]
## Where the crown's four wrecks stand on its ring: front, left, right, back.
const WRECK_AT := [Vector3(0, 0.03, 0.09), Vector3(0.095, 0.02, -0.03), Vector3(-0.095, 0.02, -0.03), Vector3(0, 0.03, -0.13)]

var _chin: Node3D  ## Every form: lower jaw on foot, hinged at the back: + on X opens it.
var _crew_ring: Node3D  ## Every form: what the two crew sharks swim round him on. Turns about Y.
var _crew: Array[Node3D] = []  ## Every form: the two small sharks, nose along +Z.
var _crew_tails: Array[Node3D] = []  ## Every form: their tails. Sway on Y.
var _tail_a: Node3D  ## Every form: his own tail on foot, from the hips, and its outer half.
var _tail_b: Node3D
var _banner: Node3D  ## Form 2: the banner's cloth, hung from the crossbar on his back.
var _banner_end: Node3D  ## Form 2: that cloth's lower half.
var _crown: Node3D  ## Form 3: the crown of wrecks on his head: the ring they stand in.
var _crown_bits: Array[Node3D] = []  ## Form 3: its wrecks: prow in front, a mast left and right, stern behind. Tip them any way.
var _cape: Node3D  ## Form 3: an old sail for a cloak, from the shoulders, and its lower half.
var _cape_end: Node3D
var _big_banner: Node3D  ## Form 2: the banner's cloth on Jarvis.
var _big_banner_end: Node3D  ## Form 2: that cloth's lower half.
var _big_crown: Node3D  ## Form 3: the crown of wrecks on Jarvis, and its four wrecks.
var _big_bits: Array[Node3D] = []


func _build() -> void:
	super()
	_chin = pivot(Vector3(0, 0.0, 0.0), head)
	_chin.rotation.x = 0.16
	_crew_ring = pivot(Vector3(0, 0.1, 0), hips)
	for i in 2:
		_crew.append(pivot(CREW_AT[i], _crew_ring))
		_crew[i].rotation.y = PI if i == 0 else 0.0
		_crew_tails.append(pivot(Vector3(0, 0, -0.12), _crew[i]))
	_tail_a = pivot(Vector3(0, 0.02, -0.1), hips)
	_tail_b = pivot(Vector3(0, -0.12, -0.3), _tail_a)
	_banner = pivot(Vector3(0, 1.02, -0.26), torso)
	_banner_end = pivot(Vector3(0, -0.26, 0), _banner)
	_crown = pivot(Vector3(0, 0.17, -0.02), head)
	_cape = pivot(Vector3(0, 0.62, -0.17), torso)
	_cape_end = pivot(Vector3(0, -0.5, -0.1), _cape)
	_big_banner = pivot(Vector3(0, 1.3, -0.5), _body)
	_big_banner_end = pivot(Vector3(0, -0.42, 0), _big_banner)
	_big_crown = pivot(Vector3(0, 0.36, 0.75), _body)
	for at: Vector3 in WRECK_AT:
		_crown_bits.append(pivot(at, _crown))
		_big_bits.append(pivot(at * 2.6, _big_crown))
	acts_recall = true
	stride = 0.56
	foot_lift = 0.14


## The skin's Jarvis and javelins are in the sculpted body, so the default ones
## stay empty. The wake keeps its own ring.
func setup(champion_tint: Color, team_col: Color) -> void:
	super(champion_tint, team_col)
	if sculpted == null:
		return
	for root in [_shark, _javelin, _sling]:
		for mi in root.find_children("*", "MeshInstance3D", true, false):
			if mi != _wake:
				mi.mesh = null


func _pose(delta: float) -> void:
	if time > 0.0:
		hips.scale = Vector3.ONE
		_shark.scale = Vector3.ONE
		_javelin.scale = Vector3.ONE
		_crown.position = Vector3(0, 0.17, -0.02)
		_crown.basis = Basis.IDENTITY
	super(delta)
	if time <= 0.0:
		return
	var spell := cast_env() if cast_pulse > 0.0 else 0.0
	var calm := 1.0 - ease01(3.0 * maxf(spell, maxf(windup_blend, attack_kick)))
	var foot := (1.0 - ease01(_form)) * calm
	var run := minf(stride_scale, 1.0)
	var weight := (form - 1) * 0.5
	var breath := sin(time * (1.81 - 0.81 * weight))
	var lag := gait_wave(-0.72)
	var f := flourish_t()
	var count := flourish() * foot
	var sweep := smoothstep(0.09, 0.26, f) - smoothstep(0.32, 0.49, f) + smoothstep(0.56, 0.77, f)
	var check := (2.0 * sweep - 1.0) * count
	torso.rotation += Vector3(0.17 + 0.13 * weight + 0.16 * count, 0.19 * lag + 0.26 * check, 0.18 + 0.17 * lag) * foot
	head.rotation += Vector3(-0.21 + 0.68 * count, 0.21 * breath + 0.65 * check, -0.23 - 0.14 * lag) * foot
	_arm(arm_l, Vector3(-0.22 - 0.57 * step, 0, 0.55 + 0.14 * breath), foot)
	_arm(arm_l, Vector3(-0.93 + 0.14 * sin(f * TAU * 3.0), check * 0.59, -0.22 + 0.42 * check), count)
	_chin.rotation.x = 0.13 + 0.08 * breath + 0.34 * maxf(windup_blend, spell) + 0.34 * count
	_crew_ring.scale = Vector3.ONE
	_crew_ring.position.y = -0.62 - 0.85 * ease01(_form)
	_crew_ring.rotation.y = 0.17 * breath + 0.22 * lag + TAU * ease01(cast_t()) * float(cast_pulse > 0.0)
	for i in 2:
		var side := 1.0 if i == 0 else -1.0
		var line := smoothstep(-0.4, 0.65, sin(time * 1.81)) if form == 2 and i == 1 else 0.0
		_crew[i].position = Vector3(side * (0.63 + 0.08 * lag), 0.07 + 0.08 * sin(time * 2.1 + i * 2.0), 0.21 - 0.38 * i * (1.0 - line) + 0.16 * count)
		_crew[i].rotation = Vector3(0.07 * breath, -side * (0.36 + 0.41 * count) + 0.19 * lag, 0.21 * side * breath)
		_crew_tails[i].rotation.y = (0.37 + 0.21 * run) * sin(time * 6.0 + i * 1.7)
	_tail_a.rotation = Vector3(0.09 * breath, 0.24 * breath + 0.47 * lag, 0)
	_tail_b.rotation.y = 0.29 * sin(time * 1.61 - 0.8) + 0.58 * gait_wave(-1.48)
	var snap := pow(maxf(0.0, sin(time * 3.2)), 6.0)
	_banner.rotation = Vector3(0.19 + 0.49 * run + 0.36 * snap, 0, 0.17 * lag)
	_banner_end.rotation = Vector3(0.23 * sin(time * 6.4 - 0.82) + 0.34 * run, 0, 0.15 * breath)
	_big_banner.rotation = _banner.rotation
	_big_banner_end.rotation = _banner_end.rotation
	_cape.rotation = Vector3(0.12 + 0.43 * run + 0.11 * breath, 0, 0.19 * lag)
	_cape_end.rotation = Vector3(0.15 * sin(time - 0.8) + 0.24 * run, 0, 0.16 * gait_wave(-1.41))
	_crown.rotation.z = -0.11 * lag + 0.07 * breath
	for i in 4:
		_crown_bits[i].position = WRECK_AT[i]
		_crown_bits[i].rotation = Vector3(0.09 * sin(time * 1.31 - i), 0, 0.08 * lag)
		_big_bits[i].rotation = _crown_bits[i].rotation * 0.41
	if _shark.visible and not dying:
		var stroke := sin(time * 2.91)
		_tail.rotation.y = lerpf(_tail.rotation.y, (0.25 + 0.38 * run) * stroke, calm)
		_tail_fin.rotation.y = lerpf(_tail_fin.rotation.y, (0.21 + 0.41 * run) * sin(time * 2.91 - 0.79), calm)
		_big_crown.rotation = -_body.rotation * calm


func _recall_pose(w: float) -> void:
	if fx != null:
		fx.visible = true
	if not props.has("crew"):
		return
	var crew: Node3D = props["crew"]
	crew.visible = w > 0.0
	if w <= 0.0:
		return
	var t := recall_t
	var left := recall_left
	var whistle := sin(PI * smoothstep(0.0, 1.04, t))
	var fold := smoothstep(1.03, 1.94, t)
	var sink := 1.0 - smoothstep(0.48, 1.52, left)
	var vanish := smoothstep(0.23, 0.97, sink)
	var rise := 1.0 - smoothstep(0.0, 0.57, left)
	var swirl := 1.04 * t + 0.31 * t * t
	hips.position = hips.position.lerp(Vector3(0, 0.92 + 0.047 * sin(t * 2.0) - 0.92 * sink, 0), w)
	hips.rotation = hips.rotation.lerp(Vector3(0, 0.11 * sin(2.0 * t) + 1.9 * sink, 0), w)
	torso.rotation = torso.rotation.lerp(Vector3(-0.16 * whistle + 0.07 * fold, 0.28 * fold, 0), w)
	head.rotation = head.rotation.lerp(Vector3(-0.45 * whistle - 0.21 * fold, 0.22 * sin(t * 2.0), 0), w)
	_chin.rotation.x = lerpf(_chin.rotation.x, 0.12 + 0.39 * whistle, w)
	_arm(arm_l, Vector3(-0.51 - 1.42 * whistle, -0.15, 0.39 - 0.74 * whistle).lerp(Vector3(-1.21, -0.21, -0.39), fold), w)
	_arm(arm_r, Vector3(-0.51, 0, -0.47).lerp(Vector3(-0.84, 0.18, 0.41), fold), w)
	_arm(leg_l, Vector3(-0.19, 0, 0.14), w)
	_arm(leg_r, Vector3(0.16, 0, -0.14), w)
	_javelin.scale = Vector3.ONE * (1.0 - 0.999 * fold * w)
	_shark.scale = Vector3.ONE * (1.0 - 0.999 * w)
	_crew_ring.scale = Vector3.ONE * (1.0 - 0.999 * w)
	# Leave the wrecks above the surface a beat longer than the shoulders.
	var neck := hips.transform * torso.transform * head.transform
	var start := neck * _crown.transform
	hips.scale = Vector3.ONE * (1.0 - 0.999 * vanish * w)
	var last := Transform3D(Basis(Vector3.UP, swirl), Vector3(0, 0.23 - 0.26 * rise, 0))
	last.basis = last.basis.scaled(Vector3.ONE * (1.0 - 0.999 * smoothstep(0.0, 0.5, rise)))
	_crown.transform = (hips.transform * torso.transform * head.transform).affine_inverse() * start.interpolate_with(last, sink * w)
	if fx != null:
		fx.visible = sink * w < 0.71
	crew.position = Vector3(0, 0.94 * rise, 0)
	crew.scale = Vector3.ONE * maxf(0.001, w * smoothstep(0.09, 0.78, t) * (1.0 - 0.78 * rise))
	for i in 3:
		var fish: Node3D = props[["crew/a", "crew/b", "crew/c"][i]]
		var arrival := smoothstep(0.18 + 0.24 * i, 0.82 + 0.24 * i, t)
		fish.rotation = Vector3(0.11 * sin(t * 3.2 + i), swirl + TAU * i / 3.0, 0)
		fish.position = Vector3(0, 0.07 * sin(t * 3.4 + i) - 0.12 * sink, 0)
		fish.scale = Vector3.ONE * maxf(0.001, arrival)


func _death_extra(d: float) -> void:
	super(d)
	var kneel := smoothstep(0.13, 0.48, d)
	var fall := smoothstep(0.37, 0.73, d)
	var carry := smoothstep(0.69, 0.91, d)
	var settle := smoothstep(0.86, 1.0, d)
	position.y = 0.0
	rotation = Vector3.ZERO
	hips.position = Vector3(0, 0.92 - 0.51 * kneel + 0.13 * carry - 0.055 * settle, -0.14 * fall)
	hips.rotation = Vector3.ZERO
	torso.rotation = Vector3(0.41 * kneel + 1.04 * fall, 0, 0.12 * sin(PI * fall))
	head.rotation = Vector3(0.29 * kneel, 0, -0.24 * fall)
	leg_l.rotation = Vector3(1.19 * kneel, 0, 0.21 * kneel)
	leg_r.rotation = Vector3(1.21 * kneel, 0, -0.23 * kneel)
	arm_l.rotation = Vector3(-0.27 - 0.38 * fall, 0, 0.41)
	arm_r.rotation = Vector3(-0.49, 0, -0.5)
	_javelin.scale = Vector3.ONE * (1.0 - 0.999 * kneel)
	_crew_ring.scale = Vector3.ONE * (1.0 - 0.999 * kneel)
	_chin.rotation.x = 0.37 * fall
	_cape.rotation = Vector3(0.26 * kneel, 0, 0)
	_cape_end.rotation = Vector3(-0.17 * fall, 0, 0)
	_banner.rotation = _cape.rotation
	_banner_end.rotation = _cape_end.rotation
	_tail_a.rotation = Vector3(-0.39 * fall, 0.41 * fall, 0)
	_tail_b.rotation.y = 0.42 * fall
	var frame := hips.transform * torso.transform * head.transform * _crown.transform
	for i in 4:
		var bit := _crown_bits[i]
		var side := 1.0 if i % 2 == 1 else -1.0
		var drop := smoothstep(0.04 * i, 0.47 + 0.04 * i, d)
		var at := Vector3(side * (0.7 + 0.065 * i), 0.09 + 0.23 * sin(PI * drop), 0.33 - 0.21 * i)
		var target := Transform3D(Basis.from_euler(Vector3(0.29, i, -side * 1.43)), at)
		bit.transform = frame.affine_inverse() * (frame * bit.transform).interpolate_with(target, drop)
		_big_bits[i].rotation.z = -side * 1.43 * drop
	if props.has("crew"):
		var crew: Node3D = props["crew"]
		crew.visible = d > 0.19
		crew.position = Vector3.ZERO
		crew.scale = Vector3.ONE * maxf(0.001, smoothstep(0.19, 0.43, d))
		for i in 3:
			var fish: Node3D = props[["crew/a", "crew/b", "crew/c"][i]]
			var side := 1.0 if i == 1 else -1.0
			var swim := smoothstep(0.24 + i * 0.061, 0.71 + i * 0.061, d)
			var angle := (PI if side > 0 else 0.0) + side * (0.24 - 0.46 * swim)
			var offset := Vector3(side * (0.99 - 0.58 * swim), 0.27 + 0.13 * carry - 0.055 * settle, -0.36 + i * 0.43)
			fish.scale = Vector3.ONE * (1.0 + 0.17 * swim)
			fish.rotation = Vector3(0, angle, 0)
			fish.position = offset - fish.basis * Vector3(0, 0.36 + 0.12 * i, 0.8)


func on_revive() -> void:
	super()
	hips.scale = Vector3.ONE
	_shark.scale = Vector3.ONE
	_crew_ring.scale = Vector3.ONE
	if props.has("crew"):
		props["crew"].visible = false
	if fx != null:
		fx.visible = true
