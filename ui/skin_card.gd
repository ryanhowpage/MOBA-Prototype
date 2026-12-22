class_name SkinCard
extends PanelContainer
## One Voyager look in the Collection: its splash art, its name and whether the
## player wears it, has it or how to get it. "" is the default look. Used by the
## Skins tab (ui/skins_page.gd) and by a Voyager's own Skins tab in the browser.

signal picked

var voyager: ChampionData
var skin := ""
var _art := TextureRect.new()
var _name := DarkRelay.label("", DarkRelay.FS_BODY, DarkRelay.SIGNAL)
var _state := DarkRelay.label("", DarkRelay.FS_SMALL, DarkRelay.TEXT_2)
var _on := false


## `with_owner` puts the Voyager's name on the card too.
static func make(d: ChampionData, look: String, width: float, with_owner: bool) -> SkinCard:
	var card := SkinCard.new()
	card.voyager = d
	card.skin = look
	card._build(width, with_owner)
	return card


## What the player can do with a look: {"kind": "worn", "owned", "season",
## "buy" or "none" (not signed in), "text": what the card says}.
static func status(state: Dictionary, d: ChampionData, look: String) -> Dictionary:
	var skins = state.get("skins")
	if not skins is Dictionary:
		return {"kind": "none", "text": ""}
	if AccountProgress.worn_skin(d) == look:
		return {"kind": "worn", "text": "Wearing"}
	if look == "" or look in skins.owned:
		return {"kind": "owned", "text": "Owned"}
	if look in skins.get("season_only", []):
		var tier: int = ProfileScreen._season_tiers(state).get("skin/" + look, 0)
		return {"kind": "season", "text": "Season Tier %d" % tier if tier > 0 else "Season Skin"}
	return {"kind": "buy", "text": "%d Credits Or Mastery %d" % [skins.credits, state.mastery.skin_rank]}


static func look_name(look: String) -> String:
	return "Default Look" if look == "" else VoyagerSkins.skin_name(look)


func _build(width: float, with_owner: bool) -> void:
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	custom_minimum_size.x = width
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 0)
	add_child(col)
	_art.custom_minimum_size.y = roundf(width * 0.5625)
	_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_art)
	var pad := MarginContainer.new()
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right", "top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, DarkRelay.SP_2)
	col.add_child(pad)
	var words := VBoxContainer.new()
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.add_theme_constant_override("separation", 0)
	pad.add_child(words)
	_name.text = look_name(skin)
	_name.add_theme_font_override("font", DarkRelay.ui_font(700))
	_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	words.add_child(_name)
	if with_owner:
		words.add_child(DarkRelay.label(voyager.display_name, DarkRelay.FS_SMALL, voyager.color_tint.lerp(DarkRelay.SIGNAL, 0.35)))
	words.add_child(_state)
	if skin != "":
		tooltip_text = VoyagerSkins.line(skin)
	resized.connect(func() -> void: _art.custom_minimum_size.y = roundf(size.x * 0.5625))
	show_picked(false)


func show_art(art: Texture2D) -> void:
	_art.texture = art


func has_art() -> bool:
	return _art.texture != null


## Dims what the player doesn't have and writes how to get it.
func show_state(state: Dictionary) -> void:
	var now := status(state, voyager, skin)
	_state.text = now.text
	_state.visible = now.text != ""
	_state.add_theme_color_override("font_color", {"worn": DarkRelay.GOOD, "owned": DarkRelay.UI_LINE, "season": DarkRelay.GOLD}.get(now.kind, DarkRelay.TEXT_3))
	_art.self_modulate = Color(0.5, 0.53, 0.62) if now.kind in ["season", "buy"] and not _on else Color.WHITE


func show_picked(on: bool) -> void:
	_on = on
	var style := DarkRelay.inset_style()
	style.border_color = voyager.color_tint if on else DarkRelay.HULL_EDGE
	style.set_border_width_all(2 if on else 1)
	style.set_content_margin_all(2)
	add_theme_stylebox_override("panel", style)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		picked.emit()
