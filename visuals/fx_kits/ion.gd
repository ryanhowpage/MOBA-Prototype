extends FxKit
## Ion's effects: raw static. Bolts leap off the suit, a ball of lightning
## strikes the deck as it flies, a standing storm fills the field, and Ion
## Storm is a thunderhead that rolls across it.

const STATIC := ["4A1FE0", "9C7BFF", "FFFFFF"]
const CLOUD := [Color("1E1640"), Color("7B64C4")]


func _init() -> void:
	shader = preload("res://visuals/fx_kits/ion.gdshader")
	grounds = ["arc_pulse", "static_field", "static_fan", "ion_storm", "static_charge"]
	shapes = ["ball_lightning", "squall"]
	fronts = ["squall"]


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	var hand := Vector3(0, 1.15 * sc, 0)
	match rec.ground:
		"arc_pulse":
			_zap(root, _leap(5, hand, 0.95 * sc, 0.9 * sc, 0.6 * sc), 0.3)
		"static_field":
			# It goes to ground through the boots, then up in the field.
			_zap(root, _leap(6, hand, 1.2 * sc, 0.08, 0.63 * sc), 0.35)
		"static_fan":
			_zap(root, _leap(4, hand, 0.8 * sc, 1.9 * sc, 0.53 * sc), 0.3)
		"ion_storm":
			# The storm gathers on Ion first: strikes from above, cloud at the feet.
			var bolts := _leap(6, hand, 1.7 * sc, 0.1, 0.7 * sc, 0.05)
			for i in 3:
				bolts.append([Vector3(0.8 * (i - 1), 6.0, -1.2) * sc, hand, 1.0 * sc, 0.05 * i])
			_zap(root, bolts, 0.55)
			PuffFx.burst(root, CLOUD[0], CLOUD[1], PuffFx.ring(9, 0.9 * sc, 1.0 * sc, 2.6, 0.5), 0.9, 0.6, {"glow": 0.25})
		_:
			_zap(root, _leap(4, hand, 0.7 * sc, 1.2 * sc, 0.42 * sc), 0.3)


## Static Field: a storm that stays. Bolts jump up around the rim and crawl
## over the deck, never all at once, so whoever stands in it can be seen.
func fill(field, zone: Node3D, _rec: Dictionary) -> void:
	var r: float = field.ability.radius * 0.84
	var from: float = field.ability.delay
	var on := maxf(field.ability.duration, 0.3)
	# ArcFx gives each bolt 0.8 to 1.2 of this, so the storm thins at the end
	# but is still going when the field stops.
	var storm := on * 1.15
	var up := []
	for i in 12:
		var a := TAU * (i + 0.6 * RiseFx.odd(i)) / 12.0
		var b := a + 0.5 + 0.5 * RiseFx.odd(i * 3)
		var near := maxf(sin(a), 0.0)
		up.append([Vector3(cos(a), 0, sin(a)) * r, Vector3(cos(b) * r * 0.8, (1.5 - 0.9 * near) * (0.6 + 0.6 * RiseFx.odd(i * 5)), sin(b) * r * 0.8), 0.7, from])
	_zap(zone, up, storm, 0.62, 13.0)
	var over := []
	for i in 7:
		var a := i * 2.39996
		var here := Vector3(cos(a), 0, sin(a)) * r * 0.25
		over.append([here + Vector3(0, 0.1, 0), Vector3(cos(a * 1.7) * r * 0.95, 0.1, sin(a * 1.7) * r * 0.95), 0.65, from])
	_zap(zone, over, storm, 0.5, 11.0)
	PuffFx.burst(zone, CLOUD[0], CLOUD[1], PuffFx.disc(13, r * 0.9, r * 0.62, 0.35, from * 0.5), on + from * 0.5, 0.34, {"glow": 0.3, "grow": 1.15, "rise": 0.02, "dense": 0.1})


