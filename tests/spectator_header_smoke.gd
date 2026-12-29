extends Node
## Run headless with res://tests/spectator_header_smoke.tscn.

func _ready() -> void:
	var board := SpectatorScoreboard.new()
	add_child(board)
	var font := board.get_theme_default_font()
	var failures := 0
	for delta_layout in [true, false]:
		var available := (SpectatorScoreboard.WIDTH_THREE - 40.0) / 3.0 - 16.0 if delta_layout else (SpectatorScoreboard.WIDTH - SpectatorScoreboard.MID) / 2.0 - 10.0 - 254.0
		var fs := 15 if delta_layout else 16
		var facts_fs := 13 if delta_layout else 15
		# In the mirrored layout only the towers border the name.
		for facts in (["4 kills   12.5k   0 towers", "38 kills   128.4k   11 towers"] if delta_layout else ["1 tower", "11 towers"]):
			var width := SpectatorScoreboard._name_width(font, available, facts, facts_fs)
			var used := font.get_string_size(facts, HORIZONTAL_ALIGNMENT_LEFT, -1, facts_fs).x
			for team in ["Iron Comets", "W".repeat(20)]:
				for out in [false, true]:
					var text := SpectatorScoreboard._fit_header(font, team, out, fs, width)
					var suffix := "  (out)" if out else ""
					var fits := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x <= width
					var correct := text == "Iron Comets" + suffix if team == "Iron Comets" else text.ends_with("…" + suffix)
					if not fits or not correct or width + 8.0 + used > available:
						push_error("Header failed: %s | %s, width %s, out %s" % [text, facts, width, out])
						failures += 1
	print("Spectator headers: %d failures in 16 cases" % failures)
	get_tree().quit(1 if failures else 0)
