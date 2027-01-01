class_name BroadcastDraft
extends Control
## The broadcast draft board: what a spectator's screen shows during Voyager
## select for the stream (Delta Cup "Delta Draft" and "Prime Draft" scenes),
## drawn from the approved mockup. ui/lobby_screen.gd lays it over the lobby
## for spectators while a draft runs (B, the spectate_broadcast key, switches
## back to the lobby view).
##
## It is drawn on a 1920x1080 canvas scaled to fit the window, from the same
## `_draft` message every spectator gets (net/draft.gd state_for(-1)), so a
## hover never shows and simultaneous bans stay "?" until their turn ends.
##
## Two teams (Relay Prime and The Spire sizes): picks down each side (headshot,
## Voyager, class, player), the center column with the event line, series
## score, turn timer and reserves, the whole turn order as chips, both teams'
## bans, the casters' cameras (a dark frame without the Relay scenes in OBS), and under it the fearless locks once a
## series has any.
## Three teams (The Delta): a top bar with the event line, the acting team and
## the timer, the turn order, two caster cam frames around a rules note, and
## one panel per team with its slot, reserve, bans and pick cards.
##
## Data: `state` (the draft message), `comp` (the lobby's competition state:
## team names, series, fearless), `subtitle` (map and format line) and
## `by_path` (Voyager resource path -> ChampionData), all set by the lobby.

const CANVAS := Vector2(1920, 1080)
const BG := DarkRelay.VOID
const PANEL := DarkRelay.INSET
const PANEL_DARK := Color(0.055, 0.078, 0.141)  # one step below INSET
const LINE := DarkRelay.BUTTON_HOVER
const TXT := DarkRelay.TRUE_TEXT
const MUT := Color(0.604, 0.651, 0.737)
const GOLD := Color(0.961, 0.722, 0.29)
const SLOT_LETTERS := ["A", "B", "C"]

var state: Dictionary = {}
var _steps := {"steps": [], "labels": []}  # steps() of `state`
var comp: Dictionary = {}
var subtitle := ""
var by_path: Dictionary = {}
## Seconds since `state` arrived, so the timer counts down between messages.
var _since := 0.0
var _bold: FontVariation = null
## A short note for the spectator (which key goes back to the lobby view),
## shown for a few seconds after the board opens so it stays off the stream.
var hint := ""
var _hint_left := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## A new draft message (resets the local countdown).
func set_state(s: Dictionary) -> void:
	state = s
	_steps = steps()
	_since = 0.0
	queue_redraw()


func _process(delta: float) -> void:
	_since += delta
	_hint_left = maxf(0.0, _hint_left - delta)
	if visible:
		queue_redraw()


## Shows `text` in the bottom corner for `secs` seconds, fading out.
func show_hint(text: String, secs := 5.0) -> void:
	hint = text
	_hint_left = secs
	queue_redraw()


## True when `s` is a draft this board can draw (not the Spire's offers).
static func can_show(s: Dictionary) -> bool:
	return not s.is_empty() and s.has("order") and not s.get("spire", false) and s.get("teams", []).size() >= 2


# ------------------------------------------------------------ helpers

## Seconds left on the turn timer now (never below 0).
func time_now() -> float:
	return maxf(0.0, float(state.get("time_left", 0.0)) - _since)


## The acting team's reserve now: it drains once the turn timer is spent.
func reserve_now(team: int) -> float:
	var res: Array = state.get("reserve", [])
	if team < 0 or team >= res.size():
		return 0.0
	var r := float(res[team])
	var over := _since - float(state.get("time_left", 0.0))
	if over > 0.0 and _reserve_counts(team):
		r -= over
	return maxf(0.0, r)


## True when `team`'s reserve is the clock that runs out next: its own
## tournament pick turn (a ban that runs out is skipped and never touches it).
func _reserve_counts(team: int) -> bool:
	return team >= 0 and team == _acting_team() and state.get("tournament", false) \
			and str(state.get("phase", "")) == Draft.PHASE_PICK and not state.get("pick_paused", false)


func team_name(t: int) -> String:
	var names: Array = comp.get("team_names", [])
	if t >= 0 and t < names.size() and str(names[t]) != "":
		return str(names[t])
	return Game.side_name(t) if Game.is_team(t) else "Team"


