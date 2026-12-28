class_name SimpleShop
extends VBoxContainer
## The shop in a new player's first match (core/first_matches.gd): the one item
## to buy now, the next four of the recommended build, and a link to the full
## shop. It fills the ShopPanel's window and buys through ShopPanel.buy_next,
## so it buys exactly what the full shop's Buy Next would.

signal full_shop_pressed

const TEXTS := "res://data/simple_shop.json"
const NEXT := 4

var shop: ShopPanel
var _status := DarkRelay.label("", DarkRelay.FS_BODY)
var _gold := DarkRelay.title_label("", DarkRelay.FS_TITLE, DarkRelay.GOLD)
var _icon := TextureRect.new()
var _tag := DarkRelay.label("Buy This Now", DarkRelay.FS_SMALL, DarkRelay.TEXT_3)
var _name := DarkRelay.title_label("", 28)
var _stats := DarkRelay.label("", 16, DarkRelay.TEXT_2)
var _why := DarkRelay.label("", 16)
var _buy := Button.new()
var _build := DarkRelay.label("", DarkRelay.FS_SMALL + 1, DarkRelay.TEXT_3)
var _path := HBoxContainer.new()
var _shown := []
var _recall_hint := HintLine.new()
var _key_version := Keybinds.version
static var _texts := {}


func _ready() -> void:
	add_theme_constant_override("separation", 14)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", DarkRelay.SP_4)
	_inset(head)
	add_child(HSeparator.new())
	var title := DarkRelay.title_label("Shop", DarkRelay.FS_TITLE + 2)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(_status)
	head.add_child(_gold)
	var close := Button.new()
	close.text = "X"
	close.focus_mode = Control.FOCUS_NONE
	close.theme_type_variation = DarkRelay.ICON_BUTTON
	close.custom_minimum_size = Vector2(32, 30)
	close.tooltip_text = "Close (Esc)"
	close.pressed.connect(func() -> void: shop.hide())
	head.add_child(close)

	var now := PanelContainer.new()
	var box := DarkRelay.panel_style(DarkRelay.HULL_EDGE, 1, DarkRelay.R_PANEL)
	box.bg_color = DarkRelay.INSET
	box.set_content_margin_all(22)
	now.add_theme_stylebox_override("panel", box)
	_inset(now)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 26)
	now.add_child(row)
	_icon.custom_minimum_size = Vector2(112, 112)
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	row.add_child(_icon)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation", 2)
	row.add_child(words)
	for l: Label in [_tag, _name, _stats, _why]:
		words.add_child(l)
	for l: Label in [_stats, _why]:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_buy.name = "BuyNow"
	_buy.focus_mode = Control.FOCUS_NONE
	_buy.custom_minimum_size = Vector2(220, 62)
	_buy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	DarkRelay.make_primary(_buy)
	_buy.add_theme_font_size_override("font_size", 20)
	_buy.pressed.connect(func() -> void: shop.buy_next())
	row.add_child(_buy)

	var then := HBoxContainer.new()
	then.add_theme_constant_override("separation", DarkRelay.SP_3)
	_inset(then)
	then.add_child(DarkRelay.title_label("Then, As You Earn Gold", DarkRelay.FS_SUB))
	_build.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	then.add_child(_build)
	_path.add_theme_constant_override("separation", DarkRelay.SP_3)
	_inset(_path)
	var space := Control.new()
	space.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(space)
	add_child(HSeparator.new())
	var foot := HBoxContainer.new()
	_inset(foot)
	_refresh_hint()
	_recall_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(_recall_hint)
	var full := LinkButton.new()
	full.name = "FullShop"
	full.text = "Show The Full Shop"
	full.focus_mode = Control.FOCUS_NONE
	full.underline = LinkButton.UNDERLINE_MODE_ON_HOVER
	full.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	full.add_theme_font_size_override("font_size", 16)
	full.add_theme_color_override("font_color", DarkRelay.UI_LINE)
	full.pressed.connect(func() -> void: full_shop_pressed.emit())
	foot.add_child(full)
	refresh()


## Adds a row a little in from the window's edges; the lines run full width.
func _inset(row: Control) -> void:
	var pad := MarginContainer.new()
	for side in ["left", "right"]:
		pad.add_theme_constant_override("margin_" + side, 9)
	pad.add_child(row)
	add_child(pad)


func _refresh_hint() -> void:
	_key_version = Keybinds.version
	_recall_hint.show_text("You get gold from last hits, kills and towers. Press {key:recall} to come back here.", DarkRelay.FS_BODY)


