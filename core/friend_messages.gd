class_name FriendMessages
extends Node
## Private messages between friends, the game's side: what the account service
## has (tools/accounts/messages.go), how many wait unread, and where a new one
## shows. Social owns it (Social.messages); the chat window is
## ui/message_window.gd.
##
## Every few seconds it asks for what is new. A new message shows
##   in a match      in the chat box (ui/chat_box.gd listens to `arrived`),
##                   unless Settings > Gameplay says no. Never during an
##                   official match, where it could be coaching.
##   anywhere else   as a pop-up, or as a count while the friends list is open
## One that can't show yet, such as during Voyager select, waits in `_held`.
##
## A service without messages leaves `available` false, and nothing shows.

## Something the friends list or the chat window shows is different.
signal changed
## For the match's chat box: a friend ({id, name}) wrote.
signal arrived(friend: Dictionary, text: String)

const MAX_TEXT := 300
## Seconds between looks: normally, with the chat window open, and after the
## service didn't answer.
const GAP := 8.0
const OPEN_GAP := 2.5
const DOWN_GAP := 30.0
## The service answers with this many new messages at most.
const PAGE := 50
## Kept messages that show in the chat box once they may.
const HELD_SHOWN := 5

var available := false
## Friend id -> messages they haven't been read.
var unread := {}
## Friend id -> {lines, more, can_read, loaded, loading, failed, earlier_failed, seen}. A line is
## {id, me, at, text}, oldest first.
var chats := {}
## Friend id -> what the player was typing to them.
var drafts := {}
## The friend whose chat window is open, "" for none.
var open_id := ""

var _last := -1
var _wait := 0.0
var _busy := false
var _held: Array = []
var _unknown: Array = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)
	Social.changed.connect(_retry_unknown)


func _process(delta: float) -> void:
	flush()
	_wait -= delta
	if _wait <= 0.0 and not _busy:
		look()


## Asks for what is new.
func look() -> void:
	if _busy or not Social.is_on():
		return
	_busy = true
	var reply: Dictionary = await Social.ask("/v1/messages", {"after": _last})
	_busy = false
	var data = reply.data
	if reply.code != 200 or not data is Dictionary or not data.get("messages") is Array or not data.get("unread") is Dictionary:
		_wait = DOWN_GAP if open_id == "" else GAP
		return
	var first := not available
	available = true
	if _last < 0:
		for id in data.unread:
			unread[id] = int(data.unread[id])
	_last = int(data.get("last", _last))
	for m in data.messages:
		if m is Dictionary and m.get("from") is String and m.get("text") is String:
			_take(m)
	_wait = 0.0 if data.messages.size() >= PAGE else OPEN_GAP if open_id != "" else GAP
	if open_id != "":
		_mark_seen(open_id)
	if first or not data.messages.is_empty():
		changed.emit()
	flush()


func chat(id: String) -> Dictionary:
	if not chats.has(id):
		chats[id] = {"lines": [], "more": false, "can_read": true, "loaded": false, "loading": 0, "failed": false, "earlier_failed": false, "seen": 0}
	return chats[id]


## True for a friend, and for a former one who wrote since the game started:
## a report can still take those messages along.
func shared_with(id: String) -> bool:
	return available and (chats.has(id) or not Social.find(id).is_empty())


## Unread messages from everyone who is still a friend.
func unread_count() -> int:
	return Social.friends.reduce(func(n: int, f: Dictionary) -> int: return n + int(unread.get(f.id, 0)), 0)


func _take(m: Dictionary) -> void:
	var c := chat(m.from)
	var id := int(m.get("id", 0))
	if id <= int(c.seen):
		return
	if c.loaded or c.loading > 0:
		_add(c, {"id": id, "me": false, "at": int(m.get("at", 0)), "text": m.text})
	unread[m.from] = int(unread.get(m.from, 0)) + 1
	if not _reading(m.from):
		if Social.find(m.from).is_empty():
			_hold_unknown(m)
		else:
			_held.append(m)


## In order and only once: an answer can cross a message on its way.
static func _add(c: Dictionary, line: Dictionary) -> void:
	var at: int = c.lines.size()
	while at > 0 and c.lines[at - 1].id >= line.id:
		if c.lines[at - 1].id == line.id:
			return
		at -= 1
	c.lines.insert(at, line)


## True while the player has this chat in front of them.
func _reading(id: String) -> bool:
	return open_id == id and (DisplayServer.get_name() == "headless" or DisplayServer.window_is_focused())


func _mark_seen(id: String) -> void:
	var c := chat(id)
	if not c.loaded or not _reading(id):
		return
	var newest := 0
	for l in c.lines:
		if not l.me:
			newest = maxi(newest, l.id)
	if newest <= int(c.seen):
		return
	c.seen = newest
	_seen(id, newest)


func _seen(id: String, newest: int) -> void:
	_unknown = _unknown.filter(func(m: Dictionary) -> bool: return m.from != id)
	_held = _held.filter(func(m: Dictionary) -> bool: return m.from != id)
	if unread.erase(id):
		changed.emit()
	Social.ask("/v1/messages/seen", {"id": id, "seen": newest})


