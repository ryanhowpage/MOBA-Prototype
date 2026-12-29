extends FxKit
## Vigil's effects: the violet glass that is taking her arm, and the hull
## plate she holds the breach with.

## Glow, body and heart of the light in the glass.
const LIGHT := ["5A22B0", "BE8CFF", "FBF4FF"]
const DEEP := Color("44189A")
const PALE := Color("B98AFF")
const HULL := Color("66708A")
const TRIM := Color("B98CFF")
const DECK := Color("59637A")
const DUST := [Color("4A4658"), Color("9A93AE")]
const GAS := [Color("3A1E78"), Color("B48CFF")]


func _init() -> void:
	shader = preload("res://visuals/fx_kits/vigil.gdshader")
	grounds = ["fixation", "closing_gap", "breakwater", "shard_lash", "let_it_take"]
	shapes = ["glass_lash"]


static func _glass(root: Node3D, pieces: Array, life: float) -> void:
	RiseFx.up(root, RiseFx.crystal(), DEEP, PALE, pieces, life, 1.2)


func _plates(root: Node3D, count: int, r: float, size: Vector3, life: float, delay := 0.0, turn := 0.0) -> void:
	RiseFx.up(root, RiseFx.plate(), HULL, TRIM, RiseFx.ring(count, r, size, 0.08, delay, 0.12, turn), life, 0.9, 0.84)


func _slabs(root: Node3D, count: int, r: float, size: Vector3, life: float, delay := 0.0) -> void:
	RiseFx.up(root, RiseFx.slab(), DECK, TRIM, RiseFx.ring(count, r, size, 0.6, delay), life, 0.9, 0.85)


static func _chips(root: Node3D, count: int, at: Vector3, size: float, out: float, up: float, opts := {}) -> void:
	TossFx.fling(root, TossFx.shard(), Color("6A34C4"), PALE, count, at, {"size": size, "out": out, "up": up, "life": 0.85, "heat": 1.1, "metal": 0.1, "rough": 0.15}.merged(opts, true))


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"closing_gap":
			_slabs(root, 7, 0.75 * sc, Vector3(0.75, 0.75, 0.8) * sc, 0.5)
			PuffFx.burst(root, DUST[0], DUST[1], PuffFx.ring(8, 0.4 * sc, 0.85 * sc, 2.4, 0.3), 0.7, 0.5)
		"breakwater":
			_plates(root, 7, 1.15 * sc, Vector3(0.95, 1.25, 0.9) * sc, 0.85)
			_glass(root, RiseFx.ring(7, 1.05 * sc, Vector3(0.18, 0.8, 0.18) * sc, 0.3, 0.06, 0.4, 0.45), 0.75)
		"let_it_take":
			_breach(root, sc)
		"fixation":
			# The glass creeps up the arm: a coil of it winds around her.
			StrandFx.up(root, StrandFx.helix(1.6, 0.6), LIGHT, [[Transform3D(Basis.from_scale(Vector3(0.85, 2.0, 0.85) * sc), Vector3(0, 0.1, 0)), 0.0, 0.24 * sc]], 0.75, {"draw_time": 0.3, "spin": 3.0})
			_glass(root, RiseFx.ring(7, 0.75 * sc, Vector3(0.24, 0.95, 0.24) * sc, 0.45), 0.65)
		_:
			_glass(root, RiseFx.ring(6, 0.65 * sc, Vector3(0.2, 0.75, 0.2) * sc, 0.55), 0.5)
			StrokeFx.sweep(root, LIGHT, 2.8, 0.42, [[StrokeFx.at(Vector3(0, 1.0, 0) * sc, 1.15 * sc, 0.4, 0.3), 0.0]], 0.35)


