class_name EventFeed
extends Node
## Reads a tournament's results from the event service (deploy/events) for the
## Relay Spectator's Standings scene, As It Stands and Voyager Stats
## (ui/standings_board.gd, ui/stands_panel.gd, ui/voyager_stats_board.gd). The caster types the tournament page's address once on
## the Delta Cup page (ui/cup_page.gd). It asks for the public /v1/event and
## /v1/voyagers pages and sends nothing about the caster or the match. With the caster code typed too it
## asks for /v1/caster/event instead, which adds each match's address and player
## password, for Watch Live. The code only ever goes to the address it was typed with.
## The static functions turn that page into what the graphics draw.

signal changed

const NODE_NAME := "EventFeed"
const SETTINGS := "user://event_feed.cfg"
const EVERY := 10.0
## The Voyager totals only change with a finished game.
const VOYAGERS_EVERY := 30.0
## Right after a match ends its result is on the way: look more often.
const SOON_EVERY := 3.0
const SOON_SECONDS := 60.0
const LARGEST := 262144
## Stage 1 points for first, second and third in a lobby, doubled in round 4.
const POINTS := [2, 1, 0]
const UPPER := 4
const LOWER := 8
const TEAMS := 12
## The bracket's matches, in playing order, with their names.
const MATCHES := {"PI": "Spire Play-In", "US1": "Upper Semifinal 1", "US2": "Upper Semifinal 2",
	"LR1a": "Lower Round 1", "LR1b": "Lower Round 1", "UF": "Upper Final", "LR2a": "Lower Round 2",
	"LR2b": "Lower Round 2", "LS": "Lower Semifinal", "LF": "Lower Final", "GF": "Grand Final"}
## What winning each one means, for the headline.
const MEANING := {"PI": "take the last bracket spot", "US1": "reach the Upper Final", "US2": "reach the Upper Final",
	"LR1a": "stay alive", "LR1b": "stay alive", "UF": "reach the Grand Final", "LR2a": "reach the Lower Semifinal",
	"LR2b": "reach the Lower Semifinal", "LS": "reach the Lower Final", "LF": "reach the Grand Final"}
## Who plays there while the teams aren't known.
const SLOTS := {"US1": ["Seed 1", "Seed 1's pick"], "US2": ["Upper seed", "Upper seed"], "UF": ["Semifinal 1 winner", "Semifinal 2 winner"],
	"GF": ["Upper Final winner", "Lower Final winner"], "PI": ["8th place", "Challenger"],
	"LR1a": ["Seed 5", "Seed 5's pick"], "LR1b": ["Lower seed", "Lower seed"], "LR2a": ["Lower Round 1 winner", "Semifinal 2 loser"],
	"LR2b": ["Lower Round 1 winner", "Semifinal 1 loser"], "LS": ["Lower Round 2 winner", "Lower Round 2 winner"],
	"LF": ["Lower Semifinal winner", "Upper Final loser"]}

var address := ""
## The caster code for `address`, or "".
var code := ""
## The page refused the code: it isn't sent again until typed anew.
var code_refused := false
## The newest /v1/event page, or {} before the first one.
var data := {}
## The newest /v1/voyagers page: {games, voyagers: [totals]}, or {} when the
## event service has none (an older one doesn't).
var voyagers := {}
## What to tell the caster.
var note := ""
## The match that finished last, as far as this app saw.
var last_done := ""

var _http := HTTPRequest.new()
## Whether the request under way carries the caster code.
var _with_code := false
var _voyager_http := HTTPRequest.new()
var _voyagers_left := 0.0
var _left := 0.0
var _soon := 0.0


static func instance(tree: SceneTree) -> EventFeed:
	var feed: EventFeed = tree.root.get_node_or_null(NODE_NAME)
	if feed == null:
		feed = EventFeed.new()
		feed.name = NODE_NAME
		tree.root.add_child(feed)
	return feed


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS)
	address = str(cfg.get_value("event", "address", ""))
	code = str(cfg.get_value("event", "code", ""))
	_http.request_completed.connect(_on_page)
	_voyager_http.request_completed.connect(_on_voyagers)
	for http: HTTPRequest in [_http, _voyager_http]:
		http.timeout = 8.0
		http.max_redirects = 0
		http.body_size_limit = LARGEST
		add_child(http)


