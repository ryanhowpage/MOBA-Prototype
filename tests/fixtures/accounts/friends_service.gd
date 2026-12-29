extends RefCounted
## A stand-in for the friends part of the account service (tools/accounts/
## friends.go and messages.go) for the friends tests: made-up players and the same answers.
## `Social.stand_in = service.answer`.

var friends: Array = []
var incoming: Array = []
var outgoing: Array = []
var blocked: Array = []
var recent: Array = []
var invites: Array = []
var hidden := false
## Private messages, oldest first: {id, to, from, at, text}. Us is `me`.
var me := "a_me"
var messages: Array = []
## False plays an older service, without messages.
var has_messages := true
var can_read := true
var unread := {}
var discord := {"available": true, "linked": false, "synced_at": 0}
## Who may open the player's own profile.
var who := "everyone"
## Players whose profile is closed to this player, by id.
var closed: Array = []
## Forced answer: 0 works, else {code, data}.
var broken := {}
## Every call as [action, data], newest last.
var calls: Array = []


static func person(id: String, name: String, level := 5, badge := "") -> Dictionary:
	return {"id": id, "name": name, "level": float(level), "badge": badge, "badge_note": "", "at": 0.0}


static func friend(id: String, name: String, status: String, more := {}, level := 5, badge := "") -> Dictionary:
	var f := person(id, name, level, badge)
	f.merge({"source": "relay", "status": status, "map": "", "size": 0.0, "players": 0.0, "seats": 0.0,
		"protocol": float(DedicatedServer.PROTOCOL_VERSION), "server": "", "open": false,
		"channel": BuildChannel.id() if status != "offline" else "", "seen": 0.0})
	f.merge(more, true)
	return f


static func lobby(more := {}) -> Dictionary:
	var out := {"map": "prime", "size": 5.0, "players": 3.0, "seats": 10.0, "protocol": float(DedicatedServer.PROTOCOL_VERSION),
		"server": "%s:7778" % MainMenu.BETA_SERVER, "open": true}
	out.merge(more, true)
	return out


## A list with something in every section.
func fill() -> void:
	var now := int(Time.get_unix_time_from_system())
	friends = [
		friend("a_1", "Nova Kest", "lobby", lobby(), 14, "founder"),
		friend("a_2", "Bix", "menu", {}, 7),
		friend("a_3", "Quillon", "match", {"map": "delta", "size": 3.0, "players": 9.0, "seats": 9.0}, 22, "contributor"),
		friend("a_4", "Dovetail", "draft", {"map": "spire", "size": 3.0, "players": 5.0, "seats": 6.0}, 3),
		friend("a_5", "Mira Oakes", "practice", {}, 9, "tester"),
		friend("a_6", "Sable Runner", "offline", {"seen": float(now - 2 * 3600 - 60)}, 11),
		friend("a_7", "Eve", "offline", {"seen": float(now - 3 * 86400)}, 2),
	]
	incoming = [person("a_10", "Tamsin", 6)]
	outgoing = [person("a_11", "Orrery", 4)]
	invites = [person("a_1", "Nova Kest", 14, "founder").merged(lobby())]
	recent = [person("a_20", "Halcyon", 8).merged({"ally": true}), person("a_21", "Pike", 12)]
	blocked = [person("a_30", "Loudmouth", 1)]


func say(from: String, to: String, text: String, at := 0) -> Dictionary:
	var m := {"id": messages.size() + 1, "from": from, "to": to, "text": text, "at": at if at > 0 else int(Time.get_unix_time_from_system())}
	messages.append(m)
	return m


func _message_answer(action: String, data: Dictionary) -> Dictionary:
	var reply := {}
	match action:
		"":
			if data.after < 0:
				reply = {"messages": [], "unread": unread, "last": messages.size()}
			else:
				reply = {"messages": messages.filter(func(m: Dictionary) -> bool: return m.to == me and m.id > data.after).slice(0, 50), "unread": {}}
				reply.last = reply.messages[-1].id if not reply.messages.is_empty() else data.after
		"list":
			var found := messages.filter(func(m: Dictionary) -> bool: return data.id in [m.to, m.from] and m.id < data.get("before", 1 << 30))
			reply = {"messages": found.slice(-50), "more": found.size() > 50, "can_read": can_read}
		"send":
			if not friends.any(func(f: Dictionary) -> bool: return f.id == data.id):
				return {"code": 403, "data": {"error": "not_friends", "message": "You can only message friends."}}
			reply = say(me, data.id, data.text)
	return {"code": 200, "data": JSON.parse_string(JSON.stringify(reply))}


