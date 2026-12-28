extends PanelContainer
## Selected Voyager strip under the grid, shared by offline selection and the
## online draft: the picked Voyager standing on a 3D pedestal in its idle
## animation (ui/voyager_pedestal.gd, lit in its class color), then its name,
## class and faction, the blurb, and its passive and Q W E R icons (hover one
## for what it does).

## Size of the pedestal stage, in Voyager select's layout units. Kept short so
## the card grid above still shows nine full rows at 1280 x 720.
const STAGE_SIZE := Vector2(200, 136)
const ICON := 34.0

var pedestal := VoyagerPedestal.new()
var summary := RichTextLabel.new()
var _title := RichTextLabel.new()
var _abilities := HFlowContainer.new()
var _text := VBoxContainer.new()


## One ability: its icon, key and name, with the full tooltip on hover.
class AbilityTile extends HBoxContainer:
	func _make_custom_tooltip(for_text: String) -> Object:
		return DarkRelay.tooltip(for_text, get_meta("icon"))


func _init() -> void:
	var line := StyleBoxFlat.new()
	line.bg_color = Color(0, 0, 0, 0)
	line.border_color = VoyagerSelectLayout.BORDER
	line.border_width_top = 1
	line.content_margin_top = 10
	add_theme_stylebox_override("panel", line)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", DarkRelay.SP_4)
	add_child(row)
	pedestal.name = "Pedestal"
	pedestal.custom_minimum_size = STAGE_SIZE
	pedestal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(pedestal)
	_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_text.add_theme_constant_override("separation", 6)
	row.add_child(_text)
	for l in [_title, summary]:
		l.bbcode_enabled = true
		l.fit_content = true
		l.scroll_active = false
		l.add_theme_font_size_override("normal_font_size", DarkRelay.FS_SMALL)
		l.add_theme_color_override("default_color", VoyagerSelectLayout.SOFT)
		_text.add_child(l)
	# The title and the abilities wrap in a narrow column, so long names never
	# push the strip wider than the grid.
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title.add_theme_font_override("bold_font", DarkRelay.display_font())
	_title.add_theme_font_size_override("bold_font_size", DarkRelay.FS_TITLE)
	summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_abilities.add_theme_constant_override("h_separation", DarkRelay.SP_4)
	_abilities.add_theme_constant_override("v_separation", DarkRelay.SP_1)
	_text.add_child(_abilities)


## Caps the text column so the strip fits the middle column.
func fit_width(width: float) -> void:
	summary.custom_minimum_size.x = clampf(width - STAGE_SIZE.x - 40.0, 300.0, 980.0)


## Shows `voyager` wearing `skin`, or `hint` when nobody is picked yet.
func display(voyager: ChampionData, hint := "", skin := "") -> void:
	pedestal.visible = voyager != null
	_title.visible = voyager != null
	_abilities.visible = voyager != null
	for c in _abilities.get_children():
		_abilities.remove_child(c)
		c.queue_free()
	if voyager == null:
		pedestal.show_voyager(null)
		summary.text = "[center][color=#%s]%s[/color][/center]" % [VoyagerSelectLayout.DIM.to_html(false), hint]
		summary.tooltip_text = ""
		return
	var col := VoyagerSelectLayout.class_color(voyager)
	pedestal.show_voyager(voyager, col, skin)
	_title.text = "[color=#%s][b]%s[/b][/color]   %s   [color=#%s]%s  ·  %s[/color]" % [
			VoyagerSelectLayout.TEXT.to_html(false), voyager.display_name, voyager.title,
			col.to_html(false), voyager.champion_class, voyager.faction]
	summary.text = voyager.description
	summary.tooltip_text = voyager.lore
	if voyager.passive != null:
		_abilities.add_child(_tile(voyager, voyager.passive))
	for ability in voyager.abilities:
		if ability != null:
			_abilities.add_child(_tile(voyager, ability))


func _tile(voyager: ChampionData, ability) -> Control:
	var tile := AbilityTile.new()
	tile.add_theme_constant_override("separation", DarkRelay.SP_2)
	tile.mouse_filter = Control.MOUSE_FILTER_PASS
	var icon := AbilityIcons.champion(voyager, ability)
	tile.set_meta("icon", icon)
	var key: String = "Passive" if ability is PassiveData else ability.key
	tile.tooltip_text = "%s\n%s" % [ability.display_name, AbilityText.passive_text(ability)] if ability is PassiveData else AbilityText.describe(ability)
	var pic := AbilityIcons.rect(icon, ICON)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_child(pic)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", -1)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.add_child(DarkRelay.caps_label(key, VoyagerSelectLayout.DIM))
	words.add_child(DarkRelay.label(ability.display_name, DarkRelay.FS_SMALL, VoyagerSelectLayout.TEXT))
	tile.add_child(words)
	return tile
