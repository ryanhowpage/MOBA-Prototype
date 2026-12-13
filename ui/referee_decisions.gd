extends HBoxContainer
## Tournament decisions live in the match HUD. Server refusals use the
## existing DedicatedServer.notice_received -> ClientWorld._show_notice path.

var net: DedicatedServer
var _dialog := CenterContainer.new()
var _title := Label.new()
var _choices := OptionButton.new()
var _confirm := Button.new()
var _award := false
var _bug_required := false
var _voyager_killed := false


func _ready() -> void:
	Game.unit_died.connect(_on_death)
	alignment = BoxContainer.ALIGNMENT_CENTER
	_button(self, "Remake").pressed.connect(_open.bind(false))
	_button(self, "Award Win").pressed.connect(_open.bind(true))
	var overlay := CanvasLayer.new()
	overlay.layer = 21
	add_child(overlay)
	overlay.add_child(_dialog)
	_dialog.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dialog.hide()
	var panel := PanelContainer.new()
	var style := DarkRelay.panel_style(DarkRelay.UI_LINE, 2, 14)
	style.set_content_margin_all(24)
	panel.add_theme_stylebox_override("panel", style)
	_dialog.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	panel.add_child(column)
	column.add_child(_title)
	column.add_child(_choices)
	_choices.item_selected.connect(_select)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(row)
	row.add_child(_confirm)
	_confirm.pressed.connect(_submit)
	_button(row, "Cancel").pressed.connect(_dialog.hide)
	_sync()


func _button(parent: Control, caption: String) -> Button:
	var button := Button.new()
	# Release the opener so Space cannot reopen a dismissed decision.
	if parent == self:
		button.focus_mode = Control.FOCUS_NONE
	button.text = caption
	parent.add_child(button)
	return button


func _process(_delta: float) -> void:
	_sync()


func _sync() -> void:
	visible = is_instance_valid(net) and not Game.game_over and not net.replaying \
		and net.lobby.get("referee", false) and net.lobby.get("spectator", false) \
		and net.lobby.get("in_match", false) \
		and net.lobby.get("comp", {}).get("draft", "") == Competition.FORMAT_TOURNAMENT
	if not visible:
		_dialog.hide()
	elif _dialog.visible and not _award and not _bug_required and not _free_remake():
		_require_bug()


func _on_death(victim, _killer) -> void:
	if is_instance_valid(victim) and victim.is_champion:
		_voyager_killed = true


func _free_remake() -> bool:
	# Referees joining mid-match can already have deaths on the scoreboard.
	if not _voyager_killed:
		for unit in Game.units:
			if is_instance_valid(unit) and unit.is_champion and unit.deaths > 0:
				_voyager_killed = true
				break
	return Competition.remake_allowed(Game.match_time, _voyager_killed, "")


func _open(award: bool) -> void:
	_award = award
	_bug_required = false
	_choices.clear()
	_choices.visible = award
	_confirm.disabled = award
	_dialog.show()
	if award:
		_title.text = "Which team should win this match?"
		_choices.add_item("Choose A Team")
		for team in int(net.lobby.team_count):
			_choices.add_item(Game.team_name(team))
		_confirm.text = "Confirm Award Win"
	else:
		_title.text = "Remake this match with the same picks and sides?"
		_confirm.text = "Confirm Remake"
	_sync()


func _require_bug() -> void:
	_bug_required = true
	_title.text = "A remake now requires a game-breaking bug."
	_choices.show()
	_choices.add_item("Choose A Reason")
	_choices.add_item("Game-Breaking Bug")
	_confirm.disabled = true


func _select(index: int) -> void:
	_confirm.disabled = index <= 0
	if _award and index > 0:
		_title.text = "Award the win to %s?" % _choices.get_item_text(index)


func _submit() -> void:
	_sync()
	if not _dialog.visible or _confirm.disabled:
		return
	_dialog.hide()
	if _award:
		var team := _choices.selected - 1
		if team >= 0 and team < int(net.lobby.team_count) and Game.team_name(team) == _choices.get_item_text(team + 1):
			_send_winner(team)
	else:
		_send_remake("bug" if _bug_required else "")


func _send_winner(team: int) -> void:
	net.rpc_set_winner.rpc_id(1, team)


func _send_remake(reason: String) -> void:
	net.rpc_remake.rpc_id(1, reason)
