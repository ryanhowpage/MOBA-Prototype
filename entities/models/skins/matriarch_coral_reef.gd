extends "res://entities/models/matriarch.gd"
## Coral Reef, a Deep Space skin for Matriarch. The pivots hold parts of the
## skin's mesh (tools/voyager_meshes/skins/matriarch_coral_reef.py) and rest at
## zero turn. Ears (_ear_l, _ear_tip_l ...) and trunk (_trunk, seven joints)
## are her own.

var _lid: Node3D  ## The clam's upper shell, hinged behind the seat, open at rest. rotation.x 1.75 shuts it over the seat (only when nobody rides).
var _fish: Array[Node3D] = []  ## Three schools of small fish, each at its own middle, nose to +Z. They swim round her.
var _fins: Array[Node3D] = []  ## The second half of each school: turn y a little to make them swim.
var _anemones: Array[Node3D] = []  ## Four anemones: brow, left shoulder, right flank, rump. They sway: x and z.


func _build() -> void:
	super()
	_lid = _joint(Vector3(0, 0.76, 2.24), _seat, Vector3(0, 0.34, 2.20))
	for i in 3:
		var f := pivot(_fish_at(i, 0.0), self)
		_fish.append(f)
		_fins.append(pivot(Vector3.ZERO, f))
	_anemones.append(_joint(Vector3(0.05, -1.06, 2.52), head, Vector3(0, -0.92, 2.0)))
	_anemones.append(_joint(Vector3(0.40, -0.44, 2.04), _body, Vector3(0, 0.15, 1.45)))
	_anemones.append(_joint(Vector3(-0.55, 0.42, 1.83), _body, Vector3(0, 0.15, 1.45)))
	_anemones.append(_joint(Vector3(0.14, 1.06, 1.98), _body, Vector3(0, 0.15, 1.45)))
	acts_recall = true
	step_scale = 1.48
	foot_lift = 0.145
	motion_style({
		"breath": 0.0, "sway": 0.0, "fidget": "bob", "fidget_every": 9.5, "fidget_len": 2.6,
		"bounce": 0.0, "hip_roll": 0.0, "swagger": 1.0, "tilt": 0.0, "nod": 0.0, "crouch": 0.0,
		"atk_lean": 0.25, "atk_follow": 2.9, "cast_snap": 2.1, "cast_accent": "sway", "cast_amp": 0.05,
	})


## Where school `i` is at `t` seconds on its round.
static func _fish_at(i: int, t: float) -> Vector3:
	var pace: float = [0.5, 0.42, 0.58][i]
	var tall: float = [1.62, 0.95, 1.3][i]
	var a := 0.9 + i * TAU / 3.0 + t * pace
	return Vector3(sin(a) * 0.86, tall + 0.07 * sin(t * 0.9 + i * 2.0), cos(a) * 1.02)


var _foam_home: Array[Transform3D] = []
var _coral_paint: StandardMaterial3D
var _veil: StandardMaterial3D
var _last_swim := 0.0
var _lid_start := 0.0


