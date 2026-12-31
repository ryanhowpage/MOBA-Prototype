class_name StandingsBoard
extends BroadcastCanvas
## The Relay Spectator's Standings scene, full screen: the Stage 1 table with
## its cut lines, or the Stage 2 bracket, from the event service's results
## (core/event_feed.gd). What just finished is lit up. Shown over a match by
## ui/broadcast_graphics.gd and between matches by ui/spectator_home.gd.

const LEFT := HORIZONTAL_ALIGNMENT_LEFT
const RIGHT := HORIZONTAL_ALIGNMENT_RIGHT
const CENTER := HORIZONTAL_ALIGNMENT_CENTER
const LINK := Color("4A5878")
const CARD := Vector2(332, 122)
## Where each bracket match's card stands.
const PLACES := {"US1": Vector2(48, 206), "US2": Vector2(48, 366), "UF": Vector2(784, 286), "PI": Vector2(1152, 190),
	"LR1a": Vector2(48, 636), "LR1b": Vector2(48, 796), "LR2a": Vector2(416, 636), "LR2b": Vector2(416, 796),
	"LS": Vector2(784, 716), "LF": Vector2(1152, 716), "GF": Vector2(1540, 480)}
const LINKS := [["US1", "UF"], ["US2", "UF"], ["UF", "GF"], ["LR2a", "LS"], ["LR2b", "LS"], ["LS", "LF"], ["LF", "GF"]]

## The cards that move out of the way of the casters' cameras at the top right.
const ASIDE := {"PI": Vector2(416, 286), "GF": Vector2(1540, 504)}
## How many are on screen, for OBS (core/obs_link.gd).
static var showing := 0

var feed: EventFeed


func _ready() -> void:
	size = DESIGN


func _notification(what: int) -> void:
	if what in [NOTIFICATION_VISIBILITY_CHANGED, NOTIFICATION_ENTER_TREE, NOTIFICATION_EXIT_TREE]:
		var on := is_inside_tree() and is_visible_in_tree() and what != NOTIFICATION_EXIT_TREE
		if on != get_meta("counted", false):
			set_meta("counted", on)
			showing += 1 if on else -1


func _draw() -> void:
	# Past its edges too, for a window of another shape.
	draw_rect(Rect2(-DESIGN, DESIGN * 3.0), DarkRelay.VOID)
	draw_rect(Rect2(0, 0, DESIGN.x, 116), DarkRelay.INSET)
	draw_line(Vector2(0, 116), Vector2(DESIGN.x, 116), DarkRelay.HULL_EDGE, 1.0)
	if feed == null or not feed.has_event():
		lockup(48, 58, "Standings", "")
		head(0, 520, DESIGN.x, "Standings Soon", 44, DarkRelay.TRUE_TEXT, CENTER)
		return
	var page := feed.data
	var bracket := EventFeed.shows_bracket(page, feed.last_done)
	lockup(48, 58, str(page.name), "Stage 2 · Relay Prime" if bracket else _table_line(page))
	head(1000, 58, 872, EventFeed.headline(page, feed.last_done), 34, DarkRelay.GOLD, RIGHT)
	if bracket:
		_bracket(page)
	else:
		_table(page)


static func _table_line(page: Dictionary) -> String:
	var over := 0
	for r in page.rounds:
		var lobbies: Array = r.lobbies
		if not lobbies.is_empty() and lobbies.all(func(l: Dictionary) -> bool: return l.get("status", "") == "done"):
			over = int(r.round)
	return "Stage 1 · After Round %d Of 4" % over if over > 0 else "Stage 1 · Round 1 Of 4"


# ----------------------------------------------------------------- stage 1