# ---------------------------------------------------------- one friend

## Opens a friend's chat: reads it from the service, or its earlier messages.
func read(id: String, earlier := false) -> void:
	var c := chat(id)
	var body := {"id": id}
	if earlier and not c.lines.is_empty():
		body.before = c.lines[0].id
	var had: int = c.lines[-1].id if not c.lines.is_empty() else 0
	c.loading += 1
	var reply: Dictionary = await Social.ask("/v1/messages/list", body)
	c.loading -= 1
	var data = reply.data
	c.failed = reply.code != 200 or not data is Dictionary or not data.get("messages") is Array
	c.earlier_failed = earlier and c.failed
	if not c.failed:
		# The first look replaces what was here: it may be from days ago, or
		# from before the two became friends again. Only what came in while it
		# was on its way stays.
		if not earlier:
			c.lines = c.lines.filter(func(l: Dictionary) -> bool: return l.id > had)
		for m in data.messages:
			_add(c, {"id": int(m.id), "me": m.from == AccountSession.account_id(), "at": int(m.at), "text": str(m.text)})
		c.more = data.get("more", false) == true
		c.can_read = data.get("can_read", true) == true
		c.loaded = true
		if c.lines.is_empty():
			unread.erase(id)
		_mark_seen(id)
	changed.emit()


## Sends a message. Returns "" or what to tell the player.
func send(id: String, text: String) -> String:
	text = Chat.clean_text(text, MAX_TEXT)
	if text == "":
		return ""
	var c := chat(id)
	var before: int = c.lines[-1].id if not c.lines.is_empty() else 0
	var reply: Dictionary = await Social.ask("/v1/messages/send", {"id": id, "text": text})
	if reply.code == 200 and reply.data is Dictionary and reply.data.has("id"):
		if c.loaded or c.loading > 0:
			_add(c, {"id": int(reply.data.id), "me": true, "at": int(reply.data.at), "text": str(reply.data.text)})
		changed.emit()
		return ""
	if reply.code == 0 and c.loaded:
		# The answer got lost: the message may have arrived all the same.
		await read(id)
		if c.lines.any(func(l: Dictionary) -> bool: return l.me and l.id > before and l.text == text):
			return ""
	if reply.data is Dictionary and reply.data.get("message") is String:
		return Social.title_case(reply.data.message)
	return Social.NO_ANSWER


## The player answered from the match's chat box, so they read it there.
func answered(id: String) -> void:
	if unread.has(id) and _last > 0:
		chat(id).seen = _last
		_seen(id, _last)


# ------------------------------------------------------- where it shows

## False during an official match: friends could be coaching the player.
func allowed_here() -> bool:
	var net := Social._net()
	if net == null or not net.is_client() or net.replaying or net.lobby.is_empty():
		return true
	return net.lobby.get("comp", {}).get("official", false) != true or str(net.lobby.get("phase", "")) in [DedicatedServer.PHASE_LOBBY, DedicatedServer.PHASE_RESULTS]


func _hold_unknown(m: Dictionary) -> void:
	_unknown.append(m)
	if _unknown.size() > PAGE:
		_unknown.pop_front()


## The messages poll can beat the friends list. Retry only on a refresh.
func _retry_unknown() -> void:
	if _unknown.is_empty():
		return
	var waiting := _unknown
	_unknown = []
	var found := []
	for m in waiting:
		if Social.find(m.from).is_empty():
			_unknown.append(m)
		else:
			found.append(m)
	_held = found + _held


## Shows what came in, if this is a place for it.
func flush() -> void:
	if _held.is_empty() or not allowed_here():
		return
	var popup := arrived.get_connections().is_empty()
	if (popup and Social._playing()) or (not popup and not Display.friend_messages):
		return
	var ready_lines := []
	for m in _held:
		var who := Social.find(m.from)
		if who.is_empty():
			_hold_unknown(m)
		else:
			ready_lines.append([who, m.text])
	_held.clear()
	for pair in ready_lines.slice(-1 if popup else -HELD_SHOWN):
		if popup:
			Social.announce_message(pair[0], pair[1])
		else:
			arrived.emit(pair[0], pair[1])


# ----------------------------------------------------------------- text

static func _local(at: int) -> Dictionary:
	return Time.get_datetime_dict_from_unix_time(at + int(Time.get_time_zone_from_system().bias) * 60)


## "8:42 PM".
static func clock(at: int) -> String:
	var t := _local(at)
	return "%d:%02d %s" % [(int(t.hour) + 11) % 12 + 1, t.minute, "AM" if t.hour < 12 else "PM"]


## "Today", "Yesterday", "Sunday" or "December 14".
static func day(at: int, now := -1) -> String:
	if now < 0:
		now = int(Time.get_unix_time_from_system())
	var bias := int(Time.get_time_zone_from_system().bias) * 60
	var ago := (now + bias) / 86400 - (at + bias) / 86400
	var t := _local(at)
	if ago <= 0:
		return "Today"
	if ago == 1:
		return "Yesterday"
	if ago < 7:
		return ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"][t.weekday]
	return "%s %d" % [["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"][int(t.month) - 1], t.day]
