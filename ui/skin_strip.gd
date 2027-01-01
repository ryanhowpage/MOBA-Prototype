class_name SkinStrip
extends Control
## The looks of the chosen Voyager: small squares at its feet while you pick, or
## big cards once you are locked in (`cards`). Your own can be worn; the others
## are dim, and a click only shows them on the Voyager.

## A look was clicked ("" for the standard one).
signal picked(skin: String)

const STANDARD := "Standard"

var cards := false
var small := false
var _data: ChampionData
var _ids: Array[String] = []
var _on := ""
var _squares: Array[Square] = []
var _cards: Array[ArtCard] = []


class Square extends Button:
	var art := CardArt.new()
	var on := false
	var locked := false
	var _front := Control.new()

	func _init() -> void:
		focus_mode = Control.FOCUS_NONE
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		for state in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
			add_theme_stylebox_override(state, StyleBoxEmpty.new())
		art.corners = Vector4(8, 8, 8, 8)
		art.focus = Vector2(0.5, 0.22)
		for layer: Control in [art, _front]:
			layer.set_anchors_preset(Control.PRESET_FULL_RECT)
			layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(layer)
		_front.draw.connect(_ring)
		mouse_entered.connect(_front.queue_redraw)
		mouse_exited.connect(_front.queue_redraw)

	func refresh() -> void:
		art.look = CardArt.LOCKED if locked and not on else CardArt.PLAIN
		_front.queue_redraw()

	func _ring() -> void:
		var wide := 3.0 if on else 2.0
		var points := CardArt.outline(Rect2(Vector2.ONE * wide * 0.5, size - Vector2.ONE * wide), Vector4(8, 8, 8, 8))
		points.append(points[0])
		_front.draw_polyline(points, DarkRelay.UI_LINE if on else (Color("BFEBFF") if is_hovered() else DarkRelay.STEEL), wide, true)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Every look this build and the account service know for `d`.
static func looks(d: ChampionData) -> Array[String]:
	var out: Array[String] = [""]
	if d == null:
		return out
	var known = AccountProgress.current().get("skins")
	for id in VoyagerSkins.of(AccountProgress.voyager_id(d)):
		if not (known is Dictionary) or id in known.get("all", [id]):
			out.append(id)
	return out


static func owned(skin: String) -> bool:
	var known = AccountProgress.current().get("skins")
	return skin == "" or known is Dictionary and skin in known.get("owned", [])


static func look_name(skin: String) -> String:
	return STANDARD if skin == "" else VoyagerSkins.skin_name(skin)


## Shows `d`'s looks with `on` chosen.
func show_looks(d: ChampionData, on: String) -> void:
	_on = on
	var ids := looks(d)
	if d != _data or ids != _ids:
		_data = d
		_ids = ids
		_build()
	for i in _ids.size():
		var mine := owned(_ids[i])
		var tip := look_name(_ids[i])
		if not mine:
			tip += "\nNot owned yet. You can look at it here." if AccountProgress.current().has("skins") else "\nYou can look at it here. Sign in with Discord in the launcher to earn and wear skins."
		if cards:
			var card := _cards[i]
			card.lit = _ids[i] == on
			card.art.look = CardArt.PLAIN if mine or card.lit else CardArt.LOCKED_CARD
			card.title.add_theme_color_override("font_color", DarkRelay.SIGNAL if mine else DarkRelay.TEXT_2)
			card.tooltip_text = tip
		else:
			var square := _squares[i]
			square.on = _ids[i] == on
			square.locked = not mine
			square.tooltip_text = tip
			square.refresh()


func count() -> int:
	return _ids.size()


func chosen() -> String:
	return _on


func _build() -> void:
	for c in _squares + _cards:
		remove_child(c)
		c.queue_free()
	_squares.clear()
	_cards.clear()
	for id in _ids:
		if cards:
			var card := ArtCard.new()
			card.show_voyager(_data, id)
			card.title.text = look_name(id)
			card.line.hide()
			card.fade_above = 26.0
			card.side = 11.0
			card.below = 10.0
			card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			card.pressed.connect(picked.emit.bind(id))
			add_child(card)
			_cards.append(card)
		else:
			var square := Square.new()
			square.art.show_splash(_data, id)
			square.pressed.connect(picked.emit.bind(id))
			add_child(square)
			_squares.append(square)
	arrange()


## Squares in a row (the strip takes their size), or two rows of cards in the
## room it has.
func arrange() -> void:
	if not cards:
		var side := 52.0 if small else 62.0
		for i in _squares.size():
			_squares[i].position = Vector2(i * (side + 7.0), 0)
			_squares[i].size = Vector2(side, side)
		size = Vector2(maxf(0.0, _squares.size() * (side + 7.0) - 7.0), side)
		return
	var gap := 10.0
	var across := 3 if _cards.size() <= 6 else 4
	var each := (size - Vector2(gap * (across - 1), gap)) / Vector2(across, 2)
	for i in _cards.size():
		_cards[i].sizes(17 if across == 3 else 15, 14)
		_cards[i].position = Vector2(i % across, i / across) * (each + Vector2(gap, gap))
		_cards[i].size = each
