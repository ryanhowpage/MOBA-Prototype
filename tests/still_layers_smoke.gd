extends Node
## Run headless with res://tests/still_layers_smoke.tscn. The minimap and the
## Voyager panel keep what rarely changes on a layer that is drawn again only
## when it does (Minimap._still_state, ChampionPanel._still_state). Each kind of
## change has to reach that layer, and standing still must not redraw it.

var failed := 0
var draws := {}


func _ready() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	if not ok:
		failed += 1
		push_error(what)
	print(("PASS  " if ok else "FAIL  ") + what)


func _run() -> void:
	var tree := get_tree()
	reparent(tree.root)
	tree.current_scene = null
	var setup: MatchSetup = load("res://data/match_setup.tres")
	setup.mode = MatchSetup.Mode.CLASSIC
	Game.picked_map = MatchSetup.MAP_PRIME
	Game.picked_team_size = 5
	Game.picked_champion = setup.blue_team[0]
	tree.change_scene_to_file("res://main.tscn")
	for i in 400:
		await tree.process_frame
		if Game.player != null and Game.world != null and tree.root.find_children("*", "MatchLoading", true, false).is_empty():
			break
	Game.world.process_mode = Node.PROCESS_MODE_DISABLED
	var map := Minimap.new()
	var panel := ChampionPanel.new()
	for c: Control in [map, panel]:
		c.champ = Game.player
		add_child(c)
		c.size = Vector2(240, 240)
		c._still_rate = RedrawRate.new(0.0001)  # no safety redraws while counting
		c._still_rate.due()
		draws[c] = 0
		c._still.draw.connect(func(): draws[c] += 1)
	await _settle()
	_check(draws[map] >= 1 and draws[panel] >= 1, "both layers are drawn at first")
	_check(await _redraws(map, func(): pass) == 0 and await _redraws(panel, func(): pass) == 0, "nothing changed, nothing is drawn again")

	var p = Game.player
	for field in ["attack_damage", "ability_power", "armor", "energy_resist", "attack_speed", "ability_haste", "move_speed", "crit_chance",
			"kills", "deaths", "assists", "cs", "gold", "spell_crit_chance", "crit_damage", "spell_crit_damage", "lifesteal", "armor_pen",
			"energy_pen", "flat_armor_pen", "flat_energy_pen", "tenacity"]:
		_check(await _redraws(panel, func(): p.set(field, p.get(field) + 1)) > 0, "the panel shows a new %s" % field)

	var camp = Game.map_info.camps[0]
	var team: int = Game.viewer_team()
	camp._seen_up[team] = false
	_check(await _redraws(map, func(): camp.known_spawn_at[team] = Game.match_time + 30.0) > 0, "the minimap counts down to a camp's return")
	_check(await _redraws(map, func(): camp.known_spawn_at[team] = Game.match_time + 12.0) > 0, "and follows the seconds")
	var node = Game.map_info.repair_nodes[0]
	_check(await _redraws(map, func(): node.known_ready_at[team] = Game.match_time + 20.0) > 0, "a used Repair Node shows")
	var jammer = Game.jammers[0]
	_check(await _redraws(map, func(): jammer.progress += 0.1) > 0, "a Jammer's capture shows")
	_check(await _redraws(map, func(): jammer.captured = true) > 0, "a captured Jammer shows")
	_check(await _redraws(map, func(): map.size = Vector2(300, 300)) > 0, "a new size is drawn")
	print("ALL PASSED: 0 failure(s)" if failed == 0 else "%d FAILURE(S)" % failed)
	tree.quit(1 if failed else 0)


## How often `c`'s layer is drawn once `change` has happened.
func _redraws(c: Control, change: Callable) -> int:
	draws[c] = 0
	change.call()
	await _settle()
	return draws[c]


## Long enough for the minimap's 30 looks a second.
func _settle() -> void:
	await get_tree().create_timer(0.12).timeout
	await get_tree().process_frame
