class_name PartyBox
extends VBoxContainer
## Friends to queue with, on the Ranked and Unranked screens: who is in the
## party, a box to invite someone by name, and the answer to an invite.
## The account service holds the party (RankedClient.state.pair).

const NAME_HINT := "Friend's Name"

var screen: QueueScreen
## Seats to show as a list, 0 for one line of text.
var slots := 0

var _text: Label
var _list := VBoxContainer.new()
var _name := LineEdit.new()
var _invite: Button
var _accept: Button
var _leave: Button


func _init(for_screen: QueueScreen = null) -> void:
	screen = for_screen
	add_theme_constant_override("separation", DarkRelay.SP_3)


func _ready() -> void:
	_list.add_theme_constant_override("separation", DarkRelay.SP_2)
	add_child(_list)
	_text = DarkRelay.label("", DarkRelay.FS_BODY)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_text)
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = DarkRelay.H_MD
	row.add_theme_constant_override("separation", DarkRelay.SP_2)
	add_child(row)
	_name.name = "PartyFriend"
	_name.placeholder_text = NAME_HINT
	_name.max_length = 32
	_name.custom_minimum_size.x = 180
	_name.text_submitted.connect(func(_t: String) -> void: _on_invite())
	_name.text_changed.connect(func(_t: String) -> void: show_state())
	row.add_child(_name)
	_invite = QueueScreen.button("Invite", _on_invite)
	row.add_child(_invite)
	_accept = QueueScreen.button("Join", _on_accept)
	DarkRelay.make_primary(_accept)
	row.add_child(_accept)
	_leave = QueueScreen.button("Leave Party", _on_leave)
	row.add_child(_leave)
	show_state()


func _on_invite() -> void:
	var friend := _name.text.strip_edges()
	if friend == "" or _invite.disabled:
		return
	await screen.act("pair", {"action": "invite", "name": friend})
	if is_inside_tree() and screen.client.note == "":
		screen.client.note = "Invite sent to %s. They have a minute to join." % friend
		_name.clear()
		show_state()


func _on_accept() -> void:
	screen.act("pair", {"action": "accept"})


func _on_leave() -> void:
	screen.act("pair", {"action": "leave" if not screen.client.party().is_empty() else "decline"})


func show_state() -> void:
	if not is_node_ready() or not is_inside_tree():
		return
	var client := screen.client
	var pair: Dictionary = client.state.get("pair", {})
	var members := client.party()
	var invite := str(pair.get("invite", "")) if members.is_empty() else ""
	var leader: bool = pair.get("leader", true)
	var room := screen.max_party()
	var idle := client.queue_state() == "idle" and client.available(screen.mode) and not screen.is_busy()
	_name.visible = invite == "" and leader and members.size() < room
	_name.editable = idle
	_invite.visible = _name.visible
	_invite.disabled = not idle or _name.text.strip_edges() == ""
	_accept.visible = invite != ""
	_accept.disabled = not idle
	_leave.visible = invite != "" or not members.is_empty()
	_leave.text = "Decline" if invite != "" else "Leave Party"
	_leave.disabled = not idle
	if invite != "":
		_text.text = "%s wants to queue with you." % invite
	elif members.size() > room:
		_text.text = "Your party is too big for this queue. It takes %d players." % room
	elif not members.is_empty():
		var others := members.filter(func(who) -> bool: return who != AccountSession.display_name())
		_text.text = "%s%s" % ["" if slots > 0 else "You are queuing with %s. " % " and ".join(others),
			"Find Match queues all of you." if leader else "%s starts the queue." % members[0]]
	else:
		_text.text = screen.party_hint()
	_show_list(members)


func _show_list(members: Array) -> void:
	_list.visible = slots > 0
	if slots <= 0:
		return
	while _list.get_child_count() < slots:
		var panel := PanelContainer.new()
		panel.add_child(DarkRelay.label("", DarkRelay.FS_BODY))
		_list.add_child(panel)
	var names: Array = members if not members.is_empty() else [AccountSession.display_name()]
	for i in _list.get_child_count():
		var taken := i < names.size()
		var style := DarkRelay.panel_style(Color(DarkRelay.UI_LINE, 0.5 if taken else 0.2), 1, DarkRelay.R_PANEL)
		style.set_content_margin_all(DarkRelay.SP_2)
		style.content_margin_left = DarkRelay.SP_3
		_list.get_child(i).add_theme_stylebox_override("panel", style)
		var line: Label = _list.get_child(i).get_child(0)
		line.text = (str(names[i]) + ("  ·  Leader" if i == 0 and names.size() > 1 else "")) if taken else "Open Seat"
		line.add_theme_color_override("font_color", DarkRelay.TEXT_3 if not taken else DarkRelay.GOLD if names[i] == AccountSession.display_name() else DarkRelay.SIGNAL)
