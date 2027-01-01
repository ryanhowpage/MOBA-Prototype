extends FxKit
## Comet's effects: dirty ice and the burning cold tail that streams off it.
## Rime's ice grows out of the deck; Comet's flies, tumbles and burns.

const DEEP := Color("1D7C88")
const ICE := Color("C4FCFF")
const CORE := Color("39545C")
## His tail, as fire: outer glow, body, heart.
const TAIL := ["12808C", "56F0F4", "F2FFFF"]
const SNOW := [Color("3E93AE"), Color("DDFBFF")]


func _init() -> void:
	shader = preload("res://visuals/fx_kits/comet.gdshader")
	grounds = ["momentum", "sliver", "coma", "tailspin", "longburn"]
	shapes = ["nucleus"]


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"sliver":
			_snow(root, PuffFx.ring(6, 0.45 * sc, 0.6 * sc, 1.6, 0.7), 0.55, 0.5)
			_chips(root, 9, Vector2(0.4, 1.2) * sc, 0.17, 0.5, 0.8 * sc)
			FlameFx.light(root, TAIL, FlameFx.ring(4, 0.5 * sc, 0.6, 0.9 * sc), 0.4)
		"coma":
			FlameFx.light(root, TAIL, FlameFx.ring(9, 0.85 * sc, 0.75, 1.5 * sc), 0.6)
		"tailspin":
			_snow(root, PuffFx.ring(5, 0.5 * sc, 0.7 * sc, 1.0, 1.2), 0.6, 0.45)
			_chips(root, 7, Vector2(0.4, 0.9) * sc, 0.16, 0.5, 1.2 * sc)
		"longburn":
			# The kick off: a ring of cold fire and a wall of snow behind it.
			FlameFx.light(root, TAIL, FlameFx.ring(10, 0.8 * sc, 0.95, 1.9 * sc), 0.65)
			_snow(root, PuffFx.ring(12, 0.6 * sc, 0.8 * sc, 2.6, 0.8), 0.8, 0.5)
			_grow(root, RiseFx.ring(9, 0.95 * sc, Vector3(0.3, 0.75, 0.3) * sc, 0.75), 0.8)
		_:
			# Momentum building: frost flicks up off the deck around him.
			_grow(root, RiseFx.ring(8, 0.7 * sc, Vector3(0.18, 0.55, 0.18) * sc, 0.55), 0.75)
			_chips(root, 9, Vector2(0.5, 1.05) * sc, 0.2, 0.75, 0.8 * sc)
			_snow(root, PuffFx.ring(6, 0.5 * sc, 0.55 * sc, 0.9, 0.5), 0.7, 0.45)


## Tail Spin: the tail comes round through the half circle he aimed at, ice
## riding the end of it.
func cone(cone_, root: Node3D, _rec: Dictionary) -> bool:
	var r: float = cone_.length
	var half := deg_to_rad(float(cone_.angle) * 0.5)
	_lash(root, TAIL, r, half)
	var tongues := []
	var spikes := []
	for i in 7:
		var a := lerpf(-half, half, (i + 0.5) / 7.0)
		var out := Vector3(sin(a), 0, cos(a))
		var late := 0.022 * i
		tongues.append([out * r * 0.68 + Vector3(0, 0.3, 0), r * 0.34, r * 0.6, late, (Vector3(cos(a), 0, -sin(a)) + Vector3.UP * 0.25).normalized()])
		spikes.append([Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.6) * Basis.from_scale(Vector3(0.26, 0.55 + 0.35 * RiseFx.odd(i), 0.26)), out * r * 0.86), late + 0.03])
	FlameFx.light(root, TAIL, tongues, 0.45)
	_grow(root, spikes, 0.7)
	var puffs := []
	for i in 10:
		var a := lerpf(-half, half, (i + 0.5) / 10.0) * 0.94
		puffs.append([Vector3(sin(a), 0, cos(a)) * r * 0.6 + Vector3(0, 0.25, 0), Vector3(cos(a), 0.2, -sin(a)) * r * 0.7, 0.85, 0.015 * i])
	_snow(root, puffs, 0.75, 0.45)
	return true


## Three lengths of tail in `colors`, low to high, across `half` to each side.
static func _lash(root: Node3D, colors: Array, r: float, half: float) -> void:
	for i in 3:
		var hang := Node3D.new()
		root.add_child(hang)
		hang.position.y = 0.4 + 0.35 * i
		RibbonFx.slash(hang, colors, r * (0.98 - 0.12 * i), r * (0.5 - 0.1 * i), -half, half, 0.16 + 0.02 * i, 0.08, 0.28)


