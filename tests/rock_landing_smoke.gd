extends Node
## Headless landing regression tests. Use the cast packet on a client, then
## compare what it drew with an actual move through the same terrain.
var failures := 0
var aim := Vector3(4, 0, 0)
var edge := Vector3(1.2, 0, 0)


func _ready() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	print("PASS " if ok else "FAIL ", label)
	if not ok:
		failures += 1


func _make(id: String) -> Champion:
	for child in Game.world.get_children():
		child.free()
	var c := Champion.new()
	c.apply_data(load("res://data/%s.tres" % id), Game.TEAM_BLUE)
	Game.world.add_child(c)
	c.set_process(false)
	return c


func _cast(c: Champion, key: String, point: Vector3) -> Dictionary:
	var info := {"ability": c.abilities[key], "key": ("C" if c.shark_form == "jarvis" else "") + key, "point": point}
	var ev := FxDirector.describe("cast", c, c.global_position, info)
	var msg := FxDirector.encode(ev, func(_u): return 1)
	return FxDirector.decode(msg, func(_id): return c)


func _at(pos: Vector3) -> bool:
	for n in get_tree().get_nodes_in_group("ability_fx"):
		if n.global_position.distance_to(pos) < 0.01:
			return true
	return false


func _run() -> void:
	Game.world = Node3D.new()
	add_child(Game.world)
	Game.obstacles = PackedVector3Array([Vector3(4.2, 0, 2.4)])
	var p := _make("perihelion")
	p.start_dash(aim, 10.0)
	p._tick_dash(0.15)
	_check(p.global_position.is_equal_approx(edge) and not p.dashing, "V38 dash stops at rock without snapping back")
	for id in ["bivouac", "summit"]:
		var c := _make(id)
		var ev := _cast(c, "E", aim)
		AbilityFx.cast(ev)
		AbilityRunner.execute(c, c.abilities.E, aim)
		_check(_at(edge) and is_equal_approx(ev.px, edge.x) and c._dash_target.is_equal_approx(edge), "V8 %s leap and marker agree" % id)
	var g := _make("geyser")
	g.geyser.cast(g, g.abilities.E, aim, Vector3.RIGHT)
	_check(g.jump_dest.is_equal_approx(edge), "V8 Blowhole sends its real landing at takeoff")
	var s := _make("sharkbite")
	s.shark.form(s, "jarvis")
	AbilityFx.cast(_cast(s, "E", aim))
	s.shark.cast(s, s.abilities.E, aim)
	_check(_at(s.shark.dive_point) and s.shark.dive_point.is_equal_approx(edge), "V2 Deep Dive rings on clear ground")
	for id in ["epoch", "hush", "null", "wane", "lagrange"]:
		var c := _make(id)
		var key := "Q" if id == "null" else "E"
		AbilityFx.cast(_cast(c, key, aim))
		AbilityRunner.execute(c, c.abilities[key], aim)
		var dest := c._dash_target if id == "lagrange" else c.global_position
		_check(_at(dest) and dest.is_equal_approx(edge), "V39 %s arrival at rock edge" % id)
	Game.obstacles = PackedVector3Array([Vector3(2.9, 0, 2.0)])
	s = _make("sharkbite")
	s.shark.form(s, "jarvis")
	AbilityFx.cast(_cast(s, "Q", aim))
	s.shark.cast(s, s.abilities.Q, aim)
	_check(_at(s._dash_target + Vector3.RIGHT * 1.1) and is_equal_approx(s._dash_target.x, 5.5), "V9 Chomp closes beyond rock")
	# The clear spot can be farther than the cast range. Do not shorten
	# the server's marker a second time on a puppet.
	for id in ["bivouac", "summit"]:
		var c := _make(id)
		var ev := _cast(c, "E", aim)
		var far_side := Vector3(5.5, 0, 0)
		AbilityRunner.execute(c, c.abilities.E, aim)
		c._tick_dash(c.abilities.E.leap_seconds * 0.5)
		_check(is_equal_approx(c.global_position.x, 2.75), "V38 %s keeps leap duration" % id)
		c.puppet = true
		c.global_position = Vector3(-1, 0, 0)
		AbilityFx.cast(ev)
		_check(_at(far_side) and c._dash_target.is_equal_approx(far_side), "V8 %s puppet marker beyond cast range" % id)
	Game.obstacles = PackedVector3Array()
	var wall := Construct.new()
	wall.kind = "blast"
	wall.a = Vector3(2, 0, -2)
	wall.b = Vector3(2, 0, 2)
	wall._up = true
	Construct.barriers.append(wall)
	Game.invalidate_walk_obstacles()
	for id in ["bivouac", "epoch"]:
		var c := _make(id)
		AbilityFx.cast(_cast(c, "E", aim))
		AbilityRunner.execute(c, c.abilities.E, aim)
		var dest := c._dash_target if c.dashing else c.global_position
		_check(_at(dest) and dest.x > 0.0 and dest.x <= 1.4, "%s stops short of Blast Wall" % id)
	wall._unregister_barrier()
	wall.free()
	p = _make("perihelion")
	var short := Vector3(1.5, 0, 0)
	var root := Node3D.new()
	add_child(root)
	FxKit.of("perihelion:E").acted(_cast(p, "E", short), p, root, FxCatalog.recipe("perihelion:E"))
	AbilityRunner.execute(p, p.abilities.E, short)
	var ribbon := root.get_child(0) as MeshInstance3D
	_check(is_equal_approx(ribbon.mesh.get_aabb().end.x, short.x) and p._dash_target.is_equal_approx(short), "V46 short dash and flares end together")
	p.start_dash(Vector3.RIGHT * 5.0, 20.0)
	_check(is_equal_approx(p._dash_target.x, 5.0), "V38 full open dash keeps distance")
	_comet_wall()
	print("rock_landing_smoke: %d failure(s)" % failures)
	get_tree().quit(1 if failures else 0)


## Long Burn stops on contact, replacing its clear destination mid-dash.
## A hit just past the center of the wall still resolves on the entry side.
func _comet_wall() -> void:
	Game.walls = LaneWalls.new(PackedVector4Array([Vector4(3, -4, 3, 4)]))
	Game.invalidate_walk_obstacles()
	for x in [4.1, 4.3, 4.5, 4.7, 4.9]:
		var comet := _make("comet")
		var foe := Champion.new()
		foe.apply_data(load("res://data/rime.tres"), Game.TEAM_RED)
		Game.world.add_child(foe)
		foe.global_position = Vector3(x, 0, 0)
		var before := foe.hp
		AbilityRunner.execute(comet, comet.abilities.R, Vector3(10, 0, 0))
		for frame in 40:
			comet._process(1.0 / 60.0)
			if not comet.dashing:
				break
		_check(foe.hp < before and not comet.dashing and is_equal_approx(comet.global_position.x, 2.0),
			"V38 Long Burn enemy %.1f, expected entry side x=2.00, got x=%.2f" % [x, comet.global_position.x])
	Game.walls = null
	Game.invalidate_walk_obstacles()