func _pose(delta: float) -> void:
	if dying and death_t <= 0.0:
		_last_swim = time - delta
		_lid_start = _lid.rotation.x
	super(delta)
	if time <= 0.0 or dying:
		return
	var run := minf(1.0, stride_scale)
	var free := 1.0 - maxf(_chase, maxf(cast_env(), ease01(3.0 * maxf(windup_blend, attack_kick))))
	var swell := 1.29 * time
	var roll := sin(swell) * (1.0 - run) + sin(gait_phase - 0.52) * run
	var visit := ease01(1.41 * flourish())
	var plant := pow(absf(sin(gait_phase * 2.0 - 0.3)), 5.0) * run
	_body.rotation += Vector3(0.048 * cos(swell) + 0.041 * plant, -0.036 * roll, 0.082 * roll) * free
	_body.position += Vector3(0.058 * roll, 0.024 * sin(swell - 0.69) - 0.034 * plant, 0.019 * cos(swell)) * free
	_neck.rotation.x += (0.12 * sin(swell - 0.5) - 0.18 * visit) * free
	head.rotation += Vector3(0.09 * cos(swell) - 0.15 * visit, 0.15 * roll, -0.092 * roll) * free
	if free > 0.0:
		_pose_legs(_lifts, _roll_foot, 0.0)
	# Counter the swell under the saddle, including the final body-style bob.
	var frame := _body.transform
	frame.origin.y += 0.06 * pow(sin(TAU * flourish_t()), 2.0) * ease01(flourish() * 2.0)
	_seat.transform = frame.affine_inverse() * Transform3D(Basis.IDENTITY, at(0, 0.34, 2.20))
	var fan := 0.21 + 0.43 * sin(swell - 0.34) + 0.48 * run
	var trail := 0.32 * sin(swell - 1.29) + 0.19 * run
	_ear_l.rotation = _ear_l.rotation.lerp(Vector3(0.14 * roll, fan, 0.13 * sin(swell)), free)
	_ear_r.rotation = _ear_r.rotation.lerp(Vector3(-0.14 * roll, -fan + 0.13 * cos(swell), -0.13 * sin(swell - 0.4)), free)
	_ear_tip_l.rotation.y = lerpf(_ear_tip_l.rotation.y, trail, free)
	_ear_tip_r.rotation.y = lerpf(_ear_tip_r.rotation.y, -trail, free)
	for i in 7:
		var drift := 0.061 * sin(swell - 0.56 * i) + 0.062 * run * sin(gait_phase - 0.41 * i)
		var turn := lerpf(drift, TRUNK_UP[i] * 0.76, visit)
		_trunk[i].rotation = _trunk[i].rotation.lerp(Vector3(turn, 0, 0.074 * roll + 0.049 * visit), free)
	_lid.rotation.x = -0.065 + 0.061 * cos(swell - 0.7) - 0.11 * visit
	for i in 4:
		_anemones[i].rotation = Vector3(-0.42 * run + 0.25 * sin(swell - i * 0.83), 0, 0.24 * cos(swell - i * 1.04))
		_anemones[i].scale = Vector3.ONE
	_anemones[2].position = at(-0.55, 0.42, 1.83) - at(0, 0.15, 1.45)
	var tip := _nose()
	for i in 3:
		var fish := _fish[i]
		var p := _school(i, time, run)
		var ahead := _school(i, time + 0.04, run)
		if i == 0:
			var orbit := TAU * 1.54 * flourish_t()
			var meet := ease01((visit - 0.18) / 0.8)
			p = p.lerp(tip + Vector3(0.26 * sin(orbit), 0.12 * cos(orbit), 0.18 * cos(orbit)), meet)
			ahead = ahead.lerp(tip + Vector3(0.26 * sin(orbit + 0.13), 0.12 * cos(orbit + 0.13), 0.18 * cos(orbit + 0.13)), meet)
		fish.position = p
		ahead.z += 0.08 * run
		fish.rotation = Vector3(-0.16 * cos(time * 2.0 + i), atan2(ahead.x - p.x, ahead.z - p.z), 0.22 * roll)
		fish.scale = Vector3.ONE
		fish.visible = true
		_fins[i].rotation.y = 0.36 * sin(time * (7.8 + 3.2 * run) + i * 1.7)


func _nose() -> Vector3:
	return BlendedBody.model_xform(self, _trunk[6]) * Vector3(0.03, 0.094, 0.093)


func _school(i: int, t: float, run: float) -> Vector3:
	var turn := t * 1.07 + 0.37 * sin(1.65 * t)
	var a := 0.9 + i * TAU / 3.0 + turn
	var depth := 1.21 + 0.28 * cos(i * 2.1) + 0.15 * sin(2.1 * t - 0.62 * i)
	var p := Vector3(0.91 * sin(a), depth, 1.03 * cos(a))
	var current := 3.8 * t - 0.67 * i
	var stream := Vector3(0.54 * (i - 1) + 0.096 * sin(current), depth, -0.86 + 0.18 * sin(current))
	return p.lerp(stream, run)


