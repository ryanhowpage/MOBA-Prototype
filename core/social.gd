extends Node
## The player's friends, kept by the account service (tools/accounts/
## friends.go). Autoloaded as "Social".
##
## Every few seconds it tells the service what this player is doing (on the
## menu, in a lobby, in a match) and gets the whole list back: friends and
## what they are doing, requests, lobby invites and blocked players. Screens
## read the variables here and redraw on `changed`; every change goes through
## act(), which also answers with the whole list.
##
## Also owns what shows over any scene: the friends panel (open_panel(),
## ui/friends_panel.gd), the chat with a friend (open_chat(),
## ui/message_window.gd), other players' profiles (open_profile(),
## ui/player_profile.gd) and the pop-up for a new invite, request or message
## (ui/friend_toast.gd). Pop-ups never show in an online draft or match.
##
## Without a sign-in (no launcher, a server, tests) and in the Spectator app it
## does nothing.

## The list was read again, or what the panel should say changed.
signal changed

const MENU_SCENE := "res://menu.tscn"
## Under Settings and its boxes, over everything else.
const LAYER := 45
const REPLY_LIMIT := 524288
## Scenes that are a game of their own, and what a player there is doing.
const OFFLINE_SCENES := {"res://main.tscn": "bots", "res://practice.tscn": "practice", "res://tutorial.tscn": "tutorial",
	"res://delta_tutorial.tscn": "tutorial"}
## Seconds between looks (the service calls a player offline after a few
## missed ones, statusSeconds in friends.go).
const GAPS := {"menu": 8.0, "queue": 8.0, "lobby": 8.0, "draft": 12.0, "practice": 12.0, "bots": 12.0, "tutorial": 12.0, "watching": 40.0, "match": 40.0}
const PANEL_GAP := 4.0
## How often a change of scene or lobby is noticed.
const CHECK_SECONDS := 0.25
## While the player answers Discord's page in the browser.
const DISCORD_WAIT := 180.0
const NO_ANSWER := "The Account Service Didn't Answer. Try Again In A Moment."

var friends: Array = []
var incoming: Array = []
var outgoing: Array = []
var blocked: Array = []
var recent: Array = []
var invites: Array = []
## Invites to captain drafts: a friend and the draft's code.
var draft_invites: Array = []
## Friends see this player as offline.
var appear_offline := false
var discord := {"available": false, "linked": false}
## The first answer arrived.
var loaded := false
## The last look failed.
var unreachable := false

## Tests answer here (path, data) -> {code, data} instead of the service.
var stand_in := Callable()

## Private messages between friends.
var messages := FriendMessages.new()

var _on := false
var _wait := 0.0
var _check_left := 0.0
var _busy := false
## Calls are numbered so a slow, older answer never replaces a newer one.
var _sent := 0
var _shown := 0
var _told := {}          ## What the service last heard (doing()).
var _discord_until := 0.0
var _known_invites := {} ## id -> server or draft code, so each pops up once.
var _known_requests := {}
var _join_target := ""
var _layer: CanvasLayer
var _panel: FriendsPanel = null
var _toast: FriendToast = null
var _report: ReportWindow = null
var _chat: MessageWindow = null
var _profile: PlayerProfileWindow = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)
	add_child(messages)
	# A server started from this game has the player's sign-in too.
	if DisplayServer.get_name() == "headless" or OS.has_feature("dedicated_server") or "--server" in OS.get_cmdline_user_args():
		return
	begin()


## Starts looking, for a signed-in player.
func begin() -> void:
	_on = AccountSession.signed_in() and not SpectatorApp.on()
	_wait = 0.0
	if _layer == null:
		_layer = CanvasLayer.new()
		_layer.layer = LAYER
		add_child(_layer)
	set_process(_on)
	messages.set_process(_on)


## True when there is a friends list to show.
func is_on() -> bool:
	return _on


func _process(delta: float) -> void:
	_wait -= delta
	_check_left -= delta
	if _check_left > 0.0:
		return
	_check_left = CHECK_SECONDS
	if _panel != null or _toast != null or _chat != null or _profile != null:
		clear_for_match()
	if _busy:
		return
	if _wait <= 0.0 or _place(doing()) != _place(_told):
		look()


