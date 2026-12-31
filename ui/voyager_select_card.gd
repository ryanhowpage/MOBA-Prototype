extends RefCounted
## One Voyager card in the Voyager select grid: a class-colored bar on top,
## a small square portrait, then the name and class. Callers set the panel
## style with `style()` (gold ring when hovered or picked).

const BAR_HEIGHT := 4


static func build(d: ChampionData, minimum: Vector2, portrait_side: int, show_stats: bool) -> PanelContainer:
	var card := PanelContainer.new()
	card.custom_minimum_size = minimum
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	card.clip_contents = true
	card.add_theme_stylebox_override("panel", style(false))

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(col)
	var bar := ColorRect.new()
	bar.name = "ClassBar"
	bar.color = VoyagerSelectLayout.class_color(d)
	bar.custom_minimum_size = Vector2(0, BAR_HEIGHT)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(bar)

	var pad := MarginContainer.new()
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right", "top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 4 if side != "left" else 5)
	col.add_child(pad)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_child(row)

	var portrait := TextureRect.new()
	portrait.texture = AbilityIcons.broadcast_portrait(d)
	portrait.material = AbilityIcons.sharp_material()
	portrait.custom_minimum_size = Vector2(portrait_side, portrait_side)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(portrait)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(box)
	var name_label := DarkRelay.label(d.display_name, DarkRelay.FS_SMALL, VoyagerSelectLayout.TEXT)
	name_label.name = "NameLabel"
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_label.tooltip_text = d.display_name
	box.add_child(name_label)
	var cls := DarkRelay.label(d.champion_class, DarkRelay.FS_MICRO, VoyagerSelectLayout.DIM)
	cls.name = "ClassLabel"
	cls.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	box.add_child(cls)
	# Long names ("The Drone Druid") step the font down to fit the card, and
	# wrap onto two lines when even that is too wide, instead of "The Dron...".
	name_label.resized.connect(fit_name.bind(name_label, cls))
	if show_stats:
		var ranged := "Melee" if d.attack_style() == "Melee" else "Range %.1f" % d.attack_range
		cls.tooltip_text = "%s · %s · %d HP  %d KIN  %s" % [d.class_and_style(), d.faction, int(d.max_hp), int(d.attack_damage), ranged]
	return card


## Sizes the name for the width the card gives it: 13 px down to 11 px on
## one line, else two lines at 11 px with a 10 px class line under them.
## The full name stays in the tooltip.
static func fit_name(name_label: Label, cls: Label) -> void:
	var room := name_label.size.x
	var full := name_label.tooltip_text
	if room <= 1.0 or full == "":
		return
	var size := fit_font_size(name_label, full, room, 13, 11)
	var font := name_label.get_theme_font("font")
	var text := full
	if font.get_string_size(full, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > room and full.contains(" "):
		# Break before the last word that still fits on the first line.
		var words := full.split(" ")
		var first := words[0]
		var i := 1
		while i < words.size() - 1 and font.get_string_size(first + " " + words[i], HORIZONTAL_ALIGNMENT_LEFT, -1, size).x <= room:
			first += " " + words[i]
			i += 1
		text = first + "\n" + " ".join(words.slice(i))
	var wrap := text != full
	if name_label.text == text and name_label.get_theme_font_size("font_size") == size:
		return
	name_label.text = text
	name_label.add_theme_font_size_override("font_size", size)
	name_label.add_theme_constant_override("line_spacing", -4 if wrap else 0)
	cls.add_theme_font_size_override("font_size", 10 if wrap else 11)


## The largest font size from `largest` down to `smallest` at which `text`
## fits in `room` pixels on `label`'s font (the smallest if none fits).
static func fit_font_size(label: Label, text: String, room: float, largest: int, smallest: int) -> int:
	var font := label.get_theme_font("font")
	for size in range(largest, smallest - 1, -1):
		if font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x <= room:
			return size
	return smallest


## The card's panel: hull fill, a 2 px ring (gold when hovered or picked).
static func style(highlighted: bool) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = VoyagerSelectLayout.CARD
	sb.border_color = VoyagerSelectLayout.GOLD if highlighted else VoyagerSelectLayout.CARD
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(DarkRelay.R_CTL)
	sb.corner_detail = 1
	sb.set_content_margin_all(0)
	return sb


## Sets the class line ("Engage", "Banned", "Engage · Taken").
static func set_tag(card: Control, text: String) -> void:
	var cls := card.find_child("ClassLabel", true, false) as Label
	if cls != null:
		cls.text = text
