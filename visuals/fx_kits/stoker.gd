extends FxKit
## Stoker's effects: coal fire. His swing leaves a burning cut with flames
## standing in it, his coals lie on the deck and glow, Full Steam blows white
## out of the chimneys, and Burn The Pile sets fire to the lot.

## Edge, body and heart: a coal fire, redder than a gas flame.
const FIRE := ["C46A0A", "FF9A1E", "FFE3A0"]
const HOT := ["F0900F", "FFC24A", "FFF6DC"]
const STEAM := [Color("B9C4CC"), Color("F4F8FA")]
const COAL := Color("1C1613")

## What a skin's own kit burns with instead (visuals/fx_kits/skins).
var fire := FIRE
var hot := HOT
var steam := STEAM
## The floor under his coals, at his feet and at the far edge.
var scorch := [Color(0.42, 0.20, 0.03, 0.62), Color(0.20, 0.09, 0.02, 0.5)]


func _init() -> void:
	shader = preload("res://visuals/fx_kits/stoker.gdshader")
	grounds = ["coal_lumps", "shovel_arc", "coal_bed", "steam_vent", "furnace_grate"]


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"shovel_arc":
			FlameFx.light(root, fire, FlameFx.ring(4, 0.45 * sc, 0.55, 0.8 * sc), 0.35)
		"coal_bed":
			FlameFx.light(root, fire, FlameFx.ring(3, 0.4 * sc, 0.45, 0.6 * sc), 0.3)
		"coal_lumps":
			FlameFx.light(root, fire, FlameFx.ring(4, 0.35 * sc, 0.4, 0.6 * sc), 0.35)
		"steam_vent":
			PuffFx.burst(root, steam[0], steam[1], PuffFx.ring(12, 0.6 * sc, 0.6, 2.6, 0.5), 0.9, 0.55)
		"furnace_grate":
			FlameFx.light(root, hot, FlameFx.ring(5, 0.35 * sc, 0.9 * sc, 2.0 * sc, 0.3), 0.6)
			FlameFx.light(root, fire, FlameFx.ring(12, 0.95 * sc, 0.9, 1.3 * sc, 0.34), 0.8)
			PuffFx.burst(root, Color("241C1A"), Color("6E5A50"), PuffFx.ring(9, 0.7 * sc, 0.7, 2.6, 0.5, 0.3), 0.9, 0.5)


func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	if rec.ground == "coal_bed":
		# The load leaves the blade: lumps tumbling out across the cone.
		var way := AbilityFx.aim_dir(ev, u)
		TossFx.fling(root, RiseFx.rock(), COAL, Color(hot[1]), 16, way * 0.7 + Vector3(0, 1.0, 0),
			{"aim": way, "out": 6.5, "up": 2.4, "size": 0.16, "life": 0.55, "heat": 1.0, "ring": 0.2})


## A lick of fire where a swing or the coals burn somebody.
func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	var big: bool = rec.ground == "shovel_arc"
	FlameFx.light(root, fire, FlameFx.ring(5 if big else 2, 0.22 * sc, 0.4, (0.85 if big else 0.5) * sc).map(
		func(t: Array) -> Array: return [t[0] - Vector3(0, 0.45, 0), t[1], t[2], t[3]]), 0.4)


func moment(what: String, ev: Dictionary, u, _target, root: Node3D, _rec: Dictionary) -> void:
	match what:
		"swing":
			_swing(root, float(ev.get("r", 2.2)), Vector3(ev.get("px", 0.0), 0, ev.get("pz", 1.0)), float(ev.get("n", 1.0)))
		"coal":
			AbilityFx.flash(root, Vector3(0, 0.5, 0), Color(fire[1]), 0.8, 0.2)
			if AbilityFx._ok(u) and AbilityFx.viewer_sees(u):
				for i in clampi(int(ev.get("n", 1)), 1, 5):
					var ember := Ember.new()
					ember.to = u
					ember.wait = 0.07 * i
					ember.cols = SkinKit.toned_all(hot)
					root.add_child(ember)


func moment_life(what: String) -> float:
	return 1.2 if what == "coal" else 0.9


## The flat swing: a burning cut from his left to his right, as wide as what
## it hits, with real flames standing along it.
func _swing(root: Node3D, reach: float, dir: Vector3, share: float) -> void:
	root.rotation.y = atan2(dir.x, dir.z)
	var half := deg_to_rad(70.0)
	var cut := Node3D.new()
	cut.position.y = 0.85
	root.add_child(cut)
	RibbonFx.slash(cut, fire, reach, reach * 0.55, half, -half, 0.10, 0.06, 0.26)
	if share > 0.9:
		RibbonFx.slash(cut, hot, reach * 0.98, reach * 0.18, half, -half, 0.10, 0.06, 0.22).position.y = 0.03
	var tongues := []
	for i in 11:
		var at := (i + 0.5) / 11.0
		var a := lerpf(half, -half, at)
		var way := Vector3(sin(a), 0, cos(a))
		tongues.append([way * reach * (0.86 if i % 3 != 1 else 0.6), 0.6, (0.8 + 0.5 * RiseFx.odd(i)) * (0.55 + 0.45 * share), 0.02 + 0.09 * at, (Vector3.UP + way * 0.4).normalized()])
	FlameFx.light(root, fire, tongues, 0.5, Vector2(sin(half) * reach * 0.7, reach * 0.45))


