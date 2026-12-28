class_name PauseBanner
extends CanvasLayer
## The "Paused" banner of an online tournament match (net/competition.gd),
## shown to players and spectators alike while the server has the match
## paused: who paused it, how long it has lasted, the pausing team's pause
## time left, who may resume and the resume countdown. Read-only: it redraws
## from the lobby message the server sends once a second while paused, and
## counts down between messages. F9 (pause_match) pauses and resumes; the
## key is handled by net/client_world.gd.

const SIZE := Vector2(560, 104)

var net: DedicatedServer = null
var _panel: PanelContainer
var _title: Label
var _sub: Label
## Local copies counted down between server messages.
var _elapsed := 0.0
var _resume := -1.0
var _left := 0.0


func _ready() -> void:
	layer = 20
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", DarkRelay.panel_style(Color(DarkRelay.UI_LINE, 0.85), 2, 14))
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)
	_panel.anchor_left = 0.5
	_panel.anchor_right = 0.5
	_panel.anchor_top = 0.28
	_panel.anchor_bottom = 0.28
	_panel.offset_left = -SIZE.x / 2.0
	_panel.offset_right = SIZE.x / 2.0
	_panel.offset_top = -SIZE.y / 2.0
	_panel.offset_bottom = SIZE.y / 2.0
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	_panel.add_child(box)
	_title = DarkRelay.label("Paused", 34)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_title)
	_sub = DarkRelay.label("", DarkRelay.FS_BODY)
	_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_sub)
	_panel.visible = false
	if net != null:
		net.lobby_received.connect(func(_i: Dictionary) -> void: _sync())
	_sync()
	if net != null:
		var delay_control := make_delay_control(net)
		add_child(delay_control)
		delay_control.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		# Just above the minimap in the bottom-right corner (the HUDs put it
		# at -246..-16, or -112..-16 on one-lane maps), never on top of it.
		var bottom := minimap_top() + 8.0
		delay_control.offset_left = -246
		delay_control.offset_right = -16
		delay_control.offset_top = -bottom - 36
		delay_control.offset_bottom = -bottom
		var decisions := preload("res://ui/referee_decisions.gd").new()
		decisions.net = net
		add_child(decisions)
		decisions.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		decisions.offset_left = -246
		decisions.offset_right = -16
		decisions.offset_top = -bottom - 76
		decisions.offset_bottom = -bottom - 40


## How far up from the bottom edge the HUD minimap reaches (positive pixels).
static func minimap_top() -> float:
	return 246.0 if Game.lanes.size() > 1 else 112.0


## The same referee control works between games and during a live match.
static func make_delay_control(server: DedicatedServer) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(DarkRelay.label("Spectator Delay", DarkRelay.FS_BODY))
	var seconds := SpinBox.new()
	seconds.max_value = 600.0
	seconds.step = 0.1
	seconds.suffix = "s"
	seconds.tooltip_text = "Zero turns off the in-game spectator delay."
	row.add_child(seconds)
	seconds.value_changed.connect(func(value): server.send_lobby_rules({"spectator_delay": value}))
	var sync := func(info: Dictionary):
		row.visible = info.get("referee", false) and info.get("phase") != DedicatedServer.PHASE_RESULTS
		seconds.set_value_no_signal(float(info.get("comp", {}).get("spectator_delay", 0.0)))
	server.lobby_received.connect(sync)
	# Sliced retirement frees the SpinBox before its unscripted parent.
	seconds.tree_exiting.connect(func():
		if is_instance_valid(server) and server.lobby_received.is_connected(sync):
			server.lobby_received.disconnect(sync), CONNECT_ONE_SHOT)
	sync.call(server.lobby)
	return row


func _sync() -> void:
	var c: Dictionary = net.lobby.get("comp", {}) if net != null else {}
	_elapsed = float(c.get("pause_elapsed", 0.0))
	_resume = float(c.get("resume_left", -1.0))
	var team: int = int(c.get("paused_team", -1))
	var used: Array = c.get("pause_seconds_used", [])
	_left = float(c.get("pause_budget", 0.0)) - (float(used[team]) if team >= 0 and team < used.size() else 0.0)


func _process(delta: float) -> void:
	var c: Dictionary = net.lobby.get("comp", {}) if net != null else {}
	var on := bool(c.get("paused", false))
	_panel.visible = on
	if not on:
		return
	var team: int = int(c.get("paused_team", -1))
	if _resume >= 0.0:
		_resume = maxf(0.0, _resume - delta)
		_title.text = KillFeed.title_case("Resuming in %d") % ceili(_resume)
		_title.add_theme_color_override("font_color", Color(0.55, 0.95, 0.6))
		_sub.text = "Get Ready."
		return
	_elapsed += delta
	if team >= 0:
		_left = maxf(0.0, _left - delta)
	_title.text = "Paused"
	_title.add_theme_color_override("font_color", Game.team_color(team).lightened(0.3) if team >= 0 else DarkRelay.UI_LINE)
	var by := str(c.get("paused_by", ""))
	var lines: Array = []
	if c.get("pause_reason") == "disconnect":
		lines.append("%s Disconnected (%s)" % [by, _clock(_elapsed)])
	elif c.get("official", false):
		lines.append(KillFeed.title_case("%s paused (%s). Official match: no time limit") % [by, _clock(_elapsed)])
	elif team >= 0:
		lines.append(KillFeed.title_case("%s (%s) paused  ·  %s  ·  %s of %s's pause time left") % [by, Game.team_name(team), _clock(_elapsed), _clock(_left), Game.team_name(team)])
	else:
		lines.append(KillFeed.title_case("Referee %s paused  ·  %s") % [by, _clock(_elapsed)])
	var key := Keybinds.label("pause_match")
	if team < 0:
		if net.lobby.get("referees", []).is_empty():
			lines.append("The Lobby Leader Can Resume.")
		else:
			lines.append(KillFeed.title_case("Only a referee can resume."))
	elif net != null and net.my_team == team:
		lines.append(KillFeed.title_case("Resume from the Menu (or %s)") % key)
	elif c.get("official", false):
		lines.append(KillFeed.title_case("Only the pausing team or a referee can resume."))
	else:
		var wait := maxf(0.0, float(c.get("pause_min", 0.0)) - _elapsed)
		lines.append((KillFeed.title_case("Resume from the Menu (or %s)") % key) if wait <= 0.0 else KillFeed.title_case("Your team can resume in %d s (Menu or %s)") % [ceili(wait), key])
	_sub.text = "\n".join(lines)


static func _clock(seconds: float) -> String:
	var t := int(seconds)
	return "%d:%02d" % [floori(t / 60.0), t % 60]