## Coma Shell bursts all around him when it runs out, and stays low. (Tail Spin
## no longer goes all the way round: see cone().)
func land(area, root: Node3D, rec: Dictionary, _mat: ShaderMaterial) -> void:
	var r: float = area.radius
	if rec.ground == "coma":
		_grow(root, RiseFx.ring(14, r * 0.72, Vector3(0.24, 0.6, 0.24), 0.7), 0.8)
		_chips(root, 16, Vector2(0.8, r * 0.85), 0.24, 0.6, 0.8)
		_snow(root, PuffFx.ring(12, r * 0.4, 0.95, r * 1.2, 0.5), 0.9, 0.55)


## Coma Shell: a bright halo of gas around him with ice riding in it.
func aura(root: Node3D, _rec: Dictionary, life: float, sc: float) -> void:
	_chips(root, 11, Vector2(1.0, 1.0) * sc, 0.30, life, 0.95 * sc, 0.45)
	var puffs := []
	var waves := maxi(1, ceili(life / 0.6))
	for w in waves:
		for p: Array in PuffFx.ring(7, 0.75 * sc, 0.85 * sc, 0.2, 0.55, w * life / waves):
			puffs.append(p)
	_snow(root, puffs, 1.0, 0.30, {"drag": 0.6, "rise": 0.35, "glow": 0.5})
	StrandFx.up(root, StrandFx.helix(1.25, 0.7), TAIL, [[Transform3D(Basis.from_scale(Vector3(1.0, 1.5, 1.0) * sc), Vector3(0, 0.15, 0)), 0.0, 0.3],
		[Transform3D(Basis(Vector3.UP, PI) * Basis.from_scale(Vector3(1.0, 1.5, 1.0) * sc), Vector3(0, 0.15, 0)), 0.0, 0.3]], life * 1.25, {"spin": 2.4, "wisp": 0.8})


## A chip off his own nucleus, tumbling at the head of a tail.
func head(node: Node3D, _rec: Dictionary, w: float) -> void:
	var rock := DarkRelay.hull_mat(CORE.lerp(ICE, 0.35))
	rock.roughness = 0.25
	rock.emission_enabled = true
	rock.emission = Color(TAIL[1])
	rock.emission_energy_multiplier = 0.35
	var lump := AbilityFx._mesh(node, SwarmFx.chunk(), rock, Vector3.ZERO, Vector3(20, 40, 0))
	lump.scale = Vector3(0.85, 0.85, 1.25) * w
	# Ice jutting forward off it.
	var fly := Basis(Vector3.RIGHT, PI / 2.0)
	var spikes := [[Transform3D(fly * Basis.from_scale(Vector3(w * 0.42, w * 1.25, w * 0.42)), Vector3.ZERO), 0.0]]
	for i in 5:
		var a := TAU * i / 5.0
		var side := Vector3(cos(a), sin(a), 0)
		spikes.append([Transform3D(Basis(side.cross(Vector3.BACK), -0.55) * fly * Basis.from_scale(Vector3(w * 0.26, w * (0.7 + 0.3 * RiseFx.odd(i)), w * 0.26)), side * w * 0.12), 0.0])
	_grow(node, spikes, 60.0)
	var back := Vector3.FORWARD
	FlameFx.light(node, TAIL, [[Vector3(0, 0, 0.1), w * 1.7, w * 4.0, 0.0, back], [Vector3(w * 0.25, 0.05, 0), w * 0.9, w * 2.8, 0.0, back],
		[Vector3(-w * 0.25, 0.05, 0), w * 0.9, w * 3.1, 0.0, back]], 60.0)


## Long Burn: he is the comet. A bow of cold fire wraps his front and the
## tail streams out behind.
func dash(u, rec: Dictionary) -> bool:
	if rec.ground != "longburn":
		return false
	var f := AbilityFx.Follow.new()
	f.target = u
	f.offset = Vector3(0, 0.75, 0)
	f.until_not_dashing = true
	f.face_motion = true
	f.max_time = 2.0
	f.linger = 0.9
	if not AbilityFx.spawn_into_world(f, u.global_position + f.offset):
		return true
	var seen := Seen.new()
	seen.unit = u
	f.add_child(seen)
	var tongues := []
	for i in 9:
		var a := TAU * i / 9.0
		var side := Vector3(cos(a), sin(a) * 0.75, 0)
		tongues.append([side * 0.5 + Vector3(0, 0, 0.75), 0.75, 2.3 + 0.7 * RiseFx.odd(i), 0.0, (Vector3.FORWARD + side * 0.22).normalized()])
	tongues.append([Vector3(0, 0, 0.6), 1.7, 4.4, 0.0, Vector3.FORWARD])
	FlameFx.light(f, TAIL, tongues, 60.0)
	AbilityFx.particles(f, {"tex": "smoke", "col": Color(0.75, 0.97, 1.0, 0.55), "add": false, "sphere": 0.55, "amount": 40, "life": 0.8,
		"speed": 0.8, "spread": 180.0, "size": 0.45, "grow": 1.6, "world": true})
	AbilityFx.particles(f, {"tex": "shard", "col": Color(0.9, 1.3, 1.3, 1.0), "sphere": 0.6, "amount": 30, "life": 0.6,
		"speed": 2.2, "spread": 180.0, "gravity": Vector3(0, -4, 0), "size": 0.2, "world": true})
	return true


