class_name DraftToolStore
extends RefCounted
## Data behind the main menu's Draft Tool (ui/draft_tool.gd): the draft
## formats and their step order, the player's tier lists and saved pick/ban
## plans. Everything is client-only and saved in user://draft_tool.json; no
## server or network message is involved.
##
## Step order comes from the real tournament draft (net/draft.gd with
## `tournament` on), so the planner and mock drafts always match what
## tournament lobbies run. Each step is {team, ban: bool, index}, where index
## is the team's ban number or seat.
##
## A tier list is {name, rows: [{label, color, ids: [Voyager ids]}]}; a
## Voyager id is its data file name ("beepis"). Voyagers in no row are
## unranked. Order inside a row matters: the Draft AI (ui/draft_ai.gd) reads
## each row left to right as most wanted first. "Sim Strength" is built from
## the bot-sim draft weights every time and can't be edited, only copied.

const SAVE_PATH := "user://draft_tool.json"
const SIM_LIST := "Sim Strength"

## Formats the tool offers: id -> {label, teams, size}.
const FORMATS := {
	"t5": {"label": "Tournament · 5v5 · Relay Prime", "teams": 2, "size": 5},
	"t4": {"label": "Tournament · 4v4", "teams": 2, "size": 4},
	"t3": {"label": "Tournament · 3v3", "teams": 2, "size": 3},
	"delta": {"label": "Tournament · 3v3v3 · The Delta", "teams": 3, "size": 3},
}
const FORMAT_ORDER := ["t5", "t4", "t3", "delta"]

const DEFAULT_ROWS := [
	{"label": "S", "color": "FF5A52"},
	{"label": "A", "color": "FF8F3F"},
	{"label": "B", "color": "FFD54F"},
	{"label": "C", "color": "6BF08A"},
	{"label": "D", "color": "4FC3F7"},
]
## Sim strength cut-offs for rows S, A, B, C (D is the rest).
const SIM_CUTS := [0.15, 0.07, 0.0, -0.1]

## Every ChampionData, sorted by name.
var champions: Array = []
## id -> ChampionData
var by_id := {}
## User tier lists (Array of Dictionary), not counting Sim Strength.
var lists: Array = []
## Saved plans: [{name, format, steps: [id or ""] (game 1), notes, games,
## series, fearless, team}]
var plans: Array = []
## The list the Draft AI follows, by name.
var ai_list := SIM_LIST
var _learned: LearnedDraft = null
var _sim_list := {}
var _save_path := SAVE_PATH


func _init(save_path := SAVE_PATH, champs: Array = []) -> void:
	_save_path = save_path
	champions = champs if not champs.is_empty() else ChampionSelect.find_champions()
	for c in champions:
		by_id[id_of(c)] = c
	var rules: DraftRules = load("res://data/draft_rules.tres")
	if rules != null:
		_learned = LearnedDraft.load_from(rules.bot_draft_weights)
	_sim_list = _build_sim_list()
	load_all()


static func id_of(c) -> String:
	return LearnedDraft.id_of(c)


## The learned sim policy (strength, synergy, counter), or null.
func learned() -> LearnedDraft:
	return _learned


# ------------------------------------------------------------ formats

## The steps of `format` in draft order: [{team, ban, index}].
static func steps_for(format: String, champs: Array) -> Array:
	var f: Dictionary = FORMATS.get(format, FORMATS["t5"])
	var d := Draft.new()
	d.tournament = true
	d.setup(load("res://data/draft_rules.tres"), f.teams, f.size, champs, 0, 1)
	var out: Array = []
	for t in d.turns:
		for s in t.slots:
			var ban: bool = t.phase == Draft.PHASE_BAN
			out.append({"team": s.team, "ban": ban, "index": s.ban if ban else s.seat})
	return out


static func format_teams(format: String) -> int:
	return int(FORMATS.get(format, FORMATS["t5"]).teams)


static func format_size(format: String) -> int:
	return int(FORMATS.get(format, FORMATS["t5"]).size)


# ------------------------------------------------------------ tier lists

func _build_sim_list() -> Dictionary:
	var rows: Array = []
	for r in DEFAULT_ROWS:
		rows.append({"label": r.label, "color": r.color, "ids": []})
	if _learned == null:
		return {"name": SIM_LIST, "rows": rows, "auto": true}
	var ranked: Array = []
	for c in champions:
		var id := id_of(c)
		if _learned.strength.has(id) and float(_learned.strength[id]) != 0.0:
			ranked.append(id)
	ranked.sort_custom(func(a, b) -> bool: return float(_learned.strength[a]) > float(_learned.strength[b]))
	for id in ranked:
		var s := float(_learned.strength[id])
		var row := SIM_CUTS.size()
		for i in SIM_CUTS.size():
			if s >= SIM_CUTS[i]:
				row = i
				break
		rows[row].ids.append(id)
	return {"name": SIM_LIST, "rows": rows, "auto": true}