## The team whose turn it is (-1 for simultaneous bans or no turn).
func _acting_team() -> int:
	var b := int(state.get("banning_team", -1))
	if b >= 0:
		return b
	return int(state.get("picking_team", -1))


func _champ(path) -> ChampionData:
	var p := str(path)
	if p == "" or p == "?" or p == "<null>":
		return null
	if not by_path.has(p) and ResourceLoader.exists(p):
		by_path[p] = load(p)
	return by_path.get(p, null)


func _font() -> Font:
	return get_theme_default_font()


func _heavy() -> Font:
	if _bold == null:
		_bold = FontVariation.new()
		_bold.base_font = get_theme_default_font()
		_bold.variation_embolden = 0.9
	return _bold


func _text(at: Vector2, s: String, size: int, col: Color, w := -1.0, al := HORIZONTAL_ALIGNMENT_LEFT, heavy := false) -> void:
	draw_string(_heavy() if heavy else _font(), at, s, al, w, size, col)


func _frame(r: Rect2, col: Color, width := 1.0) -> void:
	draw_rect(r, col, false, width)


func _dashed(r: Rect2, col: Color) -> void:
	var pts := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), r.position]
	for i in 4:
		draw_dashed_line(pts[i], pts[i + 1], col, 1.0, 8.0)


static func clock(secs: float) -> String:
	var s := ceili(secs)
	return "%d:%02d" % [s / 60, s % 60]


## Every step of the draft as [team, kind ("ban"/"pick"), status ("done",
## "now", "todo"), group index], plus the group labels.
func steps() -> Dictionary:
	var order: Array = state.get("order", [])
	var turn := int(state.get("turn", 0))
	var phase := str(state.get("phase", ""))
	var finished := phase == Draft.PHASE_FINAL or phase == Draft.PHASE_DONE
	var open := {}  # team -> open slots in the current turn
	for a in state.get("active", []):
		open[int(a[0])] = int(open.get(int(a[0]), 0)) + 1
	var out: Array = []
	var kinds: Array = []
	var last_kind := ""
	var picked := {}  # team -> picks so far, to split pick rounds
	for i in order.size():
		var kind: String = str(order[i][0])
		var teams: Array = order[i][1]
		# A new group starts when the kind changes, or (picks) when every team
		# has picked equally often: the Delta's second round (B A C).
		var new_round := kind == "pick" and last_kind == "pick" and picked.size() == (state.get("teams", []) as Array).size() \
				and picked.values().all(func(n): return n == picked.values()[0])
		if kind != last_kind or new_round:
			kinds.append(kind)
			last_kind = kind
		var seen := {}
		for t in teams:
			t = int(t)
			seen[t] = int(seen.get(t, 0)) + 1
			var status := "todo"
			if finished or i < turn:
				status = "done"
			elif i == turn:
				# A standard draft's simultaneous ban turn lists no open
				# slots to spectators (bans stay hidden): all of it is live.
				var total := teams.count(t)
				if kind == Draft.PHASE_BAN and open.is_empty():
					status = "now"
				else:
					status = "done" if seen[t] <= total - int(open.get(t, 0)) else "now"
			out.append([t, kind, status, kinds.size() - 1])
			if kind == "pick":
				picked[t] = int(picked.get(t, 0)) + 1
	# A single opening pick before any ban is the Delta's "First pick".
	if kinds.size() > 1 and kinds[0] == "pick" and kinds[1] == "ban":
		kinds[0] = "first"
	var labels: Array = []
	var counts := {}
	for k in kinds:
		counts[k] = int(counts.get(k, 0)) + 1
		labels.append([k, counts[k]])
	return {"steps": out, "labels": labels}


func _label_text(l: Array) -> String:
	match str(l[0]):
		"first":
			return "First Pick"
		"ban":
			return "Bans %d" % int(l[1])
	return "Picks %d" % int(l[1])