## Let It Take Me: she stops holding it back. Glass breaks out of the deck all
## around her and the nebula pours in after it.
func _breach(root: Node3D, sc: float) -> void:
	_glass(root, RiseFx.ring(8, 0.85 * sc, Vector3(0.42, 1.7, 0.42) * sc, 0.42), 1.0)
	_glass(root, RiseFx.ring(13, 1.45 * sc, Vector3(0.3, 0.95, 0.3) * sc, 0.65, 0.09), 0.9)
	_slabs(root, 9, 1.15 * sc, Vector3(0.6, 0.6, 0.6) * sc, 0.75, 0.03)
	PuffFx.burst(root, GAS[0], GAS[1], PuffFx.ring(14, 0.7 * sc, 1.7 * sc, 3.6, 1.3), 1.3, 0.5, {"glow": 0.35})
	RayFx.light(root, LIGHT, [RayFx.column(Vector3(0, 0, -0.45) * sc, 1.3 * sc, 4.6 * sc)], 0.7, {"flow": -5.0, "tip": 0.9, "taper": 0.3, "floor": 1.2 * sc, "power": 0.8})
	_chips(root, 16, Vector3(0, 0.8, 0), 0.3, 4.0, 5.0)


## While it has her, glass stands around her feet and the gas keeps coming.
func aura(root: Node3D, rec: Dictionary, life: float, sc: float) -> void:
	if rec.ground == "breakwater":
		_plates(root, 5, 0.95 * sc, Vector3(0.7, 0.62, 0.7) * sc, life, 0.4)
		return
	if rec.ground != "let_it_take":
		return
	_glass(root, RiseFx.ring(9, 0.8 * sc, Vector3(0.24, 0.62, 0.24) * sc, 0.45, 0.6), life)
	var gas := []
	for i in maxi(int(life / 0.5), 1):
		for p: Array in PuffFx.ring(4, 0.55 * sc, 1.0 * sc, 0.7, 1.1, 0.5 + 0.5 * i):
			gas.append(p)
	PuffFx.burst(root, GAS[0], GAS[1], gas, 1.0, 0.36, {"glow": 0.4})
	StrandFx.up(root, StrandFx.helix(1.4, 0.5), LIGHT, [[Transform3D(Basis.from_scale(Vector3(0.75, 1.9, 0.75) * sc), Vector3.ZERO), 0.3, 0.16 * sc]], life, {"spin": 4.0, "beads": 3.0})


## Close the Gap: she goes in behind the plate, and the deck comes up.
func dash(u, rec: Dictionary) -> bool:
	if rec.ground != "closing_gap":
		return false
	var sc := AbilityFx._scale(u)
	var f := AbilityFx.Follow.new()
	f.target = u
	f.until_not_dashing = true
	f.max_time = 1.5
	f.face_motion = true
	f.linger = 0.1
	if AbilityFx.spawn_into_world(f, u.global_position):
		var wall := []
		for i in 3:
			var a := 0.75 * (i - 1)
			wall.append([Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -0.18) * Basis.from_scale(Vector3(0.8, 1.35 - 0.2 * absf(i - 1), 0.8) * sc), Vector3(sin(a), 0, cos(a)) * 0.95 * sc), 0.0])
		RiseFx.up(f, RiseFx.plate(), HULL, TRIM, wall, 60.0, 0.9, 0.84)
		# Air piles up against it.
		StrokeFx.sweep(f, LIGHT, 2.4, 0.3, [[StrokeFx.at(Vector3(0, 0.5, 0) * sc, 1.4 * sc), 0.0], [StrokeFx.at(Vector3(0, 1.0, 0) * sc, 1.3 * sc, 0.0, 0.0, true), 0.05]], 0.6)
	TrackFx.dash(u, 0.8, func(root: Node3D, way: Vector3, n: int) -> void:
		var side := way.cross(Vector3.UP)
		var torn := []
		for s in [-1.0, 1.0]:
			var odd := RiseFx.odd(n * 2 + int(s) + 1)
			torn.append([Transform3D(Basis(way, s * (0.4 + 0.5 * odd)) * Basis(Vector3.UP, atan2(way.x, way.z) + (odd - 0.5) * 1.4) * Basis.from_scale(Vector3(1.0, 0.45 + 0.5 * odd, 0.9)), side * s * (0.45 + 0.35 * odd)), 0.0])
		RiseFx.up(root, RiseFx.slab(), DECK, TRIM, torn, 0.5, 0.9, 0.85)
		PuffFx.burst(root, DUST[0], DUST[1], [[side * 0.4, side * 1.2 - way, 0.9, 0.0], [-side * 0.4, -side * 1.2 - way, 0.9, 0.03]], 0.7, 0.45))
	return true


