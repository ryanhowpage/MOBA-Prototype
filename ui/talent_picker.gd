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
var _cards: Array = []
var _tier_shown := -1
## Keybinds.version the cards were drawn for.
var _keys_shown := -1


func _ready() -> void:
	var v := build_panel(self, "Choose A Talent")
	_side = v.get_meta("side")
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
	if tier == null or (tier.level == _tier_shown and Keybinds.version == _keys_shown):
		return
	_tier_shown = tier.level
	_keys_shown = Keybinds.version
	_side.text = "Level %d" % tier.level
	for i in _cards.size():
		var card: PickCard = _cards[i]
		card.visible = i < tier.options.size()
		if card.visible:
			_fill(card, tier.options[i])


## Puts talent `opt` on `card`: its name and text, and the picture of the
## ability it changes (or the passive), or a sign for its stat.
func _fill(card: PickCard, opt: TalentOption) -> void:
	card.title = opt.display_name
	card.body = opt.description
	card.picture = null
	card.badge = ""
	card.glyph = PickCard.glyph_for(opt.stats)
	var keys := opt.ability_keys()
	if not keys.is_empty() and champ.abilities.has(keys[0]):
		card.picture = AbilityIcons.champion(champ.data, champ.abilities[keys[0]])
		card.badge = Keybinds.short_label("ability_" + String(keys[0]).to_lower(), keys[0])
	elif opt.stats.is_empty() and champ.data != null and champ.data.passive != null:
		# Changes the passive, or a pet or drone that comes with it.
		card.picture = AbilityIcons.champion(champ.data, champ.data.passive)
		card.badge = "P"
	card.refresh(CARD_W)


func _on_pressed(i: int) -> void:
	if champ != null and is_instance_valid(champ):
		champ.order_pick_talent(i)
	_tier_shown = -1
