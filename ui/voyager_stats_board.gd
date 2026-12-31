class_name VoyagerStatsBoard
extends BroadcastCanvas
## Voyager Stats, full screen: what the teams of a tournament picked and banned
## so far and how those Voyagers did, over every scored game
## (EventFeed.voyagers). ui/how_it_works.gd shows it.

const LEFT := HORIZONTAL_ALIGNMENT_LEFT
const RIGHT := HORIZONTAL_ALIGNMENT_RIGHT
const CENTER := HORIZONTAL_ALIGNMENT_CENTER
const ROWS := 10
const X := 48.0
const W := 1270.0
const ROW := 82.0
## [title, left edge, width] of each number column.
const COLUMNS := [["Picked", 660, 90], ["Banned", 750, 90], ["Win Rate", 840, 160], ["Average K/D/A", 1000, 160], ["Damage", 1160, 100]]

var feed: EventFeed
## {display name: ChampionData}
var _known := {}


func _ready() -> void:
	size = DESIGN


func _draw() -> void:
	# Past its edges too, for a window of another shape.
	draw_rect(Rect2(-DESIGN, DESIGN * 3.0), DarkRelay.VOID)
	draw_rect(Rect2(0, 0, DESIGN.x, 116), DarkRelay.INSET)
	draw_line(Vector2(0, 116), Vector2(DESIGN.x, 116), DarkRelay.HULL_EDGE, 1.0)
	var games := int(feed.voyagers.get("games", 0)) if feed != null else 0
	lockup(48, 58, str(feed.data.get("name", "The Relay")) if feed != null else "The Relay", "Voyager Stats")
	head(1100, 58, 772, "1 Game Played" if games == 1 else "%d Games Played" % games, 34, DarkRelay.TRUE_TEXT, RIGHT)
	if games == 0:
		small(0, 540, DESIGN.x, "The numbers come up after the first game", 30, DarkRelay.TEXT_2, CENTER)
		return
	if _known.is_empty():
		for d: ChampionData in ChampionSelect.find_champions():
			_known[d.display_name] = d
	var rows := EventFeed.voyager_table(feed.voyagers)
	_table(rows)
	_side(rows, games)


func _portrait(voyager: String, r: Rect2) -> void:
	draw_rect(r, DarkRelay.INSET)
	if _known.has(voyager):
		draw_texture_rect(AbilityIcons.face(_known[voyager]), r, false)


func _table(rows: Array) -> void:
	small(X + 160, 166, 240, "Voyager")
	small(X + 400, 166, 250, "Picked Or Banned")
	for c in COLUMNS:
		small(X + c[1], 166, c[2], c[0], 18, DarkRelay.TEXT_2, CENTER)
	for i in mini(rows.size(), ROWS):
		var r: Dictionary = rows[i]
		var y := 190.0 + i * ROW
		var mid := y + 39.0
		draw_rect(Rect2(X, y, W, 78), DarkRelay.INSET if i % 2 == 0 else ROW_2)
		head(X + 12, mid, 50, str(i + 1), 28, DarkRelay.TEXT_2, CENTER)
		_portrait(r.name, Rect2(X + 74, y + 7, 64, 64))
		small(X + 160, mid, 230, r.name, 27, DarkRelay.TRUE_TEXT)
		head(X + 400, mid, 84, BroadcastStats.percent(r.seen), 32, DarkRelay.GOLD)
		draw_rect(Rect2(X + 490, mid - 8, 150, 16), DarkRelay.VOID)
		draw_rect(Rect2(X + 490, mid - 8, 150 * r.picked, 16), DarkRelay.SIGNAL)
		draw_rect(Rect2(X + 490 + 150 * r.picked, mid - 8, 150 * r.banned, 16), DarkRelay.BAD)
		var values := [BroadcastStats.percent(r.picked), BroadcastStats.percent(r.banned), "–", "–", "–"]
		if r.picks > 0:
			values = values.slice(0, 2) + ["%s   %d-%d" % [BroadcastStats.percent(r.won), r.wins, r.picks - r.wins],
				"%.1f / %.1f / %.1f" % r.kda, Scoreboard.fmt_gold(r.damage)]
		for j in values.size():
			small(X + COLUMNS[j][1], mid, COLUMNS[j][2], values[j], 23, DarkRelay.TRUE_TEXT, CENTER)
	var x := X
	for key in [["Picked", DarkRelay.SIGNAL], ["Banned", DarkRelay.BAD]]:
		draw_rect(Rect2(x, 1031, 16, 16), key[1])
		small(x + 26, 1039, 110, key[0], 18, DarkRelay.TRUE_TEXT)
		x += 130.0
	small(X + 300, 1039, W - 300, "Picked and banned: share of all games. Win rate with wins and losses. K/D/A and damage to Voyagers are per game", 18, DarkRelay.TEXT_2, RIGHT)


## The best of those played often enough, and how much of the roster was used.
func _side(rows: Array, games: int) -> void:
	const AT := 1366.0
	const WIDE := 506.0
	var least := EventFeed.enough_games(games)
	var often := rows.filter(func(r: Dictionary) -> bool: return r.picks >= least)
	var y := 146.0
	for board in [["Best Win Rate", func(r: Dictionary) -> float: return r.won, func(r: Dictionary) -> String: return BroadcastStats.percent(r.won)],
			["Most Damage", func(r: Dictionary) -> float: return r.damage, func(r: Dictionary) -> String: return Scoreboard.fmt_gold(r.damage)]]:
		var best := often.duplicate()
		var value: Callable = board[1]
		best.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return a.picks > b.picks if is_equal_approx(value.call(a), value.call(b)) else value.call(a) > value.call(b))
		panel(Rect2(AT, y, WIDE, 330), DarkRelay.INSET)
		head(AT + 26, y + 38, 260, board[0], 28)
		small(AT + 286, y + 38, WIDE - 312, "Picked %d+ Times" % least, 18, DarkRelay.TEXT_2, RIGHT)
		if best.is_empty():
			small(AT + 26, y + 180, WIDE - 52, "Nobody Yet", 22, DarkRelay.TEXT_2, CENTER)
		for i in mini(best.size(), 3):
			var mid := y + 110.0 + i * 82.0
			_portrait(best[i].name, Rect2(AT + 26, mid - 32, 64, 64))
			small(AT + 110, mid, 240, best[i].name, 26, DarkRelay.TRUE_TEXT)
			head(AT + 350, mid, WIDE - 376, board[2].call(best[i]), 38, DarkRelay.GOLD if i == 0 else DarkRelay.TRUE_TEXT, RIGHT)
		y += 350.0
	panel(Rect2(AT, y, WIDE, 164), DarkRelay.INSET)
	var used := rows.filter(func(r: Dictionary) -> bool: return r.picks > 0).size()
	head(AT + 26, y + 64, 200, str(used), 76, DarkRelay.GOLD)
	small(AT + 170, y + 50, WIDE - 196, "Voyagers Picked", 26, DarkRelay.TRUE_TEXT)
	small(AT + 170, y + 86, WIDE - 196, "Out Of %d" % maxi(_known.size(), used), 22)
	draw_rect(Rect2(AT + 26, y + 124, WIDE - 52, 12), DarkRelay.VOID)
	draw_rect(Rect2(AT + 26, y + 124, (WIDE - 52) * used / maxi(_known.size(), used), 12), DarkRelay.GOLD)