func answer(path: String, data: Dictionary) -> Dictionary:
	await Engine.get_main_loop().process_frame
	var action := path.trim_prefix("/v1/social").get_slice("?", 0).trim_prefix("/")
	calls.append([action, data])
	if not broken.is_empty():
		return broken
	if path.begins_with("/v1/messages"):
		return _message_answer(path.trim_prefix("/v1/messages").get_slice("?", 0).trim_prefix("/"), data) if has_messages else {"code": 404, "data": null}
	if path.begins_with("/v1/profile"):
		return _profile(path)
	if path.begins_with("/v1/me/profile"):
		who = data.who
		return {"code": 200, "data": {"who": who}}
	if path.begins_with("/v1/reports"):
		return {"code": 201, "data": {"ok": true}}
	var id: String = data.get("id", "")
	var extra := {}
	match action:
		"request":
			if data.get("name", "") == "Nobody":
				return {"code": 404, "data": {"error": "unknown_player", "message": "No player has that name. They need to have signed in with Discord once."}}
			outgoing.append(person(id if id != "" else "a_new", data.get("name", "Someone")))
		"accept":
			for p in incoming.duplicate():
				if p.id == id:
					incoming.erase(p)
					friends.append(friend(id, p.name, "menu"))
		"decline":
			incoming = incoming.filter(func(p: Dictionary) -> bool: return p.id != id)
		"cancel":
			outgoing = outgoing.filter(func(p: Dictionary) -> bool: return p.id != id)
		"dismiss":
			invites = invites.filter(func(p: Dictionary) -> bool: return p.id != id)
		"remove", "block":
			for f in friends.duplicate():
				if f.id == id:
					friends.erase(f)
					if action == "block":
						blocked.append(person(id, f.name))
		"unblock":
			blocked = blocked.filter(func(p: Dictionary) -> bool: return p.id != id)
		"hidden":
			hidden = data.on
		"discord-off":
			discord.linked = false
	var reply := {"friends": friends, "incoming": incoming, "outgoing": outgoing, "blocked": blocked, "invites": invites,
		"hidden": hidden, "discord": discord}
	if data.get("full", false) or action != "":
		reply.recent = recent
	reply.merge(extra)
	# As it comes off the wire.
	return {"code": 200, "data": JSON.parse_string(JSON.stringify(reply))}


## A profile as tools/accounts/profiles.go answers it, found by id or name.
func _profile(path: String) -> Dictionary:
	var id := path.get_slice("&id=", 1) if "&id=" in path else ""
	var named := path.get_slice("&name=", 1).uri_decode() if "&name=" in path else ""
	if id == "" and named == "":
		return {"code": 200, "data": {"id": "a_me", "name": "Ryan", "badge": {"id": "", "note": ""}, "private": false, "badges": [], "played": [], "matches": [], "mastery": {}, "who": who}}
	for p: Dictionary in friends + recent + incoming + outgoing + blocked:
		if p.id == id or p.name.to_lower() == named.to_lower():
			var is_friend := friends.has(p)
			var out := {"id": p.id, "name": p.name, "level": p.level, "badge": {"id": p.badge, "note": ""}, "title": "dead_reckoner", "banner": "ice_ring", "friend": is_friend, "private": p.id in closed}
			if not out.private:
				out.merge(_open_profile())
			return {"code": 200, "data": JSON.parse_string(JSON.stringify(out))}
	return {"code": 404, "data": {"error": "unknown_player", "message": "No player has that name. They need to have signed in with Discord once."}}


static func _open_profile() -> Dictionary:
	var now := int(Time.get_unix_time_from_system())
	var matches := []
	for m: Array in [["photon", true, 0, [12, 3, 9], "prime", 1868, 2, "mvp"], ["lumen", true, 0, [2, 4, 17], "prime", 1665, 3, ""], ["photon", false, 0, [9, 6, 5], "prime", 2120, 26, "ace"],
			["keel", false, 2, [4, 5, 11], "delta", 1452, 30, ""], ["vesper", true, 0, [8, 2, 6], "spire", 1131, 51, ""], ["photon", true, 0, [10, 5, 8], "prime", 1773, 75, ""], ["rime", false, 0, [1, 7, 9], "prime", 1982, 99, ""]]:
		matches.append({"champion": "res://data/%s.tres" % m[0], "voyager": m[0].capitalize(), "won": m[1], "place": m[2], "kills": m[3][0], "deaths": m[3][1], "assists": m[3][2],
			"map": m[4], "team_size": 5 if m[4] == "prime" else 3, "duration_seconds": m[5], "finished_at": now - m[6] * 3600, "mvp": m[7] == "mvp", "ace": m[7] == "ace"})
	return {"badges": [{"id": "contributor", "note": "Sound"}, {"id": "tester", "note": ""}, {"id": "founder", "note": ""}], "mastery": {"photon": 4, "lumen": 3, "keel": 2, "vesper": 2}, "mastery_ranks": 5,
		"played": [{"voyager": "Photon", "matches": 41}, {"voyager": "Lumen", "matches": 28}, {"voyager": "Keel", "matches": 17}, {"voyager": "Vesper", "matches": 12}, {"voyager": "Rime", "matches": 1}], "matches": matches}