## What the service needs to hear about at once.
static func _place(state: Dictionary) -> Array:
	return [state.get("status"), state.get("server", ""), state.get("map", ""), state.get("open", false)]


## Tells the service what the player is doing and reads the list.
func look() -> void:
	if _busy or not _on:
		return
	_busy = true
	_told = doing()
	var body := _told.duplicate()
	body.full = _panel != null
	await _call("", body)
	_busy = false
	var gap: float = GAPS[_told.status]
	if _panel != null or _now() < _discord_until:
		gap = minf(gap, PANEL_GAP)
	# A service that is down gets fewer calls.
	_wait = maxf(gap, 30.0) if unreachable and _panel == null else gap


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


# ------------------------------------------------------- what we're doing

func _net() -> DedicatedServer:
	return get_tree().root.get_node_or_null(DedicatedServer.NODE_NAME) as DedicatedServer


## The player's status for the service.
func doing() -> Dictionary:
	var out := {"status": "menu", "protocol": DedicatedServer.PROTOCOL_VERSION}
	var net := _net()
	if net != null and net.is_client() and not net.replaying and not net.lobby.is_empty():
		var l := net.lobby
		var seats := 0
		var players := 0
		for row in l.get("seats", []):
			seats += row.size()
			for seat in row:
				players += int(seat.get("peer", 0) != 0)
		# A ranked match's server fills up in the lobby phase, but only with the
		# players it was started for: nobody can join or be invited.
		var ranked: bool = str(l.get("ranked", "")) != ""
		match str(l.get("phase", "")):
			DedicatedServer.PHASE_LOBBY:
				out.status = "match" if ranked else "lobby"
			DedicatedServer.PHASE_DRAFT, DedicatedServer.PHASE_SELECTION:
				out.status = "draft"
			_:
				out.status = "match"
		if net.spectating and out.status != "lobby":
			out.status = "watching"
		out.merge({"map": str(l.get("map", "")), "size": int(l.get("team_size", 0)), "players": players, "seats": seats})
		if shareable(net._joined) and not ranked:
			out.server = net._joined
			out.open = out.status == "lobby" and players < seats and net.join_password == "" and official(net._joined)
		return out
	var scene := get_tree().current_scene
	if scene != null:
		out.status = OFFLINE_SCENES.get(scene.scene_file_path, "menu")
	var queues := _queues()
	if queues != null and queues.queue_state() in ["queued", "found", "starting"]:
		out.status = "queue"
	return out


## The ranked and unranked queues, which also hold the party. Null until the
## main menu was open once.
func _queues() -> RankedClient:
	return get_tree().root.get_node_or_null(RankedClient.NODE_NAME) as RankedClient


## True when this friend can be asked into the player's party for a queue:
## both on the main menu, with a seat left in the party.
func can_party(f: Dictionary) -> bool:
	var queues := _queues()
	if queues == null or f.status != "menu" or f.channel != BuildChannel.id() or int(f.get("protocol", 0)) != DedicatedServer.PROTOCOL_VERSION:
		return false
	var room := int(queues.unranked().get("party", 5)) if queues.available(RankedMatch.UNRANKED) else 2 if queues.available() else 0
	var members := queues.party()
	return maxi(1, members.size()) < room and queues.state.pair.get("leader", true) and not f.name in members and doing().status == "menu"


## Asks a friend into the party and shows the player's own Unranked screen.
## Returns "" or what to tell the player.
func invite_to_party(f: Dictionary) -> String:
	var queues := _queues()
	if queues == null:
		return NO_ANSWER
	var why := await queues.act("pair", {"action": "invite", "name": f.name})
	if why != "":
		return title_case(why)
	var scene := get_tree().current_scene
	if scene is MainMenu and not scene.is_covered() and queues.available(RankedMatch.UNRANKED):
		scene.open_unranked()
	return ""


## False for an address that means "this computer".
static func shareable(server: String) -> bool:
	var host := server.left(server.rfind(":")).trim_prefix("[").trim_suffix("]")
	return host != "" and host != "localhost" and host != "::1" and host != "0.0.0.0" and not host.begins_with("127.")


## The Relay's own servers: friends can join a lobby there without an invite.
static func official(server: String) -> bool:
	var host := server.left(server.rfind(":"))
	return host in [MainMenu.BETA_SERVER, MainMenu.LIVE_SERVER] or host in MainMenu.OLD_LIVE_SERVERS