func _process(delta: float) -> void:
	if address == "":
		return
	# Replays slow the game down, not this.
	var real := delta / maxf(Engine.time_scale, 0.01)
	_soon -= real
	_left -= real
	if _left <= 0.0:
		_left = SOON_EVERY if _soon > 0.0 else EVERY
		if _http.get_http_client_status() == HTTPClient.STATUS_DISCONNECTED:
			_ask()
	_voyagers_left -= real
	if _voyagers_left <= 0.0 and has_event():
		_voyagers_left = VOYAGERS_EVERY
		if _voyager_http.get_http_client_status() == HTTPClient.STATUS_DISCONNECTED:
			_voyager_http.request(address + "/v1/voyagers")


func _ask() -> void:
	_with_code = code != "" and not code_refused
	if _with_code:
		_http.request(address + "/v1/caster/event", ["Authorization: Bearer " + code])
	else:
		_http.request(address + "/v1/event")


## Uses the tournament page at `text`, or none when empty, with the caster code
## `new_code`. False when it isn't an address.
func set_address(text: String, new_code := "") -> bool:
	var clean := clean_address(text)
	if clean == "" and text.strip_edges() != "":
		return false
	address = clean
	# A header can't hold a line break or a space inside the code.
	code = "".join(new_code.split(" ")).strip_escapes() if clean != "" else ""
	code_refused = false
	var cfg := ConfigFile.new()
	cfg.set_value("event", "address", address)
	cfg.set_value("event", "code", code)
	cfg.save(SETTINGS)
	_http.cancel_request()
	_voyager_http.cancel_request()
	data = {}
	voyagers = {}
	_voyagers_left = 0.0
	last_done = ""
	note = "" if address == "" else "Looking for the tournament…"
	_left = 0.0
	changed.emit()
	return true


## "bracket.example.org" -> "https://bracket.example.org"; an address with a
## port and no scheme is a test server's, so plain http. "" when it isn't one.
static func clean_address(text: String) -> String:
	var t := text.strip_edges()
	if t == "" or " " in t or "@" in t:
		return ""
	if not t.contains("://"):
		t = ("http://" if t.get_slice("/", 0).contains(":") else "https://") + t
	if not (t.begins_with("https://") or t.begins_with("http://")):
		return ""
	var host := t.get_slice("://", 1).get_slice("/", 0)
	if not (host.contains(".") or host.begins_with("localhost")):
		return ""
	return t.get_slice("://", 0) + "://" + host


## A match just ended here: its result is due any moment.
func expect_result() -> void:
	_soon = SOON_SECONDS
	_left = minf(_left, 1.0)


