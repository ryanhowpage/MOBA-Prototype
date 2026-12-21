extends Node
## Headless test for the custom cursors (core/game_cursor.gd):
##   godot --headless --path . res://tests/game_cursor_smoke.tscn
## Checks every look has its 32/64/128 px images with a see-through
## background, sizes follow the window height and the Settings scale (32 px
## at 1080p, 64 px at 4K, clamped), resized images keep their size and
## hotspots stay inside them, and the look picked from a player controller's
## state: default, attack on an enemy or neutral, ally on an ally, target
## while a ward, teleport, calldown or charge is aimed, attack-move while it
## waits for its click. Prints PASS/FAIL lines; exits 1 on any failure.

class FakeUnit extends Node:
	var team := 0
	var charging := false
	func is_charging() -> bool:
		return charging

var _failures := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	for which in GameCursor.LOOKS:
		for s in GameCursor.DRAWN_SIZES:
			var tex := load("res://art/cursors/%s_%d.png" % [which, s]) as Texture2D
			_check(tex != null and tex.get_width() == s and tex.get_height() == s, "%s_%d.png is %d px square" % [which, s, s])
			if tex != null:
				var img := tex.get_image()
				if img.is_compressed():
					img.decompress()
				_check(img.get_pixel(s - 1, 0).a < 0.05, "%s_%d.png has a see-through corner" % [which, s])
		for size in [24, 32, 40, 64, 96, 128]:
			var img := GameCursor.image_for(which, size)
			_check(img != null and img.get_width() == size and img.get_format() == Image.FORMAT_RGBA8, "%s builds at %d px" % [which, size])
			var h := GameCursor.hotspot_for(which, size)
			_check(h.x >= 0 and h.y >= 0 and h.x < size and h.y < size, "%s hotspot inside at %d px" % [which, size])
	_check(GameCursor.size_for(1080, 100) == 32, "32 px at 1080p")
	_check(GameCursor.size_for(2160, 100) == 64, "64 px at 4K")
	_check(GameCursor.size_for(1440, 100) == 42 or GameCursor.size_for(1440, 100) == 44, "about 43 px at 1440p")
	_check(GameCursor.size_for(2160, 200) == GameCursor.MAX_PX, "4K at 200% is the max size")
	_check(GameCursor.size_for(480, 50) == GameCursor.MIN_PX, "never below the min size")
	_check(GameCursor.hotspot_for("target", 64) == Vector2(32, 32), "reticle hotspot is its center")
	_check(GameCursor.hotspot_for("default", 32) == Vector2(2, 2), "arrow hotspot is its tip")

	var pc := PlayerController.new()
	add_child(pc)
	var champ := FakeUnit.new()
	add_child(champ)
	pc.champ = champ
	_check(GameCursor.look_for_controller(pc) == "default", "default with nothing under the cursor")
	pc._hover = HoverOutline.new()
	pc.add_child(pc._hover)
	var other := FakeUnit.new()
	add_child(other)
	pc._hover.target = other
	_check(GameCursor.look_for_controller(pc) == "ally", "ally look on a teammate")
	other.team = 1
	_check(GameCursor.look_for_controller(pc) == "attack", "attack look on an enemy")
	other.team = 3
	_check(GameCursor.look_for_controller(pc) == "attack", "attack look on a neutral monster")
	pc._hover.target = null
	pc._awaiting_attack_move = true
	_check(GameCursor.look_for_controller(pc) == "attack_move", "attack-move look while it waits")
	pc._awaiting_attack_move = false
	pc.teleport_picking = true
	_check(GameCursor.look_for_controller(pc) == "target", "reticle while picking a teleport")
	pc.teleport_picking = false
	pc.aimed_calldown = 1
	_check(GameCursor.look_for_controller(pc) == "target", "reticle while aiming a calldown")
	pc.aimed_calldown = -1
	champ.charging = true
	_check(GameCursor.look_for_controller(pc) == "target", "reticle while charging an ability")
	champ.charging = false
	_check(GameCursor.look_for_controller(pc) == "default", "back to default")
	var ward := WardPreview.new()
	pc._ward_preview = ward
	_check(GameCursor.look_for_controller(pc) == "target", "reticle while a ward is aimed")
	ward.free()
	_check(GameCursor.look_for_controller(pc) == "default", "a freed ward preview doesn't keep the reticle")
	pc._ward_preview = null
	pc._hover.free()
	_check(GameCursor.look_for_controller(pc) == "default", "a freed hover outline is skipped")
	pc._hover = null

	var b := Button.new()
	_check(GameCursor._clickable(b), "an enabled button is clickable")
	b.disabled = true
	_check(not GameCursor._clickable(b), "a disabled button is not")
	b.free()
	var panel := Panel.new()
	_check(not GameCursor._clickable(panel), "a plain panel is not")
	panel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_check(GameCursor._clickable(panel), "a control asking for the hand is")
	panel.free()

	var was_on := GameCursor.enabled
	var was_scale := GameCursor.scale_pct
	var was_path := GameCursor.settings_path
	GameCursor.settings_path = "user://game_cursor_smoke_settings.cfg"
	GameCursor.set_scale_pct(999)
	_check(GameCursor.scale_pct == GameCursor.SCALE_MAX, "scale clamps to the max")
	GameCursor.set_enabled(false)
	GameCursor.enabled = true
	GameCursor._load_settings()
	_check(not GameCursor.enabled and GameCursor.scale_pct == GameCursor.SCALE_MAX, "settings save and load")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameCursor.settings_path))
	GameCursor.settings_path = was_path
	GameCursor.enabled = was_on
	GameCursor.scale_pct = was_scale

	print("game_cursor_smoke: %s (%d failures)" % ["PASS" if _failures == 0 else "FAIL", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if ok:
		print("PASS ", what)
	else:
		_failures += 1
		print("FAIL ", what)
