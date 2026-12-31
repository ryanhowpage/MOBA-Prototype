extends FxKit
## Launchpad's effects: a rocket launch at arm's length. White-hot exhaust that
## hits the deck and spreads sideways, steam rolling off the pad, hold-down
## clamps and hazard-striped barricades. visuals/launchpad_fx.gd calls in here
## for his casts and his kit's events, his trench by itself, AbilityFx for his zones.

const LAUNCHPAD := preload("res://visuals/fx_kits/launchpad.gd")
## Edge, body and heart: rocket exhaust, and the hotter fire at the nozzle.
const FIRE := ["C85A08", "FF9C22", "FFEAB4"]
const HOT := ["F58E12", "FFCB62", "FFFBEC"]
## Launch steam, the dirtier smoke behind it, and dust off the concrete.
const STEAM := [Color("A5A29C"), Color("F6F2EA")]
const SMOKE := [Color("3B322C"), Color("AE9A86")]
const DUST := [Color("6F675B"), Color("C9BEAC")]
const CONCRETE := Color("77736A")
const YELLOW := Color("F2BE2C")
const BLACK := Color("26241F")
const STEEL := Color("6D6A64")
## The plate of Pad Down is this much of its real radius, so the edge that says
## how far it reaches stays in the open.
const PLATE := 0.66

static var _made := {}


func _init() -> void:
	shader = preload("res://visuals/fx_kits/launchpad.gdshader")
	grounds = ["trench", "pad_mark", "scorch", "clock", "safety_line"]
	motes = false


# ------------------------------------------------------------------ casts

func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"trench":
			# The back blast: what the trench doesn't throw forward.
			PuffFx.burst(root, SMOKE[0], SMOKE[1], PuffFx.ring(6, 0.7 * sc, 0.5, 1.8, 0.4), 0.6, 0.4)
		"pad_mark":
			# The crane lets the pad go in a hiss of hydraulics.
			PuffFx.burst(root, STEAM[0], STEAM[1], PuffFx.ring(8, 0.75 * sc, 0.45, 1.6, 0.6), 0.65, 0.45)
		"scorch":
			liftoff(root, sc)
		"clock":
			# Venting starts at the feet; the countdown's zone does the rest.
			PuffFx.burst(root, STEAM[0], STEAM[1], PuffFx.ring(10, 0.8 * sc, 0.5, 2.0, 0.4), 0.7, 0.5)
		_:
			barricades(root, 1.3, sc, true)


## A lick of exhaust where it catches somebody.
func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	if rec.ground == "pad_mark":
		return
	FlameFx.light(root, FIRE, FlameFx.ring(4, 0.3 * sc, 0.45, 0.8 * sc).map(
		func(t: Array) -> Array: return [t[0] - Vector3(0, 0.55, 0), t[1], t[2], t[3]]), 0.4)
	PuffFx.burst(root, SMOKE[0], SMOKE[1], PuffFx.ring(4, 0.25 * sc, 0.35, 1.0, 1.0, 0.08), 0.5, 0.35)


## Exhaust standing on the deck at a launch: a column that tears loose, fire
## thrown out sideways where it hits, and a wall of steam.
static func liftoff(root: Node3D, sc: float, big := 1.0) -> void:
	FlameFx.light(root, HOT, FlameFx.ring(3, 0.2 * sc, 1.0 * sc * big, 2.6 * sc * big), 0.5)
	FlameFx.light(root, FIRE, FlameFx.ring(8, 0.6 * sc * big, 0.8 * sc, 1.3 * sc * big, 0.03), 0.6)
	_splash(root, 0.5 * sc * big, 1.5 * sc * big, 11, 0.45)
	var n := roundi(12 * sqrt(big))
	PuffFx.burst(root, STEAM[0], STEAM[1], PuffFx.ring(n, 0.7 * sc * big, 1.35 * sc, 4.6 * big, 0.4, 0.04)
			+ PuffFx.ring(n, 0.5 * sc * big, 1.2 * sc, 2.2 * big, 0.9, 0.12), 0.95, 0.42)
	AbilityFx.flash(root, Vector3(0, 0.4, 0), Color(HOT[2]), 1.0, 0.16)