## Every list's name, Sim Strength first.
func list_names() -> Array:
	var out := [SIM_LIST]
	for l in lists:
		out.append(l.name)
	return out


## The list called `name` (Sim Strength included), or {}.
func get_list(name: String) -> Dictionary:
	if name == SIM_LIST:
		return _sim_list
	for l in lists:
		if l.name == name:
			return l
	return {}


func is_read_only(name: String) -> bool:
	return name == SIM_LIST


## A name not used by any list, based on `base`.
func free_name(base: String) -> String:
	var names := list_names()
	if not names.has(base):
		return base
	var n := 2
	while names.has("%s %d" % [base, n]):
		n += 1
	return "%s %d" % [base, n]


## A new list copied from Sim Strength (or blank rows when `blank`).
func new_list(name: String, blank := false) -> Dictionary:
	var l := _copy_list(_sim_list) if not blank else {"rows": []}
	if blank:
		for r in DEFAULT_ROWS:
			l.rows.append({"label": r.label, "color": r.color, "ids": []})
	l.name = free_name(name)
	l.erase("auto")
	lists.append(l)
	save()
	return l


func duplicate_list(name: String) -> Dictionary:
	var src := get_list(name)
	if src.is_empty():
		return {}
	var l := _copy_list(src)
	l.name = free_name(name + " Copy")
	l.erase("auto")
	lists.append(l)
	save()
	return l


func rename_list(old: String, new_name: String) -> String:
	new_name = new_name.strip_edges()
	var l := get_list(old)
	if l.is_empty() or is_read_only(old) or new_name == "" or new_name == old:
		return old
	new_name = free_name(new_name)
	l.name = new_name
	if ai_list == old:
		ai_list = new_name
	save()
	return new_name


func delete_list(name: String) -> void:
	for i in lists.size():
		if lists[i].name == name:
			lists.remove_at(i)
			break
	if ai_list == name:
		ai_list = SIM_LIST
	save()


static func _copy_list(src: Dictionary) -> Dictionary:
	return {"name": src.get("name", ""), "rows": src.get("rows", []).duplicate(true)}


## Moves `id` into row `row` of list `name` at position `at` (-1 = end).
## Row -1 takes it out of every row (unranked). Returns false on a read-only
## list.
func place(name: String, id: String, row: int, at := -1) -> bool:
	var l := get_list(name)
	if l.is_empty() or is_read_only(name) or not by_id.has(id):
		return false
	var old_row := -1
	var old_at := -1
	for r in l.rows.size():
		var i: int = l.rows[r].ids.find(id)
		if i >= 0:
			old_row = r
			old_at = i
			l.rows[r].ids.remove_at(i)
	if row >= 0 and row < l.rows.size():
		var ids: Array = l.rows[row].ids
		if old_row == row and at > old_at:
			at -= 1
		if at < 0 or at > ids.size():
			ids.append(id)
		else:
			ids.insert(at, id)
	save()
	return true


func add_row(name: String) -> void:
	var l := get_list(name)
	if l.is_empty() or is_read_only(name):
		return
	var label := "Row %d" % (l.rows.size() + 1)
	l.rows.append({"label": label, "color": "A7B1C6", "ids": []})
	save()


func rename_row(name: String, row: int, label: String) -> void:
	var l := get_list(name)
	label = label.strip_edges()
	if l.is_empty() or is_read_only(name) or row < 0 or row >= l.rows.size() or label == "":
		return
	l.rows[row].label = label.substr(0, 12)
	save()


## Removes row `row`; its Voyagers become unranked.
func remove_row(name: String, row: int) -> void:
	var l := get_list(name)
	if l.is_empty() or is_read_only(name) or row < 0 or row >= l.rows.size() or l.rows.size() <= 1:
		return
	l.rows.remove_at(row)
	save()


## Puts every ranked Voyager of row `row` in sim strength order.
func sort_row(name: String, row: int) -> void:
	var l := get_list(name)
	if l.is_empty() or is_read_only(name) or _learned == null or row < 0 or row >= l.rows.size():
		return
	l.rows[row].ids.sort_custom(func(a, b) -> bool:
		return float(_learned.strength.get(a, 0.0)) > float(_learned.strength.get(b, 0.0)))
	save()


## Resets a list's rows to Sim Strength.
func reset_to_sim(name: String) -> void:
	var l := get_list(name)
	if l.is_empty() or is_read_only(name):
		return
	l.rows = _sim_list.rows.duplicate(true)
	save()


## Row index of `id` in `list` (-1 unranked) and its place in the row.
static func tier_of(list: Dictionary, id: String) -> Vector2i:
	var rows: Array = list.get("rows", [])
	for r in rows.size():
		var i: int = rows[r].ids.find(id)
		if i >= 0:
			return Vector2i(r, i)
	return Vector2i(-1, -1)


