class_name SurrenderBanner
extends CanvasLayer
## The surrender vote box of an online match (core/surrender_vote.gd), shown
## to the voting team only while its vote runs: who started it, the yes and
## no votes against the number needed, the time left, this player's own vote,
## and Vote Yes / Vote No buttons. The keys (surrender, surrender_no) are
## handled by net/client_world.gd. Redraws from the state the server sends
## (DedicatedServer.surrender_state) and counts down between messages.

const SIZE := Vector2(330, 118)

var net: DedicatedServer = null
var _panel: PanelContainer
var _title: Label
var _sub: Label
var _yes: Button
var _no: Button
var _left := 0.0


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
	_sub = DarkRelay.label("", 13)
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
	if net != null:
		net.surrender_received.connect(func(_s: Dictionary) -> void: _sync())
	_sync()


func vote(yes: bool) -> void:
	if net != null:
		net.send_surrender(yes)


func _state() -> Dictionary:
	return net.surrender_state if net != null else {}


func _sync() -> void:
	_left = float(_state().get("left", 0.0))


func _process(delta: float) -> void:
	var s := _state()
	var on := bool(s.get("active", false)) and not Game.game_over \
		and not (net != null and Game.is_eliminated(net.my_team))
	_panel.visible = on
	if not on:
		return
	# The vote clock is the match clock, which stops while paused.
	if not Game.paused:
		_left = maxf(0.0, _left - delta)
	_title.text = "Surrender?  %d s" % ceili(_left)
	var mine := str(s.get("mine", ""))
	var lines := ["%s started a vote" % str(s.get("by", "A teammate")),
		"%d yes  ·  %d no  ·  %d of %d needed" % [int(s.get("yes", 0)), int(s.get("no", 0)), int(s.get("needed", 0)), int(s.get("voters", 0))]]
	if mine == "":
		lines.append("%s: yes   %s: no" % [Keybinds.label("surrender"), Keybinds.label("surrender_no")])
	else:
		lines.append("You voted %s (you can change it)" % mine)
	_sub.text = "\n".join(lines)
	_yes.disabled = mine == "yes"
	_no.disabled = mine == "no"