func _recall_pose(w: float) -> void:
	if time <= 0.0:
		return
	var tide: Node3D = props["tide"]
	var foam: Node3D = props["tide/foam"]
	tide.visible = w > 0.0
	_body.visible = true
	position.y = 0.0
	if fx != null:
		fx.visible = true
	if w <= 0.0:
		return
	var drink := ease01((recall_t - 0.22) / 0.63) * (1.0 - ease01((recall_t - 1.27) / 0.63))
	var spout := ease01((recall_t - 1.32) / 0.64) * (1.0 - ease01((recall_t - 3.02) / 0.82))
	var gather := ease01((recall_t - 2.78) / 1.64)
	var close := ease01((1.5 - recall_left) / 0.54)
	var occupied := gather > 0.0 and get_parent() is Champion and not Carry.riders_of(get_parent()).is_empty()
	if occupied:
		close = 0.0
	var sink := ease01((1.17 - recall_left) / 1.17)
	var ebb := ease01((0.43 - recall_left) / 0.43)
	var lap := sin(4.2 * recall_t)
	var radius := (0.39 + 0.64 * ease01(recall_t / 0.74) + 0.053 * lap) * w
	tide.scale = Vector3(maxf(0.005, radius), 1, maxf(0.005, radius))
	foam.scale = Vector3.ONE - Vector3(1, 0, 1) * (0.06 + 0.055 * sin(4.2 * recall_t - 0.78))
	tide.position.y = 2.35 * sink * w - 0.19 * ebb
	_body.rotation = _body.rotation.lerp(Vector3(0.11 * drink - 0.083 * spout, 0, 0.04 * lap), w)
	_neck.rotation = _neck.rotation.lerp(Vector3(0.17 * drink - 0.19 * spout, 0, 0), w)
	head.rotation = head.rotation.lerp(Vector3(0.11 * drink - 0.16 * spout + 0.07 * lap, 0, 0), w)
	for i in 7:
		var dip := 0.079 * drink if i < 4 else 0.32 * drink
		var pitch := lerpf(dip + 0.045 * lap, TRUNK_UP[i], spout)
		_trunk[i].rotation = _trunk[i].rotation.lerp(Vector3(pitch, 0, 0.042 * lap), w)
	for i in 4:
		var step_in := ease01((1.49 - recall_left) / 1.3)
		var phase := TAU * (step_in + BEAT[i])
		_lifts[i] = Vector3(0, 0.14 * maxf(0.0, sin(phase)), 0.22 * cos(phase)) * sin(PI * step_in) * w
		_roll_foot[i] = 0.0
	_pose_legs(_lifts, _roll_foot, 0.0)
	_lid.rotation.x = lerpf(_lid.rotation.x, -0.23 * gather + 1.98 * close, w)
	for i in 3:
		var inside := ease01((recall_t - 2.89 - 0.29 * i) / 0.91)
		var dive := sin(PI * inside)
		var fish := _fish[i]
		var side := tanh(3.0 * fish.position.x)
		var home := at(0, 0.34, 2.2) + Vector3(0.072 * (i - 1), 0.08, 0)
		if occupied:
			home.x = -0.54 if i == 0 else 0.54
		fish.position = fish.position.lerp(home, inside * w) + Vector3(0.22 * side, 0.54, 0) * dive * w
		fish.scale = Vector3.ONE * (1.0 - 0.998 * ease01((inside - 0.56) / 0.44) * w)
		fish.visible = inside * w < 0.99
	_spray(foam, w)
	position.y = -2.35 * sink * w
	_body.visible = sink * w < 0.985
	if fx != null:
		fx.visible = sink * w < 0.45


# The existing white foam beads leave the rim in two arcs, clear of the seat.
func _spray(foam: Node3D, w: float) -> void:
	if _foam_home.is_empty():
		for i in range(2, foam.get_child_count()):
			_foam_home.append((foam.get_child(i) as Node3D).transform)
	var pool := foam.get_parent() as Node3D
	var inv := (pool.transform * foam.transform).affine_inverse()
	var tip := _nose()
	for i in _foam_home.size():
		var drop := foam.get_child(i + 2) as Node3D
		drop.transform = _foam_home[i]
		var u := (recall_t - 1.91 - 1.11 * (i / 2) / 12.0) / 0.94
		if u <= 0.0 or u >= 1.0:
			continue
		var side := -1.0 if i % 2 == 0 else 1.0
		var end := Vector3(0.77 * side, 0.06, -0.66 + 0.18 * sin(i))
		var arc := tip.lerp(end, u)
		arc.y += 4.2 * u * (1.0 - u)
		arc.x += 0.54 * sin(PI * u) * side
		drop.position = drop.position.lerp(inv * arc, w)
		drop.scale *= maxf(0.01, 2.6 * sin(PI * u))


