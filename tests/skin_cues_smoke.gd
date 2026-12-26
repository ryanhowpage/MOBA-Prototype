extends Node3D
## Headless test for the higher tier skins' extra sounds (core/skin_cues.gd):
##   godot --headless --path . res://tests/skin_cues_smoke.tscn
## Checks that every file belongs to a skin and a cue, and that a heartbeat
## needs a badly hurt enemy near the player.
## Exits 1 on any failure.

const DIR := "res://audio/sfx/skin_cues/"

var _failures := 0


func _ready() -> void:
	Game.reset()
	Game.world = self
	var found := 0
	for f in ResourceLoader.list_directory(DIR):
		var name := f.get_basename()
		var cue := name.get_slice("_", name.get_slice_count("_") - 1)
		_check(cue in ["kill", "heart"], name + " is a cue the game plays")
		_check(VoyagerSkins.catalog().has(name.trim_suffix("_" + cue)), name + " belongs to a skin")
		_check(SkinCues.file(name.trim_suffix("_" + cue), cue) != "", name + " is found")
		found += 1
	_check(found >= 2, "there are cues to check")
	_check(SkinCues.file("", "kill") == "" and SkinCues.file("umbra_the_count", "kill") == "", "no file, no cue")
	var me := _voyager("umbra", Game.TEAM_BLUE, Vector3.ZERO)
	var friend := _voyager("glass", Game.TEAM_BLUE, Vector3(2, 0, 0))
	var foe := _voyager("sable", Game.TEAM_RED, Vector3(4, 0, 0))
	Game.player = me
	friend.hp = friend.max_hp * 0.1
	_check(SkinCues.weakest(me) == 1.0, "a hurt friend and a healthy foe make no heartbeat")
	foe.hp = foe.max_hp * 0.2
	_check(is_equal_approx(SkinCues.weakest(me), 0.2), "a badly hurt foe nearby is heard")
	var copy := Decoy.new()
	copy.setup(foe, Game.TEAM_RED, 5.0)
	copy.hp = copy.max_hp * 0.1
	add_child(copy)
	copy.global_position = Vector3(3, 0, 0)
	if not Game.units.has(copy):
		Game.units.append(copy)
	_check(is_equal_approx(SkinCues.weakest(me), 0.1), "so is its decoy, which looks the same")
	Game.units.erase(copy)
	copy.free()
	foe.global_position.x = SkinCues.NEAR + 1.0
	_check(SkinCues.weakest(me) == 1.0, "one too far away isn't")
	foe.global_position.x = 4.0
	foe.alive = false
	_check(SkinCues.weakest(me) == 1.0, "a dead one isn't")
	print("SKIN CUES SMOKE: %d failure(s)" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


func _voyager(id: String, team: int, pos: Vector3) -> Champion:
	var c := Champion.new()
	c.apply_data(load("res://data/%s.tres" % id), team)
	add_child(c)
	c.global_position = pos
	if not Game.units.has(c):
		Game.units.append(c)
	return c


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("  FAIL ", what)