func _table(page: Dictionary) -> void:
	const X := 48.0
	const W := 1190.0
	const ROW := 66.0
	# [title, left edge, width] of each number column.
	var cols := [["Rd 1", 588, 72], ["Rd 2", 660, 72], ["Rd 3", 732, 72], ["Rd 4 ×2", 804, 104], ["Wins", 908, 76], ["Cores", 984, 76], ["Points", 1060, 110]]
	small(X + 78, 166, 56, "Move", 18, DarkRelay.TEXT_2, CENTER)
	small(X + 152, 166, 300, "Team")
	for c in cols:
		small(X + c[1], 166, c[2], c[0], 18, DarkRelay.TEXT_2, CENTER)
	var rows := EventFeed.table(page, feed.last_done)
	for i in rows.size():
		var r: Dictionary = rows[i]
		var y := 186.0 + i * ROW + (i / 4) * 10.0
		var mid := y + 32.0
		draw_rect(Rect2(X, y, W, 64), HOT if r.hot else DarkRelay.INSET if i % 2 == 0 else ROW_2)
		draw_rect(Rect2(X, y, 8, ROW if i % 4 < 3 else 64.0), zone_color(i + 1))
		head(X + 28, mid, 48, str(r.place), 28)
		move_mark(X + 78, mid, 56, r.move)
		small(X + 152, mid, 420, r.name, 25, DarkRelay.TRUE_TEXT)
		var values: Array = r.rounds.map(func(v) -> String: return "–" if v == null else str(int(v))) + [str(r.wins), str(r.cores)]
		for j in values.size():
			small(X + cols[j][1], mid, cols[j][2], values[j], 22, DarkRelay.TRUE_TEXT, CENTER, 500)
		head(X + 1060, mid, 110, str(r.points), 32, DarkRelay.GOLD if r.hot else DarkRelay.TRUE_TEXT, CENTER)
	var x := X
	for i in ZONES.size():
		draw_rect(Rect2(x, 1017, 16, 16), zone_color(1 + i * 4))
		var words := "%s %s" % ZONES[i]
		small(x + 26, 1025, 300, words, 18, DarkRelay.TRUE_TEXT)
		x += 58.0 + DarkRelay.ui_font(600).get_string_size(words, LEFT, -1, 18).x
	var tight := _casters()
	var y2 := _just_finished(EventFeed.just_finished(page, feed.last_done), 500.0 if tight else 146.0, tight)
	_up_next(EventFeed.up_next(page), y2, tight)


## The frames of the cameras OBS lays over the top right, if there are any.
func _casters() -> bool:
	var cams := ObsLink.cameras(get_tree(), ObsLink.STANDINGS)
	for cam: Dictionary in cams:
		ObsLooks.draw_frame(self, cam.box, cam.name)
	return not cams.is_empty()


## Draws from `y` down and returns where the next box goes. `tight` leaves out
## the bonus points, for room under the cameras.
func _just_finished(just: Dictionary, y: float, tight: bool) -> float:
	if just.is_empty():
		return y
	var row := 59.0 if tight else 89.0
	var h: float = 73.0 + just.rows.size() * row if tight else 78.0 + just.rows.size() * row
	panel(Rect2(1286, y, 586, h), DarkRelay.INSET)
	head(1312, y + 38, 300, "Just Finished", 28)
	small(1612, y + 38, 234, just.title, 18, DarkRelay.TEXT_2, RIGHT)
	for i in just.rows.size():
		var r: Dictionary = just.rows[i]
		var top: float = y + 66 + i * row
		var mid := top + row / 2.0
		draw_line(Vector2(1312, top), Vector2(1846, top), DarkRelay.HULL_EDGE, 1.0)
		head(1312, mid, 60, EventFeed.ordinal(r.place), 26, DarkRelay.GOLD if i == 0 else DarkRelay.TEXT_2)
		small(1382, mid if tight else top + 31, 350, r.name, 23, DarkRelay.TRUE_TEXT)
		if not tight:
			small(1382, top + 60, 370, "%d Bonus From Cores And The Reactor" % r.bonus if r.bonus > 0 else "No Bonus")
		head(1746, mid, 100, "+%d" % r.points, 34, DarkRelay.TRUE_TEXT, RIGHT)
	return y + h + (24.0 if tight else 28.0)


func _up_next(next: Dictionary, y: float, tight: bool) -> void:
	if next.is_empty():
		return
	var row := 49.0 if tight else 67.0
	panel(Rect2(1286, y, 586, 82 + next.rows.size() * row), DarkRelay.INSET)
	head(1312, y + 40, 340, next.title, 28)
	if next.doubled:
		draw_rect(Rect2(1690, y + 24, 156, 32), DarkRelay.GOLD)
		small(1698, y + 40, 140, "Points Doubled", 18, DarkRelay.VOID, CENTER, 700)
	for i in next.rows.size():
		var top: float = y + 70 + i * row
		var mid := top + row / 2.0
		draw_line(Vector2(1312, top), Vector2(1846, top), DarkRelay.HULL_EDGE, 1.0)
		head(1312, mid, 30, next.rows[i][0], 24, DarkRelay.UI_LINE)
		small(1346, mid, 500, next.rows[i][1] if next.rows[i][1] != "" else "Teams To Come", 20, DarkRelay.TRUE_TEXT)


# ----------------------------------------------------------------- stage 2

