extends Node
## Headless test for the Voyager moment effects (visuals/moment_fx.gd). Run
## from the project folder:
##   godot --headless --path . res://tests/moment_fx_smoke.tscn
## 1. Every Voyager in a match gets a MomentFx.
## 2. Leveling up draws the gold level-up cue (no bare circle: ring motes and
##    rising chevrons).
## 3. Learning a rank draws a cue in that ability's own colors.
## 4. Dying draws a death burst where the Voyager fell; respawning draws the
##    team pad under the Voyager.
## 5. Buying an item draws coins; selling it draws falling coins.
## 6. An enemy dying or leveling up in the fog of war draws nothing.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

var _failures := 0
var _made: Array = []


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	_run()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _on_node_added(n: Node) -> void:
	if n.is_in_group("ability_fx"):
		_made.append(n)


## Effect roots made since `from` that still exist, under `parent` (or in
## the world when null).
func _roots(from: int, parent = null) -> Array:
	return _made.slice(from).filter(func(n): return is_instance_valid(n) and (parent == null or n.get_parent() == parent))


func _particles(roots: Array) -> int:
	var n := 0
	for r in roots:
		n += r.find_children("*", "CPUParticles3D", true, false).size()
	return n


func _place(u, at: Vector3) -> void:
	if not u.alive:
		u.revive_now()
	u.global_position = Vector3(at.x, u.global_position.y, at.z)
	u._last_pos = u.global_position
	u.stop()


func _run() -> void:
	AbilityFx.force = true
	get_tree().node_added.connect(_on_node_added)
	Game.picked_champion = load("res://data/rivet.tres")
	Game.picked_team_size = 2
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	while Game.player == null:
		await _frames(1)
	for n in get_tree().current_scene.get_children():
		if n is BotAI:
			n.process_mode = Node.PROCESS_MODE_DISABLED
	await _wait(0.5)
	var p: Champion = Game.player
	var champs := Game.units.filter(func(u): return u.is_champion)
	var dressed := champs.filter(func(u): return u.get_node_or_null("MomentFx") is MomentFx)
	_check(champs.size() >= 4 and dressed.size() == champs.size(), "every Voyager has a MomentFx (%d of %d)" % [dressed.size(), champs.size()])
	_place(p, Vector3(-6, 0, 0))
	await _frames(3)

	print("\n== Level up")
	var before := _made.size()
	var lv := p.level
	p.gain_xp(p.xp_to_next() + 1.0)
	await _frames(3)
	var made := _roots(before, p)
	_check(p.level == lv + 1 and made.size() >= 1, "leveling up draws a cue on the Voyager (%d roots)" % made.size())
	_check(_particles(made) >= 3, "with ring motes, rising chevrons and a spark halo (%d emitters)" % _particles(made))

	print("\n== Rank learned")
	before = _made.size()
	var key := ""
	for k in ["Q", "W", "E"]:
		if p.can_level_ability(k):
			key = k
			break
	_check(key != "" and p.order_level_ability(key), "a rank can be learned")
	await _frames(3)
	made = _roots(before, p)
	_check(made.size() >= 1, "learning a rank draws a cue on your Voyager")
	var rec := FxCatalog.recipe("rivet:" + key)
	var cols := []
	for r in made:
		for e in r.find_children("*", "CPUParticles3D", true, false):
			cols.append(e.color_ramp.get_color(0))
	_check(cols.any(func(c): return c.is_equal_approx(rec.color) or c.is_equal_approx(rec.accent) or c.is_equal_approx(Color(rec.color.lightened(0.25), rec.color.a))),
		"in that ability's own colors")

	print("\n== Death and respawn")
	before = _made.size()
	p.take_damage(99999.0, null)
	await _frames(3)
	_check(not p.alive, "the Voyager died")
	made = _roots(before, Game.world)
	var drawn := 0
	for r in made:
		drawn += r.find_children("*", "GeometryInstance3D", true, false).size()
	_check(made.size() >= 1 and drawn >= 3, "dying draws a burst in the world (%d draws)" % drawn)
	before = _made.size()
	p.revive_now()
	await _frames(3)
	made = _roots(before, p)
	_check(made.size() >= 1 and made[0].find_children("CueMarker*", "MeshInstance3D", true, false).size() == 1,
		"respawning draws the team pad under the Voyager")

	print("\n== Shop")
	_place(p, p.spawn_point)
	p.gold = 5000.0
	await _wait(0.3)
	before = _made.size()
	_check(p.order_buy("cloth_vest"), "an item can be bought at the fountain")
	await _wait(0.25)
	made = _roots(before, p)
	_check(made.size() >= 1, "buying draws coins on your Voyager")
	var slot := -1
	for i in p.inventory.slots.size():
		if p.inventory.slots[i] != null and p.inventory.slots[i].id == "cloth_vest":
			slot = i
	before = _made.size()
	_check(slot >= 0 and p.order_sell(slot), "the item can be sold")
	await _wait(0.25)
	_check(_roots(before, p).size() >= 1, "selling draws falling coins")

	print("\n== Fog of war")
	var enemy: Champion = null
	for u in Game.units:
		if u.is_champion and u.team != p.team:
			enemy = u
			break
	_place(p, Vector3(-6, 0, 0))
	_place(enemy, enemy.spawn_point + Vector3(0, 0, 4))
	await _wait(0.5)
	_check(not Game.can_see(p.team, enemy), "the enemy is in the fog")
	before = _made.size()
	enemy.gain_xp(enemy.xp_to_next() + 1.0)
	enemy.take_damage(99999.0, null)
	await _frames(5)
	_check(_roots(before).is_empty(), "its level up and death draw nothing for the player (%d)" % _roots(before).size())

	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)
