extends FxKit
## Sable's effects: moonlight along a blade, and the dark between the lamps.
## Her marks and their pips belong to StatusFx.

## The inside, the body and the edge of a stroke; behind a tear, its glow, lip.
const MOON := ["1C1250", "7C66F0", "EEF2FF"]
const NIGHT := ["04030E", "5A46C8", "D8E2FF"]
const STEEL := Color("5A5C86")
const EDGE := Color("DCE6FF")
const DARK := [Color("0B0820"), Color("33287A")]

static var _moon_mesh: ArrayMesh


func _init() -> void:
	shader = preload("res://visuals/fx_kits/sable.gdshader")
	grounds = ["moon_cut", "moon_throw", "night_step", "dead_of_night"]
	shapes = ["night_knife"]


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"moon_throw":
			StrokeFx.sweep(root, MOON, 2.4, 0.42, [[StrokeFx.at(Vector3(0, 1.1, 0) * sc, 0.95 * sc, 0.5, 0.4), 0.0]], 0.3, {"cover": 0.6})
		"night_step":
			_step_out(root, sc)
		"dead_of_night":
			_moonrise(root, sc)
		_:
			PuffFx.burst(root, DARK[0], DARK[1], PuffFx.ring(6, 0.4 * sc, 0.75 * sc, 1.6, 0.2), 0.6, 0.55)
			RiftFx.open(root, NIGHT, RiftFx.ring(5, 0.6 * sc, 0.2 * sc, 0.85 * sc, 0.4), 0.45, {"tongue": 1.0, "rag": 0.8})


## The dark folds over her and she isn't there.
func _step_out(root: Node3D, sc: float) -> void:
	RiftFx.open(root, NIGHT, RiftFx.ring(8, 0.55 * sc, 0.42 * sc, 1.9 * sc, -0.12), 0.55, {"tongue": 1.0, "rag": 0.8})
	PuffFx.burst(root, DARK[0], DARK[1], PuffFx.ring(9, 0.4 * sc, 1.0 * sc, 1.8, 0.5), 0.8, 0.7)