func _bracket(page: Dictionary) -> void:
	var bracket: Dictionary = page.bracket
	var tight := _casters()
	var places := PLACES.merged(ASIDE, true) if tight else PLACES
	head(48, 164, 500, "Upper Bracket", 28, DarkRelay.UI_LINE)
	head(48, 594, 500, "Lower Bracket", 28, DarkRelay.GOLD)
	for pass_lit in [false, true]:
		for l in LINKS:
			var lit: bool = l[0] in ["US1", "US2", "UF"] and bracket.get(l[0], {}).get("done", false)
			if lit == pass_lit:
				_link(places[l[0]], places[l[1]], DarkRelay.GOLD if lit else LINK, 372.0 if tight and l[0] == "UF" else 28.0)
	# Either Lower Round 1 winner can land in either Lower Round 2 match.
	for id in ["LR1a", "LR1b"]:
		_link(PLACES[id], PLACES["LR2" + id.right(1)], LINK)
	var next := []
	for id in EventFeed.MATCHES:
		var m: Dictionary = bracket.get(id, {})
		var who := EventFeed.sides(page, id)
		_card(id, places[id], m, who, EventFeed.winner(page, m))
		if not m.get("done", false) and not "" in who:
			next.append([who[0], who[1], EventFeed.MATCHES[id], int(m.get("series", 3))])
	var top := EventFeed.winner(page, bracket.get("UF", {}))
	if top != "" and not bracket.get("GF", {}).get("done", false):
		small(1540, places.GF.y + 148, 332, "%s start 1 to 0 up" % top, 18, DarkRelay.TEXT_2, LEFT, 500)
		small(1540, places.GF.y + 173, 332, "for winning the upper bracket.", 18, DarkRelay.TEXT_2, LEFT, 500)
	if next.is_empty():
		return
	panel(Rect2(48, 978, 1824, 66), DarkRelay.INSET)
	head(74, 1011, 80, "Next", 26, DarkRelay.UI_LINE)
	var x := 160.0
	var font := DarkRelay.ui_font(600)
	for n in next:
		var who := "%s vs %s" % [n[0], n[1]]
		var what := "%s · Best Of %d" % [n[2], n[3]]
		var w := font.get_string_size(who, LEFT, -1, 22).x
		var w2 := font.get_string_size(what, LEFT, -1, 20).x
		if x + w + w2 + 40.0 > 1850.0:
			break
		if x > 160.0:
			draw_line(Vector2(x - 28, 996), Vector2(x - 28, 1026), DarkRelay.HULL_EDGE, 1.0)
		small(x, 1011, w + 4, who, 22, DarkRelay.TRUE_TEXT)
		small(x + w + 28, 1011, w2 + 4, what, 20)
		x += w + w2 + 84.0


## `turn`: how far before `to` the line goes up or down.
func _link(from: Vector2, to: Vector2, col: Color, turn := 28.0) -> void:
	var a := from + Vector2(CARD.x, CARD.y / 2.0)
	var b := to + Vector2(0, CARD.y / 2.0)
	draw_polyline(PackedVector2Array([a, Vector2(b.x - turn, a.y), Vector2(b.x - turn, b.y), b]), col, 3.0)


func _card(id: String, at: Vector2, m: Dictionary, sides: Array, winner: String) -> void:
	var done: bool = m.get("done", false)
	var just := done and id == feed.last_done
	var ready_now: bool = not done and not "" in sides
	var playing: bool = m.get("status", "") == "live"
	var tag := "Just Finished" if just else "Final" if done else ("Game %d" % int(m.get("game", 1)) if playing else "Next") if ready_now else ""
	var edge := DarkRelay.GOLD if just else DarkRelay.UI_LINE if ready_now else DarkRelay.HULL_EDGE
	draw_rect(Rect2(at, CARD), DarkRelay.VOID)
	var title: String = EventFeed.MATCHES[id]
	if id == "GF" and tag != "Just Finished":
		title += " · Best Of 5"
	small(at.x + 16, at.y + 17, 200 if tag != "" else 300, title)
	small(at.x + 176, at.y + 17, 140, tag, 18, edge if just or ready_now else DarkRelay.TEXT_2, RIGHT)
	for i in 2:
		var who: String = sides[i]
		var won = m.get(["sa", "sb"][i])
		var wins := int(won) if won != null else 0
		if id == "GF" and i == 0 and won == null:
			# The upper bracket's winner starts a game up.
			wins = 1
		var ahead := done and who == winner
		var y := at.y + 33 + i * 44.5
		draw_rect(Rect2(at.x, y, CARD.x, 44.5), HOT if ahead and just else DarkRelay.INSET)
		draw_line(Vector2(at.x, y), Vector2(at.x + CARD.x, y), DarkRelay.HULL_EDGE, 1.0)
		small(at.x + 16, y + 22, 262, who if who != "" else EventFeed.SLOTS[id][i], 21,
			DarkRelay.TRUE_TEXT if who != "" and (ahead or not done) else DarkRelay.TEXT_2, LEFT, 700 if ahead else 500)
		if who != "" and (done or playing or wins > 0):
			head(at.x + 276, y + 22, 40, str(wins), 25, DarkRelay.GOLD if ahead else DarkRelay.TEXT_2, RIGHT)
	draw_rect(Rect2(at, CARD), edge, false, 2.0 if just or ready_now else 1.0)