## "" when friends can be invited to where the player is, or why not.
func invite_problem() -> String:
	var here := doing()
	if here.status != "lobby":
		return "Join A Lobby First, Then Invite Friends To It."
	if not here.has("server"):
		return "This Server Runs On Your Own Computer. Friends Join With Your Address Instead."
	if _net().join_password != "":
		return "This Lobby Has A Password. Friends Join With The Address And Password Instead."
	if here.players >= here.seats:
		return "This Lobby Is Full."
	return ""


## Takes the panel, the chat, an open profile and the pop-up away when an online
## draft or match starts: they would cover it and keep the keys.
func clear_for_match() -> void:
	if not _playing():
		return
	close_profile()
	close_panel()
	close_chat()
	if _toast != null:
		_toast.queue_free()


## True in an online draft or match, where nothing may pop up.
func _playing() -> bool:
	return CaptainDrafts.playing() or doing().status in ["draft", "match", "watching"]


# ------------------------------------------------------------- the list

func find(id: String) -> Dictionary:
	for f in friends:
		if f.id == id:
			return f
	return {}


func online_count() -> int:
	return friends.reduce(func(n: int, f: Dictionary) -> int: return n + int(f.status != "offline"), 0)


## Requests, invites and messages waiting for an answer.
func waiting_count() -> int:
	return incoming.size() + invites.size() + draft_invites.size() + messages.unread_count()


## True when the player with this name is blocked (their chat is hidden).
func is_blocked_name(player: String) -> bool:
	return blocked.any(func(b: Dictionary) -> bool: return b.name.to_lower() == player.to_lower())


## True when a friend's lobby can be joined right now.
func joinable(who: Dictionary) -> bool:
	return who.get("server", "") != "" and int(who.get("protocol", 0)) == DedicatedServer.PROTOCOL_VERSION and who.server != doing().get("server", "")


## Asks the service for a change: request, accept, decline, cancel, remove,
## block, unblock, invite, dismiss, hidden, discord or discord-off. Returns
## "" or what to tell the player.
func act(action: String, data := {}) -> String:
	if not _on:
		return "Sign In With Discord In The Launcher First."
	if action == "invite":
		var why := invite_problem()
		if why != "":
			return why
		# The service only knows the lobby once it has heard about it.
		if _place(_told) != _place(doing()) or unreachable:
			while _busy:
				await get_tree().process_frame
			await look()
	return await _call("/" + action, data)


## Opens Discord's page that lets The Relay read the player's friends.
func find_discord_friends() -> String:
	var why := await act("discord")
	if why == "":
		_discord_until = _now() + DISCORD_WAIT
		_wait = 0.0
	return why


func _call(path: String, data: Dictionary) -> String:
	_sent += 1
	var number := _sent
	var reply := await _request("/v1/social%s?channel=%s" % [path, BuildChannel.id()], JSON.stringify(data))
	var ok: bool = reply.code == 200 and _valid(reply.data)
	if path == "" and unreachable == ok:
		unreachable = not ok
		changed.emit()
	if ok:
		if number > _shown:
			_shown = number
			_take(reply.data)
		var url: String = reply.data.get("url", "")
		if url.begins_with("https://discord.com/"):
			OS.shell_open(url)
		return ""
	if reply.data is Dictionary and reply.data.get("message") is String:
		return title_case(reply.data.message)
	return NO_ANSWER


## Asks another part of the account service. Returns {code, data}.
func ask(path: String, data: Dictionary) -> Dictionary:
	return await _request("%s?channel=%s" % [path, BuildChannel.id()], JSON.stringify(data))


func _request(path: String, body: String, method := HTTPClient.METHOD_POST) -> Dictionary:
	if stand_in.is_valid():
		return await stand_in.call(path, JSON.parse_string(body) if body != "" else {})
	return await AccountSession.request(self, method, path, body, REPLY_LIMIT)


static func _valid(data) -> bool:
	if not data is Dictionary or not data.get("discord") is Dictionary:
		return false
	for key in ["friends", "incoming", "outgoing", "blocked", "invites"]:
		if not data.get(key) is Array:
			return false
		for row in data[key]:
			if not row is Dictionary or not row.get("id") is String or not row.get("name") is String:
				return false
	return data.friends.all(func(f: Dictionary) -> bool: return f.get("status") is String)


