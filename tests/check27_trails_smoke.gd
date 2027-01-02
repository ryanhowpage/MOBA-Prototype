extends Node3D
## Run headless with res://tests/check27_trails_smoke.tscn.
var failures := 0


class Rider extends Node3D:
	var radius := 0.55
	var team := 0
	var alive := true
	var dashing := true
	var shield := 100.0
	var is_structure := false
	var is_ward := false
	var is_champion := true
	var targetable := true
	var arrive := Callable()

	func counts_as_voyager() -> bool:
		return is_champion

	func start_dash(_at: Vector3, _speed: float, callback: Callable) -> void:
		arrive = callback


class Errors extends Logger:
	var freed := 0
	var division := 0

	func _log_error(_fn: String, _file: String, _line: int, code: String, rationale: String, _notify: bool, _kind: int, _trace: Array[ScriptBacktrace]) -> void:
		if "Lambda capture" in code + rationale:
			freed += 1
		if "Division by zero" in code + rationale:
			division += 1


class Paint extends SkinKit:
	var calls := 0

	func tone(c: Color) -> Color:
		calls += 1
		return Color(0.83, 0.01, 0.45, c.a)


func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1


func _ready() -> void:
	run.call_deferred()


func run() -> void:
	Game.world = self
	var u := Rider.new()
	add_child(u)
	var errors := Errors.new()
	OS.add_logger(errors)
	var root := Node3D.new()
	add_child(root)
	var enemy := Rider.new()
	add_child(enemy)
	var meteor = load("res://visuals/fx_kits/skins/ferrite_meteor_golem.gd").new()
	meteor.struck({"pe": "repel"}, u, enemy, root, {})
	var shards = root.get_child(-1)
	var first: Transform3D = shards.move.call(3, 0.1)
	var next: Transform3D = shards.move.call(3, 0.2)
	check(first.origin.distance_to(next.origin) > 0.69, "D150 shards travel even when both units overlap")
	root.free()
	enemy.free()
	arrivals(u, errors)
	for skin in ["bivouac_last_campfire", "bivouac_mountain_yak", ""]:
		var shell := BivouacFx.HexShell.new()
		shell.target = u
		if skin != "":
			shell.rec = {"skin": skin, "key": "bivouac:W", "skin_form": 1}
		u.shield = 100.0
		u.add_child(shell)
		u.shield = 15.0
		var before := errors.division
		shell._process(0.1)
		check(shell.cracks == 3 and errors.division == before and shell._plates.size() == 12 and shell._crack_nodes.size() == 3, "D152 three safe Patch thresholds " + skin)
		shell.free()
	OS.remove_logger(errors)
	trails(u)
	var stage := Node3D.new()
	add_child(stage)
	load("res://visuals/fx_kits/skins/chorus_main_stage.gd").new().dies(stage, {}, 1.0)
	await get_tree().create_timer(0.29).timeout
	var falling := 0
	for child in stage.get_children():
		if child is CPUParticles3D and child.gravity.y == -8.0:
			falling += 1
	check(falling >= 1, "D153 speaker sparks fall")
	Game.world = null
	print("Effects failures: ", failures)
	get_tree().quit(int(failures != 0))


func arrivals(u: Rider, errors: Errors) -> void:
	var a := AbilityData.new()
	a.cast_range = 6.0
	for move in ["flock", "step", "mooring"]:
		var target := Rider.new()
		target.position.x = 2.0
		add_child(target)
		Game.units.append(target)
		u.arrive = Callable()
		match move:
			"flock":
				AbilityRunner.start_flock_strike(u, target, a)
			"step":
				EclipseKits._eclipse_step(u, a, target.position)
			"mooring":
				target.team = 1
				OrbitKit._mooring_line(u, a, target.position, Vector3.RIGHT)
				u.alive = false  # Stop after resolving the target, before planting a buoy.
		Game.units.erase(target)
		target.free()
		var before := errors.freed
		if u.arrive.is_valid():
			u.arrive.call()
		check(u.arrive.is_valid() and errors.freed == before, "D151 freed target at arrival " + move)
		u.alive = true


func trails(u: Rider) -> void:
	var skin := Paint.new()
	var other := Paint.new()
	var cases := {
		"crucible": "Spill", "rime": "FrostPath", "oort": "SnowTail", "albedo": "Afterimages",
		"vela": "Wake", "tachyon": "Gates", "vesper": "Wake", "accretor": "Wheel",
		"ferrite": "Rails", "lodestar": "StarPath"
	}
	for id in cases:
		var script = load("res://visuals/fx_kits/" + id + ".gd")
		SkinKit.painting = skin
		var trail = script.get_script_constant_map()[cases[id]].new()
		for key in ["target", "unit", "rider", "who"]:
			if key in trail:
				trail.set(key, u)
		if "kit" in trail:
			trail.kit = script.new()
		u.position = Vector3.ZERO
		add_child(trail)
		SkinKit.painting = other
		trail._process(0.01)
		skin.calls = 0
		other.calls = 0
		u.position.x = 2.5
		trail.position.x = 2.5
		trail._process(0.01)
		check(skin.calls > 0 and other.calls == 0 and SkinKit.painting == other, "D154 " + id + " uses the casting palette")
		trail.free()
	SkinKit.painting = skin
	var wake := GearFx.Wake.new()
	wake.target = u
	var seen := []
	wake.drop = func(_root, _dir, _n): seen.append(SkinKit.painting)
	add_child(wake)
	SkinKit.painting = other
	wake._process(0.01)
	u.position.x += 1.0
	wake._process(0.01)
	check(seen == [skin] and SkinKit.painting == other, "D154 gear wake restores caller palette")
	wake.free()
	SkinKit.painting = null
	# Cadence carries the already dyed recipe color instead of a palette.
	var cadence = load("res://visuals/fx_kits/cadence.gd").Wake.new()
	SkinKit.painting = skin
	cadence.color = Color("883344")
	add_child(cadence)
	SkinKit.painting = null
	skin.calls = 0
	cadence._process(0.01)
	cadence.position.x += 2.5
	cadence._process(0.01)
	check(skin.calls == 0, "D154 Cadence never applies a second tint")
	cadence.free()
