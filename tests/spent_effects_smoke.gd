extends Node
## Ability effects stop once their last piece is over (RiseFx.over_by), and not
## before. With a real renderer it also takes pictures: something shows while
## an effect lasts, and nothing would show at the moment it stops.
##   godot --headless --path . res://tests/spent_effects_smoke.tscn

const LIFE := 0.5
const DELAY := 0.3
const COLORS := [Color("401808"), Color("ff7020"), Color("fff0c0")]

var _failed := 0
var _view: SubViewport


func _check(ok: bool, what: String) -> void:
	print("%s  %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		_failed += 1


func _ready() -> void:
	_view = SubViewport.new()
	_view.size = Vector2i(96, 96)
	_view.own_world_3d = true
	_view.transparent_bg = true
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_view)
	var cam := Camera3D.new()
	_view.add_child(cam)
	cam.look_at_from_position(Vector3(0, 5, 5), Vector3(0, 0.6, 0))
	var made := _effects()
	for what in made:
		await _one(what, made[what])
	_glows()
	await _vent()
	await _lights()
	_redraw_rate()
	print("RESULT: %d failure(s)" % _failed)
	get_tree().quit(1 if _failed > 0 else 0)


## Every builder whose effects stop, with one piece now and one after DELAY.
func _effects() -> Dictionary:
	var here := Transform3D.IDENTITY
	var up := Vector3(0, 1.5, 0)
	return {
		"thrown pieces": func(root): return TossFx.fling(root, TossFx.shard(), COLORS[0], COLORS[1], 6, Vector3(0, 0.6, 0), {"life": LIFE, "delay": DELAY}),
		"strands": func(root): return StrandFx.up(root, StrandFx.hoop(), COLORS, [[here, 0.0, 0.4], [here, DELAY, 0.4]], LIFE),
		"rising pieces": func(root): return RiseFx.up(root, RiseFx.slab(), COLORS[0], COLORS[1], [[here, 0.0], [here, DELAY]], LIFE),
		"growing pieces": func(root): return GrowFx.up(root, GrowFx.petal(), COLORS[0], COLORS[1], [[here, 0.0, 0.5], [here, DELAY, 0.5]], LIFE),
		"circling pieces": func(root): return OrbitFx.hang(root, OrbitFx.rock(), COLORS[0], COLORS[1], OrbitFx.ring(5, 1.0, 0.8, Vector3.ONE * 0.5, DELAY), LIFE),
		"fire": func(root): return FlameFx.light(root, COLORS, [[Vector3.ZERO, 1.0, 1.6, 0.0], [Vector3.ZERO, 1.0, 1.6, DELAY]], LIFE, Vector2.ZERO, false),
		"cuts": func(root): return SlashFx.cut(root, COLORS, 2.0, [[here, 0.0, 1.0], [here, DELAY, 1.0]], LIFE),
		"strokes": func(root): return StrokeFx.sweep(root, COLORS, 2.0, 0.4, [[here, 0.0], [here, DELAY]], LIFE),
		"rifts": func(root): return RiftFx.open(root, COLORS, [[Vector3.ZERO, 0.6, up], [Vector3.ZERO, 0.6, up, DELAY]], LIFE),
		"rays": func(root): return RayFx.light(root, COLORS, [[Vector3.ZERO, up, 0.6], [Vector3.ZERO, up, 0.6, DELAY]], LIFE),
		"clouds": func(root): return PuffFx.burst(root, COLORS[0], COLORS[1], [[Vector3(0, 0.8, 0), up, 1.2, 0.0], [Vector3(0, 0.8, 0), up, 1.2, DELAY]], LIFE),
		"jets": func(root): return JetFx.burst(root, COLORS, [[Vector3.ZERO, 0.6, 1.6, 0.0], [Vector3.ZERO, 0.6, 1.6, DELAY]], LIFE),
		"waves": func(root): return WaveFx.roll(root, COLORS, [[1.4, 0.8, 0.0], [1.4, 0.8, DELAY]], LIFE),
		"bolts": func(root): return ArcFx.strike(root, COLORS, [[Vector3.ZERO, up, 0.8], [Vector3.ZERO, up, 0.8, DELAY]], LIFE),
		"orbs": func(root): return OrbFx.hang(root, OrbFx.SUN, COLORS, [[Vector3(0, 0.8, 0), 0.6], [Vector3(0, 0.8, 0), 0.6, DELAY]], LIFE),
		"panes": func(root): return PaneFx.up(root, PaneFx.panel(), COLORS, [[here, 0.0], [here, DELAY]], LIFE),
	}


