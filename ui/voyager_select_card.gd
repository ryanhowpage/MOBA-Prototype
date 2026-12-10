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
	portrait.texture = AbilityIcons.portrait(d)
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
	var name_label := DarkRelay.label(d.display_name, 13, VoyagerSelectLayout.TEXT)
	name_label.name = "NameLabel"
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	box.add_child(name_label)
	var cls := DarkRelay.label(d.champion_class, 11, VoyagerSelectLayout.DIM)
	cls.name = "ClassLabel"
	cls.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	box.add_child(cls)
	if show_stats:
		var ranged := "melee" if d.attack_style() == "Melee" else "range %.1f" % d.attack_range
		cls.tooltip_text = "%s · %s · %d HP  %d KIN  %s" % [d.class_and_style(), d.faction, int(d.max_hp), int(d.attack_damage), ranged]
	return card


## The card's panel: hull fill, a 2 px ring (gold when hovered or picked).
static func style(highlighted: bool) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = VoyagerSelectLayout.CARD
	sb.border_color = VoyagerSelectLayout.GOLD if highlighted else VoyagerSelectLayout.CARD
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(5)
	sb.set_content_margin_all(0)
	return sb


## Sets the class line ("Engage", "Banned", "Engage · Taken").
static func set_tag(card: Control, text: String) -> void:
	var cls := card.find_child("ClassLabel", true, false) as Label
	if cls != null:
		cls.text = text
