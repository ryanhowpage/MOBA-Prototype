class_name StatPointPicker
extends PanelContainer
## Shown while you have a skill point with nothing else to spend it on (every
## rank you can learn is learned and no talent is open): one card per stat in
## data/stat_points.tres (PickCard), with how many points it already has.
## Clicking one (or its key, Ctrl+1-4 by default) buys it through
## Champion.order_stat_point. Hidden otherwise. Same look as TalentPicker.

var champ = null
var _side: Label
var _cards: Array = []
var _shown_key := ""


func _ready() -> void:
	var v := TalentPicker.build_panel(self, "Choose A Stat")
	_side = v.get_meta("side")
	var options: Array = StatPointRules.get_rules().options
	for i in mini(options.size(), 4):
		var card := PickCard.new()
		card.action = "talent_%d" % (i + 1)
		card.pressed.connect(_on_pressed.bind(i))
		v.add_child(card)
		_cards.append(card)
	visible = false


func _process(_delta: float) -> void:
	var on: bool = champ != null and is_instance_valid(champ) and champ.alive \
		and not Game.game_over and champ.has_leftover_point()
	visible = on
	if not on:
		return
	# Rebuild the cards only when the points, picks or keys change.
	var key := "%d %s %d" % [champ.skill_points, str(champ.stat_point_picks), Keybinds.version]
	if key == _shown_key:
		return
	_shown_key = key
	_side.text = "%d point%s" % [champ.skill_points, "" if champ.skill_points == 1 else "s"]
	var options: Array = StatPointRules.get_rules().options
	for i in _cards.size():
		var card: PickCard = _cards[i]
		var opt: StatPointOption = options[i]
		card.title = opt.display_name
		card.count = champ.stat_point_picks.get(opt.id, 0)
		card.glyph = PickCard.glyph_for(opt.stats_pct if opt.stats.is_empty() else opt.stats)
		card.disabled = not champ.can_buy_stat_point(i)
		card.refresh(TalentPicker.CARD_W)


func _on_pressed(i: int) -> void:
	if champ != null and is_instance_valid(champ):
		champ.order_stat_point(i)
	_shown_key = ""
