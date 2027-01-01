class_name SkinCard
extends PanelContainer
## One Voyager look in the Collection: the skin in its place, its name and whether the
## player wears it, has it or how to get it. "" is the default look. Used by the
## Skins tab (ui/skins_page.gd) and on a Voyager's own page (ui/champion_browser.gd).

signal picked

var voyager: ChampionData
var skin := ""
var _art := CosmeticArt.new()
var _hover := false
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
## "later", "buy" (Credits), "cash" (money, with its "cents") or "none" (not
## signed in), "text": what the card says}.
static func status(state: Dictionary, d: ChampionData, look: String) -> Dictionary:
	var skins = state.get("skins")
	if skins is Dictionary and AccountProgress.worn_skin(d) == look:
		return {"kind": "worn", "text": "Wearing"}
	if skins is Dictionary and (look == "" or look in skins.owned):
		return {"kind": "owned", "text": "Owned"}
	if skins is Dictionary and look in skins.get("later", []):
		return {"kind": "later", "text": "Coming Later"}
	var tier_of := int(VoyagerSkins.catalog().get(look, {}).get("tier", 0))
	if tier_of > 0:
		var cents := AccountProgress.cents(state, tier_of)
		if cents > 0:
			return {"kind": "cash", "text": "$%.2f" % (cents / 100.0), "cents": cents}
		return {"kind": "later", "text": "Coming Later"}
	if not skins is Dictionary:
		return {"kind": "none", "text": ""}
	if look in skins.get("season_only", []):
		var tier: int = ProfileScreen._season_tiers(state).get("skin/" + look, 0)
		return {"kind": "season", "text": "Season Tier %d" % tier if tier > 0 else "Season Skin"}
	return {"kind": "buy", "text": "%d Credits Or Mastery %d" % [skins.credits, state.mastery.skin_rank]}


static func look_name(look: String) -> String:
	return "Default Look" if look == "" else VoyagerSkins.skin_name(look)


func _build(width: float, with_owner: bool) -> void:
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	custom_minimum_size = Vector2(width, roundf(width * ShopCard.SHAPE))
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	add_child(_art)
	var pad := MarginContainer.new()
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.size_flags_vertical = Control.SIZE_SHRINK_END
	pad.add_theme_constant_override("margin_left", DarkRelay.SP_3)
	pad.add_theme_constant_override("margin_right", DarkRelay.SP_4)
	pad.add_theme_constant_override("margin_bottom", DarkRelay.SP_2)
	add_child(pad)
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
	_state.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	words.add_child(_state)
	if skin != "":
		tooltip_text = VoyagerSkins.line(skin)
	resized.connect(func() -> void: custom_minimum_size.y = roundf(size.x * ShopCard.SHAPE))
	mouse_entered.connect(_set_hover.bind(true))
	mouse_exited.connect(_set_hover.bind(false))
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
	_art.tint = Color(0.5, 0.53, 0.62) if now.kind in ["season", "buy"] and not _on else Color.WHITE


func show_picked(on: bool) -> void:
	_on = on
	_draw_frame()


func _set_hover(on: bool) -> void:
	_hover = on
	_draw_frame()


func _draw_frame() -> void:
	_art.frame = &"card_on" if _on else &"card_hover" if _hover else &"card"


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		picked.emit()