## Fire spreading over the deck from under a nozzle, `long` meters outward.
static func _splash(root: Node3D, r: float, long: float, count: int, life: float, delay := 0.0) -> void:
	var tongues := []
	for i in count:
		var odd := RiseFx.odd(i * 3 + count)
		var a := TAU * (i + 0.4 * odd) / count
		var way := Vector3(cos(a), 0, sin(a))
		tongues.append([way * r + Vector3(0, 0.12, 0), 0.75 + 0.35 * odd, long * (0.75 + 0.5 * RiseFx.odd(i * 7)),
			delay + 0.05 * odd, (way + Vector3(0, 0.22, 0)).normalized()])
	FlameFx.light(root, FIRE, tongues, life, Vector2.ZERO, false)


# ------------------------------------------------------------ Q: Flame Trench

## The strip of deck that burns (LaunchpadTrenchKit.Trench): the blast that opens
## it, then its floor, its edges in the team's color and the fire on it, all as
## long and as wide as it hurts.
static func trench_zone(z: LaunchpadTrenchKit.Trench, _delta: float) -> void:
	if z.has_meta("look"):
		return
	var rec := FxCatalog.recipe("launchpad:Q", "", z)
	var kit := FxKit.script_for(rec)
	var look := Strip.new()
	look.kit = kit
	look.rec = rec
	look.zone = z
	z.set_meta("look", look)
	z.add_child(look)
	look.build()
	SkinKit.painting = null


## The blast down +Z, `half` radians to each side and `far` meters long.
func trench(root: Node3D, half: float, far: float, _rec: Dictionary) -> void:
	# Straight out of the grate under his front lip.
	var jets := []
	for i in 5:
		var s := (i - 2) / 2.0
		jets.append([Vector3(s * 0.3, 0.42, 0.0), 1.05, far * (0.78 - 0.14 * absf(s)), 0.015 * i,
			Vector3(sin(s * half * 0.8), -0.03, cos(s * half * 0.8)).normalized()])
	FlameFx.light(root, HOT, jets, 0.42, Vector2.ZERO, false)
	# It rolls down the deck and stands up as it goes.
	var tongues := []
	var clouds := []
	var mid := Vector3(0, 0, far * 0.5)
	for row in 8:
		for i in 3:
			var odd := RiseFx.odd(row * 11 + i * 3)
			var at := Vector3((i - 1) * 0.5 + (odd - 0.5) * 0.12, 0, far * (row + 0.5) / 8.0)
			tongues.append([at - mid, 0.8 + 0.3 * odd, 0.9 + 0.8 * odd, 0.03 * row + 0.03 * odd])
			if (i + row) % 2 == 0:
				clouds.append([at + Vector3(0, 0.3, 0), Vector3((i - 1) * 0.6, 0.9, 1.6 + 1.2 * odd), 1.1, 0.08 + 0.04 * row])
	var fire := FlameFx.light(root, FIRE, tongues, 0.6, Vector2(0.75, far * 0.5))
	fire.position = mid
	PuffFx.burst(root, SMOKE[0], SMOKE[1], clouds, 0.75, 0.34)


## The floor's color at the grate and at the far end.
func bed_floor(_rec: Dictionary) -> Array:
	return [Color(0.5, 0.2, 0.03, 0.6), Color(0.16, 0.08, 0.03, 0.5)]


## What lies on the floor for `secs`.
func bed(node: Node3D, _half: float, far: float, secs: float, _rec: Dictionary) -> void:
	var mid := Vector3(0, 0, far * 0.5)
	var tongues := []
	for row in 9:
		for i in 3:
			var odd := RiseFx.odd(row * 11 + i * 3)
			tongues.append([Vector3((i - 1) * 0.5 + (odd - 0.5) * 0.15, 0, far * (row + 0.5) / 9.0 + (odd - 0.5) * 0.3) - mid,
				0.5 + 0.2 * odd, 0.5 + 0.4 * RiseFx.odd(row + i * 7), 0.0])
	FlameFx.light(node, FIRE, tongues, secs * 1.35, Vector2(0.75, far * 0.5)).position = mid


## The same floor, every half second. `burns` when it hurts (Hot Trench).
func beat(node: Node3D, _half: float, far: float, burns: bool, _rec: Dictionary) -> void:
	if not burns:
		return
	var tongues := []
	var mid := Vector3(0, 0, far * 0.5)
	for i in 8:
		tongues.append([Vector3(0.45 if i % 2 == 0 else -0.45, 0, far * (i + 0.5) / 8.0) - mid, 0.6, 1.1, 0.02 * i])
	FlameFx.light(node, HOT, tongues, 0.4, Vector2.ZERO, false).position = mid


