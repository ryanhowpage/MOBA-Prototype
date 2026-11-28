class_name Hud
extends CanvasLayer
## On-screen info. Builds and lays out the HUD pieces: the top bar (clock,
## kills, towers), your champion panel (level, abilities, health, mana, gold,
## stats), the item bar, the minimap, the kill feed, the Tab scoreboard, the
## recall bar, the talent picker, the respawn timer, the shop window, the end-of-match banner and
## a controls reminder. Every piece only reads game state.

var champ = null
## The opponent, set by main.gd. The scoreboard lists every champion, so the
## HUD itself no longer needs it.
var enemy = null
## Set by net/client_world.gd in an online match: the server restarts the
## match itself, so the R and F1 hints change.
var online := false

var _top: TopBar
var _panel: ChampionPanel
var _minimap: Minimap
var _feed: KillFeed
var _scores: Scoreboard
var _respawn: Label
var _banner: Label
var _recall: ProgressBar
var _help: Label
var _items: InventoryBar
var _shop: ShopPanel
var _talents: TalentPicker


func _ready() -> void:
	_top = TopBar.new()
	add_child(_top)
	var half_w := TopBar.BAR_SIZE.x / 2.0
	_anchor(_top, 0.5, 0.0, 0.5, 0.0, -half_w, 0, half_w, TopBar.BAR_SIZE.y)

	_panel = ChampionPanel.new()
	_panel.champ = champ
	add_child(_panel)
	var pw := ChampionPanel.PANEL_SIZE.x / 2.0
	_anchor(_panel, 0.5, 1.0, 0.5, 1.0, -pw, -8 - ChampionPanel.PANEL_SIZE.y, pw, -8)

	# Talent choice, bottom left (clear of the panel at 1280 x 720).
	_talents = TalentPicker.new()
	_talents.champ = champ
	add_child(_talents)
	_anchor(_talents, 0.0, 1.0, 0.0, 1.0, 16, -8 - TalentPicker.SIZE.y, 16 + TalentPicker.SIZE.x, -8)

	_items = InventoryBar.new()
	_items.champ = champ
	add_child(_items)
	_anchor(_items, 0.5, 1.0, 0.5, 1.0, -370, -200, 370, -140)

	_recall = ProgressBar.new()
	_recall.max_value = Champion.RECALL_TIME
	_recall.show_percentage = false
	_recall.visible = false
	add_child(_recall)
	_anchor(_recall, 0.5, 1.0, 0.5, 1.0, -150, -226, 150, -208)

	_minimap = Minimap.new()
	_minimap.champ = champ
	add_child(_minimap)
	# 270 px wide so it clears the champion panel at 1280 x 720.
	if Game.lanes.size() > 1:
		# Square map: a square minimap.
		_anchor(_minimap, 1.0, 1.0, 1.0, 1.0, -246, -246, -16, -16)
	else:
		_anchor(_minimap, 1.0, 1.0, 1.0, 1.0, -286, -112, -16, -16)

	_feed = KillFeed.new()
	add_child(_feed)
	_anchor(_feed, 1.0, 0.0, 1.0, 0.0, -420, 130, -16, 300)
	_connect_team_systems()

	_respawn = _label(Vector2.ZERO, 40)
	_respawn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_respawn.add_theme_color_override("font_color", Color(1.0, 0.75, 0.7))
	_anchor(_respawn, 0.5, 0.5, 0.5, 0.5, -300, -160, 300, -100)
	_respawn.visible = false
	_items.alignment = BoxContainer.ALIGNMENT_CENTER
	_items.slot_left_clicked.connect(_on_slot_left_clicked)
	_items.slot_right_clicked.connect(_on_slot_right_clicked)

	_banner = _label(Vector2.ZERO, 64)
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_anchor(_banner, 0.5, 0.5, 0.5, 0.5, -400, -120, 400, 60)
	_banner.visible = false

	_scores = Scoreboard.new()
	_scores.champ = champ
	_scores.visible = false
	add_child(_scores)
	_anchor(_scores, 0.5, 0.5, 0.5, 0.5, -Scoreboard.WIDTH / 2.0, -100, Scoreboard.WIDTH / 2.0, 100)

	_help = _label(Vector2.ZERO, 14)
	_help.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_anchor(_help, 1.0, 0.0, 1.0, 0.0, -560, 12, -16, 140)
	_help.modulate = Color(1, 1, 1, 0.75)
	_help.text = "Right-click: move / attack   A + left-click: attack-move   S: stop
Q W E R: abilities at cursor   Ctrl + key: learn a rank   B: recall   C: attack range
Space: centre camera   Y: lock/unlock camera   Wheel: zoom
H: last-hit helper (practice aid, off by default)
P: shop (buy at your fountain)   Tab (hold): scoreboard   G: recapture / pick up / use cell   T: base teleport
" + ("Esc: leave the match" if online else "F1: champion select (restarts the match)   Esc: main menu")

	# Added last so it draws over everything else.
	_shop = ShopPanel.new()
	_shop.champ = champ
	_shop.visible = false
	add_child(_shop)
	_anchor(_shop, 1.0, 0.0, 1.0, 0.0, -890, 48, -16, 576)
	# The controls reminder sits under the shop; hide it while the shop is open.
	_shop.visibility_changed.connect(func() -> void: _help.visible = not _shop.visible)

	Game.match_ended.connect(_on_match_ended)