func land(area, root: Node3D, _rec: Dictionary, _mat: ShaderMaterial) -> void:
	var r: float = area.radius
	_slabs(root, 9, r * 0.55, Vector3(0.7, 0.75, 0.7), 0.7)
	_glass(root, RiseFx.ring(11, r * 0.82, Vector3(0.24, 0.85, 0.24), 0.6, 0.05), 0.75)
	PuffFx.burst(root, DUST[0], DUST[1], PuffFx.ring(10, r * 0.45, r * 0.7, 2.8, 0.7), 0.8, 0.45)
	_chips(root, 10, Vector3(0, 0.4, 0), 0.28, 3.6, 4.0)


## The arm lets go of a spear of itself.
func head(node: Node3D, _rec: Dictionary, w: float) -> void:
	var fly := RiftFx.turned(Vector3.BACK)
	var spear := [[Transform3D(fly * Basis.from_scale(Vector3(w * 0.6, 1.9, w * 0.6)), Vector3(0, 0, -1.0)), 0.0]]
	for i in 4:
		var a := TAU * i / 4.0 + 0.4
		var side := Vector3(cos(a), sin(a), 0)
		spear.append([Transform3D(Basis(side.cross(Vector3.BACK), -0.45) * fly * Basis.from_scale(Vector3(w * 0.28, 0.85, w * 0.28)), side * w * 0.2 - Vector3.BACK * 0.75), 0.0])
	_glass(node, spear, 60.0)
	RayFx.light(node, LIGHT, [[Vector3(0, 0, 0.6), Vector3(0, 0, -2.6), w * 1.0, 0.0]], 60.0, {"flow": 8.0, "tip": 0.8, "taper": 0.6, "foot": 0.1})


## Shard Lash hangs together: a chain of glass from her hand to the spear.
func tether(shot, _rec: Dictionary) -> bool:
	var lash := Lash.new()
	lash.from = shot.caster
	lash.to = shot
	return AbilityFx.spawn_into_world(lash, shot.global_position)


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	var feet := Vector3(0, -1.0 * sc, 0)
	match rec.ground:
		"shard_lash":
			# It takes hold of the feet: that is the slow.
			var grip := []
			for p: Array in RiseFx.ring(8, 0.55 * sc, Vector3(0.24, 0.8, 0.24) * sc, -0.2):
				grip.append([p[0].translated(feet), p[1]])
			_glass(root, grip, 0.9)
			_chips(root, 7, Vector3.ZERO, 0.26 * sc, 3.2, 3.0, {"deck": -0.95 * sc})
		"breakwater":
			# The wave breaks over them.
			var wave := []
			for i in 9:
				var a := lerpf(-1.3, 1.3, i / 8.0) - PI / 2.0
				var side := Vector3(cos(a), 0, sin(a))
				wave.append([Transform3D(Basis(Vector3.UP, -a + PI / 2.0) * Basis(Vector3.RIGHT, -0.35) * Basis.from_scale(Vector3(0.36, 1.7 - 0.5 * absf(i - 4.0) / 4.0, 0.3) * sc), feet + side * 0.95 * sc), 0.015 * absf(i - 4.0)])
			_glass(root, wave, 0.7)
			PuffFx.burst(root, DUST[0], PALE, [[feet + Vector3(0, 0.3, -0.5), Vector3(0, 2.2, 0.6), 1.3 * sc, 0.05], [feet + Vector3(-0.6, 0.3, -0.2), Vector3(-1, 1.6, 0.5), 1.0 * sc, 0.07], [feet + Vector3(0.6, 0.3, -0.2), Vector3(1, 1.6, 0.5), 1.0 * sc, 0.09]], 0.6, 0.45)
			StrokeFx.sweep(root, LIGHT, 2.6, 0.5, [[StrokeFx.across(Vector3(0, 0, 0.2), 1.4 * sc, 0.2), 0.0]], 0.4)
			_chips(root, 8, Vector3.ZERO, 0.28 * sc, 3.4, 3.2, {"deck": -0.95 * sc})
		"closing_gap":
			_chips(root, 6, Vector3.ZERO, 0.24 * sc, 3.0, 2.8, {"deck": -0.95 * sc})


