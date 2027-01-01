class_name LoadoutStrip
extends HBoxContainer
## Your loadout in Voyager select: two spells, the Reactor page and three relics.
## It sits in the bottom bar while you choose; once you are locked in the same
## choices move to the panel on the right, with their names
## (ui/locked_in_panel.gd).

signal relic_picked(index: int, slot: int)
signal reactor_pressed

var spells := SpellPicker.new()
var reactor := Button.new()
var relics := HBoxContainer.new()
## One OptionButton per relic slot; item i is Relics.all()[i].
var relic_picks: Array[OptionButton] = []
## Relics you can only look at here (online the server deals them by class).
var relics_fixed := false:
	set(value):
		relics_fixed = value
		for i in relic_picks.size():
			relic_picks[i].disabled = value
			_relic_faces[i].fixed = value
var _relic_faces: Array[LoadoutFace] = []
var _reactor_face: LoadoutFace
var _relic_word := DarkRelay.title_label("Relics", 16, DarkRelay.TEXT_2)
var _first := VoyagerSelectStage.divider()
var _second := VoyagerSelectStage.divider()
var _stage: VoyagerSelectStage


func _init(stage: VoyagerSelectStage) -> void:
	_stage = stage
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	reactor.name = "ReactorTile"
	_reactor_face = LoadoutFace.on(reactor)
	reactor.pressed.connect(reactor_pressed.emit)
	_relic_word.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	relics.add_child(_relic_word)
	for slot in 3:
		var pick := OptionButton.new()
		var face := LoadoutFace.on(pick)
		face.bare = true
		for r in Relics.all():
			pick.add_icon_item(AbilityIcons.relic(r), r.display_name)
			var at := pick.item_count - 1
			pick.set_item_metadata(at, r.id)
			pick.get_popup().set_item_tooltip(at, "%s (%s): %s" % [r.display_name, r.champion_class, r.text_at(1)])
		pick.item_selected.connect(relic_picked.emit.bind(slot))
		relics.add_child(pick)
		relic_picks.append(pick)
		_relic_faces.append(face)
	for c: Control in [spells, _first, reactor, _second, relics]:
		add_child(c)
	for face: LoadoutFace in [_reactor_face] + _relic_faces:
		stage.add_face(face)


func _ready() -> void:
	for face in spells.faces():
		_stage.add_face(face)
	_stage.arrange()


## Hides the groups this match doesn't have, and the lines between them.
func show_groups(with_spells: bool, with_reactor: bool, with_relics: bool) -> void:
	spells.visible = with_spells
	reactor.visible = with_reactor
	relics.visible = with_relics
	_first.visible = with_spells and with_reactor
	_second.visible = with_relics and (with_spells or with_reactor)


func fit(small: bool) -> void:
	for face in _relic_faces:
		face.words_width = 105.0 if small else 122.0
		face.fit()
	add_theme_constant_override("separation", 10 if small else 14)
	relics.add_theme_constant_override("separation", 8 if _relic_faces[0].bare else 8 if small else 20)
	_relic_word.add_theme_font_size_override("font_size", 15 if small else 16)


func show_reactor(page: Dictionary, page_name := "") -> void:
	var module := ReactorPage.rules().find(String(page.get("module", "")))
	var parts := ReactorPage.summary(page).split(" · ")
	_reactor_face.show_choice(AbilityIcons.reactor(module) if module != null else null, parts[0], " · ".join(parts.slice(1)))
	reactor.text = ReactorPage.summary(page)
	reactor.tooltip_text = "Reactor%s\n%s\nClick to edit your page." % [": " + page_name if page_name != "" else "", ReactorPage.summary(page)]


func show_relics(ids: Array) -> void:
	var all := Relics.all()
	for slot in relic_picks.size():
		var pick := relic_picks[slot]
		var at := -1
		for j in all.size():
			if slot < ids.size() and all[j].id == ids[slot]:
				at = j
		pick.select(at)
		if at < 0:
			_relic_faces[slot].show_choice(null, "None", "")
			continue
		_relic_faces[slot].show_choice(AbilityIcons.relic(all[at]), all[at].display_name, "")
		pick.tooltip_text = "%s\n%s" % [all[at].display_name, all[at].text_at(1)] + ("\nOnline you get your class's relics." if relics_fixed else "")


## Moves the three groups into the Locked In panel's places.
func move_out(spell_home: Control, reactor_home: Control, relic_home: Control) -> void:
	if spells.get_parent() == spell_home:
		return
	spells.reparent(spell_home, false)
	reactor.reparent(reactor_home, false)
	relics.reparent(relic_home, false)
	_relic_word.hide()
	_dress(false)
	spells.relabel("On %s")


func move_back() -> void:
	if spells.get_parent() == self:
		return
	for c: Control in [spells, reactor, relics]:
		c.reparent(self, false)
	move_child(spells, 0)
	move_child(reactor, 2)
	move_child(relics, 4)
	_relic_word.show()
	_dress(true)
	spells.relabel("Spell %s")


func _dress(bar: bool) -> void:
	for face in _relic_faces:
		face.bare = bar
	_reactor_face.words_width = 220.0 if bar else 130.0
	_reactor_face.fit()
	fit(_stage.small)