class Strip extends Node3D:
	var kit
	var rec: Dictionary
	var zone: LaunchpadTrenchKit.Trench
	var _half := 0.12
	var _far := 6.0
	var _beat := 0
	var _t := 0.0
	var _floor: StandardMaterial3D

	func build() -> void:
		_far = zone.radius * 2.0
		_half = atan2(zone.width() * 0.5, _far)
		rotation.y = atan2(zone.dir.x, zone.dir.z)
		position = -zone.dir * zone.radius
		var wide := zone.width() * 0.5
		var cols: Array = kit.bed_floor(rec)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for p: Array in [[-1, 0], [1, 0], [1, 1], [-1, 0], [1, 1], [-1, 1]]:
			st.set_color(cols[p[1]])
			st.add_vertex(Vector3(p[0] * wide, 0.03, p[1] * _far))
		_floor = StandardMaterial3D.new()
		_floor.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_floor.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_floor.vertex_color_use_as_albedo = true
		_floor.cull_mode = BaseMaterial3D.CULL_DISABLED
		AbilityFx._mesh(self, st.commit(), _floor, Vector3.ZERO, Vector3.ZERO)
		# Whose it is, for as long as it burns.
		var hostile := AbilityFx.is_hostile(zone.team)
		var edge := DarkRelay.glow_mat(Game.team_color(zone.team), 2.4 if hostile else 1.5)
		var thick := 0.14 if hostile else 0.07
		for side: float in [-1.0, 1.0]:
			AbilityFx._mesh(self, AbilityFx._box(Vector3(thick, 0.03, _far)), edge, Vector3(side * wide, 0.07, _far * 0.5), Vector3.ZERO)
			AbilityFx._mesh(self, AbilityFx._box(Vector3(wide * 2.0, 0.03, thick)), edge, Vector3(0, 0.07, _far * (0.5 + 0.5 * side)), Vector3.ZERO)
		if zone.total - zone.left < 0.5:
			var blast := Node3D.new()
			add_child(blast)
			kit.trench(blast, _half, _far, rec)
		kit.bed(self, _half, _far, maxf(zone.left, 0.4), rec)

	func _process(delta: float) -> void:
		_t += delta
		var now := int((zone.total - zone.left) * 2.0)
		if now > _beat:
			_beat = now
			if zone.left > 0.3:
				kit.beat(self, _half, _far, bool(zone.info.get("h", false)), rec)
		_floor.albedo_color.a = clampf(_t / 0.35, 0.0, 1.0) * clampf(zone.left / 0.35, 0.0, 1.0)


# ------------------------------------------------------- what the trench does

func moment(what: String, ev: Dictionary, u, _target, root: Node3D, rec: Dictionary) -> void:
	match what:
		"caught":
			# Whoever flies over it takes some of the fire along.
			FlameFx.light(root, FIRE, FlameFx.ring(5, 0.35, 0.5, 1.0), 0.4)
		"burst":
			burst_land(LaunchpadFx._ground(ev, u), float(ev.get("r", 2.0)), ev.get("src"), rec)


## A landing that brought the trench's fire: it stands up over the real reach.
func burst_land(at: Vector3, r: float, by, rec: Dictionary) -> void:
	var root := AbilityFx.spawn_root(at, 1.4)
	if root == null:
		return
	var mark := rec.duplicate()
	mark["ground"] = "scorch"
	AbilityFx.mark_zone(AbilityFx.ground_flash(root, mark, r, AbilityFx.DAMAGE_EDGE), int(by.team) if is_instance_valid(by) else 0, null)
	_splash(root, r * 0.15, r * 0.6, 9, 0.4)
	FlameFx.light(root, FIRE, FlameFx.ring(10, r * 0.8, 0.8, 1.2, 0.05) + FlameFx.ring(5, r * 0.4, 0.9, 1.6), 0.55)


# ------------------------------------------------------- zones that wait

func warn(area, tel: Node3D, rec: Dictionary) -> void:
	match str(area.get("mode")):
		"pad":
			# An online copy has no ability to read the slow from.
			var slow := AbilityData.new()
			slow.slow_pct = 0.2
			AbilityFx.mark_zone(tel.mat, area.team, area.ability if area.ability != null else slow)
			var pad := Pad.new()
			pad.zone = area
			tel.add_child(pad)
			pad.build()
		"countdown":
			var tower := Countdown.new()
			tower.zone = area
			tel.add_child(tower)
			tower.build()
		_:
			_incoming(area, tel, rec)


