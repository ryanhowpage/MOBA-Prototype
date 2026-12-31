extends Node
## The display face (DarkRelay.display_font, our own Relay Gate) can draw every
## plain character, keeps numbers one width so counters don't jump, borrows
## accented letters from Inter, and is what buttons use.


func _ready() -> void:
	var bad := PackedStringArray()
	for bold in [false, true]:
		var font := DarkRelay.display_font(bold) as FontVariation
		if font == null or not str(font.base_font.resource_path).contains("RelayGate"):
			bad.append("display_font(%s) isn't Relay Gate" % bold)
			continue
		for code in range(33, 127):
			if not font.base_font.has_char(code):
				bad.append("no glyph for '%s'" % char(code))
		var zero := font.get_string_size("0000000000", HORIZONTAL_ALIGNMENT_LEFT, -1, 100).x
		for d in range(1, 10):
			if absf(font.get_string_size(str(d).repeat(10), HORIZONTAL_ALIGNMENT_LEFT, -1, 100).x - zero) > 0.5:
				bad.append("digit %d isn't as wide as 0" % d)
		if not font.has_char("é".unicode_at(0)):
			bad.append("no fallback for accented letters")
	var theme := DarkRelay.ui_theme()
	for type in ["Button", "OptionButton"]:
		if theme.get_font("font", type) != DarkRelay.display_font():
			bad.append("%s isn't in the display face" % type)
	for line in bad:
		push_error(line)
	print("game_font_smoke: ", "PASS" if bad.is_empty() else "FAIL " + ", ".join(bad))
	get_tree().quit(0 if bad.is_empty() else 1)
