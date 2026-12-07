extends Node
## Headless test that minions have unit collision and don't stack on top of
## each other. Run from the project folder:
##   godot --headless --path . res://tests/minion_spread_smoke.tscn
## 1. Drops six minions on the same spot: within a second and a half they must have
##    pushed apart until none overlaps another.
## 2. Plays a 5v5 bot match on the three-lane map and samples every pair of
##    minions: almost no pair may stand closer than half their combined size.
## Prints PASS/FAIL lines; exits 1 on any failure.

const SPEED := 6.0

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	await _run()
	Engine.time_scale = 1.0
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _wait(game_seconds: float) -> void:
	await get_tree().create_timer(game_seconds / Engine.time_scale, true, false, true).timeout


func _run() -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = 5
	get_tree().change_scene_to_file("res://main.tscn")
	for f in 5:
		await get_tree().process_frame
	var world: Node = get_tree().current_scene

	# 1. Pile-up: six minions dropped on one spot, told to stand still.
	var spot := Vector3(0.0, 0.0, -30.0)
	if Game.lanes.size() > 0:
		spot = Game.lanes[1 if Game.lanes.size() > 1 else 0].point_at(Game.lanes[1 if Game.lanes.size() > 1 else 0].length() * 0.5)
	var pile := []
	for i in 6:
		var m := Minion.new()
		m.configure(["melee", "caster", "cannon"][i % 3], Game.TEAM_BLUE)
		m.acquire_range = 0.0
		world.add_child(m)
		m.global_position = spot
		pile.append(m)
	# Keep them from walking off (no lane, no target): no move order.
	var waited := 0.0
	while waited < 1.5:
		waited += get_process_delta_time()
		for m in pile:
			m.move_target = null
			m.attack_target = null
		await get_tree().process_frame
	var worst := 0.0
	for i in pile.size():
		for j in range(i + 1, pile.size()):
			var a = pile[i]
			var b = pile[j]
			var touch: float = (a.radius + b.radius) * 0.9
			var d := Game.flat_dist(a.global_position, b.global_position)
			worst = maxf(worst, 1.0 - d / touch)
	_check(worst < 0.25, "six minions dropped on one spot push apart (worst overlap %.0f%% of contact distance)" % (worst * 100.0))
	for m in pile:
		m.queue_free()
	await get_tree().process_frame

	# 2. Bot match: sample how often two minions stand stacked.
	Engine.time_scale = SPEED
	var pairs := 0
	var stacked := 0
	var t := 0.0
	while t < 120.0:
		await _wait(0.5)
		t += 0.5
		var ms := _minions()
		for i in ms.size():
			for j in range(i + 1, ms.size()):
				var a = ms[i]
				var b = ms[j]
				var d := Game.flat_dist(a.global_position, b.global_position)
				if d > 3.0:
					continue
				pairs += 1
				if d < (a.radius + b.radius) * 0.5:
					stacked += 1
	Engine.time_scale = 1.0
	_check(pairs > 200, "minions stood near each other to watch (%d close pairs)" % pairs)
	var share := float(stacked) / maxf(1.0, float(pairs))
	_check(share < 0.02, "in a bot match minions don't stack (%d of %d close pairs overlap by half, %.1f%%)" % [stacked, pairs, share * 100.0])


func _minions() -> Array:
	var out := []
	for u in Game.units:
		if is_instance_valid(u) and u.alive and u is Minion:
			out.append(u)
	return out
