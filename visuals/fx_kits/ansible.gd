extends FxKit
## Ansible's effects: her two entangled particles. Each is a bead of light with
## rings around it, violet and pink, and whatever happens to one happens to
## the other: shields close from both sides, places trade, damage splits.

const VIOLET := ["6B1FD6", "B87BFF", "FFFFFF"]
const ROSE := ["B01FA0", "FF9CEB", "FFFFFF"]


func _init() -> void:
	shader = preload("res://visuals/fx_kits/ansible.gdshader")
	grounds = ["paired", "ping", "split_shield", "swap", "quantum_pair"]
	shapes = ["pinger"]


## One of the pair: a bead with two rings turning around it.
func _bead(root: Node3D, at: Vector3, size: float, glow: Array, life: float) -> void:
	var n := Node3D.new()
	n.position = at
	root.add_child(n)
	n.add_child(AbilityFx.sprite(Color(glow[1]), size * 2.1, "dot", Vector3.ZERO))
	n.add_child(AbilityFx.sprite(Color(1.5, 1.4, 1.6), size * 0.8, "dot", Vector3.ZERO))
	var rings := []
	for i in 2:
		rings.append([Transform3D(Basis(Vector3.BACK, 1.1 - 2.2 * i) * Basis(Vector3.UP, i) * Basis.from_scale(Vector3.ONE * size * 1.25), Vector3.ZERO), 0.0, size * 0.42])
	StrandFx.up(n, StrandFx.hoop(), glow, rings, life, {"spin": 9.0, "taper": 0.0, "beads": 1.0, "bead_speed": 2.0, "bead_power": 1.2})
	if life < 5.0:
		n.create_tween().tween_property(n, "scale", Vector3.ONE * 0.01, 0.2).set_delay(maxf(life * 0.6, 0.05))


## Two strands wound around each other, straight up.
func _braid(root: Node3D, r: float, high: float, life: float, delay := 0.0, turns := 2.0) -> void:
	for i in 2:
		StrandFx.up(root, StrandFx.helix(turns, 0.75), VIOLET if i == 0 else ROSE,
			[[Transform3D(Basis(Vector3.UP, PI * i) * Basis.from_scale(Vector3(r, high, r)), Vector3(0, 0.05, 0)), delay, 0.26]], life,
			{"spin": 10.0, "draw_time": 0.2, "beads": 4.0, "bead_speed": 2.0})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"ping":
			WaveFx.roll(root, VIOLET, [[1.6 * sc, 0.55 * sc, 0.0], [1.6 * sc, 0.4 * sc, 0.12]], 0.5, {"depth": 0.0, "swell": Vector2(0.15, 1.0), "foot": 0.5 * sc})
		"split_shield":
			_bead(root, Vector3(-0.75, 1.3, 0) * sc, 0.24 * sc, VIOLET, 0.6)
			_bead(root, Vector3(0.75, 1.3, 0) * sc, 0.24 * sc, ROSE, 0.6)
		"swap":
			# She comes apart where she stood.
			_braid(root, 0.75 * sc, 2.5 * sc, 0.75)
			_fold(root, sc)
		"quantum_pair":
			_braid(root, 0.95 * sc, 3.0 * sc, 1.1, 0.0, 3.0)
			_fold(root, sc)
			WaveFx.roll(root, ROSE, [[2.0 * sc, 0.7 * sc, 0.05]], 0.7, {"waves": 8.0, "swell": Vector2(0.2, 1.0)})
		_:
			_bead(root, Vector3(-0.6, 1.5, 0) * sc, 0.2 * sc, VIOLET, 0.7)
			_bead(root, Vector3(0.6, 1.5, 0) * sc, 0.2 * sc, ROSE, 0.7)


## Rings that close on a point, and a flash of light where they meet.
func _fold(root: Node3D, sc: float) -> void:
	var rings := []
	for i in 3:
		rings.append([Transform3D(Basis.from_scale(Vector3.ONE * 1.6 * sc), Vector3(0, (0.3 + 0.75 * i) * sc, 0)), 0.05 * i, 0.2 * sc])
	StrandFx.up(root, StrandFx.hoop(), VIOLET, rings, 0.45, {"swell": Vector2(1.0, 0.2), "taper": 0.0})
	RayFx.light(root, VIOLET, [[Vector3(0, 0, -0.15), Vector3(0, 3.4 * sc, 0), 0.9 * sc, 0.12]], 0.5, {"floor": 0.8 * sc})