func land(area, root: Node3D, _rec: Dictionary, _mat: ShaderMaterial) -> void:
	touchdown(root, area.radius, area.radius >= 3.0)


## Go for Launch on its way down: their exhaust reaches the deck first and
## blows the dust off it.
func _incoming(area, tel: Node3D, _rec: Dictionary) -> void:
	var r: float = area.radius
	var vents := []
	for i in 9:
		var a := TAU * i / 9.0
		var way := Vector3(cos(a), 0, sin(a))
		vents.append([way * r * 0.25 + Vector3(0, 0.15, 0), way * r * 0.5 + Vector3(0, 0.1, 0), 1.0, area.delay * 0.35 + 0.02 * i])
	VentFx.open(tel, DUST[0], DUST[1], vents, maxf(area.delay * 0.6, 0.2), 0.3, 5)
	var fire := FlameFx.light(tel, FIRE, FlameFx.ring(7, r * 0.2, 0.8, 1.2), 60.0)
	fire.power = 0.02
	var tw := fire.create_tween()
	tw.tween_interval(maxf(area.delay * 0.45, 0.01))
	tw.tween_property(fire, "power", 1.0, maxf(area.delay * 0.5, 0.05)).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)


## A landing: exhaust splashes out to the real radius, the concrete breaks up
## round the edge and dust rolls away. `big` is Go for Launch's.
static func touchdown(root: Node3D, r: float, big: bool) -> void:
	var tall := 1.45 if big else 1.0
	_splash(root, r * 0.2, r * 0.55, 16 if big else 10, 0.45)
	# The fire front runs out to the edge and stands up there.
	var front := FlameFx.ring(6, r * 0.3, 0.9 * tall, 1.3 * tall) + FlameFx.ring(22 if big else 12, r * 0.76, 0.95 * tall, 1.05 * tall, 0.07)
	if big:
		front += FlameFx.ring(12, r * 0.52, 1.2, 1.7, 0.03)
	FlameFx.light(root, FIRE, front, 0.62)
	for row in 2:
		RiseFx.up(root, RiseFx.slab(), CONCRETE.darkened(0.45), CONCRETE.darkened(0.05),
				RiseFx.ring(13 if big else 8, r * (0.84 - 0.2 * row), Vector3(0.62, 0.5, 0.75) * (1.05 if big else 0.8) * (1.0 - 0.25 * row), 0.95, 0.05 - 0.03 * row, 0.6, 0.7 * row), 0.75, 0.05, 0.8)
	PuffFx.burst(root, DUST[0], DUST[1], PuffFx.ring(22 if big else 12, r * 0.5, 1.25 * tall, r * 1.5, 0.5, 0.03)
			+ PuffFx.ring(12 if big else 6, r * 0.25, 1.2 * tall, 1.6, 1.1, 0.08), 1.0, 0.42)
	TossFx.fling(root, RiseFx.rock(), CONCRETE.darkened(0.15), Color(FIRE[1]), 18 if big else 9, Vector3(0, 0.2, 0),
			{"out": r * 1.1, "up": 7.0 if big else 5.0, "size": 0.26 if big else 0.2, "life": 0.95, "heat": 0.35, "ring": r * 0.4})
	AbilityFx.flash(root, Vector3(0, 0.4, 0), Color(HOT[2]), 1.0, 0.18)


# ---------------------------------------------------------------- W: Pad Down

