extends Node
## The match HUD's console (ui/match_console.gd): at every window size, HUD
## scale, minimap size and side, the items and the panel stay on its metal, the
## metal stays on the screen and clear of the minimap, the numbers match the
## pictures, and a click on the metal goes no further.

const MAPS := [3, 1]  ## Lanes: a square minimap, and The Spire's strip.
var failures := 0


func _ready() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	if not ok:
		print("FAIL ", what)
		failures += 1


func _run() -> void:
	_check_pictures()
	var keep := [Display.minimap_scale, Display.minimap_side]
	for lanes in MAPS:
		Game.lanes.clear()
		for i in lanes:
			Game.lanes.append(Lane.new(str(i), PackedVector3Array([Vector3.ZERO, Vector3.RIGHT])))
		var hud := Hud.new()
		hud.process_mode = Node.PROCESS_MODE_DISABLED
		add_child(hud)
		for window in [Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(3440, 1440)]:
			for factor in [0.9, 1.0, 1.5, 2.0]:
				get_window().size = window
				get_window().content_scale_factor = factor
				await get_tree().process_frame
				for side in Display.MINIMAP_SIDES:
					for percent in [Display.MINIMAP_SCALE_MIN, 100, Display.MINIMAP_SCALE_MAX]:
						Display.minimap_side = side
						Display.minimap_scale = percent
						hud._on_minimap_layout_changed()
						_check_layout(hud, "%d lanes %s x%.1f %s %d%%" % [lanes, window, factor, side, percent])
		if lanes == MAPS[0]:
			await _check_clicks(hud)
		hud.queue_free()
		await get_tree().process_frame
	Display.minimap_scale = keep[0]
	Display.minimap_side = keep[1]
	_check_stats()
	print("match console failures: ", failures)
	get_tree().quit(int(failures > 0))


## Each picture is as big as the code draws it, and keeps its mipmaps.
func _check_pictures() -> void:
	var s := Vector2(MatchConsole.SHADOW, MatchConsole.SHADOW)
	var frame := Vector2(MatchConsole.MAP_FRAME + MatchConsole.MAP_EDGE, MatchConsole.MAP_FRAME + MatchConsole.MAP_EDGE)
	var want := {"body": MatchConsole.BODY + s * Vector2(2, 1), "bridge": Vector2(40, MatchConsole.PANEL_HEIGHT + s.y),
		"rail": Vector2(150, MatchConsole.RAIL_H + s.y), "rail_lit": Vector2(150, MatchConsole.RAIL_H + s.y)}
	for side in Display.MINIMAP_SIDES:
		want["map_" + side] = Hud.MINIMAP_SQUARE + frame + s
		want["strip_" + side] = Hud.MINIMAP_STRIP + frame + s
	for piece in want:
		var tex: Texture2D = load(MatchConsole.DIR + piece + ".png")
		_check(tex != null and tex.get_size() == want[piece] * MatchConsole.DETAIL, "%s is %s" % [piece, want[piece]])
		_check(tex != null and tex.get_image().has_mipmaps(), piece + " has mipmaps")
	_check(ChampionPanel.PANEL_SIZE.y == MatchConsole.PANEL_HEIGHT, "the panel is as high as the metal under it")


func _check_layout(hud: Hud, at: String) -> void:
	var view := get_viewport().get_visible_rect()
	var console := hud._console
	var body := console._body
	var dock := console.map_box()
	var span := console.rail_span()
	_check(view.grow(0.5).encloses(body), at + ": the body is on the screen")
	_check(absf(body.end.y - view.end.y) < 0.5, at + ": the body runs to the screen's bottom edge")
	_check(view.grow(0.5).encloses(dock), at + ": the minimap's frame is on the screen")
	_check(span.y - span.x > MatchConsole.DOCK_GAP - 0.5, at + ": the body stays clear of the minimap (%.1f)" % (span.y - span.x))
	_check(console._map.is_equal_approx(hud._minimap.get_rect()), at + ": the frame is around the minimap")
	_check(body.grow(0.5).encloses(hud._items.get_global_rect()), at + ": the items are on the metal")
	_check(body.grow(0.5).encloses(hud._panel.get_global_rect()), at + ": the panel is on the metal")
	_check(not hud._items.get_global_rect().intersects(hud._panel.get_global_rect()), at + ": items and panel are apart")
	_check(hud._quick_buy.get_global_rect().end.y <= body.position.y + 0.5, at + ": Buy Next is above the metal")


## A click on bare metal stops there; one on the low rail reaches the ground.
func _check_clicks(hud: Hud) -> void:
	get_window().size = Vector2i(1920, 1080)
	get_window().content_scale_factor = 1.0
	Display.minimap_side = "right"
	Display.minimap_scale = 100
	await get_tree().process_frame
	hud._on_minimap_layout_changed()
	var console := hud._console
	var span := console.rail_span()
	_check(console._has_point(console._body.position + Vector2(208, 40)), "metal between items and stats takes clicks")
	_check(console._has_point(console.map_box().position + Vector2(2, 90)), "the minimap's frame takes clicks")
	_check(not console._has_point(Vector2((span.x + span.y) / 2.0, 1078)), "the rail lets clicks through")
	_check(not console._has_point(Vector2(960, 500)), "the field is open")
	# The player controller reads the mouse itself (held right button, aimed
	# casts, attack-move, pings) and asks the HUD, not the console.
	for spot in [[console._body.position + Vector2(208, 40), true], [console.map_box().position + Vector2(2, 90), true],
			[Vector2((span.x + span.y) / 2.0, 1078), false]]:
		_check(hud.mouse_over_ui(spot[0]) == spot[1], "the controller is told about the metal at %s" % spot[0])


## Stats that only some builds have wrap to two lines at most.
func _check_stats() -> void:
	var panel := ChampionPanel.new()
	add_child(panel)
	var font := panel.get_theme_default_font()
	_check(panel._wrap_stats(PackedStringArray(), font, 114.0).is_empty(), "no extra stats, no lines")
	_check(panel._wrap_stats(PackedStringArray(["LS 21%"]), font, 114.0).size() == 1, "one extra stat, one line")
	var all := PackedStringArray(["Pace 30", "SCrit 40%", "Crit x2.00", "LS 21%", "Pen 30%+12", "EPen 15%"])
	var lines := panel._wrap_stats(all, font, 114.0)
	_check(lines.size() == 2 and "  ".join(lines) == "  ".join(all), "many extra stats, two lines, none lost")
	# The longest usual score line stays clear of the minion count beside it.
	var score := DarkRelay.display_font(true).get_string_size("18/12/25", HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	var cs := font.get_string_size("CS 412", HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	_check(score <= 70.0 and score + cs + 4.0 <= 114.0, "18/12/25 and CS 412 fit on one line (%.0f and %.0f)" % [score, cs])
	panel.queue_free()