func _take(data: Dictionary) -> void:
	var first := not loaded
	friends = data.friends
	friends.sort_custom(_before)
	incoming = data.incoming
	outgoing = data.outgoing
	blocked = data.blocked
	invites = data.invites
	draft_invites = data.drafts.filter(func(d) -> bool: return d is Dictionary and d.get("id") is String and d.get("name") is String and d.get("code") is String) if data.get("drafts") is Array else []
	if data.get("recent") is Array:
		recent = data.recent
	appear_offline = data.get("hidden", false) == true
	discord = data.discord
	loaded = true
	_announce(first)
	changed.emit()


## Friends in a lobby first, then the other ones online, then by name.
static func _before(a: Dictionary, b: Dictionary) -> bool:
	var ra := _rank(a)
	var rb := _rank(b)
	return ra < rb if ra != rb else a.name.naturalnocasecmp_to(b.name) < 0


static func _rank(f: Dictionary) -> int:
	return 0 if f.status == "lobby" else 2 if f.status == "offline" else 1


# ------------------------------------------------------ panel and pop-ups

func open_panel() -> void:
	if not _on or _panel != null:
		return
	_panel = FriendsPanel.new()
	_layer.add_child(_panel)
	_panel.tree_exited.connect(_on_panel_closed)
	if _chat != null:
		_chat.move_to_front()
		_chat.place()
	Audio.play_ui("ui_open")
	_wait = 0.0
	_check_left = 0.0


func close_panel() -> void:
	if _panel != null:
		_panel.close()


func toggle_panel() -> void:
	if _panel != null:
		close_panel()
	else:
		open_panel()


func panel_open() -> bool:
	return _panel != null


func _on_panel_closed() -> void:
	_panel = null
	if _chat != null and _chat.is_inside_tree():
		_chat.place()


## Opens the chat with a friend, in place of any other and of an open profile.
func open_chat(id: String) -> void:
	var friend := find(id)
	if not _on or friend.is_empty() or _playing():
		return
	close_profile()
	if _chat != null:
		if _chat.who.id == id:
			_chat.line.grab_focus()
			return
		var old := _chat
		_chat = null
		_layer.remove_child(old)
		old.queue_free()
	if _toast != null and _toast.kind == "message" and _toast.who.id == id:
		_toast.queue_free()
	_chat = MessageWindow.new(friend)
	_layer.add_child(_chat)
	_chat.tree_exited.connect(_on_chat_closed.bind(_chat))
	Audio.play_ui("ui_open")
	messages.changed.emit()


func close_chat() -> void:
	if _chat != null:
		_chat.queue_free()


func _on_chat_closed(window: Control) -> void:
	if _chat == window:
		_chat = null
		messages.changed.emit()


## Pops up a friend's message, unless the friends list shows it already or an
## invite is up.
func announce_message(friend: Dictionary, text: String) -> void:
	if _panel != null or (_toast != null and _toast.kind != "message"):
		return
	_pop(FriendToast.new("message", friend.merged({"text": text})))


## Pops up what is new: every invite, and requests that came in while the
## game was open (older ones are counted on the Friends button).
func _announce(first: bool) -> void:
	var fresh := {}
	for i in invites:
		if _known_invites.get(i.id, "") != i.server:
			fresh = {"kind": "invite", "who": i}
	for i in draft_invites:
		if _known_invites.get("draft " + i.id, "") != i.code:
			fresh = {"kind": "draft", "who": i}
	var asked := {}
	for r in incoming:
		if not first and not _known_requests.has(r.id):
			fresh = {"kind": "request", "who": r} if fresh.is_empty() else fresh
		asked[r.id] = true
	if _toast != null and not _still_waiting(_toast.kind, _toast.who):
		_toast.queue_free()
		_toast = null
	if not fresh.is_empty() and _playing():
		# After the match: an invite that is still good shows then.
		_known_requests = asked
		return
	_known_requests = asked
	_known_invites = {}
	for i in invites:
		_known_invites[i.id] = i.server
	for i in draft_invites:
		_known_invites["draft " + i.id] = i.code
	if fresh.is_empty() or _panel != null:
		return
	_pop(FriendToast.new(fresh.kind, fresh.who))


