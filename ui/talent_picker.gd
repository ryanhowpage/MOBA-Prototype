class_name TalentPicker
extends PanelContainer
## Shown while a talent tier is open and you have a skill point: a card per
## option (PickCard) with the ability it changes and what it does. Clicking one
## (or its talent key, Ctrl+1 / Ctrl+2 by default) takes it through
## Champion.order_pick_talent. Hidden otherwise. The panel is as tall as its
## cards; the HUD pins its bottom edge.

const WIDTH := 320.0
const PAD := 10.0
const CARD_W := WIDTH - PAD * 2.0

var champ = null
var _side: Label
var _about: Label
var _marks_shown := false
var _cards: Array = []
var _tier_shown := -1
## Keybinds.version the cards were drawn for.
var _keys_shown := -1
## After a pick, how long the next saved talent waits before it can be taken,
## so a double click or double press can't take one you haven't read.
const NEXT_PICK_MS := 400
var _picked_level := -1
var _picked_at := -NEXT_PICK_MS


func _ready() -> void:
	var v := build_panel(self, "Choose A Talent")
	_side = v.get_meta("side")
	_about = DarkRelay.label("Talents change how one ability works. Pick one, it lasts all match.", DarkRelay.FS_SMALL, DarkRelay.TEXT_2)
	_about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# Without a width it asks for one line per letter while the panel is hidden.
	_about.custom_minimum_size.x = CARD_W
	_about.size.x = CARD_W
	v.add_child(_about)
	for i in 2:
		var card := PickCard.new()
		card.action = "talent_%d" % (i + 1)
		card.pressed.connect(_on_pressed.bind(i))
		v.add_child(card)
		_cards.append(card)
	visible = false


## The look both bottom-left pickers share: a dark panel with a gold edge (gold
## means a point to spend) and a header line. Returns the column the cards go
## in; its "side" meta is the small label at the right end of the header.
static func build_panel(panel: PanelContainer, title: String) -> VBoxContainer:
	panel.custom_minimum_size.x = WIDTH
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var box := DarkRelay.window_style()
	box.border_color = Color(DarkRelay.GOLD, 0.55)
	box.set_content_margin_all(PAD)
	panel.add_theme_stylebox_override("panel", box)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", DarkRelay.SP_2)
	panel.add_child(v)
	var head := HBoxContainer.new()
	var name_label := DarkRelay.title_label(title, DarkRelay.FS_SUB)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(name_label)
	var side := DarkRelay.label("", DarkRelay.FS_SMALL, DarkRelay.GOLD)
	head.add_child(side)
	v.add_child(head)
	v.set_meta("side", side)
	return v


func _process(_delta: float) -> void:
	var tier: TalentTier = null
	if champ != null and is_instance_valid(champ) and champ.alive and not Game.game_over:
		tier = champ.pending_talent_tier()
	visible = tier != null
	if tier == null or (tier.level == _tier_shown and Keybinds.version == _keys_shown and Display.recommended_picks == _marks_shown):
		return
	_keys_shown = Keybinds.version
	_show_tier(tier)


func _show_tier(tier: TalentTier) -> void:
	_tier_shown = tier.level
	_side.text = "Level %d" % tier.level
	# The recommended option is marked and comes first; each keeps its key.
	_marks_shown = Display.recommended_picks
	_about.visible = _marks_shown
	var best := Recommended.talent(champ.data, tier) if _marks_shown else -1
	for i in _cards.size():
		_cards[i].recommended = i == best
	var column: Node = _cards[0].get_parent()
	for i in _cards.size():
		column.move_child(_cards[i], -1)
	if best > 0:
		column.move_child(_cards[best], _cards[0].get_index())
	for i in _cards.size():
		var card: PickCard = _cards[i]
		card.visible = i < tier.options.size()
		if card.visible:
			_fill(card, tier.options[i])


## Puts talent `opt` on `card`: its name and text, and the picture of the
## ability it changes (the passive for passive and pet talents, the Voyager's
## portrait when it changes several abilities), or a sign for its stat.
func _fill(card: PickCard, opt: TalentOption) -> void:
	card.title = opt.display_name
	card.body = opt.description
	card.picture = null
	card.badge = ""
	card.glyph = PickCard.glyph_for(opt.stats)
	var keys := opt.ability_keys()
	if keys.size() > 1:
		card.picture = AbilityIcons.portrait(champ.data)
	elif keys.size() == 1:
		_show_ability(card, keys[0])
	elif opt.stats.is_empty() and champ.data != null and champ.data.passive != null:
		card.picture = AbilityIcons.champion(champ.data, champ.data.passive)
		card.badge = "P"
	card.refresh(CARD_W)


## The picture and live key of ability `key`. "CQ" to "CR" are the other
## form's abilities (Sharkbite, Zerus), cast with the same keys. Reads the
## Voyager's base abilities, so the form it is in now makes no difference.
func _show_ability(card: PickCard, key: String) -> void:
	var other_form := key.length() == 2 and key.begins_with("C")
	var slot := key.substr(1) if other_form else key
	var ability: AbilityData = champ.base_abilities.get(slot)
	if ability != null and other_form:
		ability = ability.alternate_form()
	if ability == null:
		return
	card.picture = AbilityIcons.champion(champ.data, ability)
	card.badge = Keybinds.short_label("ability_" + slot.to_lower(), slot)


## Takes option `i` of the open talent, for a click and for its key.
func pick(i: int) -> void:
	var tier: TalentTier = champ.pending_talent_tier()
	if tier == null or (tier.level != _picked_level and Time.get_ticks_msec() - _picked_at < NEXT_PICK_MS):
		return
	if champ.order_pick_talent(i):
		_picked_level = tier.level
		_picked_at = Time.get_ticks_msec()


func _on_pressed(i: int) -> void:
	if champ != null and is_instance_valid(champ):
		pick(i)
	_tier_shown = -1
