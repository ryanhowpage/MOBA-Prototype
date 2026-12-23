extends RefCounted
## A stand-in for the friends part of the account service (tools/accounts/
## friends.go) for the friends tests: made-up players and the same answers.
## `Social.stand_in = service.answer`.

var friends: Array = []
var incoming: Array = []
var outgoing: Array = []
var blocked: Array = []
var recent: Array = []
var invites: Array = []
var hidden := false
var discord := {"available": true, "linked": false, "synced_at": 0}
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


func answer(path: String, data: Dictionary) -> Dictionary:
	await Engine.get_main_loop().process_frame
	var action := path.trim_prefix("/v1/social").get_slice("?", 0).trim_prefix("/")
	calls.append([action, data])
	if not broken.is_empty():
		return broken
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
