class_name SurrenderBanner
extends CanvasLayer
## The surrender vote box of an online match (core/surrender_vote.gd), shown
## to the voting team only while its vote runs: who started it, the yes and
## no votes against the number needed, the time left, this player's own vote,
## and Vote Yes / Vote No buttons. The keys (surrender, surrender_no) are
## handled by net/client_world.gd. Redraws from the state the server sends
## (DedicatedServer.surrender_state) and counts down between messages.
##
## Between votes, once the match clock passes SurrenderRules.earliest_seconds,
## a small Surrender button sits in the same spot: clicking it starts a vote
## (scene.surrender(), the same as Ctrl+F). Offline (core/main.gd) there is
## no net and only that button shows, since a lone player's vote passes at once.
## Both panels join HUD_CLICK_GROUP, so a click on them never moves the Voyager.

const SIZE := Vector2(330, 118)
## Hud.mouse_over_ui() treats Controls in this group as click-taking panels.
const HUD_CLICK_GROUP := "hud_click_panel"

var net: DedicatedServer = null
## The match scene (core/main.gd or net/client_world.gd), for surrender()
## and can_surrender(). Defaults to the parent.
var scene: Node = null
var _start: Button
var _key_version := Keybinds.version
var _earliest := 900.0
var _panel: PanelContainer
var _title: Label
var _sub: Label
var _yes: Button
var _no: Button
var _left := 0.0
var _shop: ShopPanel
var _portraits: AllyPortraits


func _ready() -> void:
	layer = 19
	_panel = PanelContainer.new()
	_panel.name = "SurrenderPanel"
	_panel.add_theme_stylebox_override("panel", DarkRelay.panel_style(Color(DarkRelay.UI_LINE, 0.85), 2, 12))
	add_child(_panel)
	_panel.anchor_left = 1.0
	_panel.anchor_right = 1.0
	_panel.anchor_top = 0.42
	_panel.anchor_bottom = 0.42
	_panel.offset_left = -SIZE.x - 16.0
	_panel.offset_right = -16.0
	_panel.offset_top = -SIZE.y / 2.0
	_panel.offset_bottom = SIZE.y / 2.0
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	_panel.add_child(box)
	_title = DarkRelay.label("Surrender?", 20)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_title)
	_sub = DarkRelay.label("", DarkRelay.FS_SMALL)
	_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_sub)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	box.add_child(row)
	_yes = Button.new()
	_yes.name = "SurrenderVoteYes"
	_yes.text = "Vote Yes"
	_yes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_yes.focus_mode = Control.FOCUS_NONE
	_yes.pressed.connect(func() -> void: vote(true))
	row.add_child(_yes)
	_no = Button.new()
	_no.name = "SurrenderVoteNo"
	_no.text = "Vote No"
	_no.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_no.focus_mode = Control.FOCUS_NONE
	_no.pressed.connect(func() -> void: vote(false))
	row.add_child(_no)
	_panel.visible = false
	_panel.add_to_group(HUD_CLICK_GROUP)
	_start = Button.new()
	_start.name = "SurrenderStart"
	_start.text = "Surrender"
	_start.focus_mode = Control.FOCUS_NONE
	_refresh_key()
	_start.add_theme_font_size_override("font_size", DarkRelay.FS_SMALL)
	_start.pressed.connect(start_vote)
	add_child(_start)
	_start.anchor_left = 1.0
	_start.anchor_right = 1.0
	_start.anchor_top = 0.42
	_start.anchor_bottom = 0.42
	_start.offset_left = -112.0
	_start.offset_right = -16.0
	_start.offset_top = -15.0
	_start.offset_bottom = 15.0
	_start.visible = false
	_start.add_to_group(HUD_CLICK_GROUP)
	var rules := load(SurrenderRules.PATH) as SurrenderRules
	if rules != null:
		_earliest = rules.earliest_seconds
	if scene == null:
		scene = get_parent()
	if net != null:
		net.surrender_received.connect(func(_s: Dictionary) -> void: _sync())
	_sync()


