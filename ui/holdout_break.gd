class_name HoldoutBreak
extends PanelContainer
## The window between two waves in Holdout: what lands where next, the relics to
## pick from after a boss, who is ready, and the Ready button. It folds down to
## a strip, hides while the shop is open, and after a boss that falls before its
## wave does it shows only the relics.

const FOES := "res://art/holdout/foes/%s.png"
const WIDTH := 800.0

var director: HoldoutDirector = null
var champ = null

var _title := DarkRelay.title_label("", 22)
var _fold := Button.new()
var _landings := HBoxContainer.new()
## The map's own choice (HoldoutTrick.break_panel).
var _own := VBoxContainer.new()
var _relics := VBoxContainer.new()
var _relic_title := DarkRelay.title_label("", 18)
var _relic_row := HBoxContainer.new()
var _bottom := HBoxContainer.new()
var _faces := HBoxContainer.new()
var _ready_button := Button.new()
var _folded := false
var _shown_wave := -1
var _shown_cards = null
var _marks := {}


func _init() -> void:
	name = "BreakWindow"
	add_theme_stylebox_override("panel", DarkRelay.window_style())
	var pad := MarginContainer.new()
	for side in ["left", "right"]:
		pad.add_theme_constant_override("margin_" + side, 16)
	for side in ["top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 10)
	add_child(pad)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	pad.add_child(col)
	var head := HBoxContainer.new()
	col.add_child(head)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_title)
	_fold.focus_mode = Control.FOCUS_NONE
	_fold.custom_minimum_size.y = DarkRelay.H_SM
	_fold.pressed.connect(func() -> void:
		_folded = not _folded
		_lay_out())
	head.add_child(_fold)
	_landings.add_theme_constant_override("separation", 10)
	col.add_child(_landings)
	col.add_child(_own)
	_relics.add_theme_constant_override("separation", 6)
	col.add_child(_relics)
	_relics.add_child(_relic_title)
	_relic_row.add_theme_constant_override("separation", 10)
	_relics.add_child(_relic_row)
	_bottom.add_theme_constant_override("separation", 10)
	col.add_child(_bottom)
	_faces.add_theme_constant_override("separation", 8)
	_faces.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bottom.add_child(_faces)
	_ready_button.focus_mode = Control.FOCUS_NONE
	_ready_button.custom_minimum_size = Vector2(210, 50)
	_ready_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_ready_button.add_theme_font_size_override("font_size", 22)
	DarkRelay.make_primary(_ready_button)
	_ready_button.pressed.connect(func() -> void: director.set_ready(champ))
	_bottom.add_child(_ready_button)
	hide()


func _ready() -> void:
	director.trick().changed.connect(func() -> void:
		_show_landings(_shown_wave)
		_lay_out())


func refresh() -> void:
	var resting := director.phase == "break"
	var wave := director.wave + 1 if resting else 0
	if wave != _shown_wave:
		_shown_wave = wave
		_show_landings(wave)
		_show_faces()
		_lay_out()
	var cards = director.offers.get(champ)
	if cards != _shown_cards:
		_shown_cards = cards
		_show_relics(cards)
		_lay_out()
	if cards != null:
		_relic_title.text = "Boss Beaten: Pick A Relic (%d s)" % ceili(maxf(0.0, director.offers_until - Game.match_time))
	for c in _marks:
		var l: Label = _marks[c]
		var on: bool = is_instance_valid(c) and director.is_ready(c)
		l.text = "Ready" if on else "Not Yet"
		l.add_theme_color_override("font_color", DarkRelay.GOOD if on else DarkRelay.TEXT_2)
	_ready_button.disabled = director.is_ready(champ)
	_ready_button.text = "Ready" if not _ready_button.disabled else "Waiting"


func _lay_out() -> void:
	var resting := _shown_wave > 0
	_title.text = "Next: Wave %d" % _shown_wave if resting else "Your Reward"
	_fold.visible = resting
	_fold.text = "Show" if _folded else "Hide"
	# The relics first: both at once would reach over your Voyager.
	_relics.visible = _shown_cards != null and (not _folded or not resting)
	_landings.visible = resting and not _folded and not _relics.visible
	_own.visible = _landings.visible and _own.get_child_count() > 0
	_faces.visible = not _folded
	_bottom.visible = resting
	custom_minimum_size.x = 420.0 if _folded and resting else minf(WIDTH, get_viewport_rect().size.x - 40.0)
	reset_size()
	resized.emit.call_deferred()


