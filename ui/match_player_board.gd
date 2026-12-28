class_name MatchPlayerBoard
extends BroadcastCanvas
## Player Of The Match, full screen: the match's MVP (MatchStats.score_rows)
## over the Voyager's splash art. ui/broadcast_graphics.gd shows it once the
## match has a result.

const LEFT := HORIZONTAL_ALIGNMENT_LEFT

var row := {}
var player := ""
var team_name := ""
var title := ""
var under := ""
## The best thing about their match, in words.
var line := ""
var art: Texture2D
var _shade := GradientTexture2D.new()


func _ready() -> void:
	size = DESIGN
	var g := Gradient.new()
	g.colors = [DarkRelay.VOID, DarkRelay.VOID, Color(DarkRelay.VOID, 0.0)]
	g.offsets = [0.0, 0.36, 0.6]
	_shade.gradient = g


func _draw() -> void:
	# Past its edges too, for a window of another shape.
	draw_rect(Rect2(-DESIGN, DESIGN * 3.0), DarkRelay.VOID)
	if row.is_empty():
		return
	if art != null:
		# As wide as the screen, moved right so the Voyager clears the words.
		var shown := 1.0 - 380.0 / DESIGN.x
		draw_texture_rect_region(art, Rect2(380, 0, DESIGN.x * shown, DESIGN.y), Rect2(0, 0, art.get_width() * shown, art.get_height()))
	draw_texture_rect(_shade, Rect2(Vector2.ZERO, DESIGN), false)
	lockup(80, 98, title, under)
	head(80, 298, 860, "Player Of The Match", 36, DarkRelay.GOLD)
	head(80, 400, 860, player, 124)
	var who := str(row.get("name", ""))
	head(80, 502, 860, "%s · %s" % [team_name, who] if who != player else team_name, 36, team_text(int(row.team)))
	var damage: Array = row.get("damage_to_champions", [0, 0, 0])
	var cells := [["%d/%d/%d" % [row.kills, row.deaths, row.assists], "K/D/A"], [BroadcastStats.percent(row.get("part", 0.0)), "Kill Participation"],
		[Scoreboard.fmt_gold(int(damage[0] + damage[1] + damage[2])), "Damage"], [Scoreboard.fmt_gold(int(row.get("gold_earned", 0))), "Gold Earned"]]
	for i in cells.size():
		var x := 80.0 + i * 222.0
		draw_line(Vector2(x, 651), Vector2(x + 194, 651), Game.team_color(int(row.team)), 3.0)
		head(x, 704, 194, cells[i][0], 62)
		small(x, 758, 194, cells[i][1], 21)
	small(80, 896, 860, line, 26, DarkRelay.TRUE_TEXT)