## The path he leaves: a sheet of ice with splinters blown back along it and
## cold mist lying over it. `root` runs +Z the way he went.
func dress(line, root: Node3D, _rec: Dictionary) -> bool:
	if not line is LineHazard:
		return false
	var far := maxf(line.length(), 0.4)
	var wide: float = line.width
	var last := maxf(line.duration, 0.3)
	var sheet := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(wide * 1.04, far + wide * 0.4)
	sheet.mesh = plane
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ice := ShaderMaterial.new()
	ice.shader = preload("res://visuals/fx_kits/comet_path.gdshader")
	ice.set_shader_parameter("size", plane.size)
	sheet.material_override = ice
	sheet.position.y = 0.045
	root.add_child(sheet)
	var tw := sheet.create_tween()
	tw.tween_method(func(v: float) -> void: ice.set_shader_parameter("shown", v), 0.0, 1.0, 0.18)
	tw.tween_interval(maxf(last - 0.68, 0.0))
	tw.tween_method(func(v: float) -> void: ice.set_shader_parameter("shown", v), 1.0, 0.0, 0.5)
	var spikes := []
	var count := clampi(int(far * 2.2), 5, 40)
	for i in count:
		var u := (i + 0.5) / count
		var side := 1.0 if i % 2 == 0 else -1.0
		var off := 0.5 - 0.32 * RiseFx.odd(i * 5)
		var big := 0.32 + 0.42 * RiseFx.odd(i * 3 + 1)
		# Leaning back the way he came, taller toward the edges.
		var way := Basis(Vector3.UP, side * 0.3) * Basis(Vector3.RIGHT, -0.75 + 0.3 * RiseFx.odd(i))
		spikes.append([Transform3D(way * Basis.from_scale(Vector3(0.24, big * (0.6 + off), 0.24)), Vector3(side * wide * off * 0.92, 0, (u - 0.5) * far)), 0.12 * u])
	_grow(root, spikes, last)
	var puffs := []
	var waves := maxi(1, ceili(last / 1.1))
	var each := clampi(int(far * 0.9), 2, 40 / waves)
	for w in waves:
		for i in each:
			puffs.append([Vector3((RiseFx.odd(i + w * 7) - 0.5) * wide * 0.7, 0.12, ((i + RiseFx.odd(i * 3 + w)) / each - 0.5) * far),
				Vector3(0, 0, -0.5), 0.95, w * last / waves + 0.1 * RiseFx.odd(i)])
	_snow(root, puffs, minf(1.5, last), 0.26, {"rise": 0.08, "drag": 0.7})
	return true


# ----------------------------------------------------------------- pieces

func _grow(root: Node3D, pieces: Array, life: float) -> void:
	RiseFx.up(root, RiseFx.crystal(), DEEP, ICE, pieces, life, 0.4)


## Lumps of ice circling at `wide` (from, to) meters, `high` off the deck.
func _chips(root: Node3D, count: int, wide: Vector2, size: float, life: float, high: float, laps := 0.9) -> void:
	SwarmFx.circle(root, SwarmFx.chunk(), CORE, ICE, count, wide.x, size, life, {"wide": wide, "high": high, "deep": 0.9, "tumble": 1.0, "laps": laps, "glow": 0.45})


func _snow(root: Node3D, puffs: Array, life: float, thick: float, look := {}) -> void:
	look["glow"] = 0.35
	PuffFx.burst(root, SNOW[0], SNOW[1], puffs, life, thick, look)


## Hides what it sits in while the viewer can't see `unit` (fog, stealth).
class Seen extends Node:
	var unit: Node3D

	func _process(_delta: float) -> void:
		get_parent().visible = AbilityFx.viewer_sees(unit)