## What is happening now, e.g. "Red · Pick 2 of 3" or "All teams ban".
func phase_line() -> String:
	var phase := str(state.get("phase", ""))
	if phase == Draft.PHASE_FINAL or phase == Draft.PHASE_DONE:
		return "Draft Complete"
	if phase == Draft.PHASE_WAITING or phase == "":
		return "Draft Starting"
	var t := _acting_team()
	if phase == Draft.PHASE_BAN:
		return "All Teams Ban" if t < 0 else "%s · Ban" % team_name(t)
	if t < 0:
		return "Picking"
	var rows: Array = state.get("teams", [])
	var done := 0
	for seat in rows[t]:
		if str(seat.get("pick", "")) != "":
			done += 1
	return "%s · Pick %d Of %d" % [team_name(t), mini(done + 1, rows[t].size()), rows[t].size()]


func _seat_now(team: int, seat: int) -> bool:
	for a in state.get("active", []):
		if int(a[0]) == team and int(a[1]) == seat and int(a[2]) < 0:
			return true
	return false


# ------------------------------------------------------------ drawing

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), BG)
	if not can_show(state):
		return
	var s := minf(size.x / CANVAS.x, size.y / CANVAS.y)
	var off := (size - CANVAS * s) / 2.0
	draw_set_transform(off, 0.0, Vector2(s, s))
	if state.teams.size() >= 3:
		_draw_three()
	else:
		_draw_two()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if hint != "" and _hint_left > 0.0:
		var a := clampf(_hint_left, 0.0, 1.0)
		var w := 520.0
		var r := Rect2(size.x - w - 16.0, size.y - 46.0, w, 32.0)
		draw_rect(r, Color(PANEL_DARK, 0.9 * a))
		_text(r.position + Vector2(12, 22), hint, 15, Color(MUT, a), w - 24.0)


func _logo(at: Vector2, sub: String) -> void:
	_frame(Rect2(at, Vector2(52, 52)), GOLD, 2.0)
	var c := at + Vector2(26, 28)
	draw_polyline(PackedVector2Array([c + Vector2(0, -16), c + Vector2(13, 11), c + Vector2(-13, 11), c + Vector2(0, -16)]), GOLD, 2.5)
	draw_circle(c + Vector2(0, 3), 3.0, GOLD)
	_text(at + Vector2(68, 28), "DELTA CUP", 30, TXT, -1, HORIZONTAL_ALIGNMENT_LEFT, true)
	_text(at + Vector2(68, 50), sub, 14, MUT)


func _chip(r: Rect2, team: int, kind: String, status: String, letters: bool) -> void:
	var col := Game.team_color(team)
	var label: String = ("P" if kind == "pick" else "B") + (SLOT_LETTERS[team] if letters and team < 3 else "")
	match status:
		"done":
			draw_rect(r, Color(col, 0.55))
			_text(Vector2(r.position.x, r.position.y + 21), label, 16, BG, r.size.x, HORIZONTAL_ALIGNMENT_CENTER, true)
		"now":
			draw_rect(r, col)
			_frame(r.grow(4), GOLD, 3.0)
			_text(Vector2(r.position.x, r.position.y + 21), label, 16, BG, r.size.x, HORIZONTAL_ALIGNMENT_CENTER, true)
		_:
			_frame(r, col, 1.0)
			_text(Vector2(r.position.x, r.position.y + 21), label, 16, col, r.size.x, HORIZONTAL_ALIGNMENT_CENTER, true)


## The turn order, centered on `cx` with its labels above the chips at `y`.
func _track(cx: float, y: float, cw: float, cg: float, sg: float, letters: bool) -> void:
	var list: Array = _steps.steps
	var labels: Array = _steps.labels
	if list.is_empty():
		return
	var width := 0.0
	var per_group := {}
	for e in list:
		per_group[e[3]] = int(per_group.get(e[3], 0)) + 1
	for g in labels.size():
		width += per_group.get(g, 0) * cw + (per_group.get(g, 0) - 1) * cg
	width += (labels.size() - 1) * sg
	# Too many steps for the space: shrink the chips.
	var room := 1800.0
	if width > room:
		var k := room / width
		cw *= k
		cg *= k
		sg *= k
		width = room
	var x := cx - width / 2.0
	var g := -1
	for i in list.size():
		var e: Array = list[i]
		if e[3] != g:
			if g >= 0:
				draw_line(Vector2(x - sg / 2.0, y + 2), Vector2(x - sg / 2.0, y + 46), LINE, 1.0)
			g = e[3]
			var gw: float = per_group[g] * cw + (per_group[g] - 1) * cg
			var label := _label_text(labels[g]).to_upper()
			# The single opening chip has free space to its left.
			if labels[g][0] == "first":
				_text(Vector2(x + gw - 100, y + 5), label, 12, MUT, 100, HORIZONTAL_ALIGNMENT_RIGHT)
			else:
				_text(Vector2(x, y + 5), label, 12, MUT, gw, HORIZONTAL_ALIGNMENT_CENTER)
		_chip(Rect2(x, y + 16, cw, 30), int(e[0]), str(e[1]), str(e[2]), letters)
		x += cw
		x += sg if i + 1 < list.size() and list[i + 1][3] != e[3] else cg


