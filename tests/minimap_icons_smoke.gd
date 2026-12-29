extends Node
## Headless test: the Siege Walker and the captured Salvage Hauler get their
## own minimap marks (ui/minimap_icons.gd) instead of the shared diamond, and
## Repair Nodes and countdowns draw.
## Run from the project folder:
##   godot --headless --path . res://tests/minimap_icons_smoke.tscn
## Prints PASS/FAIL lines; exits 1 on any failure.

var failures := 0
var drawn := 0


class Canvas extends Control:
	var owner_test
	func _draw() -> void:
		MinimapIcons.walker(self, Vector2(20, 20), Game.team_color(Game.TEAM_BLUE))
		MinimapIcons.hauler(self, Vector2(40, 20), Game.team_color(Game.TEAM_RED))
		MinimapIcons.repair_node(self, Vector2(10, 10), true)
		MinimapIcons.repair_node(self, Vector2(54, 10), false)
		MinimapIcons.countdown(self, get_theme_default_font(), Vector2(30, 10), 12.3)
		owner_test.drawn += 1


func check(ok: bool, description: String) -> void:
	print(("PASS " if ok else "FAIL ") + description)
	if not ok:
		failures += 1


func _ready() -> void:
	var canvas := Canvas.new()
	canvas.owner_test = self
	canvas.size = Vector2(64, 40)
	add_child(canvas)
	canvas.queue_redraw()
	for i in 5:
		await get_tree().process_frame
	check(drawn > 0, "both icons draw on a canvas")
	var src := FileAccess.get_file_as_string("res://ui/minimap.gd")
	check(src.contains("MinimapIcons.walker(self, p, col)"), "Siege Walker units use the walker mark")
	check(src.contains("MinimapIcons.walker(self, to_map(walker.pos)"), "online Siege Walker markers use the walker mark")
	check(src.contains("MinimapIcons.hauler(self, p, col)"), "captured Salvage Haulers use the hauler mark")
	check(not src.contains("_diamond(to_map(walker.pos)"), "walker markers no longer use the diamond")
	print("Minimap icons failures: %d" % failures)
	get_tree().quit(1 if failures > 0 else 0)