func _process(_delta: float) -> void:
	if _key_version != Keybinds.version:
		_refresh_hint()
	if is_visible_in_tree():
		refresh()


## The item's few-word text and its sentence, in plain words.
static func words_for(it: ItemData) -> Array:
	if _texts.is_empty():
		_texts = JSON.parse_string(FileAccess.get_file_as_string(TEXTS))
	return _texts.get(it.id, [it.identity, it.identity + "."])


## "+8 KIN · +60 Health · 3% Lifesteal"
static func stats_line(it: ItemData) -> String:
	var out := PackedStringArray()
	var percents := PackedStringArray()
	for line in it.stat_text().split("\n", false):
		for part in line.split(", ", false):
			var words := PackedStringArray()
			for word in part.split(" "):
				words.append(word.left(1).to_upper() + word.substr(1))
			# Plain amounts first, then the percentages.
			if part.contains("%"):
				percents.append(" ".join(words).trim_prefix("+"))
			else:
				out.append(" ".join(words))
	out.append_array(percents)
	return " · ".join(out)


## The recommended build's items still to buy after `next`.
func upcoming(next: ItemData) -> Array:
	var ids := ChampionBuilds.path_items(shop.shown_path())
	var out := []
	var at := ids.find(next.id) if next != null else -1
	for id: String in ids.slice(at + 1):
		var it := Shop.get_item(id)
		if it != null and not shop.champ.inventory.has_item(id) and not out.has(it) and out.size() < NEXT:
			out.append(it)
	return out


func refresh() -> void:
	var champ = shop.champ
	if champ == null or not is_instance_valid(champ) or champ.inventory == null:
		return
	var next := shop.suggested_next()
	var step := Shop.next_step_toward(champ, next) if next != null else null
	var show := step if step != null else next
	var here: bool = champ.can_shop()
	var state := [show, next, champ.gold, here, champ.alive]
	if state == _shown:
		return
	_shown = state
	_gold.text = "Gold %d" % champ.gold
	_status.text = ("At Your Fountain" if champ.alive else "Shopping While You Respawn") if here else "Go To Your Fountain To Buy"
	_status.add_theme_color_override("font_color", DarkRelay.GOOD if here else DarkRelay.TEXT_2)
	_buy.visible = show != null
	_tag.text = "Buy This Now"
	if show == null:
		_icon.texture = null
		_name.text = "Your Build Is Complete"
		_stats.text = ""
		_why.text = "You have every item you need."
	else:
		var price := Shop.buy_price(champ, show)
		var short := price - Shop.spendable_gold(champ)
		_icon.texture = show.icon
		_name.text = show.display_name
		_stats.text = stats_line(show)
		_why.text = words_for(show)[1]
		if show != next:
			_why.text = "It is a part of %s, your next item." % next.display_name
		_buy.text = "Buy For %d" % price if short <= 0 else "%d More Gold" % short
		_buy.disabled = short > 0 or not here
		if short > 0:
			_tag.text = "Save Up For This"
	_build.text = "%s Build For %s" % [str(shop.shown_path().get("name", "Recommended")), champ.data.display_name]
	for c in _path.get_children():
		_path.remove_child(c)
		c.queue_free()
	for it: ItemData in upcoming(next):
		_path.add_child(_small(it))


func _small(it: ItemData) -> PanelContainer:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.tooltip_text = stats_line(it)
	var box := DarkRelay.panel_style(DarkRelay.HULL_EDGE, 1, DarkRelay.R_PANEL)
	box.bg_color = DarkRelay.INSET
	box.set_content_margin_all(DarkRelay.SP_3)
	card.add_theme_stylebox_override("panel", box)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", DarkRelay.SP_3)
	card.add_child(row)
	row.add_child(AbilityIcons.rect(it.icon, 52))
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 0)
	row.add_child(words)
	var title := DarkRelay.label(it.display_name, DarkRelay.FS_BODY)
	title.add_theme_font_override("font", DarkRelay.ui_font(700))
	var short := DarkRelay.label(words_for(it)[0], DarkRelay.FS_SMALL, DarkRelay.TEXT_2)
	var price := DarkRelay.label(str(it.cost), DarkRelay.FS_BODY, DarkRelay.GOLD)
	price.add_theme_font_override("font", DarkRelay.ui_font(700))
	for l: Label in [title, short, price]:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		words.add_child(l)
	return card