func _ban_tile(at: Vector2, side: float, path, label: bool) -> void:
	var r := Rect2(at, Vector2(side, side))
	var c := _champ(path)
	if c != null:
		draw_rect(r, PANEL_DARK)
		draw_texture_rect(AbilityIcons.broadcast_portrait(c), r, false, Color(0.55, 0.55, 0.6, 0.6))
		_frame(r, LINE)
		draw_line(r.position + Vector2(6, side - 6), r.position + Vector2(side - 6, 6), DarkRelay.BAD, 3.0)
		if label:
			_text(Vector2(at.x - 8, at.y + side + 15), c.display_name, 12, MUT, side + 16, HORIZONTAL_ALIGNMENT_CENTER)
	elif str(path) == "?":
		draw_rect(r, PANEL_DARK)
		_frame(r, LINE)
		_text(Vector2(at.x, at.y + side / 2.0 + 9), "?", 26, MUT, side, HORIZONTAL_ALIGNMENT_CENTER, true)
		if label:
			_text(Vector2(at.x - 8, at.y + side + 15), "Hidden", 12, MUT, side + 16, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		_dashed(r, LINE)
		if label:
			_text(Vector2(at.x - 8, at.y + side + 15), "Ban", 12, MUT, side + 16, HORIZONTAL_ALIGNMENT_CENTER)


func _reserve_bar(at: Vector2, w: float, team: int) -> void:
	var col := Game.team_color(team)
	var full := maxf(1.0, _reserve_full())
	var r := reserve_now(team)
	var active := _reserve_counts(team) and time_now() <= 0.0 and r > 0.0
	_text(at + Vector2(0, 14), "In Reserve" if active else "Reserve", 13, GOLD if active else MUT, w / 2.0)
	_text(at + Vector2(w / 2.0, 14), clock(r), 16, TXT, w / 2.0, HORIZONTAL_ALIGNMENT_RIGHT, true)
	draw_rect(Rect2(at + Vector2(0, 22), Vector2(w, 6)), DarkRelay.HULL)
	draw_rect(Rect2(at + Vector2(0, 22), Vector2(w * clampf(r / full, 0.0, 1.0), 6)), GOLD if active else col)


func _reserve_full() -> float:
	var full := 0.0
	for v in state.get("reserve", []):
		full = maxf(full, float(v))
	return maxf(full, 60.0)


func _timer_box(r: Rect2, title: String, title_col: Color) -> void:
	_frame(r, GOLD, 2.0)
	var t := time_now()
	var team := _acting_team()
	var shown := t
	if t <= 0.0 and _reserve_counts(team) and reserve_now(team) > 0.0:
		shown = reserve_now(team)
		title = "RESERVE"
		title_col = GOLD
	_text(Vector2(r.position.x, r.position.y + 20), title, 13, title_col, r.size.x, HORIZONTAL_ALIGNMENT_CENTER, true)
	_text(Vector2(r.position.x, r.end.y - 12), clock(shown), int(r.size.y * 0.55), GOLD if title == "RESERVE" else TXT, r.size.x, HORIZONTAL_ALIGNMENT_CENTER, true)


func _paused_banner(cx: float, y: float) -> void:
	if not state.get("pick_paused", false):
		return
	var r := Rect2(cx - 300, y, 600, 44)
	draw_rect(r, BG)
	draw_rect(r, Color(GOLD, 0.15))
	_frame(r, GOLD, 2.0)
	_text(Vector2(r.position.x, r.position.y + 29), "DRAFT PAUSED · WAITING ON THE REFEREE", 20, GOLD, r.size.x, HORIZONTAL_ALIGNMENT_CENTER, true)


# ------------------------------------------------------------ two teams

func _draw_two() -> void:
	var rows: Array = state.teams
	var n: int = maxi(rows[0].size(), rows[1].size())
	var row_h: float = minf(120.0, (720.0 - 12.0 * (n - 1)) / maxf(n, 1))
	_team_column(0, Vector2(40, 40), n, row_h, false)
	_team_column(1, Vector2(CANVAS.x - 40 - 460, 40), n, row_h, true)
	var cx := CANVAS.x / 2.0
	var top := 40.0
	_logo(Vector2(cx - 170, top), subtitle)
	var y := top + 80.0
	var series := int(comp.get("series", 1))
	if series > 1:
		var wins: Array = comp.get("series_wins", [0, 0, 0])
		_text(Vector2(cx - 220, y + 50), str(wins[0]), 56, Game.team_color(0), 120, HORIZONTAL_ALIGNMENT_RIGHT, true)
		_text(Vector2(cx - 100, y + 22), "GAME %d" % (int(comp.get("games", 0)) + 1), 13, MUT, 200, HORIZONTAL_ALIGNMENT_CENTER)
		_text(Vector2(cx - 100, y + 46), "Best Of %d" % series, 20, MUT, 200, HORIZONTAL_ALIGNMENT_CENTER)
		_text(Vector2(cx + 100, y + 50), str(wins[1]), 56, Game.team_color(1), 120, HORIZONTAL_ALIGNMENT_LEFT, true)
		y += 76.0
	var tournament: bool = state.get("tournament", false)
	if tournament:
		_reserve_bar(Vector2(cx - 400, y + 30), 180, 0)
		_reserve_bar(Vector2(cx + 220, y + 30), 180, 1)
	var t := _acting_team()
	_timer_box(Rect2(cx - 130, y, 260, 96), phase_line().to_upper(), Game.team_color(t) if t >= 0 else MUT)
	y += 116.0
	_track(cx, y, 32, 4, 14, false)
	y += 66.0
	var bans: Array = state.get("bans", [[], []])
	var side := 52.0
	for team in 2:
		var list: Array = bans[team] if team < bans.size() else []
		var x0 := cx - 420.0 if team == 0 else cx + 420.0 - list.size() * (side + 18.0) + 18.0
		for i in list.size():
			_ban_tile(Vector2(x0 + i * (side + 18.0), y), side, list[i], true)
	y += side + 30.0
	var locks := _locks()
	if ObsLink.on_our_scene(get_tree()):
		# OBS lays the cameras over the middle, so the pause goes on the order.
		_casters(false)
		_paused_banner(cx, y - 144.0)
		if not locks.is_empty():
			_fearless(Rect2(40, 806, CANVAS.x - 80, 234), locks)
		return
	_paused_banner(cx, y)
	if state.get("pick_paused", false):
		y += 56.0
	var cam_bottom := 780.0 if not locks.is_empty() else CANVAS.y - 40.0
	if cam_bottom - y > 80.0:
		var cam := Rect2(cx - 420, y, 840, cam_bottom - y)
		_dashed(cam, LINE)
		_text(Vector2(cam.position.x, cam.get_center().y + 6), "Caster Cam", 18, MUT, cam.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	if not locks.is_empty():
		_fearless(Rect2(40, 806, CANVAS.x - 80, 234), locks)


## The frames of the cameras OBS lays over the board (core/obs_looks.gd), and
## the game's logo where a caster has none.
func _casters(three: bool) -> void:
	var cams := ObsLink.cameras(get_tree(), ObsLink.DRAFT)
	for cam: Dictionary in cams:
		ObsLooks.draw_frame(self, cam.box, cam.name)
	for box: Rect2 in free_boxes(cams, three):
		ObsLooks.draw_empty(self, box)


## The boxes that go with those of `cams` and have no camera, as when the caster
## moved or hid the other one.
static func free_boxes(cams: Array, three: bool) -> Array:
	var used := cams.map(func(cam: Dictionary) -> Rect2: return cam.box)
	var boxes := ObsLooks.boxes(ObsLink.DRAFT, 1, three)
	if not used.all(func(b: Rect2) -> bool: return b in boxes):
		boxes = ObsLooks.boxes(ObsLink.DRAFT, 2, three)
	return boxes.filter(func(b: Rect2) -> bool: return not b in used)


func _team_column(team: int, at: Vector2, n: int, row_h: float, right: bool) -> void:
	var col := Game.team_color(team)
	var w := 460.0
	draw_rect(Rect2(at, Vector2(w, 8)), col)
	var al := HORIZONTAL_ALIGNMENT_RIGHT if right else HORIZONTAL_ALIGNMENT_LEFT
	var sub := ("%s Side" % Game.side_name(team)).to_upper()
	_text(at + Vector2(0, 34), sub, 13, col, w, al, true)
	_text(at + Vector2(0, 74), team_name(team), 40, TXT, w, al, true)
	var rows: Array = state.teams[team]
	for i in n:
		var r := Rect2(at.x, at.y + 90 + i * (row_h + 12), w, row_h)
		var seat: Dictionary = rows[i] if i < rows.size() else {}
		var c := _champ(seat.get("pick", ""))
		var p := row_h - 2.0
		var pr := Rect2(r.end.x - p - 1 if right else r.position.x + 1, r.position.y + 1, p, p)
		var tx := r.position.x + p + 18 if not right else r.position.x + 18
		var tw := w - p - 36
		var player := str(seat.get("name", ""))
		if c != null:
			draw_rect(r, PANEL)
			_frame(r, LINE)
			draw_texture_rect(AbilityIcons.broadcast_portrait(c), pr, false)
			_text(Vector2(tx, r.position.y + row_h * 0.38), c.display_name, int(clampf(row_h * 0.28, 18, 34)), TXT, tw, al, true)
			_text(Vector2(tx, r.position.y + row_h * 0.38 + 22), c.champion_class.capitalize(), 14, MUT, tw, al)
			_text(Vector2(tx, r.position.y + row_h * 0.38 + 44), player, 14, col, tw, al)
		elif _seat_now(team, i):
			draw_rect(r, Color(0.102, 0.102, 0.078))
			_frame(r, GOLD, 2.0)
			_text(Vector2(pr.position.x, pr.get_center().y + 7), "PICKING", 18, GOLD, pr.size.x, HORIZONTAL_ALIGNMENT_CENTER, true)
			_text(Vector2(tx, r.position.y + row_h * 0.45), "Hover Hidden Until Lock-In", 14, MUT, tw, al)
			_text(Vector2(tx, r.position.y + row_h * 0.45 + 22), player, 14, col, tw, al)
		else:
			_dashed(r, LINE)
			_text(Vector2(pr.position.x, pr.get_center().y + 7), "Pick %d" % (i + 1), 18, MUT, pr.size.x, HORIZONTAL_ALIGNMENT_CENTER, true)
			_text(Vector2(tx, r.get_center().y + 5), player, 14, MUT, tw, al)


## Fearless locks per team (team-only fearless), or {} when none.
func _locks() -> Dictionary:
	var out := {}
	var locks: Array = state.get("team_locks", [])
	for t in locks.size():
		if not (locks[t] as Array).is_empty():
			out[t] = locks[t]
	return out


func _fearless(r: Rect2, locks: Dictionary) -> void:
	draw_rect(r, PANEL_DARK)
	_frame(r, LINE)
	_text(r.position + Vector2(24, 36), "FEARLESS LOCKS", 22, TXT, -1, HORIZONTAL_ALIGNMENT_LEFT, true)
	_text(r.position + Vector2(300, 36), "A team can't pick a Voyager it already played in this series. The other team still can.", 14, MUT, r.size.x - 324, HORIZONTAL_ALIGNMENT_RIGHT)
	var half := (r.size.x - 48 - 40) / 2.0
	for team: int in [0, 1]:
		var x0 := r.position.x + 24 + team * (half + 40)
		var y0 := r.position.y + 64
		_text(Vector2(x0, y0 + 14), "%s · Locked For This Series" % team_name(team), 13, Game.team_color(team), half, HORIZONTAL_ALIGNMENT_LEFT, true)
		var list: Array = locks.get(team, [])
		for i in mini(list.size(), 20):
			var c := _champ(list[i])
			if c == null:
				continue
			var tx := x0 + (i % 10) * (half / 10.0)
			var ty := y0 + 26 + (i / 10) * 72
			draw_texture_rect(AbilityIcons.broadcast_portrait(c), Rect2(tx + 5, ty, 48, 48), false, Color(0.5, 0.5, 0.55, 0.45))
			_text(Vector2(tx - 4, ty + 62), c.display_name, 11, MUT, 66, HORIZONTAL_ALIGNMENT_CENTER)


# ---------------------------------------------------------- three teams

func _draw_three() -> void:
	var cx := CANVAS.x / 2.0
	draw_rect(Rect2(0, 0, CANVAS.x, 108), PANEL_DARK)
	draw_line(Vector2(0, 108), Vector2(CANVAS.x, 108), LINE, 1.0)
	_logo(Vector2(40, 28), subtitle)
	var t := _acting_team()
	var phase := str(state.get("phase", ""))
	_text(Vector2(CANVAS.x - 760, 46), ("Pick Phase" if phase == Draft.PHASE_PICK else "Ban Phase" if phase == Draft.PHASE_BAN else "Draft").to_upper(), 14, MUT, 400, HORIZONTAL_ALIGNMENT_RIGHT)
	_text(Vector2(CANVAS.x - 1320, 80), phase_line(), 32, Game.team_color(t) if t >= 0 else TXT, 960, HORIZONTAL_ALIGNMENT_RIGHT, true)
	_timer_box(Rect2(CANVAS.x - 340, 18, 140, 72), "TURN", MUT)
	var tournament: bool = state.get("tournament", false)
	_text(Vector2(CANVAS.x - 186, 44), "Picks %ds · Bans %ds" % [_rule("tournament_pick_time", 65), _rule("tournament_ban_time", 30)] if tournament else "Standard Draft", 13, MUT, 160)
	if tournament:
		_text(Vector2(CANVAS.x - 186, 64), "%ds Reserve Per Team" % roundi(_reserve_full()), 13, MUT, 160)
	_track(cx, 128, 40, 6, 18, true)
	# Middle: caster cams around the rules note (or the pause banner).
	var mid := Rect2(40, 230, CANVAS.x - 80, 330)
	var panel := Rect2(cx - 320, mid.position.y, 640, mid.size.y)
	var with_obs := ObsLink.on_our_scene(get_tree())
	if with_obs:
		_casters(true)
	for cam in [] if with_obs else [Rect2(mid.position, Vector2(panel.position.x - 24 - mid.position.x, mid.size.y)),
			Rect2(panel.end.x + 24, mid.position.y, mid.end.x - panel.end.x - 24, mid.size.y)]:
		_dashed(cam, LINE)
		_text(Vector2(cam.position.x, cam.get_center().y + 6), "Caster Cam", 18, MUT, cam.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	draw_rect(panel, PANEL)
	_frame(panel, LINE)
	_text(panel.position + Vector2(28, 40), "HOW THIS DRAFT WORKS", 13, MUT, -1, HORIZONTAL_ALIGNMENT_LEFT, true)
	var lines := [
		"Draft slot = base: A %s, B %s, C %s." % [Game.side_name(0), Game.side_name(1), Game.side_name(2)],
		"Spectators see each pick when it locks in, never a hover.",
		"Bans show as each one lands." if tournament else "Bans stay hidden until every team has banned.",
	]
	if not _steps.labels.is_empty() and _steps.labels[0][0] == "first":
		lines.append("The opening pick can't be banned.")
	for i in lines.size():
		_text(panel.position + Vector2(28, 84 + i * 34), lines[i], 17, TXT, panel.size.x - 56)
	_paused_banner(cx, panel.end.y - 64)
	# Team panels.
	var rows: Array = state.teams
	var gap := 20.0
	var pw := (CANVAS.x - 80 - gap * (rows.size() - 1)) / rows.size()
	for i in rows.size():
		_delta_team(i, Rect2(40 + i * (pw + gap), 586, pw, 454), tournament)


func _rule(key: String, fallback: float) -> int:
	return roundi(float(state.get(key, fallback)))


func _delta_team(team: int, r: Rect2, tournament: bool) -> void:
	var col := Game.team_color(team)
	var on_clock := _acting_team() == team
	draw_rect(r, PANEL_DARK)
	_frame(r, GOLD if on_clock else LINE, 2.0 if on_clock else 1.0)
	draw_rect(Rect2(r.position, Vector2(r.size.x, 8)), col)
	var x := r.position.x + 18
	var y := r.position.y + 8
	_text(Vector2(x, y + 26), "SLOT %s · %s BASE" % [SLOT_LETTERS[team], Game.side_name(team).to_upper()], 13, col, -1, HORIZONTAL_ALIGNMENT_LEFT, true)
	_text(Vector2(x, y + 62), team_name(team), 34, TXT, r.size.x - 220, HORIZONTAL_ALIGNMENT_LEFT, true)
	if on_clock:
		var tag := Rect2(r.end.x - 18 - 140, y + 12, 140, 22)
		draw_rect(tag, GOLD)
		_text(Vector2(tag.position.x, tag.position.y + 17), "ON THE CLOCK", 14, BG, tag.size.x, HORIZONTAL_ALIGNMENT_CENTER, true)
	if tournament:
		_reserve_bar(Vector2(r.end.x - 18 - 170, y + 44), 170, team)
	# Bans.
	y += 86
	_text(Vector2(x, y + 30), "BANS", 12, MUT)
	var bans: Array = state.get("bans", [])
	var list: Array = bans[team] if team < bans.size() else []
	for i in list.size():
		_ban_tile(Vector2(x + 60 + i * 72, y), 52, list[i], true)
	# Picks.
	y += 82
	var rows: Array = state.teams[team]
	var n := rows.size()
	var cw := minf(168.0, (r.size.x - 36 - 12 * (n - 1)) / maxf(n, 1))
	var ch := r.end.y - 18 - y
	for i in n:
		var card := Rect2(x + i * (cw + 12), y, cw, ch)
		var seat: Dictionary = rows[i]
		var c := _champ(seat.get("pick", ""))
		var player := str(seat.get("name", ""))
		if c != null:
			draw_rect(card, PANEL)
			_frame(card, LINE)
			draw_texture_rect(AbilityIcons.broadcast_portrait(c), Rect2(card.position + Vector2(1, 1), Vector2(cw - 2, cw - 2)), false)
			var ty := card.position.y + cw + 26
			_text(Vector2(card.position.x + 12, ty), c.display_name, 24, TXT, cw - 24, HORIZONTAL_ALIGNMENT_LEFT, true)
			_text(Vector2(card.position.x + 12, ty + 20), c.champion_class.capitalize(), 13, MUT, cw - 24)
			_text(Vector2(card.position.x + 12, ty + 40), player, 13, col, cw - 24)
		elif _seat_now(team, i):
			draw_rect(card, Color(0.102, 0.102, 0.078))
			_frame(card, GOLD, 2.0)
			_text(Vector2(card.position.x, card.get_center().y - 10), "PICKING", 22, GOLD, cw, HORIZONTAL_ALIGNMENT_CENTER, true)
			_text(Vector2(card.position.x, card.get_center().y + 16), "Hover Hidden Until Lock-In", 13, MUT, cw, HORIZONTAL_ALIGNMENT_CENTER)
			_text(Vector2(card.position.x, card.get_center().y + 38), player, 13, col, cw, HORIZONTAL_ALIGNMENT_CENTER)
		else:
			_dashed(card, LINE)
			_text(Vector2(card.position.x, card.get_center().y - 4), "Pick %d" % (i + 1), 20, MUT, cw, HORIZONTAL_ALIGNMENT_CENTER, true)
			_text(Vector2(card.position.x, card.get_center().y + 20), player, 13, MUT, cw, HORIZONTAL_ALIGNMENT_CENTER)