## Dead of Night: a thin moon rises behind her, the lamps go out for as far as
## it reaches, and the cold light picks out everyone she has marked.
func _moonrise(root: Node3D, sc: float) -> void:
	var moon := Node3D.new()
	root.add_child(moon)
	moon.position = Vector3(0.1, 2.0, -0.8) * sc
	moon.rotation = Vector3(-0.7, 0, 0.45)
	AbilityFx._mesh(moon, _crescent(), DarkRelay.glow_mat(EDGE, 1.5), Vector3.ZERO, Vector3.ZERO)
	moon.add_child(AbilityFx.sprite(Color(MOON[1], 0.22), 4.2 * sc, "dot", Vector3(0, 0, -0.1)))
	moon.scale = Vector3.ONE * 0.05
	var tw := moon.create_tween()
	tw.tween_property(moon, "scale", Vector3.ONE * 1.05 * sc, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(moon, "position:y", 3.0 * sc, 0.45).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_interval(0.45)
	tw.tween_property(moon, "scale", Vector3(0.02, 1.2, 1.0) * sc, 0.25).set_ease(Tween.EASE_IN)
	PuffFx.burst(root, DARK[0], DARK[1], PuffFx.ring(24, 1.0 * sc, 2.6 * sc, 19.0, 0.3), 1.4, 0.55, {"drag": 2.4})
	RiftFx.open(root, NIGHT, RiftFx.ring(9, 0.95 * sc, 0.42 * sc, 1.7 * sc, 0.35), 0.9, {"tongue": 1.0, "rag": 0.8})
	StrokeFx.sweep(root, MOON, 5.8, 0.2, [[StrokeFx.at(Vector3(0, 0.6, 0), 2.6 * sc), 0.05], [StrokeFx.at(Vector3(0, 0.9, 0), 1.8 * sc, 2.6, 0.0, true), 0.12]], 0.6, {"cover": 0.6})


## A crescent moon one unit in radius, thick like a coin, facing +Z.
static func _crescent() -> ArrayMesh:
	if _moon_mesh == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 28:
			var row := []
			for k in 2:
				var a := lerpf(-2.0, 2.0, (i + k) / 28.0) + PI
				var out := Vector3(cos(a), sin(a), 0)
				# The inner rim is a circle moved over to one side.
				var deep := 0.52 * pow(maxf(cos((a - PI) * PI / 4.0), 0.0), 0.8)
				row.append([out, out * (1.0 - deep) ])
			var thick := Vector3(0, 0, 0.07)
			RiseFx._face(st, [row[0][0] + thick, row[1][0] + thick, row[1][1] + thick, row[0][1] + thick])
			RiseFx._face(st, [row[0][1] - thick, row[1][1] - thick, row[1][0] - thick, row[0][0] - thick])
			RiseFx._face(st, [row[0][0] - thick, row[1][0] - thick, row[1][0] + thick, row[0][0] + thick])
			RiseFx._face(st, [row[0][1] + thick, row[1][1] + thick, row[1][1] - thick, row[0][1] - thick])
		_moon_mesh = st.commit()
	return _moon_mesh


## Cut: one long stroke of moonlight, out to its real reach, and the dark that
## closes behind it.
func cone(cone, root: Node3D, _rec: Dictionary) -> bool:
	var long: float = cone.length
	var wide := deg_to_rad(float(cone.angle))
	StrokeFx.sweep(root, MOON, wide * 1.08, 0.62, [[StrokeFx.at(Vector3(0, 0.95, 0), long, 0.0, 0.10), 0.0]], 0.42, {"cover": 0.8, "draw": 0.4})
	StrokeFx.sweep(root, MOON, wide * 0.95, 0.4, [[StrokeFx.at(Vector3(0, 0.6, 0), long * 0.86, 0.0, -0.10), 0.05], [StrokeFx.at(Vector3(0, 1.25, 0), long * 0.68, 0.0, 0.16), 0.03]], 0.42, {"cover": 0.6, "draw": 0.45})
	var tongues := []
	for i in 7:
		var a := wide * 0.5 * (1.0 - 2.0 * (i + 0.5) / 7.0)
		tongues.append([Vector3(sin(a), 0, cos(a)) * long * (0.82 + 0.1 * RiseFx.odd(i)), 0.34, Vector3(sin(a) * 0.35, 0.95 + 0.4 * RiseFx.odd(i * 3), cos(a) * 0.35), 0.05 + 0.025 * i])
	RiftFx.open(root, NIGHT, tongues, 0.5, {"tongue": 1.0, "rag": 0.8})
	return true


## Night Step: she runs through the dark, and it stays open behind her.
func dash(u, rec: Dictionary) -> bool:
	if rec.ground != "night_step":
		return false
	var sc := AbilityFx._scale(u)
	TrackFx.dash(u, 0.8, func(root: Node3D, way: Vector3, n: int) -> void:
		var side := way.cross(Vector3.UP) * (0.24 if n % 2 == 0 else -0.24)
		RiftFx.open(root, NIGHT, [[side, 0.55 * sc, Vector3(0, 1.75, 0) * sc - way * 0.8, 0.0], [-side * 1.3, 0.32 * sc, Vector3(0, 1.1, 0) * sc - way * 0.6, 0.04]], 0.55, {"tongue": 1.0, "rag": 0.8})
		PuffFx.burst(root, DARK[0], DARK[1], [[Vector3(0, 0.35, 0), way * 1.5, 1.0 * sc, 0.0], [side + Vector3(0, 0.6, 0), way * 0.8, 0.8 * sc, 0.04]], 0.7, 0.6))
	return true


## A knife with a crescent of moonlight whirling around it.
func head(node: Node3D, _rec: Dictionary, w: float) -> void:
	var fly := RiftFx.turned(Vector3.BACK)
	RiseFx.up(node, RiseFx.crystal(), STEEL, EDGE, [[Transform3D(fly * Basis.from_scale(Vector3(w * 0.5, w * 2.3, w * 0.14)), Vector3(0, 0, -w * 0.9)), 0.0],
		[Transform3D(fly * Basis(Vector3.BACK, PI / 2.0) * Basis.from_scale(Vector3(w * 0.22, w * 0.8, w * 0.16)), Vector3(w * 0.4, 0, -w * 0.5)), 0.0]], 60.0, 0.8)
	RiftFx.open(node, NIGHT, [[Vector3(0, 0, 0), w * 0.8, Vector3(0, 0, -2.6), 0.0]], 60.0, {"tongue": 1.0, "rag": 0.8})
	StrandFx.up(node, StrandFx.helix(2.5, 0.2), MOON, [[Transform3D(RiftFx.turned(Vector3.FORWARD) * Basis.from_scale(Vector3(w * 0.7, 2.4, w * 0.7)), Vector3(0, 0, w * 0.5)), 0.0, w * 0.26]], 60.0, {"spin": 0.0, "beads": 3.0, "bead_speed": 3.0})
	TrackFx.shot(node, 1.6, func(root: Node3D, way: Vector3, n: int) -> void:
		RiftFx.open(root, NIGHT, [[way.cross(Vector3.UP) * (0.15 if n % 2 == 0 else -0.15), 0.26, Vector3(0, 0.95, 0) - way * 0.4, 0.0]], 0.45, {"tongue": 1.0}), 0.6)


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	match rec.ground:
		"moon_cut":
			StrokeFx.sweep(root, MOON, 2.2, 0.5, [[StrokeFx.across(Vector3(0, 0, 0.1), 1.5 * sc, 0.5), 0.0]], 0.35, {"cover": 0.6})
		"moon_throw":
			StrokeFx.sweep(root, MOON, 2.2, 0.5, [[StrokeFx.across(Vector3(0, 0, 0.1), 1.5 * sc, 0.7), 0.0], [StrokeFx.across(Vector3(0, 0, 0.1), 1.5 * sc, 2.4, true), 0.07]], 0.4, {"cover": 0.6})
			_chips(root, 5, sc)
		"night_step":
			RiftFx.open(root, NIGHT, [[Vector3(-0.1, -0.95, 0.15) * sc, 0.4 * sc, Vector3(0.2, 2.3, 0) * sc, 0.0]], 0.45, {"rag": 0.6})
			StrokeFx.sweep(root, MOON, 2.4, 0.5, [[StrokeFx.across(Vector3(0, 0, 0.2), 1.6 * sc, 1.57), 0.04]], 0.4, {"cover": 0.6})
		"dead_of_night":
			# Three cuts come down out of the dark, one after another.
			var fall := Node3D.new()
			root.add_child(fall)
			var blades := []
			for i in 3:
				var a := -0.5 + 0.5 * i
				blades.append([Transform3D(Basis(Vector3.BACK, PI + a * 0.5) * Basis.from_scale(Vector3(0.34, 1.9, 0.12) * sc), Vector3(a * 1.1, 1.3 + 0.2 * (i % 2), 0.1 - 0.2 * (i % 2)) * sc), 0.0])
			RiseFx.up(fall, RiseFx.crystal(), STEEL, EDGE, blades, 0.6, 1.0)
			fall.position.y = 3.0
			fall.create_tween().tween_property(fall, "position:y", 0.0, 0.13).set_ease(Tween.EASE_IN)
			StrokeFx.sweep(root, MOON, 2.3, 0.5, [[StrokeFx.across(Vector3(0, 0, 0.2), 1.9 * sc, 0.6), 0.12], [StrokeFx.across(Vector3(0, 0, 0.2), 1.9 * sc, 1.57, true), 0.18], [StrokeFx.across(Vector3(0, 0, 0.2), 1.9 * sc, 2.5), 0.24]], 0.45, {"cover": 0.7})
			_chips(root, 10, sc)


func _chips(root: Node3D, count: int, sc: float) -> void:
	TossFx.fling(root, TossFx.shard(), STEEL, EDGE, count, Vector3.ZERO, {"size": 0.22 * sc, "out": 3.4, "up": 3.0, "life": 0.65, "heat": 0.9, "deck": -0.95 * sc})