func _pop(toast: FriendToast) -> void:
	if _toast != null:
		_toast.queue_free()
	_toast = toast
	_layer.add_child(_toast)
	_toast.tree_exited.connect(_on_toast_gone.bind(_toast))
	Audio.play_ui("ui_confirm")


func _still_waiting(kind: String, who: Dictionary) -> bool:
	if kind == "message":
		return messages.unread.has(who.id) and not find(who.id).is_empty()
	return {"invite": invites, "draft": draft_invites, "request": incoming}[kind].any(func(p: Dictionary) -> bool: return p.id == who.id)


func _on_toast_gone(toast: Control) -> void:
	if _toast == toast:
		_toast = null


# ------------------------------------------------------- captain drafts

## Opens the captain draft a friend asked the player to. Returns "" or why
## it can't.
func join_draft(who: Dictionary) -> String:
	var scene := get_tree().current_scene
	if not scene is MainMenu or _playing() or CaptainDrafts.current != null:
		return "Go Back To The Main Menu First."
	forget_draft(who)
	close_profile()
	close_panel()
	scene.open_captain_draft(who.code)
	return ""


## Says no to a captain draft.
func dismiss_draft(who: Dictionary) -> void:
	forget_draft(who)
	_request("/v1/drafts/%s/dismiss?channel=%s" % [who.code, BuildChannel.id()], "{}")


func forget_draft(who: Dictionary) -> void:
	draft_invites = draft_invites.filter(func(i: Dictionary) -> bool: return i.code != who.code)
	changed.emit()


# -------------------------------------------------------------- profiles

## Opens another player's profile over whatever is on screen: {id, name}, or
## just {name} from a lobby seat.
func open_profile(who: Dictionary) -> void:
	if not _on or _playing():
		return
	close_profile()
	_profile = PlayerProfileWindow.new(who)
	_layer.add_child(_profile)
	_profile.tree_exited.connect(_on_profile_closed.bind(_profile))
	Audio.play_ui("ui_open")


func close_profile() -> void:
	if is_instance_valid(_profile):
		_profile.queue_free()
	_profile = null


func _on_profile_closed(window: Control) -> void:
	if _profile == window:
		_profile = null


## Reads a player's profile (tools/accounts/profiles.go), the player's own for
## {}. Returns {profile, why}: {} and what to tell the player when it failed.
func fetch_profile(who := {}) -> Dictionary:
	if not _on:
		return {"profile": {}, "why": "Sign In With Discord In The Launcher First."}
	var query := ""
	if who.get("id", "") != "":
		query = "&id=" + str(who.id).uri_encode()
	elif who.get("name", "") != "":
		query = "&name=" + str(who.name).uri_encode()
	var reply := await _request("/v1/profile?channel=%s%s" % [BuildChannel.id(), query], "", HTTPClient.METHOD_GET)
	if reply.code == 200 and PlayerProfileWindow.valid(reply.data):
		return {"profile": reply.data, "why": ""}
	var told: bool = reply.code != 200 and reply.data is Dictionary and reply.data.get("message") is String
	return {"profile": {}, "why": title_case(reply.data.message) if told else NO_ANSWER}


## Sets who may open the player's own profile: "everyone", "friends" or "me".
## Returns "" or what to tell the player.
func set_profile_who(choice: String) -> String:
	if not _on:
		return "Sign In With Discord In The Launcher First."
	var reply := await _request("/v1/me/profile", JSON.stringify({"who": choice}))
	if reply.code == 200:
		return ""
	return title_case(reply.data.message) if reply.data is Dictionary and reply.data.get("message") is String else NO_ANSWER


# ------------------------------------------------------------- reporting

## Opens the report window for a player: {id, name}, and from a match its id
## ("match"), their Voyager and team.
func open_report(who: Dictionary) -> void:
	if not _on:
		return
	close_report()
	_report = ReportWindow.new(who)
	_layer.add_child(_report)
	Audio.play_ui("ui_open")


func close_report() -> void:
	if is_instance_valid(_report):
		_report.queue_free()
	_report = null


