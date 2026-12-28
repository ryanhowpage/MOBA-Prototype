class_name StandsPanel
extends BroadcastCanvas
## As It Stands: down the left side of a Stage 1 match of a tournament, the
## table as it would be if the match ended now (EventFeed.as_it_stands).

const SIZE := Vector2(470, 662)
const RIGHT := HORIZONTAL_ALIGNMENT_RIGHT

## EventFeed.as_it_stands' answer.
var table := {}


func _draw() -> void:
	if table.is_empty():
		return
	panel(Rect2(Vector2.ZERO, SIZE))
	head(18, 34, 220, "As It Stands", 28, DarkRelay.GOLD)
	small(238, 34, 214, "Stage 1 · Round %d" % table.round, 18, DarkRelay.TEXT_2, RIGHT)
	for i in table.rows.size():
		var r: Dictionary = table.rows[i]
		var y: float = 62.0 + i * 42.0 + (i / 4) * 6.0
		var ours: bool = r.side >= 0
		draw_rect(Rect2(18, y, 434, 40), HOT if ours else DarkRelay.INSET)
		draw_rect(Rect2(18, y, 6, 40), zone_color(i + 1))
		head(26, y + 20, 48, str(r.place), 22, DarkRelay.TRUE_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
		small(78, y + 20, 246, r.name, 20, team_text(r.side) if ours else DarkRelay.TRUE_TEXT, HORIZONTAL_ALIGNMENT_LEFT, 700 if ours else 500)
		move_mark(330, y + 20, 52, r.move, 18)
		head(382, y + 20, 56, str(r.points), 24, DarkRelay.TRUE_TEXT, RIGHT)
	small(18, 599, 434, "If this match ended now", 18, DarkRelay.TRUE_TEXT)
	var x := 18.0
	for i in ZONES.size():
		draw_rect(Rect2(x, 625, 14, 14), zone_color(1 + i * 4))
		var word: String = ZONES[i][1].trim_suffix(" Bracket")
		small(x + 22, 632, 90, word)
		x += 95.0
