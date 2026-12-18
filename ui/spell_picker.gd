class_name SpellPicker
extends VBoxContainer
## Your two utility spells (D and F) on champion select and in the online
## draft: one dropdown per key, each listing every spell in the pool with its
## icon and name. Picking the spell that is already on the other key swaps
## them. The pair suggested for the picked champion's class (the bots'
## default) is marked in the lists, and a small button takes it.
## Read-only: it reports the pick through `changed`.

signal changed(ids: Array)

const COL_DIM := Color(0.72, 0.74, 0.8)
## Icon size inside the dropdowns and their lists.
const ICON := 24

## Width of each key's dropdown.
var button_width := 190.0
## Put the "Suggested" button on its own line under D and F (narrow columns).
var hint_below := false
## Show the "Spells" heading in front of the dropdowns.
var show_heading := true
## The two spell ids, D then F.
var ids: Array = []
## Class whose bot pair is suggested.
var champion_class := ""

## One OptionButton per key (D, F); item i is Spells.all()[i].
var _slot_picks: Array = []
## False hides the "Suggested" button (the dropdowns still mark the suggested pair).
var show_suggested := true
var _use_hint: Button


func _ready() -> void:
	add_theme_constant_override("separation", 4)
	alignment = BoxContainer.ALIGNMENT_CENTER
	if ids.is_empty():
		ids = Spells.default_ids(champion_class)
	var top := HBoxContainer.new()
	top.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_theme_constant_override("separation", 6)
	add_child(top)
	if show_heading:
		top.add_child(DarkRelay.label("Spells", DarkRelay.FS_BODY, Color.WHITE))
	for i in Spells.KEYS.size():
		var key := DarkRelay.label(Spells.KEYS[i], 15, COL_DIM)
		top.add_child(key)
		var pick := OptionButton.new()
		pick.focus_mode = Control.FOCUS_NONE
		pick.fit_to_longest_item = false
		pick.custom_minimum_size = Vector2(button_width, 0)
		pick.add_theme_font_size_override("font_size", DarkRelay.FS_BODY)
		pick.add_theme_constant_override("icon_max_width", ICON)
		pick.get_popup().add_theme_constant_override("icon_max_width", ICON)
		pick.get_popup().add_theme_font_size_override("font_size", DarkRelay.FS_BODY)
		for s in Spells.all():
			pick.add_icon_item(AbilityIcons.spell(s), s.display_name)
			var at := pick.item_count - 1
			pick.set_item_metadata(at, s.id)
			pick.get_popup().set_item_tooltip(at, Spells.describe(s))
		pick.item_selected.connect(_on_pick.bind(i))
		top.add_child(pick)
		_slot_picks.append(pick)
	_use_hint = Button.new()
	_use_hint.text = "Suggested"
	_use_hint.focus_mode = Control.FOCUS_NONE
	_use_hint.add_theme_font_size_override("font_size", DarkRelay.FS_SMALL)
	_use_hint.pressed.connect(func() -> void: _set_ids(Spells.default_ids(champion_class)))
	_use_hint.visible = show_suggested
	if hint_below:
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		add_child(row)
		row.add_child(_use_hint)
	else:
		top.add_child(_use_hint)
	_refresh()


## Shows `new_ids` (from the game or the server) without reporting a change.
func show_ids(new_ids: Array) -> void:
	var clean := Spells.checked_ids(new_ids, ids)
	if clean == ids:
		return
	ids = clean
	_refresh()


## Sets which class's pair is suggested.
func set_class(cls: String) -> void:
	if cls == champion_class:
		return
	champion_class = cls
	_refresh()


## Puts the spell at `index` of slot `slot`'s list on that key (swapping
## with the other key if it was there).
func _on_pick(index: int, slot: int) -> void:
	var id: String = _slot_picks[slot].get_item_metadata(index)
	var next := ids.duplicate()
	var at := next.find(id)
	if at >= 0 and at != slot:
		next[at] = next[slot]
	next[slot] = id
	_set_ids(next)


func _set_ids(new_ids: Array) -> void:
	var clean := Spells.checked_ids(new_ids, ids)
	var was := ids
	ids = clean
	_refresh()
	if clean != was:
		changed.emit(ids.duplicate())


func _refresh() -> void:
	if _use_hint == null:
		return
	var suggested := Spells.default_ids(champion_class)
	var all := Spells.all()
	for i in _slot_picks.size():
		var pick: OptionButton = _slot_picks[i]
		for j in all.size():
			var s: SpellData = all[j]
			pick.set_item_text(j, s.display_name + ("  (Suggested)" if suggested.has(s.id) else ""))
		var cur := Spells.by_id(ids[i]) if i < ids.size() else null
		pick.select(all.find(cur) if cur != null else -1)
		# The closed dropdown shows just the name, in the spell's color.
		if cur != null:
			pick.text = cur.display_name
		var col: Color = cur.color if cur != null else COL_DIM
		pick.add_theme_color_override("font_color", col)
		pick.add_theme_color_override("font_hover_color", col.lightened(0.2))
		pick.add_theme_color_override("font_pressed_color", col.lightened(0.2))
		pick.add_theme_color_override("font_focus_color", col)
		pick.tooltip_text = "%s: %s" % [Spells.KEYS[i], Spells.describe(cur) if cur != null else "?"]
	var names: Array = suggested.map(func(x): return Spells.by_id(x).display_name)
	_use_hint.tooltip_text = "Suggested%s: %s" % [(" for " + champion_class) if champion_class != "" else "", " + ".join(names)]
	_use_hint.disabled = suggested == ids
