class_name HoldoutMaps
extends VBoxContainer
## Holdout on the main menu's Play screen: the four maps in the order they open,
## with your best on each and what opens the next one, then the chosen map's
## trick, the difficulty and the way on to Voyager select.

signal play(map_id: String, hard: bool)

const CARD_GAP := 12.0
## Height of a card without its picture.
const CARD_WORDS := 130.0

static var last_map := "shell"
static var last_hard := false

var _row := HBoxContainer.new()
var _cards := {}
var _name := DarkRelay.title_label("", 24)
var _about := DarkRelay.label("", 15)
var _trick := DarkRelay.title_label("", 18, DarkRelay.GOLD)
var _trick_text := DarkRelay.label("", 15)
var _normal := Button.new()
var _hard := Button.new()
var _hard_note := DarkRelay.label("", 13, DarkRelay.TEXT_2)
var _go := Button.new()


func _init() -> void:
	name = "HoldoutMaps"
	add_theme_constant_override("separation", 12)
	_row.add_theme_constant_override("separation", int(CARD_GAP))
	add_child(_row)
	add_child(_build_detail())
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 12)
	foot.alignment = BoxContainer.ALIGNMENT_END
	add_child(foot)
	if BuildChannel.is_dev():
		var all := Button.new()
		all.text = "Open Every Map"
		all.tooltip_text = "DEV Only: Opens All Maps And Hard Without Playing For Them"
		all.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		all.pressed.connect(func() -> void:
			HoldoutProgress.open_all()
			refresh())
		foot.add_child(all)
	_go.text = "Continue To Voyager Select"
	_go.custom_minimum_size = Vector2(400, 62)
	_go.add_theme_font_size_override("font_size", 22)
	DarkRelay.make_primary(_go)
	_go.pressed.connect(_on_go)
	foot.add_child(_go)


func _build_detail() -> Control:
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", DarkRelay.card_style(DarkRelay.LAMP, 24))
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 24)
	box.add_child(line)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 4)
	line.add_child(words)
	for l: Label in [_name, _about, _trick, _trick_text]:
		words.add_child(l)
	for l: Label in [_about, _trick_text]:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.y = 42
	var pick := VBoxContainer.new()
	pick.custom_minimum_size.x = 250
	pick.add_theme_constant_override("separation", 8)
	line.add_child(pick)
	pick.add_child(DarkRelay.title_label("Difficulty", 18))
	var both := HBoxContainer.new()
	both.add_theme_constant_override("separation", 8)
	pick.add_child(both)
	for b: Button in [_normal, _hard]:
		b.toggle_mode = true
		b.custom_minimum_size.y = 40
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		both.add_child(b)
	_normal.text = "Normal"
	_hard.text = "Hard"
	_normal.pressed.connect(_pick_hard.bind(false))
	_hard.pressed.connect(_pick_hard.bind(true))
	_hard_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hard_note.custom_minimum_size.y = 36
	pick.add_child(_hard_note)
	return box


func _ready() -> void:
	refresh()
	visibility_changed.connect(func() -> void:
		if is_visible_in_tree():
			refresh())


func _map() -> HoldoutMapData:
	var rules := HoldoutRules.get_rules()
	var m := rules.map_named(last_map)
	return m if m != null else rules.maps[0]


## Reads what is open again and draws every card.
func refresh() -> void:
	var rules := HoldoutRules.get_rules()
	for c in _row.get_children():
		_row.remove_child(c)
		c.queue_free()
	_cards.clear()
	for i in rules.maps.size():
		var card := _card(rules.maps[i], rules.maps[i - 1] if i > 0 else null)
		_row.add_child(card)
		_cards[rules.maps[i].id] = card
	_show_picked()