## The Surrender button: start a vote (or vote yes), like Ctrl+F.
func start_vote() -> void:
	if scene != null and scene.has_method("surrender"):
		scene.surrender()


## Keep the vote accessible beside the scaled shop, even in a narrow window.
func _place_controls(shop_open: bool) -> void:
	var right := 16.0
	if Display.portrait_place == "right":
		right = 12.0 + AllyPortraits.VSIZE.x + 12.0
	if not is_equal_approx(_start.offset_right, -right):
		_start.offset_left = -right - 96.0
		_start.offset_right = -right
	# Above-minimap portraits rise with UI scale. Restore the normal anchor
	# as soon as there is enough space again.
	var y := get_viewport().get_visible_rect().size.y * _start.anchor_top - 15.0
	if is_instance_valid(_portraits) and _portraits.is_visible_in_tree() and not _portraits.vertical:
		var row := _portraits.get_global_rect()
		if row.end.x > _start.position.x:
			y = minf(y, row.position.y - _start.size.y - 6.0)
	_start.position.y = maxf(0.0, y)
	var factor := 1.0
	if shop_open:
		var edge := _shop.get_global_rect().position.x - 8.0
		right = get_viewport().get_visible_rect().size.x - edge
		factor = clampf((edge - 8.0) / SIZE.x, 0.0, 1.0)
	_panel.pivot_offset = Vector2(SIZE.x, 0.0)
	_panel.scale = Vector2.ONE * factor
	if not is_equal_approx(_panel.offset_right, -right):
		_panel.offset_right = -right
		_panel.offset_left = -right - SIZE.x


func vote(yes: bool) -> void:
	if net != null:
		net.send_surrender(yes)


func _state() -> Dictionary:
	return net.surrender_state if net != null else {}


func _sync() -> void:
	_left = float(_state().get("left", 0.0))


func _refresh_key() -> void:
	_key_version = Keybinds.version
	_start.tooltip_text = "Start a surrender vote for your team (%s)." % Keybinds.label("surrender")


func _process(delta: float) -> void:
	if _key_version != Keybinds.version:
		_refresh_key()
	var s := _state()
	var on := bool(s.get("active", false)) and not Game.game_over \
		and not (net != null and Game.is_eliminated(net.my_team))
	_panel.visible = on
	# Online the player HUD can arrive with the first spawn.
	if not is_instance_valid(_shop) and scene != null:
		for child in scene.find_children("*", "Hud", false, false):
			_shop = child._shop
			_portraits = child._portraits
			break
	var shop_open := is_instance_valid(_shop) and _shop.is_visible_in_tree()
	_place_controls(shop_open)
	_start.visible = not on and not shop_open and Game.match_time >= _earliest and scene != null \
		and scene.has_method("can_surrender") and scene.can_surrender()
	if not on:
		return
	# The vote clock is the match clock, which stops while paused.
	if not Game.paused:
		_left = maxf(0.0, _left - delta)
	_title.text = "Surrender?  %d s" % ceili(_left)
	var mine := str(s.get("mine", ""))
	var lines := [KillFeed.title_case("%s started a vote") % str(s.get("by", "A Teammate")),
		KillFeed.title_case("%d yes  ·  %d no  ·  %d of %d needed") % [int(s.get("yes", 0)), int(s.get("no", 0)), int(s.get("needed", 0)), int(s.get("voters", 0))]]
	if mine == "":
		lines.append(KillFeed.title_case("%s: yes   %s: no") % [Keybinds.label("surrender"), Keybinds.label("surrender_no")])
	else:
		lines.append(KillFeed.title_case("You voted %s (you can change it)" % mine))
	_sub.text = "\n".join(lines)
	_yes.disabled = mine == "yes"
	_no.disabled = mine == "no"