func _on_page(result: int, status: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if _with_code and result == HTTPRequest.RESULT_SUCCESS and status == 401:
		code_refused = true
		_left = 0.0
		changed.emit()
		return
	if _with_code and result == HTTPRequest.RESULT_SUCCESS and status == 404 and not casting():
		# A page from before the caster code: show what is public. The code is
		# kept and tried again next time.
		_with_code = false
		_http.request.call_deferred(address + "/v1/event")
		return
	var page = JSON.parse_string(body.get_string_from_utf8()) if result == HTTPRequest.RESULT_SUCCESS and status == 200 else null
	if not usable(page):
		note = "The tournament page isn't answering. Trying again" if data.is_empty() else "The tournament page stopped answering. Showing its last results"
		changed.emit()
		return
	take(page)


func _on_voyagers(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	var page = JSON.parse_string(body.get_string_from_utf8()) if result == HTTPRequest.RESULT_SUCCESS and code == 200 else null
	if usable_voyagers(page):
		voyagers = page
	elif result == HTTPRequest.RESULT_SUCCESS and code == 404:
		voyagers = {}
	else:
		# A hiccup: what is on the air stays, and it asks again sooner.
		_voyagers_left = minf(_voyagers_left, EVERY)
		return
	changed.emit()


static func usable_voyagers(page: Variant) -> bool:
	return page is Dictionary and page.get("games") is float and page.get("voyagers") is Array \
			and page.voyagers.all(func(r: Variant) -> bool: return r is Dictionary and r.get("name") is String \
			and ["picks", "wins", "bans", "kills", "deaths", "assists", "damage"].all(func(k: String) -> bool: return r.get(k) is float))


## Every Voyager of a /v1/voyagers page, most picked or banned first: {name,
## picks, wins, seen, picked, banned, won (shares of 1), kda, damage (per game)}.
static func voyager_table(page: Dictionary) -> Array:
	var games := maxf(1.0, float(page.get("games", 0)))
	var out := []
	for r in page.get("voyagers", []):
		var played := maxf(1.0, r.picks)
		out.append({"name": r.name, "picks": int(r.picks), "wins": int(r.wins), "seen": (r.picks + r.bans) / games,
			"picked": r.picks / games, "banned": r.bans / games, "won": r.wins / played,
			"kda": [r.kills / played, r.deaths / played, r.assists / played], "damage": int(r.damage / played)})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a.name < b.name if a.seen == b.seen and a.picks == b.picks else a.picks > b.picks if a.seen == b.seen else a.seen > b.seen)
	return out


## How often a Voyager has to be picked to be called one of the best.
static func enough_games(games: int) -> int:
	return clampi(ceili(games * 0.15), 1, 5)


## Shows `page`, a /v1/event answer.
func take(page: Dictionary) -> void:
	var done := finished(page)
	var before := finished(data)
	var fresh := done.filter(func(id: String) -> bool: return not id in before)
	if data.is_empty() or not last_done in done:
		last_done = done.back() if not done.is_empty() else ""
	elif not fresh.is_empty():
		last_done = fresh.back()
	if not fresh.is_empty():
		_voyagers_left = 0.0
	data = page
	note = str(page.get("name", "")) if str(page.get("name", "")) != "" else "Linked. No tournament is set up yet"
	changed.emit()


static func usable(page: Variant) -> bool:
	return page is Dictionary and page.get("standings") is Array and page.get("rounds") is Array and page.get("bracket") is Dictionary \
			and page.standings.all(func(r: Variant) -> bool: return r is Dictionary and r.has("name") and r.has("points"))


## Whether the page is read without encryption.
func in_the_open() -> bool:
	return address.begins_with("http://")


## Whether the addresses and passwords are coming in.
func casting() -> bool:
	return data.get("connect") is Dictionary


## How to join match `id` as {host, port, password}, or {} when it isn't being
## played or no code was accepted.
func way_in(id: String) -> Dictionary:
	var to = data.connect.get(id) if casting() else null
	return to if to is Dictionary and str(to.get("host", "")) != "" and int(to.get("port", 0)) in range(1, 65536) else {}


## Whether there are results to show.
func has_event() -> bool:
	return not data.is_empty() and not data.standings.is_empty()


# ------------------------------------------------------------- reading it

## Every finished match, in playing order.
static func finished(page: Dictionary) -> Array:
	var out := []
	for r in page.get("rounds", []):
		for lobby in r.get("lobbies", []):
			if lobby.get("status", "") == "done":
				out.append(str(lobby.id))
	var bracket: Dictionary = page.get("bracket", {})
	for id in MATCHES:
		if bracket.get(id, {}).get("done", false):
			out.append(id)
	return out


## The lobby `id` as {round, lobby}, or {}.
static func lobby_of(page: Dictionary, id: String) -> Dictionary:
	for r in page.get("rounds", []):
		for lobby in r.get("lobbies", []):
			if str(lobby.get("id", "")) == id:
				return {"round": int(r.round), "lobby": lobby}
	return {}


## Whether the Standings scene shows the bracket: once Stage 1 is over, from
## the first bracket match on. Until then its last table stays up.
static func shows_bracket(page: Dictionary, last: String) -> bool:
	if str(page.get("phase", "")).begins_with("stage1") or page.get("bracket", {}).is_empty():
		return false
	if last in MATCHES:
		return true
	return page.bracket.values().any(func(m: Dictionary) -> bool: return m.get("status", "") in ["live", "done"])


## The Stage 1 table: {place, name, rounds, wins, cores, points, move, hot}.
## `move` is how many places the team gained in the newest round, and `hot`
## marks the teams of the lobby `last`.
static func table(page: Dictionary, last: String) -> Array:
	var rounds_played := 0
	for r in page.standings:
		for i in r.rounds.size():
			if r.rounds[i] != null:
				rounds_played = maxi(rounds_played, i + 1)
	var before := _places_before(page, rounds_played)
	var hot := []
	var just := lobby_of(page, last)
	if not just.is_empty():
		hot = just.lobby.teams.map(func(t: Dictionary) -> String: return str(t.id))
	var out := []
	for r in page.standings:
		out.append({"place": int(r.place), "name": str(r.name), "rounds": r.rounds, "wins": int(r.firsts), "cores": int(r.cores),
			"points": int(r.points), "move": int(before.get(r.team, out.size() + 1)) - (out.size() + 1), "hot": str(r.team) in hot})
	return out


## {team: place} before round `n`, by points then lobby wins; teams still level
## keep today's order.
static func _places_before(page: Dictionary, n: int) -> Dictionary:
	if n < 2:
		return {}
	var firsts := {}
	for lobby in page.rounds[n - 1].get("lobbies", []) if page.rounds.size() >= n else []:
		var order = lobby.get("placement")
		if order is Array and not order.is_empty():
			firsts[str(order[0])] = 1
	var rows := []
	for r in page.standings:
		var was = r.rounds[n - 1]
		rows.append([int(r.points) - int(was if was != null else 0), int(r.firsts) - int(firsts.get(str(r.team), 0)), rows.size(), r.team])
	rows.sort_custom(func(a: Array, b: Array) -> bool:
		return a[2] < b[2] if a[0] == b[0] and a[1] == b[1] else a[1] > b[1] if a[0] == b[0] else a[0] > b[0])
	var out := {}
	for i in rows.size():
		out[rows[i][3]] = i + 1
	return out


## The lobby that just finished: {title, rows: [{place, name, points, bonus}]}.
static func just_finished(page: Dictionary, last: String) -> Dictionary:
	var found := lobby_of(page, last)
	if found.is_empty() or not found.lobby.get("placement") is Array:
		return {}
	var names := {}
	for t in found.lobby.teams:
		names[str(t.id)] = str(t.name)
	var rows := []
	for i in found.lobby.placement.size():
		var id := str(found.lobby.placement[i])
		var points := int(found.lobby.points.get(id, 0))
		rows.append({"place": i + 1, "name": names.get(id, ""), "points": points, "bonus": points - place_points(i, found.round)})
	return {"title": "Round %d · Lobby %s" % [found.round, found.lobby.lobby], "rows": rows}


static func place_points(i: int, round_number: int) -> int:
	return (POINTS[i] if i < POINTS.size() else 0) * (2 if round_number == 4 else 1)


## What is played next in Stage 1: {title, doubled, rows: [[lobby, "A · B · C"]]}.
static func up_next(page: Dictionary) -> Dictionary:
	for r in page.rounds:
		var open: Array = r.lobbies.filter(func(l: Dictionary) -> bool: return l.get("status", "") != "done")
		if open.is_empty():
			continue
		var rows := []
		for l in open:
			rows.append([str(l.lobby), " · ".join(l.teams.map(func(t: Dictionary) -> String: return str(t.name)))])
		var word := "Next" if open.size() == r.lobbies.size() else "Still To Play"
		return {"title": "%s: Round %d" % [word, int(r.round)], "doubled": int(r.round) == 4, "rows": rows}
	return {}


## The line at the top right of the Standings scene.
static func headline(page: Dictionary, last: String) -> String:
	if shows_bracket(page, last):
		var m: Dictionary = page.bracket.get(last, {})
		var won := winner(page, m)
		if won == "":
			return ""
		return "%s win %s" % [won, str(page.name)] if last == "GF" else "%s %s" % [won, MEANING[last]]
	var rows := table(page, last)
	var climber := {}
	for r in rows:
		if r.hot and r.move > int(climber.get("move", 0)):
			climber = r
	if not climber.is_empty():
		return "%s climb to %s" % [climber.name, ordinal(climber.place)]
	if rows.is_empty() or rows[0].points == 0:
		return ""
	return "%s lead with %d points" % [rows[0].name, rows[0].points]


## The name of the team that won bracket match `m`, or "" while it's open.
static func winner(page: Dictionary, m: Dictionary) -> String:
	if not m.get("done", false):
		return ""
	for r in page.standings:
		if str(r.team) == str(m.get("winner", "")):
			return str(r.name)
	return ""


## Who plays bracket match `id`, "" while not known. The service seats a match
## once both teams are; this also names the one that is already through.
static func sides(page: Dictionary, id: String) -> Array:
	var m: Dictionary = page.bracket.get(id, {})
	var out := [str(m.get("a", "")), str(m.get("b", ""))]
	if out[0] != "" or out[1] != "":
		return out
	var through: Array = {"UF": [["US1", true], ["US2", true]], "GF": [["UF", true], ["LF", true]],
		"LS": [["LR2a", true], ["LR2b", true]], "LF": [["LS", true], ["UF", false]]}.get(id, [])
	for i in through.size():
		var from: Dictionary = page.bracket.get(through[i][0], {})
		var won := winner(page, from)
		if won != "":
			out[i] = won if through[i][1] else str(from.b if won == str(from.a) else from.a)
	return out


static func ordinal(n: int) -> String:
	var tail: String = "th" if n % 100 in [11, 12, 13] else ["th", "st", "nd", "rd"][n % 10] if n % 10 < 4 else "th"
	return "%d%s" % [n, tail]


## The Stage 1 table if the match being watched ended now, or []. `names` is
## each side's team name, `cores` and `reactors` what each side has taken,
## `out` the knocked-out sides in order and `gold` each side's gold, which
## places the sides still standing.
static func as_it_stands(page: Dictionary, names: Array, cores: Array, reactors: Array, out: Array, gold: Array) -> Dictionary:
	if page.is_empty() or names.size() != 3:
		return {}
	# A later rematch can have exactly the same teams as a finished lobby.
	var finished := {}
	for r in page.rounds:
		for lobby in r.lobbies:
			var sides: Array = lobby.teams.map(func(t: Dictionary) -> int: return names.find(str(t.name)))
			if lobby.teams.size() != 3 or -1 in sides:
				continue
			if lobby.get("status", "") == "done":
				finished = {"round": int(r.round), "lobby": lobby, "sides": sides}
				continue
			return {"round": int(r.round), "rows": _projected(page, lobby, int(r.round), sides, cores, reactors, out, gold)}
	if finished.is_empty():
		return {}
	return {"round": finished.round, "rows": _projected(page, finished.lobby, finished.round, finished.sides, cores, reactors, out, gold)}


static func _projected(page: Dictionary, lobby: Dictionary, n: int, sides: Array, cores: Array, reactors: Array, out: Array, gold: Array) -> Array:
	var add := {}
	if lobby.get("status", "") != "done":
		var order: Array = sides.duplicate()
		order.sort_custom(func(a: int, b: int) -> bool:
			var fell_a := out.find(a)
			var fell_b := out.find(b)
			if fell_a >= 0 or fell_b >= 0:
				return fell_a < 0 or (fell_b >= 0 and fell_a > fell_b)
			return gold[a] > gold[b])
		for i in 3:
			var bonus: int = int(cores[order[i]]) + (1 if int(reactors[order[i]]) > 0 else 0)
			add[str(lobby.teams[sides.find(order[i])].id)] = {"points": place_points(i, n) + bonus, "first": int(i == 0), "cores": int(cores[order[i]])}
	var rows := []
	for r in page.standings:
		var id := str(r.team)
		var more: Dictionary = add.get(id, {})
		var side := -1
		for i in 3:
			if str(lobby.teams[i].id) == id:
				side = sides[i]
		rows.append({"name": str(r.name), "side": side, "was": rows.size() + 1, "points": int(r.points) + int(more.get("points", 0)),
			"wins": int(r.firsts) + int(more.get("first", 0)), "cores": int(r.cores) + int(more.get("cores", 0))})
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		for key in ["points", "wins", "cores"]:
			if a[key] != b[key]:
				return a[key] > b[key]
		return a.was < b.was)
	for i in rows.size():
		rows[i].place = i + 1
		rows[i].move = rows[i].was - (i + 1)
	return rows