func _death_extra(d: float) -> void:
	var kneel := ease01(d / 0.34)
	var rest := ease01((d - 0.29) / 0.42)
	var settle := sin(PI * ease01((d - 0.69) / 0.16))
	var fade := ease01((d - 0.06) / 0.43)
	var bud := ease01((d - 0.68) / 0.31)
	position.y = 0.0
	_body.position = at(0, 0.15, 1.45) + Vector3(0, -0.32 * kneel - 0.34 * rest + 0.021 * settle, 0.09 * kneel)
	_body.rotation = Vector3(0.32 * kneel - 0.28 * rest, 0, -0.93 * rest)
	_neck.rotation = Vector3(0.24 * kneel + 0.1 * rest, 0.14 * rest, 0)
	head.rotation = Vector3(0.09 * kneel, 0.34 * rest, 0.16 * rest)
	_ear_l.rotation = Vector3(0, 0.28 + 0.76 * fade, -0.41 * kneel)
	_ear_r.rotation = Vector3(0, -0.28 - 0.76 * fade, 0.38 * kneel)
	_ear_tip_l.rotation = Vector3(0, 0.29 * fade, -0.4 * rest)
	_ear_tip_r.rotation = Vector3(0, -0.29 * fade, 0.4 * rest)
	_pose_trunk(0, 0.62 * kneel - 0.23 * rest, 0, 0.19 * rest, 0)
	_tail[0].rotation = Vector3(0.31 * rest, 0, -0.66 * rest)
	_tail[1].rotation = Vector3(0.3 * rest, 0, -0.63 * rest)
	_lamp_l.rotation = Vector3.ZERO
	_lamp_r.rotation = Vector3.ZERO
	var inv := _body.transform.affine_inverse()
	for i in 4:
		var front := i < 2
		var bend := kneel if front else rest
		var spot := _foot_rest[i] + Vector3(0, 0.03 * bend, -0.37 * bend if front else 0.25 * bend)
		var folded := _hip_at[i] + Vector3(0, -0.61, -0.27 if front else 0.31)
		_reach(i, (inv * spot).lerp(folded, rest), -_body.rotation.x + (0.88 if front else -0.39) * bend)
	_blend_pose(ease01(d / 0.22))
	_seat.transform = Transform3D(Basis.IDENTITY, at(0, 0.34, 2.20) - at(0, 0.15, 1.45))
	_lid.rotation.x = lerpf(_lid_start, 0.42, kneel)
	for i in 3:
		var fish := _fish[i]
		fish.visible = fade < 0.99
		fish.scale = Vector3.ONE * (1.0 - 0.998 * fade)
		fish.position = _school(i, _last_swim + fade, 0) + Vector3(0, 0.34, 0) * fade
	for i in 4:
		_anemones[i].scale = Vector3.ONE * (1.0 - 0.992 * fade)
		_anemones[i].rotation = Vector3(0.31 * fade, 0, 0.1 * fade)
	# The orange flank polyp retreats, then sprouts on the shoulder.
	_anemones[2].position = (at(-0.55, 0.42, 1.83) - at(0, 0.15, 1.45)).lerp(Vector3(-0.42, 0.28, 0.31), ease01((d - 0.49) / 0.16))
	_anemones[2].rotation = Vector3(0.09, 0, -0.31 * bud)
	_anemones[2].scale += Vector3.ONE * 2.02 * bud
	_bleach(d)


func _bleach(d: float) -> void:
	if sculpted == null:
		return
	if _coral_paint == null:
		var roles: PackedStringArray = sculpted.body.mesh.get_meta("roles")
		var index := roles.find("rgb:FFFFFF+ink")
		if index < 0:
			return
		_coral_paint = sculpted.body.get_surface_override_material(index) as StandardMaterial3D
	# The ear fans and hide share one vertex-painted surface. A white veil
	# comes up over it as the fans fold, so nothing flashes on the way and
	# the fine orange polyps keep their color.
	if DisplayServer.get_name() != "headless":
		_veil_mat().albedo_color.a = 0.93 * ease01((d - 0.1) / 0.45)


func _veil_mat() -> StandardMaterial3D:
	if _veil == null:
		_veil = StandardMaterial3D.new()
		_veil.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_veil.albedo_color = Color(0.92, 0.96, 0.91, 0.0)
		_veil.roughness = 1.0
		var last: Material = _coral_paint
		while last.next_pass != null:
			last = last.next_pass
		last.next_pass = _veil
	return _veil


func on_revive() -> void:
	super()
	if _veil != null:
		_veil.albedo_color.a = 0.0
	_recall_pose(0.0)