## Static Fan: the whole charge at once, bolts to every corner of the cone.
func cone(cone_, root: Node3D, _rec: Dictionary) -> bool:
	var far: float = cone_.length
	var half := deg_to_rad(float(cone_.angle) * 0.5)
	var hand := Vector3(0, 1.15, 0.45)
	var bolts := []
	for i in 9:
		var a := lerpf(-half, half, i / 8.0) * 0.96
		var reach := far * (0.98 if i % 2 == 0 else 0.7)
		bolts.append([hand, Vector3(sin(a) * reach, 0.15 + 0.75 * RiseFx.odd(i * 3), cos(a) * reach), 0.8, 0.012 * absi(i - 4)])
		# A fork leaves each bolt, some halfway out and some near its end.
		var out := reach * (0.42 if i % 2 == 0 else 0.7)
		var turn := clampf(a + (0.2 if i % 4 < 2 else -0.2), -half * 0.97, half * 0.97)
		bolts.append([Vector3(sin(a) * out, 0.7, cos(a) * out), Vector3(sin(turn) * reach, 0.3, cos(turn) * reach) * 0.9, 0.45, 0.03])
	_zap(root, bolts, 0.42, 0.0)
	# What is left jumps between the ends of the bolts.
	var rest := []
	for i in 8:
		var a := lerpf(-half, half, (i + 0.5) / 8.0) * 0.95
		var b := a + half * 0.24
		var reach := far * (0.45 + 0.5 * RiseFx.odd(i * 7))
		rest.append([Vector3(sin(a) * reach, 0.05, cos(a) * reach), Vector3(sin(b) * reach, 0.7 * RiseFx.odd(i) + 0.3, cos(b) * reach), 0.5, 0.1 + 0.03 * i])
	_zap(root, rest, 0.45, 0.35)
	AbilityFx.flash(root, hand, Color(STATIC[1]), 1.5, 0.16)
	return true


func head(node: Node3D, rec: Dictionary, w: float) -> void:
	if rec.shape == "squall":
		_squall(node, w)
		return
	# A ball of lightning: a white core, arcs crawling around it, one long
	# tail and strikes into the deck below.
	node.add_child(AbilityFx.sprite(Color(1.3, 1.2, 1.7), w * 0.42, "dot", Vector3.ZERO))
	node.add_child(AbilityFx.sprite(Color(STATIC[0]), w * 1.3, "smoke", Vector3.ZERO))
	var arcs := []
	for i in 9:
		var a := Vector3(RiseFx.odd(i) - 0.5, RiseFx.odd(i * 3 + 1) - 0.5, RiseFx.odd(i * 5 + 2) - 0.5).normalized()
		var b := (a.cross(Vector3.UP) + a * 0.3).normalized()
		arcs.append([a * w * 0.52, b * w * 0.56, w * 0.42])
	_zap(node, arcs, 60.0, 0.25, 24.0)
	var loose := []
	for s in [-1.0, 1.0]:
		loose.append([Vector3(0, 0, -w * 0.2), Vector3(s * w * 0.35, 0.1, -w * 2.0), w * 0.55])
		loose.append([Vector3(s * w * 0.2, 0, 0), Vector3(s * w * 0.8, -1.0, w * 0.2 * s), w * 0.45])
	_zap(node, loose, 60.0, 0.35, 20.0)


## Ion Storm: a thunderhead `w` wide that bows forward, lit from inside, with
## lightning between it and the deck. The shot's middle is 0.6 m up.
func _squall(node: Node3D, w: float) -> void:
	var back := []
	var strikes := []
	var along := []
	var n := clampi(int(w * 2.2), 8, 20)
	for i in n:
		var t := (i + 0.5) / n * 2.0 - 1.0
		var z := (1.0 - t * t) * w * 0.08
		var x := t * w * 0.48
		for k in 2:
			back.append([Vector3(x, (0.75 if k == 0 else -0.3) + 0.3 * RiseFx.odd(i * 3 + k), z - 0.35 - 0.25 * k), Vector3.ZERO, 2.3 + 0.9 * RiseFx.odd(i * 7 + k), 0.0])
		strikes.append([Vector3(x + 0.25 * RiseFx.odd(i), 1.35, z), Vector3(x - 0.3 * RiseFx.odd(i * 5), -0.6, z + 0.25), 0.8])
		if i % 2 == 0:
			along.append([Vector3(x, 0.95, z + 0.05), Vector3(x + w * 0.17, 0.9 + 0.4 * RiseFx.odd(i), z), 0.65])
	# Over a long life a puff stays at its small end, so it is thrown big.
	PuffFx.burst(node, CLOUD[0], CLOUD[1], back, 90.0, 0.62, {"glow": 0.35, "rise": 0.0, "dense": 0.3})
	_zap(node, strikes, 90.0, 0.45)
	_zap(node, along, 90.0, 0.55, 12.0)


## Static Charge: it jumps from Ion and holds them in a cage of lightning.
func struck(ev: Dictionary, u, target, root: Node3D, _rec: Dictionary) -> bool:
	var sc := AbilityFx._scale(target)
	var cage := []
	for i in 7:
		var a := TAU * i / 7.0
		var b := a + 1.1
		cage.append([Vector3(cos(a), 0.02, sin(a)) * 0.85 * sc, Vector3(cos(b) * 0.4, 2.0 - 0.7 * maxf(sin(a), 0.0), sin(b) * 0.4) * sc, 0.55 * sc, 0.03 * i])
	_zap(root, cage, 0.6, 0.0)
	if AbilityFx.viewer_sees(u):
		var from: Vector3 = u.global_position - target.global_position
		_zap(root, [[from + Vector3(0, 1.2, 0), Vector3(0, 1.1 * sc, 0), 0.8, 0.0]], 0.28)
	return true