func help(root: Node3D, rec: Dictionary, sc: float, u, src) -> bool:
	match rec.ground:
		"split_shield":
			# Two halves of a shell slide in from either side and lock.
			for s in 2:
				var half := []
				for i in 5:
					var turn := PI * s + PI * (i + 0.5) / 5.0
					# A half hoop stood on end: from the feet over to the crown.
					var up := Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, PI / 2.0) * Basis(Vector3.UP, PI / 2.0)
					half.append([Transform3D(up * Basis.from_scale(Vector3(1.15, 1.0, 1.15) * sc), Vector3(0, 1.0 * sc, 0)), 0.03 * i, 0.15 * sc])
				var shell := Node3D.new()
				root.add_child(shell)
				shell.position = Vector3(1.4 if s == 0 else -1.4, 0, 0) * sc
				StrandFx.up(shell, StrandFx.arc(PI), VIOLET if s == 0 else ROSE, half, 1.35, {"taper": 0.0, "beads": 2.0})
				shell.create_tween().tween_property(shell, "position:x", 0.0, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
			if AbilityFx._ok(src) and src != u:
				_tie(src, u, 0.6)
		"swap":
			_braid(root, 0.75 * sc, 2.5 * sc, 0.8, 0.05)
			_fold(root, sc)
			if AbilityFx._ok(src) and src != u:
				_tie(src, u, 0.6)
		"quantum_pair":
			_braid(root, 0.95 * sc, 3.0 * sc, 1.0, 0.0, 3.0)
			_bead(root, Vector3(0, 2.6 * sc, 0), 0.3 * sc, ROSE, 1.2)
		_:
			# A heal through the link (Ping, Paired).
			_bead(root, Vector3(0, 1.9 * sc, 0), 0.22 * sc, ROSE, 0.8)
			_braid(root, 0.6 * sc, 1.6 * sc, 0.7, 0.0, 1.5)
			if AbilityFx._ok(src) and src != u:
				_tie(src, u, 0.5)
	return true


## The braid that joins the pair, end to end.
func _tie(from, to, life: float, thick := 0.24) -> StrandFx.Cord:
	var c := StrandFx.cord(from, to, life, [])
	if c == null:
		return null
	c.from_up = 1.25
	c.to_up = 1.25
	c.pay_out = 0.12
	for i in 2:
		c.lines.append(StrandFx.up(c, StrandFx.helix(5.0), VIOLET if i == 0 else ROSE,
			[[Transform3D(Basis(Vector3.UP, PI * i) * Basis.from_scale(Vector3(0.2, 1.0, 0.2)), Vector3.ZERO), 0.0, thick]], 600.0,
			{"spin": 8.0, "beads": 4.0, "bead_speed": 1.6 if i == 0 else -1.6, "bead_power": 1.0}))
	for l in c.lines:
		l.custom_aabb = AABB(Vector3(-1, -0.5, -1), Vector3(2, 2, 2))
	return c


## Quantum Pair for as long as it holds (abilities/entangle.gd): the braid
## between the two, and a ring around each that turns with its twin's.
func dress(thing, _root: Node3D, _rec: Dictionary) -> bool:
	if not thing is Entangle:
		return false
	var life: float = thing.time_left()
	for u in [thing.caster, thing.target]:
		if not AbilityFx._ok(u):
			return true
	var tie := _tie(thing.caster, thing.target, life, 0.32)
	# One of them is down already: no rings either.
	if tie == null:
		return true
	var id: int = thing.get_instance_id()
	tie.held = func() -> bool: return is_instance_id_valid(id) and not instance_from_id(id).is_queued_for_deletion()
	for u in [thing.caster, thing.target]:
		var sc := AbilityFx._scale(u)
		var ride := AbilityFx.attach_root(u, life)
		if ride == null:
			continue
		# Goes with the braid, when that ends early.
		tie.tree_exiting.connect(func() -> void:
			if is_instance_valid(ride):
				ride.queue_free())
		for i in 2:
			StrandFx.up(ride, StrandFx.hoop(), VIOLET if i == 0 else ROSE,
				[[Transform3D(Basis(Vector3.BACK, 0.42 - 0.84 * i) * Basis.from_scale(Vector3(0.95, 1.0, 0.95) * sc), Vector3(0, 1.0 * sc, 0)), 0.0, 0.16 * sc]], life,
				{"taper": 0.0, "beads": 1.0, "bead_speed": 1.0 if i == 0 else -1.0, "bead_power": 1.6})
	return true


## Ping: a bead of signal, with sonar rings opening out behind it.
func head(node: Node3D, _rec: Dictionary, w: float) -> void:
	_bead(node, Vector3.ZERO, w * 0.42, VIOLET, 60.0)
	var across := Basis(Vector3.RIGHT, PI / 2.0)
	var rings := []
	for i in 4:
		rings.append([Transform3D(across * Basis.from_scale(Vector3.ONE * w * (0.75 + 0.42 * i)), Vector3(0, 0, -w * (0.7 + 0.85 * i))), 0.0, 0.2 - 0.025 * i])
	StrandFx.up(node, StrandFx.hoop(), VIOLET, rings, 60.0, {"taper": 0.0, "strength": 0.9})


## The ping finds someone: rings ring off them and a locator stands over them.
func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	if rec.ground != "ping":
		return
	var rings := []
	for i in 3:
		rings.append([Transform3D(Basis(Vector3.RIGHT, 0.35 * (i - 1)) * Basis.from_scale(Vector3.ONE * 1.7 * sc), Vector3.ZERO), 0.1 * i, 0.2 * sc])
	StrandFx.up(root, StrandFx.hoop(), VIOLET, rings, 0.6, {"swell": Vector2(0.15, 1.0), "taper": 0.0})
	var marks := []
	for s in 4:
		marks.append([Transform3D(Basis(Vector3.RIGHT, -0.6) * Basis(Vector3.BACK, PI / 2.0 * s) * Basis.from_scale(Vector3.ONE * 1.1 * sc), Vector3(0, 0.1, 0)), 0.0, 0.16 * sc])
	StrandFx.up(root, StrandFx.sign_of("corner", [Vector2(-1.0, 0.45), Vector2(-1.0, 1.0), Vector2(-0.45, 1.0)], false), ROSE, marks, 0.85, {"swell": Vector2(1.5, 1.0), "taper": 0.0})


## Basic attack: two paired beads, twisting round each other on one line.
func bolt(node: Node3D, _rec: Dictionary, _u) -> void:
	var spin := HandShots.spinner(node, 10.0)
	for s in [-1.0, 1.0]:
		_bead(spin, Vector3(0.15 * s, 0, 0.05), 0.13, VIOLET if s < 0.0 else ROSE, HandShots.FLIGHT)
	StrandFx.up(spin, StrandFx.line(), VIOLET, [[Transform3D(Basis(Vector3.BACK, PI / 2.0) * Basis.from_scale(Vector3(1, 0.3, 1)), Vector3(0.15, 0, 0.05)), 0.0, 0.1]], HandShots.FLIGHT, {"taper": 0.0})
	for i in 2:
		StrandFx.up(node, StrandFx.helix(1.6, 0.4), VIOLET if i == 0 else ROSE, [[Transform3D(HandShots.BACK * Basis(Vector3.UP, PI * i) * Basis.from_scale(Vector3(0.15, 1.0, 0.15)), Vector3(0, 0, 0.05)), 0.0, 0.12]],
			HandShots.FLIGHT, {"spin": 10.0, "wisp": 0.2})


func loose(f: Node3D, _rec: Dictionary, _u) -> void:
	HandShots.hoop(f, VIOLET, 0.32, 0.26)
	HandShots.hoop(f, ROSE, 0.2, 0.26, 0.16, 0.1, 0.03)


func landed(root: Node3D, _rec: Dictionary, _u) -> void:
	for s in [-1.0, 1.0]:
		StrandFx.up(root, StrandFx.hoop(), VIOLET if s < 0.0 else ROSE, [[Transform3D(Basis(Vector3.BACK, 0.7 * s) * Basis.from_scale(Vector3.ONE * 0.48), Vector3.ZERO), 0.0, 0.13]], 0.34, {"swell": Vector2(0.25, 1.0), "taper": 0.0, "beads": 2.0, "bead_speed": 4.0})
	HandShots.burst(root, VIOLET, 6, 0.5, 0.12, 0.26, -0.6)