## One ember on its way from the kill into his furnace.
class Ember extends Node3D:
	const SECS := 0.45
	var to
	var wait := 0.0
	var cols := HOT
	var _t := 0.0
	var _from := Vector3.ZERO

	func _ready() -> void:
		_from = global_position + Vector3(0, 0.6, 0)
		add_child(AbilityFx.sprite(Color(cols[1]), 0.34, "dot", Vector3.ZERO))
		add_child(AbilityFx.sprite(Color(cols[2]), 0.16, "dot", Vector3.ZERO))
		visible = false

	func _process(delta: float) -> void:
		_t += delta
		var k := (_t - wait) / SECS
		if not is_instance_valid(to) or k >= 1.0:
			if is_instance_valid(to) and get_parent() is Node3D:
				AbilityFx.flash(get_parent(), get_parent().to_local(global_position), Color(cols[1]), 0.9, 0.18)
			queue_free()
			return
		visible = k > 0.0 and AbilityFx.viewer_sees(to)
		var goal: Vector3 = to.global_position + Vector3(0, 1.35, 0)
		global_position = _from.lerp(goal, maxf(k, 0.0)) + Vector3(0, 1.1 * sin(PI * clampf(k, 0.0, 1.0)), 0)


# -------------------------------------------------------- worn for a while

## Called every frame by StokerKit.present: fire on the blade while a Shovel
## Load waits, and out of the chimneys and the furnace while the pile burns.
func wear(k: StokerKit) -> void:
	var m = k.c.model
	var up: bool = k.c.alive and m != null and m.get("_shovel_edge") != null
	_keep(k, "blade", up and k.hot(), func() -> Array:
		return [_flames(m, m._shovel_edge, [[Vector3(-0.1, -0.12, 0.03), 0.24, 0.42, 0.0], [Vector3(0.09, -0.06, 0.03), 0.28, 0.52, 0.0], [Vector3(0.0, -0.3, 0.05), 0.24, 0.4, 0.0]])])
	_keep(k, "pile", up and k.burning > 0.0, func() -> Array:
		return _pile(m))


## Burn The Pile on model `m`: every fire it lights.
func _pile(m) -> Array:
	var out := []
	for stack in [m._stack_l, m._stack_r]:
		out.append(_flames(m, stack, [[Vector3(0, -0.05, 0), 0.42, 1.25, 0.0], [Vector3(0.05, 0, 0.03), 0.3, 0.8, 0.0], [Vector3(-0.05, 0, -0.03), 0.32, 0.95, 0.0]]))
	out.append(_flames(m, m._fire, [[Vector3(0, -0.12, -0.08), 0.42, 0.75, 0.0, Vector3(0, 0.7, -0.7)], [Vector3(0.1, -0.08, -0.08), 0.3, 0.55, 0.0, Vector3(0.3, 0.7, -0.6)], [Vector3(-0.1, -0.08, -0.08), 0.3, 0.55, 0.0, Vector3(-0.3, 0.7, -0.6)]]))
	return out


## In the color his fire burns with, which a skin can change.
func _flames(m, on: Node3D, tongues: Array) -> FlameFx.Fire:
	var body: Color = SkinKit.toned(m._flame_mat.emission) if fire == FIRE else Color(fire[1])
	for t: Array in tongues:
		if t.size() > 4:
			t[4] = (t[4] as Vector3).normalized()
	return FlameFx.light(on, [body.darkened(0.35), body, body.lerp(Color.WHITE, 0.65)], tongues, 60.0, Vector2.ZERO, false)


## Lights `what` when it should be there and lets it go out when not.
func _keep(k: StokerKit, what: String, on: bool, make: Callable) -> void:
	var lit: Array = k.worn.get(what, [])
	if on == not lit.is_empty() and (lit.is_empty() or is_instance_valid(lit[0])):
		return
	k.worn.erase(what)
	if on:
		k.worn[what] = make.call()
		return
	for f in lit:
		if is_instance_valid(f):
			var tw: Tween = f.create_tween()
			tw.tween_property(f, "power", 0.0, 0.3)
			tw.tween_callback(f.queue_free)


# ------------------------------------------------------------ on the floor

