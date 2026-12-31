extends FxKit
## Rivet's effects: shipyard steam and hot rivets. Everything hisses, and
## the pneumatic driver comes down like the yard's own pile driver.

const STEEL := Color("6C6E72")
const IRON := Color("4B4F58")
const EMBER := Color("7A3012")
const HOT := Color("F2701E")
const CREAM := Color("FFF2B0")
const DECK := Color("59637A")
const STEAM := [Color("A9A69C"), Color("FFFDF4")]


func _init() -> void:
	shader = preload("res://visuals/fx_kits/rivet.gdshader")
	grounds = ["work_hardened", "rivet_slam", "shoulder_check", "overtime", "driver"]


func _steam(root: Node3D, puffs: Array, life := 0.75, thick := 0.42) -> void:
	PuffFx.burst(root, STEAM[0], STEAM[1], puffs, life, thick, {"dense": 0.12, "rise": 0.7, "glow": 0.4})


func _rivets(root: Node3D, at: Vector3, n: int, out := 3.4, up := 3.6, size := 0.24) -> void:
	TossFx.fling(root, GearFx.rivet(), STEEL, HOT, n, at, {"out": out, "up": up, "size": size, "life": 0.7, "heat": 1.1})


func _buckle(root: Node3D, count: int, r: float, size: Vector3, lean: float, life: float, delay := 0.0) -> void:
	RiseFx.up(root, RiseFx.slab(), DECK, CREAM, RiseFx.ring(count, r, size, lean, delay), life, 0.3, 0.87)


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"work_hardened":
			_steam(root, PuffFx.ring(4, 0.4 * sc, 0.7 * sc, 1.2, 1.2), 0.5, 0.3)
		"rivet_slam":
			_steam(root, PuffFx.ring(9, 0.6 * sc, 0.95 * sc, 1.8, 1.0))
			_rivets(root, Vector3(0, 1.2, 0) * sc, 5, 2.0, 3.6, 0.22)
		"overtime":
			_steam(root, PuffFx.ring(10, 0.6 * sc, 1.0 * sc, 2.4, 0.5))
			StrandFx.up(root, StrandFx.hoop(), StrandFx.tint(CREAM), [[Transform3D(Basis.from_scale(Vector3(1.3, 1, 1.3) * sc), Vector3(0, 0.3, 0)), 0.0, 0.3]], 0.4, {"swell": Vector2(0.3, 1.1), "climb": 1.6})
		_:
			# The kick off: steam behind, the deck dented.
			_steam(root, PuffFx.ring(8, 0.5 * sc, 1.0 * sc, 2.0, 0.8))
			_buckle(root, 6, 0.75 * sc, Vector3(0.7, 0.5, 0.7) * sc, 0.6, 0.5)


