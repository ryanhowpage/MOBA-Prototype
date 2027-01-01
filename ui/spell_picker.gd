class_name SpellPicker
extends HBoxContainer
## Your two utility spells (D and F) on champion select and in the online
## draft: one icon and name per key (ui/loadout_face.gd), each opening a list of
## every spell in the pool. Picking the spell that is already on the other key
## swaps them. The pair suggested for the picked champion's class (the bots'
## default) is marked in the lists.
## Read-only: it reports the pick through `changed`.

signal changed(ids: Array)

## The dim line under each name: "%s" is the key.
var line := "Spell %s"
## The two spell ids, D then F.
var ids: Array = []
## Class whose bot pair is suggested.
var champion_class := ""

## One OptionButton per key (D, F); item i is Spells.all()[i].
var _slot_picks: Array = []
var _faces: Array[LoadoutFace] = []


func _ready() -> void:
	add_theme_constant_override("separation", 20)
	if ids.is_empty():
		ids = Spells.default_ids(champion_class)
	for i in Spells.KEYS.size():
		var pick := OptionButton.new()
		_faces.append(LoadoutFace.on(pick))
		for s in Spells.all():
			pick.add_icon_item(AbilityIcons.spell(s), s.display_name)
			var at := pick.item_count - 1
			pick.set_item_metadata(at, s.id)
			pick.get_popup().set_item_tooltip(at, Spells.describe(s))
		pick.item_selected.connect(_on_pick.bind(i))
		add_child(pick)
		_slot_picks.append(pick)
	_refresh()


## The faces, D then F, to size them (ui/voyager_select_stage.gd).
func faces() -> Array[LoadoutFace]:
	return _faces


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
	if _slot_picks.is_empty():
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
		if cur != null:
			pick.text = cur.display_name
		_faces[i].show_choice(AbilityIcons.spell(cur), cur.display_name if cur != null else "None", line % Spells.KEYS[i])
		pick.tooltip_text = "%s: %s" % [Spells.KEYS[i], Spells.describe(cur) if cur != null else "?"]


## Redraws the line under each name after `line` changed.
func relabel(words: String) -> void:
	line = words
	_refresh()