func _one(what: String, build: Callable) -> void:
	var root := Node3D.new()
	_view.add_child(root)
	var fx = build.call(root)
	fx.set_process(false)  # the test runs its clock
	_check(fx.ends >= DELAY + LIFE * 0.7 and fx.ends < DELAY + LIFE * 1.5, "%s know when they are over (%.2f s)" % [what, fx.ends])
	if DisplayServer.get_name() != "headless":
		fx._process(DELAY + LIFE * 0.4)
		_check(await _pixels() > 0, "%s show while they last" % what)
		fx._process(fx.ends - 0.04 - fx.age)
		_check(await _pixels() == 0, "%s have nothing left to show when they stop" % what)
	fx.set_process(true)
	fx._process(fx.ends - 0.001 - fx.age)
	_check(fx.is_processing(), "%s run until their last piece is over" % what)
	fx._process(0.01)
	_check(not fx.is_processing(), "%s stop then" % what)
	root.free()


func _pixels() -> int:
	for i in 3:
		await RenderingServer.frame_post_draw
	var img := _view.get_texture().get_image()
	var n := 0
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a > 0.01 or c.r + c.g + c.b > 0.03:
				n += 1
	return n


## The light on the deck goes out too, even when one slow frame jumps from the
## middle of an effect to past its end.
func _glows() -> void:
	var root := Node3D.new()
	_view.add_child(root)
	for fx in [FlameFx.light(root, COLORS, [[Vector3.ZERO, 1.0, 1.6, 0.0]], LIFE),
			RayFx.light(root, COLORS, [[Vector3.ZERO, Vector3.UP, 0.6]], LIFE, {"floor": 1.0})]:
		fx._process(0.15)
		_check(fx.glow != null and fx.glow.albedo_color.a > 0.0, "%s lights the deck" % fx.name)
		fx._process(fx.ends)
		_check(fx.glow != null and fx.glow.albedo_color.a == 0.0, "%s leaves no light behind after a slow frame" % fx.name)
	root.free()


## A vent keeps throwing the puffs of one cloud, so the cloud lasts as long.
func _vent() -> void:
	var root := Node3D.new()
	_view.add_child(root)
	var secs := 2.0
	var cloud := VentFx.open(root, COLORS[0], COLORS[1], [[Vector3.ZERO, Vector3.UP, 0.6, 0.0]], secs)
	var blow: Node = cloud.get_child(0)
	cloud.set_process(false)
	blow.set_process(false)
	var ran := 0.0
	while cloud.ends == INF and ran < 10.0:
		cloud._process(0.02)
		blow._process(0.02)
		ran += 0.02
	_check(ran > secs * 0.6 and ran < secs + 1.0, "a vent's steam lasts as long as the vent (%.2f of %.2f s)" % [ran, secs])
	cloud._process(0.02)
	_check(not cloud.is_processing(), "and stops after it")
	root.free()


class LightErrors extends Logger:
	var count := 0

	func _log_error(_fn: String, _file: String, _line: int, code: String, rationale: String, _notify: bool, _kind: int, _trace: Array[ScriptBacktrace]) -> void:
		if "unpair" in code + rationale:
			count += 1


## Every kind stops in the light of a lamp, still in the middle of its life:
## it goes out of the picture, and the lamp can leave after it without Godot
## having lost track of what it shone on.
func _lights() -> void:
	var errors := LightErrors.new()
	OS.add_logger(errors)
	var lamp := OmniLight3D.new()
	lamp.omni_range = 5.0
	lamp.position = Vector3(0, 2, 0)
	_view.add_child(lamp)
	var root := Node3D.new()
	_view.add_child(root)
	var all := []
	var made := _effects()
	for what in made:
		var fx = made[what].call(root)
		fx.set_process(false)
		fx._process(LIFE * 0.4)
		all.append(fx)
	await _frames(5)
	var seen := DisplayServer.get_name() != "headless"
	_check(not seen or await _pixels() > 0, "the lamp shines on every kind")
	for fx in all:
		fx.ends = fx.age
		fx._process(0.001)
	_check(not seen or await _pixels() == 0, "stopping takes them out of the picture")
	lamp.position.x = 0.5
	await _frames(5)
	root.free()
	await _frames(5)
	lamp.free()
	await _frames(5)
	_check(errors.count == 0, "and their lamp leaves cleanly (%d errors)" % errors.count)
	OS.remove_logger(errors)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


## Panels that redraw all the time do so at a limited rate (ui/redraw_rate.gd).
func _redraw_rate() -> void:
	var rate := RedrawRate.new(20.0)
	_check(rate.due(), "a panel draws right away")
	_check(not rate.due(), "but not again the next moment")
	_check(rate.due(true), "unless it is told to")
	OS.delay_msec(50)
	_check(rate.due(), "and again after its step")