## The launch pad: a plate with a painted edge and a hot blast hole, four
## hold-down clamps that let go at each launch, and steam at its seams.
class Pad extends Node3D:
	const DROP := 0.2
	var zone: LaunchpadZone
	var _plate: Node3D
	var _clamps: Array[Node3D] = []
	var _hot: StandardMaterial3D
	var _t := 0.0
	var _open := 0.0
	var _seen := 0

	func build() -> void:
		var r := zone.radius * PLATE
		_plate = Node3D.new()
		add_child(_plate)
		_plate.scale = Vector3(r, 1, r)
		AbilityFx._mesh(_plate, LAUNCHPAD._plate_mesh(), LAUNCHPAD._painted(), Vector3.ZERO, Vector3.ZERO)
		_hot = DarkRelay.glow_mat(Color(FIRE[1]), 1.6)
		AbilityFx._mesh(_plate, LAUNCHPAD._grate_mesh(), _hot, Vector3.ZERO, Vector3.ZERO)
		var vents := []
		for i in 4:
			var a := PI / 4.0 + i * PI / 2.0
			var way := Vector3(sin(a), 0, cos(a))
			var clamp_ := Node3D.new()
			add_child(clamp_)
			clamp_.position = way * r * 0.98
			clamp_.rotation.y = a
			AbilityFx._mesh(clamp_, LAUNCHPAD._clamp_mesh(), LAUNCHPAD._painted(), Vector3.ZERO, Vector3.ZERO)
			_clamps.append(clamp_)
			vents.append([way * r * 0.9 + Vector3(0, 0.12, 0), way.rotated(Vector3.UP, 0.7) * 0.35 + Vector3(0, 0.5, 0), 0.26, DROP + 0.1 * i])
		VentFx.open(self, STEAM[0], STEAM[1], vents, maxf(zone.time_left() - 0.6, 0.3), 0.34, 4)
		PuffFx.burst(self, DUST[0], DUST[1], PuffFx.ring(12, r * 0.9, 0.5, 3.0, 0.4, DROP), 0.6, 0.5)

	func _process(delta: float) -> void:
		_t += delta
		if not is_instance_valid(zone):
			return
		if zone.used.size() > _seen:
			_seen = zone.used.size()
			_open = 1.0
		_open = move_toward(_open, 0.0, delta * 1.6)
		# Swings down off the crane, and folds away when its time is up.
		var fall := clampf(_t / DROP, 0.0, 1.0)
		var left := clampf(zone.time_left() / 0.35, 0.0, 1.0)
		_plate.position.y = 1.6 * (1.0 - fall * fall) - 0.12 * (1.0 - left)
		var up := smoothstep(DROP, DROP + 0.16, _t) * left
		for c in _clamps:
			c.scale = Vector3(1, maxf(up, 0.01), 1)
			c.rotation.x = 0.85 * smoothstep(0.0, 0.5, _open)
			c.visible = up > 0.02
		_hot.emission_energy_multiplier = 1.5 + 0.5 * sin(_t * 4.0) + 3.0 * _open


## An ally going up off the pad: a column of flame where they stood.
static func pad_launch(root: Node3D, sc: float) -> void:
	FlameFx.light(root, HOT, FlameFx.ring(3, 0.16, 0.95 * sc, 3.0 * sc), 0.5)
	FlameFx.light(root, FIRE, FlameFx.ring(8, 0.5, 0.75 * sc, 1.7 * sc, 0.03), 0.6)
	_splash(root, 0.45, 1.1, 8, 0.4)
	PuffFx.burst(root, STEAM[0], STEAM[1], PuffFx.ring(12, 0.6, 1.1, 3.4, 0.4, 0.04) + PuffFx.ring(7, 0.3, 0.9, 1.5, 0.9, 0.1), 0.85, 0.42)


static func _painted() -> StandardMaterial3D:
	if not _made.has("paint"):
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.roughness = 0.6
		# Like a unit's own body, so nothing here sets off the outline an ally
		# shows behind walls.
		m.stencil_mode = BaseMaterial3D.STENCIL_MODE_CUSTOM
		m.stencil_flags = BaseMaterial3D.STENCIL_FLAG_WRITE
		m.stencil_compare = BaseMaterial3D.STENCIL_COMPARE_ALWAYS
		m.stencil_reference = Unit.XRAY_STENCIL
		_made["paint"] = m
	return _made["paint"]


## Puts `mesh` into `st` in one color.
static func _add(st: SurfaceTool, mesh: PrimitiveMesh, at: Transform3D, col: Color) -> void:
	var arr := mesh.get_mesh_arrays()
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var turn := at.basis.inverse().transposed()
	for i: int in arr[Mesh.ARRAY_INDEX]:
		st.set_color(col)
		st.set_normal((turn * n[i]).normalized())
		st.add_vertex(at * v[i])


static func _built(key: String, build: Callable) -> ArrayMesh:
	if not _made.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		build.call(st)
		_made[key] = st.commit()
	return _made[key]


static func _drum(low: float, high: float, tall: float, sides: int) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.bottom_radius = low
	m.top_radius = high
	m.height = tall
	m.radial_segments = sides
	m.rings = 1
	return m