func _anchor(c: Control, al: float, at: float, ar: float, ab: float, ol: float, ot: float, o_r: float, ob: float) -> void:
	c.anchor_left = al
	c.anchor_top = at
	c.anchor_right = ar
	c.anchor_bottom = ab
	c.offset_left = ol
	c.offset_top = ot
	c.offset_right = o_r
	c.offset_bottom = ob


func _label(pos: Vector2, font_size: int) -> Label:
	var l := Label.new()
	l.position = pos
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	l.add_theme_constant_override("outline_size", 6)
	add_child(l)
	return l


func _process(_delta: float) -> void:
	_scores.visible = Game.game_over or Input.is_action_pressed("scoreboard")
	if champ == null or not is_instance_valid(champ):
		return
	_respawn.visible = not champ.alive and not Game.game_over
	if _respawn.visible:
		_respawn.text = "Respawning in %d" % int(ceilf(champ.respawn_left))
	_recall.visible = champ.is_recalling() or champ.is_channeling()
	if champ.is_recalling():
		_recall.max_value = Champion.RECALL_TIME
		_recall.value = Champion.RECALL_TIME - champ.recall_left
	elif champ.is_channeling():
		_recall.max_value = maxf(champ.channel_time, 0.01)
		_recall.value = champ.channel_time - champ.channel_left


## 5v5: announce Salvage drone events in the feed.
func _connect_team_systems() -> void:
	var ts = Game.team_systems
	if ts == null:
		return
	ts.drones_spawned.connect(func(_n): notice("Salvage drones have spawned in the river", ThreeLaneMap.PIT_GLOW))
	ts.drones_taken.connect(func(t, n): notice("%s took the salvage (%d / %d)" % ["Blue" if t == Game.TEAM_BLUE else "Red", n, Game.rules.packs_to_unlock], Game.team_color(t)))
	ts.pool_items_unlocked.connect(func(t): notice("%s can now buy items with pool gold" % ("Blue" if t == Game.TEAM_BLUE else "Red"), Game.team_color(t)))


var _minimap_listener := Callable()


## Lights base teleport destinations on the minimap while picking one.
func set_teleport_preview(on: bool) -> void:
	if _minimap != null:
		_minimap.show_teleports = on


## Routes the next minimap left-click to `cb` (a world point), e.g. for
## picking a base teleport destination.
func listen_minimap_clicks(cb: Callable) -> void:
	_minimap_listener = cb
	if not _minimap.world_clicked.is_connected(_on_minimap_clicked):
		_minimap.world_clicked.connect(_on_minimap_clicked)


func _on_minimap_clicked(p: Vector3) -> void:
	if _minimap_listener.is_valid():
		var cb := _minimap_listener
		_minimap_listener = Callable()
		cb.call(p)


## Short message in the feed (top right), e.g. why G did nothing.
func notice(text: String, col := Color(0.85, 0.87, 0.92)) -> void:
	if _feed != null and text != "":
		_feed.add_line(text, col)


func _unhandled_input(event: InputEvent) -> void:
	if Game.game_over or champ == null or not is_instance_valid(champ):
		return
	if event.is_action_pressed("toggle_shop"):
		_shop.toggle()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel") and _shop.visible:
		_shop.hide()
		get_viewport().set_input_as_handled()


## True while the mouse is over a HUD panel that takes clicks, so the player
## controller doesn't steer the champion through the shop or item bar.
func mouse_over_ui() -> bool:
	var m := get_viewport().get_mouse_position()
	for c in [_shop, _items, _panel, _minimap, _talents]:
		if c != null and c.visible and (c as Control).get_global_rect().has_point(m):
			return true
	return false


## Left-click an item slot: open it in the shop (where it can be sold).
func _on_slot_left_clicked(slot: int) -> void:
	if Game.game_over:
		return
	_shop.open_slot(slot)


## Right-click an item slot: sell it if the shop is open, otherwise open it.
func _on_slot_right_clicked(slot: int) -> void:
	if Game.game_over:
		return
	if _shop.visible:
		_shop.sell_slot(slot)
	else:
		_shop.open_slot(slot)


func _on_match_ended(winner_team: int) -> void:
	_shop.hide()
	_banner.visible = true
	# Move the banner up so the scoreboard fits under it.
	_anchor(_banner, 0.5, 0.5, 0.5, 0.5, -400, -340, 400, -110)
	var won: bool = champ != null and winner_team == champ.team
	var hint := "Next match starts in a few seconds   Esc: leave" if online else "R: play again   F1: other champion   Esc: main menu"
	_banner.text = ("Victory" if won else "Defeat") + "\n" + hint
	_banner.modulate = Color(0.6, 0.85, 1.0) if won else Color(1.0, 0.55, 0.5)