func moment(what: String, ev: Dictionary, u, target, root: Node3D, rec: Dictionary) -> void:
	var sc: float = AbilityFx._scale(target) if target != null else 1.0
	match what:
		"stun":
			struck(ev, u, target, root, rec)
		"full":
			# The load is complete: it climbs them from the deck to over the head.
			_climb(root, sc)
		"spark", "run":
			# One charge, from whoever carried it to whoever stands here.
			var from := Vector3(ev.get("px", 0.0), 1.2, ev.get("pz", 0.0))
			_jump(root, from, Vector3(0, 1.1 * sc, 0), 1.0 if what == "spark" else 0.65)


func _climb(root: Node3D, sc: float) -> void:
	var up := []
	for i in 6:
		var a := TAU * i / 6.0
		var side := Vector3(cos(a), 0, sin(a)) * 0.75 * sc
		up.append([side, side * 0.35 + Vector3(0, 2.5 * sc, 0), 0.4 * sc, 0.03 * i])
	_zap(root, up, 0.5, 0.1)


func _jump(root: Node3D, from: Vector3, to: Vector3, big: float) -> void:
	_zap(root, [[from, to, 0.75 * big, 0.0], [from, to + Vector3(0, 0.3, 0), 0.45 * big, 0.04]], 0.4, 0.05)
	_zap(root, _leap(5, to, 0.8 * big, 0.5, 0.4 * big, 0.06), 0.35)


func moment_life(_what: String) -> float:
	return 1.2


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	if rec.ground != "static_field":
		var big := 1.5 if rec.ground == "arc_pulse" else 1.1
		_zap(root, _leap(6, Vector3.ZERO, big * sc, 0.5 * sc, 0.6 * sc), 0.32)


## Ion's lightning: ArcFx bolts, thick and bright. `dark` is how much of the
## time a bolt is out, `rate` its new paths a second.
func _zap(root: Node3D, bolts: Array, life: float, dark := 0.2, rate := 15.0) -> void:
	for b: Array in bolts:
		b[2] *= 1.3
	ArcFx.strike(root, STATIC, bolts, life, dark, {"strikes": rate, "power": 1.4})


## `count` bolts that leap from `from` to points on a ring `r` wide, up to
## `high` above it. The ones toward the camera (+Z) stay lower.
func _leap(count: int, from: Vector3, r: float, high: float, width: float, delay := 0.0) -> Array:
	var out := []
	for i in count:
		var odd := RiseFx.odd(i * 3 + count)
		var a := TAU * (i + 0.7 * odd) / count
		var near := maxf(sin(a), 0.0)
		out.append([from, Vector3(cos(a) * r, high * (0.4 + 0.9 * RiseFx.odd(i * 7)) * (1.0 - 0.7 * near), sin(a) * r),
			width * (0.7 + 0.6 * odd), delay + 0.05 * odd])
	return out


## Basic attack: a bolt of lightning that leaps out of his hand.
func bolt(node: Node3D, _rec: Dictionary, _u) -> void:
	_zap(node, [[Vector3(0, 0, 0.25), Vector3(0, 0, -1.2), 0.4], [Vector3(0, 0, 0.25), Vector3(0.05, 0.05, -0.8), 0.26]], HandShots.FLIGHT, 0.0, 26.0)
	_zap(node, [[Vector3(0, 0, 0.1), Vector3(0.35, 0.12, -0.35), 0.2], [Vector3(0, 0, -0.1), Vector3(-0.35, 0.05, -0.6), 0.2]], HandShots.FLIGHT, 0.45, 18.0)
	node.add_child(AbilityFx.sprite(Color(1.4, 1.3, 1.8), 0.22, "dot", Vector3(0, 0, 0.25)))


func loose(f: Node3D, _rec: Dictionary, _u) -> void:
	var forks := []
	for i in 5:
		var a := TAU * i / 5.0
		forks.append([Vector3.ZERO, Vector3(cos(a) * 0.32, sin(a) * 0.32, 0.18), 0.18])
	_zap(f, forks, 0.2)


func landed(root: Node3D, _rec: Dictionary, _u) -> void:
	_zap(root, _leap(6, Vector3.ZERO, 0.55, 0.35, 0.26), 0.3)
	_zap(root, [[Vector3(0, 0, 0), Vector3(0.25, -1.0, 0.1), 0.3], [Vector3(0, 0, 0), Vector3(-0.3, -1.0, 0.15), 0.26]], 0.22)
	AbilityFx.flash(root, Vector3.ZERO, Color(STATIC[1]), 0.6, 0.15)