## The plate, one unit in radius and ankle low.
static func _plate_mesh() -> ArrayMesh:
	return _built("plate", func(st: SurfaceTool) -> void:
		_add(st, _drum(1.0, 0.95, 0.09, 8), Transform3D(Basis(Vector3.UP, PI / 8.0), Vector3(0, 0.045, 0)), STEEL.darkened(0.25))
		_add(st, _drum(0.72, 0.70, 0.03, 24), Transform3D(Basis.IDENTITY, Vector3(0, 0.10, 0)), CONCRETE.lightened(0.12))
		_add(st, _drum(0.36, 0.36, 0.02, 20), Transform3D(Basis.IDENTITY, Vector3(0, 0.12, 0)), BLACK)
		for i in 32:
			var a := TAU * i / 32.0
			_add(st, AbilityFx._box(Vector3(0.158, 0.03, 0.15)), Transform3D(Basis(Vector3.UP, a), Vector3(sin(a), 0, cos(a)) * 0.80 + Vector3(0, 0.10, 0)), YELLOW if i % 2 == 0 else BLACK))


## The bars over the blast hole.
static func _grate_mesh() -> ArrayMesh:
	return _built("grate", func(st: SurfaceTool) -> void:
		for i in 5:
			var x := (i - 2) * 0.125
			_add(st, AbilityFx._box(Vector3(0.05, 0.02, 1.9 * sqrt(0.115 - x * x))), Transform3D(Basis.IDENTITY, Vector3(x, 0.135, 0)), Color.WHITE)
		for i in 24:
			var a := TAU * i / 24.0
			_add(st, AbilityFx._box(Vector3(0.11, 0.02, 0.025)), Transform3D(Basis(Vector3.UP, a), Vector3(sin(a), 0, cos(a)) * 0.40 + Vector3(0, 0.12, 0)), Color.WHITE))


## A hold-down clamp at the pad's edge, reaching in (toward -Z).
static func _clamp_mesh() -> ArrayMesh:
	return _built("clamp", func(st: SurfaceTool) -> void:
		_add(st, AbilityFx._box(Vector3(0.34, 0.16, 0.30)), Transform3D(Basis.IDENTITY, Vector3(0, 0.12, 0.04)), STEEL)
		for x in [-0.1, 0.1]:
			_add(st, AbilityFx._box(Vector3(0.07, 0.46, 0.12)), Transform3D(Basis(Vector3.RIGHT, -0.35), Vector3(x, 0.38, -0.04)), YELLOW)
		_add(st, AbilityFx._box(Vector3(0.30, 0.10, 0.24)), Transform3D(Basis(Vector3.RIGHT, -0.15), Vector3(0, 0.60, -0.17)), BLACK)
		_add(st, _drum(0.05, 0.05, 0.32, 8), Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(0, 0.24, 0.02)), STEEL.lightened(0.3)))


# ----------------------------------------------------------- R: Go for Launch