## Loaded fists (Rivet Slam) or both vents wide open (Overtime).
func aura(root: Node3D, rec: Dictionary, life: float, sc: float) -> void:
	GearFx.tie(root)
	if rec.ground == "overtime":
		var puffs := []
		for i in 26:
			var s := 1.0 if i % 2 == 0 else -1.0
			puffs.append([Vector3(0.32 * s, 1.55, -0.32) * sc, Vector3(1.5 * s, 3.6, -1.5) * (0.85 + 0.3 * RiseFx.odd(i)), 0.62 * sc, life * i / 32.0])
		_steam(root, puffs, 0.55, 0.5)
		AbilityFx.particles(root, {"tex": "spark", "col": Color(HOT, 1.0), "size": 0.09, "amount": 14, "life": 0.45, "ring": [0.2, 0.4], "pos": Vector3(0, 1.5, -0.3) * sc,
			"dir": Vector3(0, 1, -0.4), "spread": 35.0, "speed": 3.4, "gravity": Vector3(0, -5, 0)})
		return
	var hub := AbilityFx.Spin.new()
	hub.rate = 5.0
	hub.position.y = 0.85 * sc
	root.add_child(hub)
	for i in 4:
		var a := TAU * i / 4.0
		var out := Vector3(sin(a), 0, cos(a))
		GearFx.prop(hub, GearFx.rivet(), EMBER, Transform3D(Basis(Quaternion(Vector3.UP, (-out + Vector3(0, 0.9, 0)).normalized())) * Basis.from_scale(Vector3.ONE * 0.42 * sc), out * 0.95 * sc), 0.6, HOT)
	hub.scale = Vector3.ONE * 0.05
	var tw := hub.create_tween()
	tw.tween_property(hub, "scale", Vector3.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var puffs := []
	for i in 12:
		var a := i * 2.4
		puffs.append([Vector3(sin(a) * 0.5, 0.9, cos(a) * 0.4) * sc, Vector3(0, 1.1, 0), 0.55 * sc, life * i / 15.0])
	_steam(root, puffs, 0.6, 0.35)


func hit(root: Node3D, rec: Dictionary, sc: float, u, src) -> void:
	match rec.ground:
		"rivet_slam":
			GearFx.drive(u, src, 0.85 * sc, EMBER, HOT, 0.5)
			_steam(root, PuffFx.ring(8, 0.4, 0.95, 2.4, 0.6), 0.6)
			_rivets(root, Vector3.ZERO, 7)
			StrandFx.up(root, StrandFx.hoop(), StrandFx.tint(CREAM), [[Transform3D(Basis.from_scale(Vector3.ONE * 1.3 * sc)), 0.0, 0.32]], 0.32, {"swell": Vector2(0.25, 1.1)})
		"shoulder_check", "driver":
			_rivets(root, Vector3.ZERO, 5)


## Overtime venting on for as long as he keeps hitting, the break after a long
## one, and the rivets nailing a target to the deck (or to the wall, `n` 1).
func moment(what: String, ev: Dictionary, u, target, root: Node3D, rec: Dictionary) -> void:
	match what:
		"vent":
			if target != null:
				AbilityFx.aura(target, rec, clampf(float(ev.get("dur", 2.0)), 0.5, 2.0), "haste")
		"break":
			# The pressure is gone: it all sighs out low round his boots.
			_steam(root, PuffFx.ring(12, 0.4, 1.25, 1.3, 0.2), 1.3, 0.55)
			_rivets(root, Vector3(0, 1.0, 0), 3, 1.4, 1.6, 0.2)
		"nail":
			var sc := AbilityFx._scale(target) if target != null else 1.0
			var last := float(ev.get("dur", 1.0))
			RiseFx.up(root, GearFx.rivet(), STEEL, HOT, RiseFx.ring(3, 0.8 * sc, Vector3(0.95, 1.15, 0.95) * sc, -0.35, 0.0, 0.5), last + 0.2, 0.7, 0.70)
			_buckle(root, 6, 1.05 * sc, Vector3(0.6, 0.45, 0.6) * sc, 0.6, last)
			_steam(root, PuffFx.ring(10, 0.5 * sc, 1.0 * sc, 2.8, 0.7), 0.7)
			_rivets(root, Vector3(0, 0.6, 0), 9, 3.2, 4.0)
			if int(ev.get("n", 0)) > 0:
				StrandFx.up(root, StrandFx.hoop(), StrandFx.tint(CREAM), [[Transform3D(Basis.from_scale(Vector3.ONE * 1.4 * sc), Vector3(0, 0.9, 0)), 0.0, 0.4], [Transform3D(Basis.from_scale(Vector3.ONE * 1.2 * sc), Vector3(0, 1.5, 0)), 0.05, 0.3]], 0.45, {"swell": Vector2(1.3, 0.8)})


func moment_life(what: String) -> float:
	return 2.6 if what == "nail" else 1.6


func dash(u, _rec: Dictionary) -> bool:
	GearFx.wake(u, 0.7, func(root: Node3D, way: Vector3, n: int) -> void:
		var side := way.cross(Vector3.UP) * (0.3 if n % 2 == 0 else -0.3)
		_steam(root, [[side + Vector3(0, 0.9, 0), -way * 1.2 + Vector3(0, 0.6, 0), 1.0, 0.0], [-side + Vector3(0, 0.35, 0), side * 2.0, 1.1, 0.02], [Vector3(0, 0.6, 0), -way, 0.9, 0.04]], 0.7))
	return true


func land(area, root: Node3D, rec: Dictionary, _mat: ShaderMaterial) -> void:
	var r: float = area.radius
	if rec.ground == "driver":
		_pile(root, r)
		return
	_buckle(root, 8, r * 0.75, Vector3(0.95, 0.72, 0.95), 0.65, 0.65)
	_steam(root, PuffFx.ring(13, r * 0.55, 1.25, 3.2, 0.6))
	_rivets(root, Vector3(0, 0.4, 0), 8, 3.4, 4.2)
	StrandFx.up(root, StrandFx.hoop(), StrandFx.tint(CREAM), [[Transform3D(Basis.from_scale(Vector3(r, 1, r)), Vector3(0, 0.25, 0)), 0.0, 0.34]], 0.35, {"swell": Vector2(0.3, 1.0)})


## The driver's ram comes down behind them twice and nails the deck shut.
func _pile(root: Node3D, r: float) -> void:
	var spot := Vector3(-0.15, 0, -0.75)
	var ram := GearFx.prop(root, GearFx.ram(), IRON.lightened(0.2), Transform3D(Basis.from_scale(Vector3(2.7, 2.6, 2.7)), spot + Vector3(0, 1.6, 0)))
	var tw := ram.create_tween()
	tw.tween_property(ram, "position:y", -0.1, 0.06).set_ease(Tween.EASE_IN)
	tw.tween_property(ram, "position:y", 1.0, 0.20).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(ram, "position:y", -0.1, 0.07).set_ease(Tween.EASE_IN)
	tw.tween_interval(0.35)
	tw.tween_property(ram, "position:y", 1.4, 0.16).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(ram, "scale", Vector3(0.2, 2.6, 0.2), 0.16)
	tw.tween_callback(ram.queue_free)
	RiseFx.up(root, GearFx.rivet(), STEEL, HOT, RiseFx.ring(10, r * 0.84, Vector3(0.62, 0.62, 0.62), 0.0, 0.05, 0.1), 1.15, 0.45, 0.70)
	_buckle(root, 7, r * 0.5, Vector3(1.05, 1.0, 1.0), 0.6, 0.95)
	_steam(root, PuffFx.ring(14, r * 0.5, 1.45, 3.8, 0.8), 0.85)
	_steam(root, PuffFx.ring(10, r * 0.4, 1.2, 2.6, 1.6, 0.32), 0.8)
	_rivets(root, Vector3(0, 0.5, -0.3), 10, 4.0, 5.0, 0.28)
	RayFx.light(root, [HOT, CREAM, Color.WHITE], [RayFx.column(spot, 1.1, 3.4)], 0.3, {"floor": r * 0.7})


## Every third blow leaves a rivet in them.
func struck(_ev: Dictionary, u, target, root: Node3D, _rec: Dictionary) -> bool:
	GearFx.drive(target, u, 0.6, EMBER, HOT, 0.42)
	_rivets(root, Vector3(0, 1.0, 0), 5, 2.8, 3.0, 0.18)
	_steam(root, [[Vector3(-0.3, 1.1, 0), Vector3(-1.0, 1.0, 0), 0.8, 0.02], [Vector3(0.3, 1.0, 0), Vector3(1.0, 1.0, 0), 0.8, 0.02], [Vector3(0, 1.3, -0.2), Vector3(0, 1.4, -0.4), 0.9, 0.03]], 0.55)
	return true