## Fixation's hit: the arm goes in, breaks off, and what it took flows back.
func struck(ev: Dictionary, u, target, root: Node3D, _rec: Dictionary) -> bool:
	if str(ev.get("pe", "")) != "spellblade_hit":
		return false
	var sc := AbilityFx._scale(target)
	var chest := Vector3(0, 1.0 * sc, 0.05)
	var spikes := []
	for i in 7:
		var a := TAU * i / 7.0 + 0.2
		var way := Vector3(cos(a), sin(a) * 0.9 + 0.15, 0.2).normalized()
		spikes.append([Transform3D(RiftFx.turned(way) * Basis.from_scale(Vector3(0.28, 0.85 + 0.5 * RiseFx.odd(i), 0.28) * sc), chest + way * 0.15 * sc), 0.0])
	_glass(root, spikes, 0.5)
	_chips(root, 12, chest, 0.3 * sc, 4.0, 3.6)
	StrokeFx.sweep(root, LIGHT, 2.4, 0.5, [[StrokeFx.across(chest + Vector3(0, 0, 0.2), 1.35 * sc, 2.2), 0.0]], 0.35)
	if AbilityFx._ok(u):
		StrandFx.cord(target, u, 0.5, LIGHT, [], 0.26)
	return true


## Glass links along the line from `from` to `to`, gone a moment after the
## shot is. Never drawn to or from anything the viewer can't see.
class Lash extends MultiMeshInstance3D:
	const PITCH := 0.42
	const GONE := 0.18
	var from: Node3D
	var to: Node3D
	var _tip := Vector3.ZERO
	var _left := GONE
	var _wide := 1.0

	func _ready() -> void:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = RiseFx.crystal()
		mm.instance_count = 24
		mm.visible_instance_count = 0
		multimesh = mm
		var mat := DarkRelay.hull_mat(SkinKit.toned(DEEP.lerp(PALE, 0.45)))
		mat.emission_enabled = true
		mat.emission = SkinKit.toned(Color(LIGHT[1]))
		mat.emission_energy_multiplier = 0.7
		material_override = mat
		_tip = to.global_position

	func _process(delta: float) -> void:
		var flying: bool = to != null and is_instance_valid(to) and to.is_inside_tree()
		if flying:
			_tip = to.global_position
			# The spear itself is never hidden, only its head: no chain into the fog.
			visible = to.is_visible_in_tree() and Game.viewer_sees_landing(int(to.team), _tip)
		else:
			_left -= delta
			_wide = maxf(_left / GONE, 0.0)
		if _left <= 0.0 or not AbilityFx._ok(from):
			queue_free()
			return
		visible = visible and AbilityFx.viewer_sees(from)
		if not visible:
			return
		var a := from.global_position + Vector3(0, 1.05, 0)
		var way := _tip - a
		var far := way.length()
		var count := clampi(int(far / PITCH), 0, multimesh.instance_count)
		multimesh.visible_instance_count = count
		if count == 0:
			return
		way /= far
		var turn := RiftFx.turned(way)
		var side := way.cross(Vector3.UP).normalized()
		var inv := global_transform.affine_inverse()
		for i in count:
			var u := (i + 0.5) / count
			var bow := side * sin(u * TAU) * 0.16 * (1.0 if flying else _wide)
			var size := Vector3(0.2, 0.62, 0.2) * Vector3(_wide, 1, _wide)
			multimesh.set_instance_transform(i, inv * Transform3D(turn * Basis(Vector3.UP, i * 1.3) * Basis(Vector3.BACK, 0.22 if i % 2 == 0 else -0.22) * Basis.from_scale(size), a + way * far * u - way * 0.3 + bow))
