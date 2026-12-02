extends Node3D
## Headless test for N59 (audio part): offline, an enemy zone landing in the
## fog of war plays no "area_land" sound; one landing where the player's
## team can see, or an allied one, still does. Run from the project folder:
##   godot --headless --path . res://tests/area_land_fog_smoke.tscn
## Prints PASS/FAIL lines; exits 1 on any failure.

## Fog stand-in: the whole map is either seen or hidden by the player's team.
class FogVision extends Vision:
	var seen := false
	var eye := Eye.new()
	func _ready() -> void:
		pass
	func _process(_delta: float) -> void:
		pass
	func point_seen(_team: int, _p: Vector2, _radius := 0.0) -> bool:
		return seen
	func sight_sources(_team: int) -> Array:
		return [eye] if seen else []

class Eye extends Node3D:
	var sight_radius := 1000.0

var failures := 0
var heard: Array = []


func check(ok: bool, description: String) -> void:
	print(("PASS " if ok else "FAIL ") + description)
	if not ok:
		failures += 1


func _ready() -> void:
	Game.reset()
	Game.presentation = false
	Game.world = self
	var me := Champion.new()
	me.apply_data(load("res://data/glass.tres"), Game.TEAM_BLUE)
	add_child(me)
	var foe := Champion.new()
	foe.apply_data(load("res://data/glass.tres"), Game.TEAM_RED)
	add_child(foe)
	foe.position = Vector3(3, 0, 0)
	var ally := Champion.new()
	ally.apply_data(load("res://data/glass.tres"), Game.TEAM_BLUE)
	add_child(ally)
	Game.player = me
	var fog := FogVision.new()
	add_child(fog)
	add_child(fog.eye)
	Game.vision = fog
	Audio.enabled = true
	Audio.cull_distance = INF
	Audio.played.connect(func(s): heard.append(s))
	var spot := Vector3(2, 0, 0)

	fog.seen = false
	heard.clear()
	Audio._on_fx("area_land", foe, spot, {"ability": null})
	check(not heard.has("area_land"), "enemy zone landing in the fog is silent (heard %s)" % [heard])

	heard.clear()
	Audio._on_fx("area_land", ally, spot, {"ability": null})
	check(heard.has("area_land"), "allied zone landing in the fog is heard")

	fog.seen = true
	heard.clear()
	Audio._on_fx("area_land", foe, spot, {"ability": null})
	check(heard.has("area_land"), "enemy zone landing in sight is heard")

	Game.player = null
	fog.seen = false
	heard.clear()
	Audio._on_fx("area_land", foe, spot, {"ability": null})
	check(heard.has("area_land"), "with no local player (bot watch) every landing is heard")

	print("Area land fog failures: %d" % failures)
	get_tree().quit(1 if failures > 0 else 0)
