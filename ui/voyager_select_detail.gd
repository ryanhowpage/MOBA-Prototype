extends PanelContainer
## Selected Voyager strip under the grid, shared by offline selection and the
## online draft: the picked Voyager standing on a 3D pedestal in its idle
## animation (ui/voyager_pedestal.gd, lit in its class color), then "Name,
## title · Class · Faction", the blurb and the Q W E R names, centered.

## Size of the pedestal stage, in Voyager select's layout units. Kept short so
## the card grid above still shows nine full rows at 1280 x 720.
const STAGE_SIZE := Vector2(200, 136)

var pedestal := VoyagerPedestal.new()
var summary := RichTextLabel.new()


func _init() -> void:
	var line := StyleBoxFlat.new()
	line.bg_color = Color(0, 0, 0, 0)
	line.border_color = VoyagerSelectLayout.BORDER
	line.border_width_top = 1
	line.content_margin_top = 10
	add_theme_stylebox_override("panel", line)
	var center := CenterContainer.new()
	add_child(center)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	center.add_child(row)
	pedestal.name = "Pedestal"
	pedestal.custom_minimum_size = STAGE_SIZE
	pedestal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(pedestal)
	summary.bbcode_enabled = true
	summary.fit_content = true
	summary.scroll_active = false
	summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	summary.custom_minimum_size = Vector2(760, 0)
	summary.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	summary.add_theme_font_size_override("normal_font_size", DarkRelay.FS_SMALL)
	summary.add_theme_font_size_override("bold_font_size", DarkRelay.FS_BODY)
	summary.add_theme_color_override("default_color", VoyagerSelectLayout.SOFT)
	row.add_child(summary)


## Caps the text column so the strip fits the middle column.
func fit_width(width: float) -> void:
	summary.custom_minimum_size.x = clampf(width - STAGE_SIZE.x - 40.0, 300.0, 980.0)


func display(voyager: ChampionData, hint := "") -> void:
	pedestal.visible = voyager != null
	if voyager == null:
		pedestal.show_voyager(null)
		summary.text = "[center][color=#%s]%s[/color][/center]" % [VoyagerSelectLayout.DIM.to_html(false), hint]
		summary.tooltip_text = ""
		return
	var col := VoyagerSelectLayout.class_color(voyager)
	pedestal.show_voyager(voyager, col)
	var abilities := PackedStringArray()
	for ability in voyager.abilities:
		if ability != null:
			abilities.append("%s %s" % [ability.key, ability.display_name])
	summary.text = "[center][font_size=16][color=#%s][b]%s[/b], %s[/color]  [color=#%s]·  %s  ·  %s[/color][/font_size]\n%s\n[color=#%s][font_size=12]%s[/font_size][/color][/center]" % [
			VoyagerSelectLayout.TEXT.to_html(false), voyager.display_name, voyager.title, col.to_html(false),
			voyager.champion_class, voyager.faction, voyager.description,
			VoyagerSelectLayout.DIM.to_html(false), "     ".join(abilities)]
	summary.tooltip_text = voyager.lore