## The countdown: lamp posts round everyone who is coming along, lit pair by
## pair, steam venting harder and harder, then the engines catching. It goes
## with its zone, so a broken countdown leaves nothing behind.
class Countdown extends Node3D:
	const COUNTS := 3
	var zone: LaunchpadZone
	var _lamps: Array[StandardMaterial3D] = []
	var _fire: FlameFx.Fire
	var _core: FlameFx.Fire
	var _lit := 0

	func build() -> void:
		var r := zone.radius * 0.97
		for i in COUNTS:
			_lamps.append(DarkRelay.glow_mat(Color(FIRE[1]), 0.1))
		for i in COUNTS * 2:
			var a := TAU * (i + 0.5) / (COUNTS * 2)
			var way := Vector3(sin(a), 0, cos(a))
			var post := Node3D.new()
			add_child(post)
			post.position = way * r
			post.rotation.y = a
			post.scale = Vector3(1, 1.0 - 0.3 * maxf(way.z, 0.0), 1)
			AbilityFx._mesh(post, LAUNCHPAD._post_mesh(), LAUNCHPAD._painted(), Vector3.ZERO, Vector3.ZERO)
			# Pairs face each other across the ring.
			var bulb := SphereMesh.new()
			bulb.radius = 0.13
			bulb.height = 0.26
			bulb.radial_segments = 10
			bulb.rings = 5
			AbilityFx._mesh(post, bulb, _lamps[i % COUNTS], Vector3(0, 1.12, 0), Vector3.ZERO)
		# Vents under the deck's corners, each blast longer than the last.
		for k in COUNTS:
			var from := zone.delay * k / COUNTS
			var vents := []
			for i in 4 + 2 * k:
				var a := TAU * (i + 0.5 * k) / (4 + 2 * k)
				var way := Vector3(sin(a), 0, cos(a))
				vents.append([way * 0.7 + Vector3(0, 0.25, 0), way * (0.9 + 0.6 * k) + Vector3(0, 0.15, 0), 0.75 + 0.3 * k, from + 0.01 * i])
			VentFx.open(self, STEAM[0], STEAM[1], vents, zone.delay - from, 0.38 + 0.05 * k, 4)
		_fire = FlameFx.light(self, FIRE, FlameFx.ring(12, 1.05, 0.8, 1.5), 60.0)
		_core = FlameFx.light(self, HOT, [[Vector3(-0.5, 0, 0.4), 0.6, 0.9, 0.0], [Vector3(0.5, 0, 0.4), 0.6, 0.9, 0.0],
			[Vector3(-0.5, 0, -0.4), 0.6, 1.1, 0.0], [Vector3(0.5, 0, -0.4), 0.6, 1.1, 0.0]], 60.0, Vector2.ZERO, false)
		_fire.power = 0.02
		_core.power = 0.02

	func _process(_delta: float) -> void:
		if not is_instance_valid(zone):
			return
		var k := clampf(zone._time / maxf(zone.delay, 0.05), 0.0, 1.0)
		var count := mini(int(k * COUNTS) + 1, COUNTS)
		if count > _lit:
			for i in range(_lit, count):
				_lamps[i].emission_energy_multiplier = 3.4
				for side in 2:
					var a := TAU * (i + side * COUNTS + 0.5) / (COUNTS * 2)
					AbilityFx.flash(self, Vector3(sin(a), 0, cos(a)) * zone.radius * 0.97 + Vector3(0, 1.0, 0), Color(FIRE[1]), 1.0, 0.3)
			_lit = count
		# A pilot flame at two, full thrust at zero.
		_core.power = maxf(smoothstep(0.33, 0.95, k), 0.02)
		_fire.power = maxf(smoothstep(0.6, 1.0, k) * 1.2, 0.02)


static func _post_mesh() -> ArrayMesh:
	return _built("post", func(st: SurfaceTool) -> void:
		_add(st, _drum(0.2, 0.15, 0.1, 8), Transform3D(Basis.IDENTITY, Vector3(0, 0.05, 0)), STEEL)
		for i in 5:
			_add(st, _drum(0.05, 0.05, 0.18, 8), Transform3D(Basis.IDENTITY, Vector3(0, 0.19 + 0.18 * i, 0)), YELLOW if i % 2 == 0 else BLACK)
		_add(st, _drum(0.1, 0.12, 0.06, 8), Transform3D(Basis.IDENTITY, Vector3(0, 1.0, 0)), STEEL))


# ----------------------------------------------------------------- the flight

## Exhaust that carries a launched unit: flames streaming down and back from
## its feet, and fire and smoke left along the way. It burns until the flight
## is over and never shows where the viewer can't see.
class Exhaust extends Node3D:
	const STEP := 0.85
	var u
	var secs := 0.6
	var size := 1.0
	var _t := 0.0
	var _last := Vector3.INF
	var _n := 0
	var _fires: Array[FlameFx.Fire] = []

	func build(nozzles: Array, high: float) -> void:
		var core := []
		var body := []
		for at: Vector3 in nozzles:
			core.append([at + Vector3(0, high, 0), 0.6 * size, 1.25 * size, 0.0, Vector3(0, -1, -0.65).normalized()])
			body.append([at + Vector3(0, high, -0.1), 0.85 * size, 1.9 * size, 0.03, Vector3(at.x * 0.3, -0.8, -1).normalized()])
		_fires = [FlameFx.light(self, FIRE, body, 60.0, Vector2.ZERO, false), FlameFx.light(self, HOT, core, 60.0, Vector2.ZERO, false)]
		_follow()

	func _process(delta: float) -> void:
		_t += delta
		if not AbilityFx._ok(u) or _t > secs + 0.15:
			queue_free()
			return
		_follow()
		var out := clampf((secs - _t) / 0.12, 0.0, 1.0)
		for f in _fires:
			f.power = maxf(out, 0.02)

	func _follow() -> void:
		var here := Vector3(u.global_position.x, 0, u.global_position.z)
		visible = AbilityFx.viewer_sees(u)
		if _last == Vector3.INF:
			_last = here
			rotation.y = u.rotation.y
		global_position = Vector3(here.x, u.global_position.y + float(u.pad_model_lift), here.z)
		var way := here - _last
		if way.length() > 0.04:
			basis = Basis.looking_at(-way.normalized(), Vector3.UP)
		if way.length() < STEP:
			return
		var from := _last
		_last = here
		_n += 1
		if way.length() > 6.0 or not visible or not Game.viewer_sees_landing(int(u.team), from):
			return
		var root := AbilityFx.spawn_root(from, 1.1)
		if root == null:
			return
		var side := way.normalized().cross(Vector3.UP) * (0.2 if _n % 2 == 0 else -0.2)
		FlameFx.light(root, FIRE, [[side, 0.6 * size, 0.8 * size, 0.0], [-side + way * 0.4, 0.5 * size, 0.6 * size, 0.04]], 0.45)
		PuffFx.burst(root, SMOKE[0].lerp(STEAM[0], 0.5), STEAM[1], [[side * 2.0 + Vector3(0, 0.3, 0), side * 3.0 - way * 0.6 + Vector3(0, 0.5, 0), 0.7 * size, 0.03],
			[-side * 2.0 + way * 0.5 + Vector3(0, 0.3, 0), -side * 3.0 - way * 0.6 + Vector3(0, 0.6, 0), 0.6 * size, 0.06]], 0.75, 0.42)