## Sends a report to the account service, then blocks the player if asked, also
## when the window has closed meanwhile. Returns {refused, block_refused}: each
## "" or what to tell the player.
func send_report(who: Dictionary, reason: String, note: String, block := false) -> Dictionary:
	var out := {"refused": await _send_report(who, reason, note), "block_refused": ""}
	if block:
		out.block_refused = await act("block", {"id": who.id})
	return out


func _send_report(who: Dictionary, reason: String, note: String) -> String:
	if not _on:
		return "Sign In With Discord In The Launcher First."
	var reply := await _request("/v1/reports?channel=%s" % BuildChannel.id(), JSON.stringify({"id": who.id, "reason": reason, "note": note, "match": who.get("match", ""), "messages": who.get("messages", false) and reason == "chat"}))
	var data: Dictionary = reply.data if reply.data is Dictionary else {}
	if reply.code == 201 or data.get("error", "") == "reported":
		if who.get("match", "") != "":
			Reports.sent[who.id] = true
		return "" if reply.code == 201 else title_case(str(data.get("message", "")))
	return title_case(data.message) if data.get("message") is String else NO_ANSWER


# -------------------------------------------------------------- joining

## Goes to a friend's lobby from wherever the player is: a lobby or an
## offline game is left first. Returns "" or why it can't.
func join(who: Dictionary) -> String:
	if int(who.get("protocol", 0)) != DedicatedServer.PROTOCOL_VERSION:
		return "Your Friend Is On A Different Version. Update Both Games With The Launcher."
	if who.get("server", "") == "":
		return "That Lobby Is No Longer Open."
	if _playing():
		return "Finish Or Leave Your Match First."
	_join_target = who.server
	close_profile()
	close_panel()
	if _toast != null:
		_toast.queue_free()
	if invites.any(func(i: Dictionary) -> bool: return i.id == who.id):
		act("dismiss", {"id": who.id})
	var scene := get_tree().current_scene
	if scene is MainMenu and not scene.is_covered():
		scene.join_friend()
	elif scene is LobbyScreen:
		scene._back_to_menu("")
	elif scene != null and scene.has_method("leave_match"):
		scene.leave_match()
	else:
		get_tree().change_scene_to_file.call_deferred(MENU_SCENE)
	return ""


## The main menu asks for the server to join once it is up ("" for none).
func take_join_target() -> String:
	var target := _join_target
	_join_target = ""
	return target


# ----------------------------------------------------------------- text

## The panel opens on the main menu, where every word starts with a capital.
static func title_case(text: String) -> String:
	var words := text.split(" ")
	for i in words.size():
		words[i] = words[i].left(1).to_upper() + words[i].substr(1)
	return " ".join(words)


## "In A Lobby · Relay Prime 5v5 · 3/10" and so on.
static func status_text(f: Dictionary) -> String:
	var text := ""
	match f.get("status", "offline"):
		"offline":
			return last_seen(int(f.get("seen", 0)))
		"menu":
			text = "Online"
		"queue":
			text = "In Queue"
		"lobby":
			text = "In A Lobby · %s · %d/%d" % [game_name(f), int(f.players), int(f.seats)]
		"draft":
			text = "Picking Voyagers · " + game_name(f)
		"match":
			text = "In A Match · " + game_name(f)
		"watching":
			text = "Watching A Match"
		"practice":
			text = "In The Practice Range"
		"bots":
			text = "Playing Vs Bots"
		"tutorial":
			text = "In The Tutorial"
		_:
			text = "Online"
	var there: String = f.get("channel", "")
	if there != "" and there != BuildChannel.id():
		text += " · DEV Client" if there == "dev" else " · Main Client"
	return text


## "Relay Prime 5v5".
static func game_name(f: Dictionary) -> String:
	var size := int(f.get("size", 0))
	var map := MatchSetup.checked_map(str(f.get("map", "")), size)
	return "%s %s" % [MatchSetup.map_name(size, map), MatchSetup.size_label(size, map)]


static func last_seen(at: int) -> String:
	if at <= 0:
		return "Offline"
	var ago := int(Time.get_unix_time_from_system()) - at
	if ago < 3600:
		return "Online %d Min Ago" % maxi(1, ago / 60)
	if ago < 86400:
		return "Online %d %s Ago" % [ago / 3600, "Hour" if ago < 7200 else "Hours"]
	return "Online %d %s Ago" % [ago / 86400, "Day" if ago < 172800 else "Days"]