## Scatter Coals: glowing lumps strewn over the cone with small flames among
## them, edged in the team's color (`z` is a StokerKit.CoalBed).
func bed(z) -> void:
	var glow := Bed.new()
	glow.zone = z
	z.add_child(glow)
	glow.rotation.y = atan2(z.dir.x, z.dir.z)
	var half := deg_to_rad(float(z.info.get("a", 60.0)) * 0.5)
	var far: float = z.radius
	# The scorched wedge under them.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 14:
		for p in [[0.0, 0.0], [lerpf(-half, half, (i + 1) / 14.0), far], [lerpf(-half, half, i / 14.0), far]]:
			st.set_color(SkinKit.toned(scorch[0] if p[1] == 0.0 else scorch[1]))
			st.add_vertex(Vector3(sin(p[0]) * p[1], 0.03, cos(p[0]) * p[1]))
	var floor_mat := StandardMaterial3D.new()
	floor_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	floor_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	floor_mat.vertex_color_use_as_albedo = true
	floor_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	AbilityFx._mesh(glow, st.commit(), floor_mat, Vector3.ZERO, Vector3.ZERO)
	# Where things lie: every second place is a hot one.
	var spots := []
	for i in 46:
		var a := (RiseFx.odd(i * 5 + 2) * 2.0 - 1.0) * half * 0.94
		var d := far * sqrt(0.02 + 0.93 * RiseFx.odd(i * 7 + 3))
		spots.append(Vector3(sin(a) * d, 0.05, cos(a) * d))
	_strew(glow, spots, z)
	# The fire sits mid-bed, so its glow fills the cone and not the floor behind him.
	var mid := Vector3(0, 0, far * 0.58)
	var tongues := []
	for i in 15:
		tongues.append([spots[i * 3 + 1] - mid, 0.34 + 0.16 * RiseFx.odd(i), 0.42 + 0.4 * RiseFx.odd(i * 3), 0.0])
	glow.fire = FlameFx.light(glow, fire, tongues, 60.0, Vector2(sin(half) * far * 0.6, far * 0.36))
	glow.fire.position = mid
	# Who it belongs to, and the dots that say it slows.
	var hostile := AbilityFx.is_hostile(z.team)
	var edge := DarkRelay.glow_mat(Game.team_color(z.team), 2.4 if hostile else 1.5)
	var wide := 0.14 if hostile else 0.07
	for side in [-1.0, 1.0]:
		var a: float = side * half
		AbilityFx._mesh(glow, AbilityFx._box(Vector3(wide, 0.03, far)), edge, Vector3(sin(a), 0, cos(a)) * far * 0.5 + Vector3(0, 0.06, 0), Vector3(0, rad_to_deg(a), 0))
	var slow: Array = AbilityFx.rim_for(AbilityFx._ability_of(z.caster, "W") if z.caster != null else null)
	var dot := DarkRelay.glow_mat(slow[0], 1.8)
	for i in 14:
		var a := lerpf(-half, half, (i + 0.5) / 14.0)
		var way := Vector3(sin(a), 0, cos(a))
		AbilityFx._mesh(glow, AbilityFx._box(Vector3(2.05 * half * far / 14.0, 0.03, wide)), edge, way * far + Vector3(0, 0.06, 0), Vector3(0, rad_to_deg(a), 0))
		if i % 2 == 0:
			AbilityFx._mesh(glow, AbilityFx._box(Vector3(0.14, 0.03, 0.14)), dot, way * (far - 0.3) + Vector3(0, 0.07, 0), Vector3.ZERO)


## Puts what he threw on the `spots` of `glow`: lumps of black crust, and the
## hot ones between them.
func _strew(glow: Bed, spots: Array, _z) -> void:
	var crust := StandardMaterial3D.new()
	crust.albedo_color = COAL
	crust.roughness = 1.0
	glow.hot = DarkRelay.glow_mat(SkinKit.toned(Color(fire[1])), 2.6)
	for pass_ in 2:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = RiseFx.rock()
		mm.instance_count = spots.size() / 2
		for i in mm.instance_count:
			var n := i * 2 + pass_
			var big := 0.13 + 0.11 * RiseFx.odd(n + 11)
			mm.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(n, n * 2.3, n * 0.7)).scaled(Vector3.ONE * big), spots[n]))
		var lumps := MultiMeshInstance3D.new()
		lumps.multimesh = mm
		lumps.material_override = glow.hot if pass_ == 1 else crust
		lumps.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		glow.add_child(lumps)


## Keeps the bed in step with its zone: it breathes, and dies down at the end.
class Bed extends Node3D:
	var zone
	var fire: FlameFx.Fire
	var hot: StandardMaterial3D
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		visible = Game.viewer_sees_landing(zone.team, zone.global_position)
		var on := clampf(_t / 0.25, 0.0, 1.0) * clampf(zone.left / 0.6, 0.0, 1.0)
		fire.power = maxf(on, 0.02)
		if hot != null:
			hot.emission_energy_multiplier = (2.2 + 0.7 * sin(_t * 5.0)) * (0.25 + 0.75 * on)
