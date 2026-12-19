extends Node
## godot --headless --path . res://tests/learned_builds_smoke.tscn

const PASSIVE_BUILDS := {
	"kite": ["hairtrigger_carbine", "overclock_rail"],
	"ion": ["nova_lattice", "zenith_orb"],
	"sharkbite": ["leech_core"],
	"hush": ["void_siphon", "blazing_codex"],
}

var failures := 0


func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)


func _ready() -> void:
	var catalog: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Shop.BUILD_CANDIDATES))
	var builds: ChampionBuilds = load(Shop.CHAMPION_BUILDS_PATH)
	for key in builds.builds:
		var options: Array = catalog[key]
		var data: Resource = load("res://data/%s.tres" % key)
		var paths := Shop.recommended_paths(data)
		var extra := 1 if PASSIVE_BUILDS.has(key) else 0
		check(options.size() >= paths.size() and options.size() <= paths.size() + 4 + extra, key)
		if extra == 1:
			check(options.any(func(c): return not c.recommended and PASSIVE_BUILDS[key].all(
				func(id): return c.items.has(id))), key + " passive build")
		for c in options:
			check(Shop._valid_build(c.items), "Illegal path: %s %s" % [key, c.id])
		for i in paths.size():
			var original := ChampionBuilds.path_items(paths[i])
			check(options[i].recommended and options[i].items.all(func(id): return original.has(id)), key + " path")

	var astro: Resource = load("res://data/astronaut.tres")
	var a := RandomNumberGenerator.new()
	var b := RandomNumberGenerator.new()
	a.seed = 415
	b.seed = 415
	var before := Shop.bot_build_path(astro, a)
	var first: Dictionary = catalog.astronaut[0]
	var second: Dictionary = catalog.astronaut[1]
	var fixture := "user://builds_fixture.json"
	var file := FileAccess.open(fixture, FileAccess.WRITE)
	file.store_string(JSON.stringify({"scores": {"astronaut": {first.id: 1000, second.id: -1000, "unknown": 5000}}}))
	file.close()
	check(Shop.load_build_weights(fixture), "load fixture")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(fixture))
	check(BotTuning.override_team(1, "learned_builds", "true"), "team override")
	check(BotTuning.for_team(1).learned_builds and not BotTuning.for_team(0).learned_builds, "isolated")
	var off := Shop.bot_build_path(astro, b, -1, self if BotTuning.for_team(0).learned_builds else null)
	check(before == off and a.state == b.state and not has_meta("bot_build_id"), "disabled path and RNG")
	var sim := preload("res://tests/bot_sim.gd").new()
	for team in [0, 1]:
		var c := Champion.new()
		c.apply_data(astro, team)
		c.alive = false  # dead champions can shop without a fountain
		add_child(c)
		var bot := BotAI.new()
		bot.champ = c
		bot._rng.seed = 415
		bot._shop()
		var row: Dictionary = sim._inventories()[team][0]
		if team == 0:
			check(not row.has("build_id") and c.build_path == before, "baseline inventory")
		else:
			check(row.get("build_id") in [first.id, second.id], "learned inventory")
		bot.free()
		c.free()
	sim.free()
	var rare := 0
	for i in 1000:
		var ids := Shop.bot_build_path(astro, b, -1, self)
		var id = get_meta("bot_build_id", "")
		check((id == first.id and ids == first.items) or (id == second.id and ids == second.items), "valid ID")
		rare += int(id == second.id)
		ids.clear()
	check(rare > 30 and rare < 130, "default uniform floor with extreme scores")
	var missing: Resource = load("res://data/epoch.tres")
	a.seed = 77
	b.seed = 77
	check(Shop.bot_build_path(missing, a) == Shop.bot_build_path(missing, b, -1, self) and a.state == b.state,
		"missing weights use unchanged fallback")
	print("LEARNED BUILDS: %d failures" % failures)
	get_tree().quit(1 if failures else 0)
