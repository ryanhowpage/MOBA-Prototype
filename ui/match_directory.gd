extends VBoxContainer
## Public match directory for the address currently selected in Multiplayer.
signal selected(port: int, match_name: String, spectate: bool)
signal create_pressed
signal notice(text: String)

var host := ""
var elapsed := 0.0
var get_request := HTTPRequest.new()
var post_request := HTTPRequest.new()
var rows := VBoxContainer.new()
var panel := VBoxContainer.new()
var create := Button.new()
var unavailable := Label.new()
var posting := false
var can_create := false


func _ready() -> void:
	get_request.timeout = 3
	post_request.timeout = 30
	for request in [get_request, post_request]:
		request.body_size_limit = 32768
		request.max_redirects = 0
		add_child(request)
	get_request.request_completed.connect(_listed)
	post_request.request_completed.connect(_created)
	add_child(panel)
	var heading := Label.new()
	heading.text = "Matches On This Server"
	panel.add_child(heading)
	panel.add_child(rows)
	var actions := HBoxContainer.new()
	panel.add_child(actions)
	var refresh := Button.new()
	refresh.text = "Refresh"
	refresh.pressed.connect(fetch)
	actions.add_child(refresh)
	create.text = "Create Match"
	create.pressed.connect(func(): create_pressed.emit())
	actions.add_child(create)
	unavailable.text = "Match Directory Unavailable. Use Direct Connect / Host (LAN) To Join By Address And Port."
	unavailable.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(unavailable)
	panel.hide()
	unavailable.hide()


func set_host(value: String) -> void:
	get_request.cancel_request()
	post_request.cancel_request()
	posting = false
	host = value.strip_edges()
	panel.hide()
	unavailable.hide()
	if is_visible_in_tree():
		fetch()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	elapsed += delta
	if elapsed >= 5:
		fetch()


func url() -> String:
	if host.is_empty() or "/" in host or "@" in host or "?" in host or "#" in host:
		return ""
	var address := host
	if ":" in host:
		address = host.trim_prefix("[").trim_suffix("]")
		if not address.is_valid_ip_address():
			return ""
		address = "[" + address + "]"
	return "http://" + address + ":7780/v1/matches"


func fetch() -> void:
	elapsed = 0
	get_request.cancel_request()
	if url() == "" or get_request.request(url()) != OK:
		panel.hide()
		unavailable.show()


func _listed(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	var data = JSON.parse_string(body.get_string_from_utf8()) if result == HTTPRequest.RESULT_SUCCESS and code == 200 else null
	if not data is Dictionary or not data.get("matches") is Array:
		panel.hide()
		unavailable.show()
		return
	for child in rows.get_children():
		rows.remove_child(child)
		child.queue_free()
	var phases := {"lobby": "In Lobby", "draft": "Drafting", "match": "In Match", "results": "Results"}
	for m in data.matches:
		if not m is Dictionary or not m.has_all(["port","name","phase","map","team_size","players","max_players","protocol"]):
			continue
		var port := int(m.port)
		if port < 1 or port > 65535:
			continue
		var name_text := str(m.name).left(48)
		var row := VBoxContainer.new()
		rows.add_child(row)
		var caption := Label.new()
		caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var compatible := int(m.protocol) == DedicatedServer.PROTOCOL_VERSION
		caption.text = "%s · %s · %s · %d/%d · %s" % [name_text,
			MatchSetup.map_title(str(m.map)), MatchSetup.size_label(clampi(int(m.team_size), 1, 5), str(m.map)),
			int(m.players), int(m.max_players), phases.get(str(m.phase), "") if compatible else "Different Version"]
		row.add_child(caption)
		var buttons := HBoxContainer.new()
		row.add_child(buttons)
		for watch in [false, true]:
			var action := Button.new()
			action.text = "Spectate" if watch else "Join"
			action.disabled = not compatible
			action.pressed.connect(selected.emit.bind(port, name_text, watch))
			buttons.add_child(action)
	can_create = data.get("can_create") == true and int(data.get("protocol", 0)) == DedicatedServer.PROTOCOL_VERSION
	create.disabled = posting or not can_create
	unavailable.hide()
	panel.show()


func submit(map: String, size: int) -> void:
	if posting or not can_create:
		return
	var err := post_request.request(url(), ["Content-Type: application/json"], HTTPClient.METHOD_POST,
		JSON.stringify({"map": map, "team_size": size}))
	if err == OK:
		posting = true
		create.disabled = true
	else:
		notice.emit("Could Not Create Match")


func _created(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	posting = false
	create.disabled = not can_create
	if not is_visible_in_tree():
		return
	var data = JSON.parse_string(body.get_string_from_utf8()) if result == HTTPRequest.RESULT_SUCCESS else null
	if code == 200 and data is Dictionary and int(data.get("port", 0)) in range(1, 65536):
		selected.emit(int(data.port), str(data.get("name", "Match")), false)
	else:
		notice.emit(str(data.get("error", "Could Not Create Match")) if data is Dictionary else "Could Not Create Match")
