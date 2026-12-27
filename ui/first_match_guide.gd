class_name FirstMatchGuide
extends Node
## Helps a new player through the first matches plan (core/first_matches.gd)
## from inside the match. In match 1 it shows the Next Step card, a gold frame
## around Buy Next and the player's lane on the minimap. While the plan sets
## talents and relics, it takes the recommended ones through the Voyager's
## orders, the same ones the pickers send.

const LAYOUT: MapLayout = preload("res://data/map/three_lane.tres")
const LAST_HITS := 3
## How close to the lane's meeting ground (share of its length) counts as there.
const LANE_SHARE := 0.25
const LANE_REACH := 12.0

var hud: Hud
var champ
var card: NextStepCard
var _done := []
var _lane: Lane
var _lane_label: PanelContainer
var _glow: Panel
var _items := []
var _purchases := 0
var _bought_at_step := 0
var _towers := -1
var _wait := 0.0


func _ready() -> void:
	champ.inventory_changed.connect(_on_inventory_changed)
	_items = _held()
	if FirstMatches.current != 1:
		return
	var index: int = LAYOUT.bot_lanes[0]
	_lane = Game.lanes[index] if index < Game.lanes.size() else null
	card = NextStepCard.new()
	if _lane != null:
		card.lane = LAYOUT.lane_names[index]
	_done.resize(NextStepCard.STEPS.size())
	_done.fill(false)
	hud.add_child(card)
	card.position = Vector2(16, 10)
	_lane_label = _make_lane_label()
	hud.add_child(_lane_label)
	_glow = _make_glow()
	hud._quick_buy._next.add_child(_glow)
	_update()


func _process(delta: float) -> void:
	if champ == null or not is_instance_valid(champ) or Game.game_over:
		if card != null:
			for c: CanvasItem in [card, _lane_label, _glow]:
				c.hide()
			hud._minimap.guide_path = PackedVector3Array()
		return
	_wait -= delta
	if _wait <= 0.0:
		_wait = 0.2
		_pick_for_player()
		if card != null:
			_update()
	# In a small window the shop reaches the card; the shop says what to buy.
	if card != null:
		card.modulate.a = 0.0 if hud._shop.visible and hud._shop.get_global_rect().intersects(card.get_global_rect()) else 1.0


func _pick_for_player() -> void:
	if FirstMatches.hides("talents"):
		var tier: TalentTier = champ.pending_talent_tier()
		if tier != null:
			var i := Recommended.talent(champ.data, tier)
			if champ.order_pick_talent(i):
				hud.notice("Talent picked for you: %s" % tier.options[i].display_name, DarkRelay.GOLD)
	if FirstMatches.hides("relics") and champ.relic_choice_pending and champ.order_pick_relic(0):
		hud.notice("Relic picked for you: %s" % champ.relic.display_name, DarkRelay.GOLD)


func _held() -> Array:
	return champ.inventory.items().map(func(it: ItemData) -> String: return it.id)


## A purchase puts an item in that wasn't there.
func _on_inventory_changed(_c) -> void:
	var now := _held()
	for id in now:
		if now.count(id) > _items.count(id):
			_purchases += 1
			break
	_items = now


func _update() -> void:
	var overlay: bool = hud._overlay_open
	var was: int = _done.find(false)
	_check(0, champ.base_abilities.keys().any(func(k) -> bool: return champ.ability_rank(k) > 0))
	_check(1, _purchases > 0)
	_check(2, _lane == null or _at_lane())
	_check(3, champ.cs >= LAST_HITS)
	_check(4, was == 4 and _purchases > _bought_at_step)
	var towers := _enemy_towers()
	_towers = maxi(_towers, towers)
	_check(5, towers < _towers)
	var at: int = _done.find(false)
	if at == 4 and was != 4:
		_bought_at_step = _purchases
	card.show_step(at, _done)
	card.visible = not overlay
	_glow.visible = at == 1
	var walking := at in [1, 2] and _lane != null
	_lane_label.visible = walking and not overlay
	hud._minimap.guide_path = _path() if walking else PackedVector3Array()
	if walking:
		var map: Rect2 = hud._minimap.get_rect()
		var x := map.position.x - _lane_label.size.x - 24.0
		if Display.minimap_side == "left":
			x = map.end.x + 24.0
		_lane_label.position = Vector2(x, map.position.y + 36.0)


## Steps stay done, whatever order they happen in.
func _check(i: int, on: bool) -> void:
	if on:
		_done[i] = true


func _at_lane() -> bool:
	var p: Vector3 = champ.global_position
	return _lane.distance_to(p) < LANE_REACH and _lane.team_progress(champ.team, p) > _lane.length() * LANE_SHARE


func _enemy_towers() -> int:
	return Game.units.filter(func(u) -> bool: return is_instance_valid(u) and u is Tower and u.alive and u.team == 1 - champ.team).size()


## From the player to the ground where the lane's waves will meet.
func _path() -> PackedVector3Array:
	var out := PackedVector3Array([champ.global_position])
	var goal := _lane.length() * 0.36
	var from := maxf(_lane.team_progress(champ.team, champ.global_position), 0.0)
	var s := from + 4.0
	while s < goal:
		out.append(_lane.team_point(champ.team, s))
		s += 4.0
	out.append(_lane.team_point(champ.team, goal))
	return out


func _make_lane_label() -> PanelContainer:
	var box := PanelContainer.new()
	box.name = "YourLane"
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := DarkRelay.panel_style(DarkRelay.GOLD, 1, DarkRelay.R_CTL)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 5
	style.content_margin_bottom = 5
	box.add_theme_stylebox_override("panel", style)
	var l := DarkRelay.label("Your Lane: %s" % card.lane, DarkRelay.FS_SMALL + 1)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(l)
	return box


func _make_glow() -> Panel:
	var p := Panel.new()
	p.name = "Glow"
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.set_anchors_preset(Control.PRESET_FULL_RECT)
	var box := StyleBoxFlat.new()
	box.draw_center = false
	box.border_color = DarkRelay.GOLD
	box.set_border_width_all(3)
	box.set_corner_radius_all(DarkRelay.R_PANEL)
	box.set_expand_margin_all(3)
	box.shadow_color = Color(DarkRelay.GOLD, 0.35)
	box.shadow_size = 12
	p.add_theme_stylebox_override("panel", box)
	return p