func _clear(box: Node) -> void:
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()


func _show_landings(wave: int) -> void:
	_clear(_landings)
	if wave <= 0 or wave > director.wave_count():
		return
	var plan := director.plan(wave)
	var all := plan.keys()
	for at: int in director.trick().landings_shown(wave):
		if not all.has(at):
			all.append(at)
	all.sort()
	# Landings with the same name share one box (two paths to the same Core).
	var places := {}
	for at: int in all:
		places.get_or_add(director.map.landing_names[at], []).append(at)
	for place_name: String in places:
		var group: Array = places[place_name]
		var at: int = group[0]
		var who := {}
		for i: int in group:
			for id: String in plan.get(i, {}):
				who[id] = who.get(id, 0) + plan[i][id]
		var box := PanelContainer.new()
		box.add_theme_stylebox_override("panel", DarkRelay.inset_style())
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_landings.add_child(box)
		var col := VBoxContainer.new()
		box.add_child(col)
		var head := HBoxContainer.new()
		col.add_child(head)
		var place := DarkRelay.label(place_name, 15, DarkRelay.TEXT_2)
		place.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(place)
		if director.map.landing_from_wave[at] == wave and wave > 1:
			head.add_child(DarkRelay.label("Opens Now", 15, DarkRelay.GOLD))
		var foes := HBoxContainer.new()
		foes.add_theme_constant_override("separation", 8)
		col.add_child(foes)
		for id: String in who:
			foes.add_child(foe_tile(id, who[id], 76.0 if places.size() < 3 else 54.0))
		var part := director.trick().break_part(wave, at)
		if part != null:
			var room := Control.new()
			room.size_flags_vertical = Control.SIZE_EXPAND_FILL
			room.mouse_filter = Control.MOUSE_FILTER_IGNORE
			col.add_child(room)
			col.add_child(part)
	_clear(_own)
	var panel := director.trick().break_panel(wave)
	if panel != null:
		_own.add_child(panel)


## One kind of enemy and how many: its picture, then "8 Grunts".
static func foe_tile(id: String, n: int, px: float) -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	var pic := TextureRect.new()
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.custom_minimum_size = Vector2(px, px)
	if ResourceLoader.exists(FOES % id):
		pic.texture = load(FOES % id)
	col.add_child(pic)
	var boss: bool = id in HoldoutRules.get_rules().bosses.values()
	var words := DarkRelay.label(HoldoutRules.foe_name(id) if boss else "%d %s" % [n, HoldoutRules.foe_name(id, n > 1)], 13, DarkRelay.BAD if boss else null)
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.custom_minimum_size.x = px + 14.0
	col.add_child(words)
	return col


func _show_relics(cards) -> void:
	_clear(_relic_row)
	if cards == null:
		return
	for i in cards.size():
		_relic_row.add_child(_relic_card(cards[i][0], cards[i][1], i))


func _relic_card(r: RelicData, tier: int, i: int) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(220, 104)
	b.tooltip_text = r.text_at(tier)
	b.pressed.connect(func() -> void: director.pick_relic(champ, i))
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 10)
	row.add_theme_constant_override("separation", 8)
	b.add_child(row)
	var icon := TextureRect.new()
	icon.texture = AbilityIcons.relic(r)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(46, 46)
	icon.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 0)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	var same: bool = champ.relic != null and champ.relic.id == r.id
	var title := DarkRelay.title_label(r.display_name, 16, r.color.lightened(0.25))
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(title)
	if champ.relic != null:
		col.add_child(DarkRelay.label("Yours, Stronger: Tier %d" % tier if same else "Swap To This, Tier %d" % tier, 12, DarkRelay.GOOD if same else DarkRelay.TEXT_2))
	var body := DarkRelay.label(r.text_at(tier), 12, DarkRelay.TEXT_2)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.clip_text = true
	body.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	col.add_child(body)
	for l in col.get_children():
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b


func _show_faces() -> void:
	_clear(_faces)
	_marks.clear()
	for c in director.team():
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 2)
		_faces.add_child(col)
		var pic := TextureRect.new()
		pic.texture = AbilityIcons.portrait(c.data)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.custom_minimum_size = Vector2(54, 40)
		col.add_child(pic)
		var l := DarkRelay.label("", 12)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(l)
		_marks[c] = l