func _card(m: HoldoutMapData, before: HoldoutMapData) -> Button:
	var open := HoldoutProgress.is_open(m.id)
	var b := Button.new()
	b.name = "Holdout_" + m.id
	b.toggle_mode = true
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.tooltip_text = "%s: %s" % [m.display_name, m.tagline]
	for state: String in DarkRelay.BUTTON_PARTS:
		var lit := state in ["pressed", "hover_pressed"]
		var box := DarkRelay.card_style(DarkRelay.UI_LINE if lit or state == "hover" else DarkRelay.LAMP, 0.0)
		if lit or state == "hover":
			box.glow(Color(DarkRelay.UI_LINE, 0.42 if lit else 0.3), 18)
		b.add_theme_stylebox_override(state, box)
	b.pressed.connect(func() -> void:
		last_map = m.id
		_show_picked())
	b.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.double_click and event.button_index == MOUSE_BUTTON_LEFT:
			_on_go())
	var pad := MarginContainer.new()
	pad.set_anchors_preset(Control.PRESET_FULL_RECT)
	for edge in ["left", "right", "top", "bottom"]:
		pad.add_theme_constant_override("margin_" + edge, 15)
	b.add_child(pad)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	pad.add_child(col)
	var pic := TextureRect.new()
	pic.texture = m.picture
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.clip_contents = true
	pic.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(pic)
	if not open or not m.built():
		pic.self_modulate = Color(0.42, 0.42, 0.5)
	if not open:
		var lock := TextureRect.new()
		lock.texture = DarkRelay.glyph_icon("lock")
		lock.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		lock.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		lock.custom_minimum_size = Vector2(44, 44)
		lock.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
		pic.add_child(lock)
	col.add_child(DarkRelay.title_label(m.display_name, 20))
	col.add_child(DarkRelay.label(m.gimmick_name, 14, DarkRelay.TEXT_2))
	col.add_child(_card_line(m, before, open))
	_let_through(pad)
	return b


## The card's last line: your best, or how far the map before it has come.
func _card_line(m: HoldoutMapData, before: HoldoutMapData, open: bool) -> Control:
	var col := VBoxContainer.new()
	col.custom_minimum_size.y = 40
	col.add_theme_constant_override("separation", 4)
	if open:
		var best := HoldoutProgress.best(m.id, false)
		var hard := HoldoutProgress.best(m.id, true)
		col.add_child(DarkRelay.label("Coming Soon" if not m.built() else "Your Best: Wave %d" % best if best > 0 else "Not Played Yet", 14, DarkRelay.GOLD))
		if hard > 0:
			col.add_child(DarkRelay.label("On Hard: Wave %d" % hard, 13, DarkRelay.TEXT_2))
		return col
	var need := HoldoutRules.get_rules().unlock_wave
	var so_far := mini(need, maxi(HoldoutProgress.best(before.id, false), HoldoutProgress.best(before.id, true)))
	var ask := DarkRelay.label("Beat Wave %d On %s" % [need, before.display_name], 13)
	ask.clip_text = true
	col.add_child(ask)
	var line := HBoxContainer.new()
	col.add_child(line)
	var bar := HoldoutBar.new(Vector2(40, 10), DarkRelay.UI_LINE)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.show_share(so_far / float(need))
	line.add_child(bar)
	line.add_child(DarkRelay.label("%d Of %d" % [so_far, need], 12, DarkRelay.TEXT_2))
	return col


func _let_through(n: Node) -> void:
	if n is Control:
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c in n.get_children():
		_let_through(c)


func _show_picked() -> void:
	var m := _map()
	for id: String in _cards:
		_cards[id].set_pressed_no_signal(id == m.id)
	_name.text = m.display_name
	_about.text = m.about
	_trick.text = m.gimmick_name
	_trick_text.text = m.gimmick_text
	var open := HoldoutProgress.is_open(m.id)
	var hard_open := open and HoldoutProgress.hard_open(m.id)
	_hard.disabled = not hard_open
	_normal.disabled = not open
	if not hard_open:
		last_hard = false
	_normal.set_pressed_no_signal(not last_hard)
	_hard.set_pressed_no_signal(last_hard)
	var rules := HoldoutRules.get_rules()
	_hard_note.text = "Enemies have %d%% more health and deal %d%% more damage." % [roundi((rules.hard_hp - 1.0) * 100), roundi((rules.hard_damage - 1.0) * 100)] if hard_open \
		else "Hold all %d waves here to open Hard." % rules.wave_count()
	_go.disabled = not open or not m.built()
	_go.text = "Continue To Voyager Select" if not _go.disabled else "Coming Soon" if open else "Locked"


func _pick_hard(on: bool) -> void:
	last_hard = on
	_show_picked()


func _on_go() -> void:
	if not _go.disabled:
		play.emit(_map().id, last_hard)


## Fits the cards to `room` (a pixel size): their pictures take what is left.
func fit(room: Vector2) -> void:
	size = Vector2(room.x, 0)
	var card := (room.x - CARD_GAP * 3.0) / 4.0
	# The words on a card, the detail panel, the button and the gaps.
	var left := room.y - CARD_WORDS - 206.0 - 62.0 - 24.0
	_row.custom_minimum_size.y = CARD_WORDS + clampf(minf((card - 30.0) / 1.5, left), 60.0, 260.0)