## Ids of every Voyager in no row of `list`, by name.
func unranked(list: Dictionary) -> Array:
	var out: Array = []
	for c in champions:
		var id := id_of(c)
		if tier_of(list, id).x < 0:
			out.append(id)
	return out


## `l` with only well-formed rows and known, unrepeated Voyager ids (a
## Voyager removed or renamed since the list was saved drops out).
func _clean_list(l: Dictionary) -> Dictionary:
	var out := {"name": str(l.name), "rows": []}
	var seen := {}
	for r in l.rows:
		if not (r is Dictionary):
			continue
		var ids: Array = []
		var raw = r.get("ids", [])
		for id in (raw if raw is Array else []):
			var k := str(id)
			if by_id.has(k) and not seen.has(k):
				seen[k] = true
				ids.append(k)
		var col := str(r.get("color", "A7B1C6"))
		out.rows.append({"label": str(r.get("label", "?")).substr(0, 12), "color": col if col.is_valid_html_color() else "A7B1C6", "ids": ids})
	if out.rows.is_empty():
		out.rows.append({"label": "S", "color": "FF5A52", "ids": []})
	return out


## A share code for `name`: "RT1:" + base64 of its JSON.
func share_code(name: String) -> String:
	var l := get_list(name)
	if l.is_empty():
		return ""
	return "RT1:" + Marshalls.utf8_to_base64(JSON.stringify(_copy_list(l)))


## Adds the list in `code` (from share_code). Returns its name, or "" when
## the code isn't a tier list. Unknown Voyager ids are dropped.
func import_code(code: String) -> String:
	code = code.strip_edges()
	if not code.begins_with("RT1:"):
		return ""
	var text := Marshalls.base64_to_utf8(code.substr(4))
	var data = JSON.parse_string(text)
	if not (data is Dictionary) or not (data.get("rows") is Array):
		return ""
	var l := {"name": free_name(str(data.get("name", "Shared List")).strip_edges().substr(0, 40)), "rows": []}
	if l.name == "":
		l.name = free_name("Shared List")
	var seen := {}
	for r in data.rows:
		if not (r is Dictionary):
			continue
		var ids: Array = []
		var raw_ids = r.get("ids", [])
		if not (raw_ids is Array):
			raw_ids = []
		for id in raw_ids:
			var s := str(id)
			if by_id.has(s) and not seen.has(s):
				seen[s] = true
				ids.append(s)
		var col := str(r.get("color", "A7B1C6"))
		if not col.is_valid_html_color():
			col = "A7B1C6"
		l.rows.append({"label": str(r.get("label", "?")).substr(0, 12), "color": col, "ids": ids})
	if l.rows.is_empty():
		return ""
	lists.append(l)
	save()
	return l.name


# ------------------------------------------------------------ plans

func plan_names() -> Array:
	return plans.map(func(p): return p.name)


func get_plan(name: String) -> Dictionary:
	for p in plans:
		if p.name == name:
			return p
	return {}


## Saves (or replaces) the plan called `name`. `extra` holds the series
## fields: games (one steps array per game), series (1, 3 or 5), fearless,
## team (our side).
func save_plan(name: String, format: String, steps: Array, notes: String, extra := {}) -> void:
	name = name.strip_edges()
	if name == "":
		return
	var p := get_plan(name)
	if p.is_empty():
		p = {"name": name}
		plans.append(p)
	p.format = format
	p.steps = steps.duplicate()
	p.notes = notes
	for k in extra:
		p[k] = extra[k]
	save()


func delete_plan(name: String) -> void:
	for i in plans.size():
		if plans[i].name == name:
			plans.remove_at(i)
			break
	save()


# ------------------------------------------------------------ disk

func save() -> void:
	var f := FileAccess.open(_save_path, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify({"version": 1, "lists": lists, "plans": plans, "ai_list": ai_list}, "\t"))


func load_all() -> void:
	lists.clear()
	plans.clear()
	ai_list = SIM_LIST
	if not FileAccess.file_exists(_save_path):
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(_save_path))
	if not (data is Dictionary):
		return
	var saved_lists = data.get("lists")
	for l in (saved_lists if saved_lists is Array else []):
		if l is Dictionary and l.get("rows") is Array and str(l.get("name", "")) not in ["", SIM_LIST]:
			lists.append(_clean_list(l))
	var saved_plans = data.get("plans")
	for p in (saved_plans if saved_plans is Array else []):
		if p is Dictionary and str(p.get("name", "")) != "" and p.get("steps") is Array:
			if not (p.get("games", []) is Array and p.get("fearless", true) is bool):
				continue
			if not (p.get("series", 1) is float or p.get("series", 1) is int):
				continue
			if not (p.get("team", 0) is float or p.get("team", 0) is int):
				continue
			plans.append(p)
	var ai := str(data.get("ai_list", SIM_LIST))
	ai_list = ai if not get_list(ai).is_empty() else SIM_LIST
