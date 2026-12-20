extends Node
## Headless test for the painted minimap art (ui/minimap_art.gd). Run from the
## project folder:
##   godot --headless --path . res://tests/minimap_art_smoke.tscn
## 1. Every map has its art, and its shape matches the area the minimap covers
##    there (a map reshaped since the bake fails here: rebake with
##    tools/minimap_art/).
## 2. The match HUD's minimap picks it up.
## 3. A picture whose shape doesn't match is skipped (the drawn map shows).
## Prints PASS/FAIL lines; exits 1 on any failure.

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	for map in MatchSetup.MAPS:
		await _check_map(map)
	_check(MinimapArt.for_map(MatchSetup.MAP_PRIME, Vector2(80, 20)) == null, "a picture of the wrong shape is skipped")
	_check(MinimapArt.for_map("no_such_map", Vector2(50, 50)) == null, "a map without art draws itself")
	var setup: MatchSetup = load("res://data/match_setup.tres")
	setup.mode = MatchSetup.Mode.CLASSIC
	Game.picked_team_size = 0
	Game.picked_map = ""
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _check_map(map: String) -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	setup.mode = MatchSetup.Mode.THREE_TEAMS if map == MatchSetup.MAP_DELTA else MatchSetup.Mode.CLASSIC
	Game.picked_champion = setup.blue_team[0]
	Game.picked_map = map
	Game.picked_team_size = 5 if map == MatchSetup.MAP_PRIME else 3
	get_tree().change_scene_to_file("res://main.tscn")
	for i in 5:
		await get_tree().process_frame
	_check(Game.map_id == map, "%s: match built on %s" % [map, Game.map_id])
	var half := Game.map_half + Minimap.MARGIN
	_check(ResourceLoader.exists(MinimapArt.DIR + map + ".png"), "%s: art file exists" % map)
	_check(MinimapArt.for_current_map(half) != null, "%s: art matches the minimap area %s" % [map, half])
	var mm: Minimap = null
	for n in get_tree().root.find_children("*", "Control", true, false):
		if n is Minimap:
			mm = n
	_check(mm != null and mm._art != null, "%s: the HUD minimap draws the art" % map)
