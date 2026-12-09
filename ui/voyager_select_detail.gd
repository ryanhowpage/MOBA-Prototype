extends HBoxContainer
## Selected Voyager summary shared by offline selection and the online draft.

var portrait := TextureRect.new()
var summary := RichTextLabel.new()


func _init() -> void:
	add_theme_constant_override("separation", 10)
	portrait.custom_minimum_size = Vector2(56, 56)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(portrait)
	summary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	summary.bbcode_enabled = true
	summary.fit_content = true
	summary.scroll_active = false
	summary.add_theme_font_size_override("normal_font_size", 15)
	summary.add_theme_font_size_override("bold_font_size", 17)
	add_child(summary)


func display(voyager: ChampionData, hint := "") -> void:
	portrait.texture = AbilityIcons.portrait(voyager)
	portrait.visible = voyager != null
	if voyager == null:
		summary.text = hint
		summary.tooltip_text = ""
		return
	var abilities := PackedStringArray()
	for ability in voyager.abilities:
		if ability != null:
			abilities.append("%s  %s" % [ability.key, ability.display_name])
	summary.text = "[b]%s[/b]  %s  ·  %s  ·  %s\n%s\n%s" % [
			voyager.display_name, voyager.title, voyager.class_and_style(), voyager.faction,
			voyager.description, "     ".join(abilities)]
	summary.tooltip_text = voyager.lore