## Lights the exhaust under `u` for a flight of `secs`. Launchpad burns on all
## four of his corner vents, a rider on what the pad put under both feet.
static func ride(u, secs: float, sc: float) -> void:
	var e := Exhaust.new()
	e.u = u
	e.secs = secs
	var own := LaunchpadFx.is_launchpad(u)
	e.size = 1.15 if own else 0.85 * sc
	if AbilityFx.spawn_into_world(e, u.global_position):
		e.build([Vector3(-0.45, 0, 0.35), Vector3(0.45, 0, 0.35), Vector3(-0.45, 0, -0.35), Vector3(0.45, 0, -0.35)] if own
			else [Vector3(-0.18, 0, 0), Vector3(0.18, 0, 0)], 0.6 if own else 0.3)


# ----------------------------------------------------- passive: Clear the Pad

## Barricades that stand round whoever just landed for as long as they are
## protected.
static func barricades(root: Node3D, secs: float, sc: float, wide := false) -> void:
	var ring := Node3D.new()
	root.add_child(ring)
	var r := 1.02 * sc if not wide else 1.3 * sc
	PuffFx.burst(root, DUST[0], DUST[1], PuffFx.ring(10, 0.6 * r, 0.8, 2.2, 0.4), 0.6, 0.4)
	var count := 7 if wide else 5
	for i in count:
		var a := TAU * i / count
		var b := AbilityFx._mesh(ring, _barricade_mesh(), _painted(), Vector3(sin(a), 0.03, cos(a)) * Vector3(r, 1, r), Vector3.ZERO)
		b.rotation.y = a
		b.scale = Vector3(0.01, 0.01, 0.01)
		var tw := b.create_tween()
		tw.tween_interval(0.03 * i + 0.01)
		tw.tween_property(b, "scale", Vector3.ONE * sc, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_interval(maxf(secs - 0.35 - 0.03 * i, 0.05))
		tw.tween_property(b, "scale", Vector3(sc, 0.01, sc), 0.15).set_ease(Tween.EASE_IN)
		tw.tween_callback(b.hide)
	ring.create_tween().tween_property(ring, "rotation:y", 0.7 * secs, secs)
	StrandFx.up(root, StrandFx.hoop(), StrandFx.tint(YELLOW), [[Transform3D(Basis.from_scale(Vector3(r, 1, r)), Vector3(0, 0.62 * sc, 0)), 0.05, 0.07 * sc]], secs)


## A road barricade: two striped boards on splayed legs, facing +Z.
static func _barricade_mesh() -> ArrayMesh:
	return _built("barricade", func(st: SurfaceTool) -> void:
		for x in [-0.27, 0.27]:
			for z in [-0.07, 0.07]:
				_add(st, AbilityFx._box(Vector3(0.045, 0.56, 0.045)), Transform3D(Basis(Vector3.RIGHT, -z * 3.4), Vector3(x, 0.27, z)), STEEL)
		for row in 2:
			var y := 0.27 + 0.2 * row
			for i in 6:
				_add(st, AbilityFx._box(Vector3(0.125, 0.13, 0.05)), Transform3D(Basis.IDENTITY, Vector3((i - 2.5) * 0.125, y, 0.06)), YELLOW if (i + row) % 2 == 0 else BLACK))
