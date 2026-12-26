class_name HowItWorksBoard
extends BroadcastCanvas
## A full-screen graphic that explains one of the game's own mechanics to
## viewers: buying back a fallen tower, Team Ordnance, the team gold pool or how
## The Delta is won. Every price and time is read from the game's rules files,
## so a balance change changes it here too. ui/how_it_works.gd shows it.

const LEFT := HORIZONTAL_ALIGNMENT_LEFT
const RIGHT := HORIZONTAL_ALIGNMENT_RIGHT
const CENTER := HORIZONTAL_ALIGNMENT_CENTER
const BODY := Color("D5DBE8")
const EDGE := 72.0
const WIDE := DESIGN.x - EDGE * 2.0
const RAIL_STRIKE := preload("res://art/broadcast/rail_strike.png")
const DELTA_MAP := preload("res://art/minimap/delta.png")
const RULES: TeamRules = preload("res://data/team_rules.tres")
const DELTA: ModeRules = preload("res://data/modes/delta.tres")

var topic := ""
## What stands in the top corners.
var title := "The Relay"
var sides: Array = []
## Each team's shared gold during a match, or [] outside one.
var pools: Array = []


func _ready() -> void:
	size = DESIGN


func _draw() -> void:
	# Past its edges too, for a window of another shape.
	draw_rect(Rect2(-DESIGN, DESIGN * 3.0), DarkRelay.VOID)
	draw_rect(Rect2(0, 0, DESIGN.x, 116), DarkRelay.INSET)
	draw_line(Vector2(0, 116), Vector2(DESIGN.x, 116), DarkRelay.HULL_EDGE, 1.0)
	lockup(48, 58, title, "How It Works")
	small(900, 58, 972, " vs ".join(sides), 24, DarkRelay.TEXT_2, RIGHT)
	match topic:
		"tower":
			_tower()
		"ordnance":
			_ordnance()
		"pool":
			_pool()
		"delta":
			_delta()


func _title(words: String, line: String) -> void:
	head(EDGE, 194, WIDE, words, 68)
	small(EDGE, 266, WIDE, line, 30, DarkRelay.TEXT_2, LEFT, 400)


## `tex` as large as it fits in `box`, keeping its shape.
func _picture(tex: Texture2D, box: Rect2) -> void:
	var s := tex.get_size() * minf(box.size.x / tex.get_width(), box.size.y / tex.get_height())
	draw_texture_rect(tex, Rect2(box.get_center() - s / 2.0, s), false)


func _model(what: String, box: Rect2, color := DarkRelay.SIGNAL) -> void:
	_picture(ModelPicture.of(self, what, color), box)


func _arrow(at: Vector2) -> void:
	draw_line(at + Vector2(-22, 0), at + Vector2(18, 0), DarkRelay.GOLD, 6.0)
	draw_polyline(PackedVector2Array([at + Vector2(3, -16), at + Vector2(19, 0), at + Vector2(3, 16)]), DarkRelay.GOLD, 6.0, true)


# ------------------------------------------------------- buying back a tower

func _tower() -> void:
	_title("Buy Back A Fallen Tower", "Each time the same ruin is bought, it costs more and comes back stronger. Strength is its health and damage next to a new tower's.")
	draw_rect(Rect2(EDGE, 322, WIDE, 556), DarkRelay.INSET)
	var steps := [["A Tower Falls", "It leaves a ruin that any team can buy."],
		["Stand There %s" % seconds(RULES.recapture_channel).capitalize(), "The team's shared gold pays first. Any damage stops it."],
		["It Fights For You", "The tower comes back on the buyer's side, even deep in enemy ground."]]
	const W := 460.0
	for i in 3:
		var x := EDGE + 40.0 + i * (W + 148.0)
		var box := Rect2(x, 346, W, 330)
		match i:
			0:
				_model("ruin", box)
			1:
				head(x, 500, W, str(RULES.flip_costs[0]), 130, DarkRelay.GOLD, CENTER)
				head(x, 600, W, "Gold", 40, DarkRelay.GOLD, CENTER)
			2:
				_model("tower", box, Game.team_color(0))
		head(x, 716, W, steps[i][0], 36, DarkRelay.TRUE_TEXT, CENTER)
		para(x, 752, W, steps[i][1], 26, BODY, CENTER)
		if i > 0:
			_arrow(Vector2(x - 74.0, 540))
	var names := ["First Time", "Second", "Third"]
	var col := (WIDE - 96.0) / 3.0
	for i in 3:
		var x := EDGE + i * (col + 48.0)
		draw_rect(Rect2(x, 912, col, 4), DarkRelay.GOLD)
		small(x, 946, 220, names[i], 24)
		head(x, 990, 220, str(RULES.flip_costs[i]), 46, DarkRelay.GOLD)
		small(x + 234, 954, col - 234, "%s strength" % BroadcastStats.percent(RULES.flip_strengths[i]), 24, DarkRelay.TRUE_TEXT)
		draw_rect(Rect2(x + 234, 984, col - 234, 14), DarkRelay.INSET)
		draw_rect(Rect2(x + 234, 984, (col - 234) * RULES.flip_strengths[i], 14), Game.team_color(0))


# ------------------------------------------------------------ team ordnance

func _ordnance() -> void:
	_title("Team Ordnance", "Four strikes a team can call from orbit, each once per match. The team's shared gold pays first.")
	var buffs := TeamSystems.load_buffs()
	var w := (WIDE - 24.0 * (buffs.size() - 1)) / buffs.size()
	for i in buffs.size():
		var b: TeamBuffData = buffs[i]
		var x := EDGE + i * (w + 24.0)
		draw_rect(Rect2(x, 322, w, 496), DarkRelay.INSET)
		var box := Rect2(x + 28, 346, w - 56, 264)
		if b.id == "rail_strike":
			_picture(RAIL_STRIKE, box)
		else:
			_model(b.id, box, Game.team_color(0))
		head(x + 28, 644, w - 146, b.display_name, 32)
		head(x + w - 118, 644, 90, str(b.cost), 32, DarkRelay.GOLD, RIGHT)
		para(x + 28, 676, w - 56, ordnance_line(b), 25, BODY)
	var jammer := Jammer.RULES
	draw_rect(Rect2(EDGE, 852, WIDE, 4), DarkRelay.GOLD)
	_model("jammer", Rect2(EDGE - 8, 874, 110, 160), Game.team_color(1))
	head(EDGE + 124, 930, 1140, "Unlock It: Capture The Enemy Jammer", 36)
	small(EDGE + 124, 976, 1140, "From %s, hold the ring around it for %d seconds. More teammates make it faster." % [BroadcastStats.clock(jammer.active_at), int(jammer.capture_seconds[0])],
		26, BODY, LEFT, 400)
	head(1428, 930, 420, "Or Wait For %s" % BroadcastStats.clock(jammer.fallback_unlock), 36)
	small(1428, 976, 420, "Then both teams have it.", 26, BODY, LEFT, 400)


## What calldown `b` does, in one sentence for a viewer.
static func ordnance_line(b: TeamBuffData) -> String:
	match b.id:
		"recon_satellite":
			return "Scans the whole map. Every enemy Voyager it finds stays revealed for %s." % seconds(b.reveal_seconds)
		"supply_pod":
			return "Lands near you. Each ally can take a shield, a heal and extra speed from it."
		"rail_strike":
			return "Hits a marked circle after %s, then slows enemies there." % seconds(b.warning)
		"siege_walker":
			return "Drops a heavy siege machine into the lane you pick."
	return b.description


# ------------------------------------------------------------ team gold pool

func _pool() -> void:
	_title("The Team Gold Pool", "Shared money that every teammate can spend.")
	small(EDGE, 406, 240, "A Player Earns", 26)
	head(EDGE, 490, 240, "100", 120)
	small(EDGE + 300, 406, 330, "Their Team Also Gets", 26)
	head(EDGE + 300, 490, 330, "+%d" % roundi(RULES.pool_bonus * 100.0), 120, DarkRelay.GOLD)
	para(EDGE, 582, 620, "The player keeps all of their own gold. The extra %s goes into a pool the whole team can spend." % BroadcastStats.percent(RULES.pool_bonus), 30, BODY)
	if not pools.is_empty():
		draw_rect(Rect2(EDGE, 740, 620, 4), DarkRelay.GOLD)
		small(EDGE, 780, 620, "In The Pool Right Now", 24)
		var w := 620.0 / pools.size()
		for t in pools.size():
			head(EDGE + t * w, 834, w - 16, thousands(pools[t]), 56, team_text(t))
			small(EDGE + t * w, 880, w - 16, sides[t] if t < sides.size() else Game.side_name(t), 24, DarkRelay.TRUE_TEXT)
	# The Delta has no Ordnance and no Salvage drones.
	var delta := Game.team_count == 3
	var costs: Array = TeamSystems.load_buffs().map(func(b: TeamBuffData) -> int: return b.cost)
	var rows := [["tower", "Fallen Towers", "Buy one back for your side.", "From %d" % RULES.flip_costs[0]]]
	if delta:
		rows.append(["drone", "Items", "From %s on." % BroadcastStats.clock(DELTA.pool_unlock_seconds), "Any Price"])
	else:
		rows.append(["siege_walker", "Team Ordnance", "Four strikes from orbit, once each.", "%d To %d" % [costs.min(), costs.max()]])
		rows.append(["drone", "Items", "After taking %d Salvage drone packs, or for everyone at %s." % [RULES.packs_to_unlock, BroadcastStats.clock(RULES.unlock_fallback)], "Any Price"])
	for i in rows.size():
		var box := Rect2(784, 322 + i * 236, 1064, 216)
		draw_rect(box, DarkRelay.INSET)
		_model(rows[i][0], Rect2(box.position + Vector2(24, 14), Vector2(170, 188)), Game.team_color(0) if i < 2 else DarkRelay.SIGNAL)
		head(box.position.x + 222, box.position.y + 82, 540, rows[i][1], 34)
		para(box.position.x + 222, box.position.y + 108, 560, rows[i][2], 25, BODY)
		head(box.end.x - 262, box.get_center().y, 230, rows[i][3], 38, DarkRelay.GOLD, RIGHT)


# --------------------------------------------------------------- The Delta

func _delta() -> void:
	_title("Three Teams, One Winner", "The Delta: three teams of three. The last team with a Core wins.")
	draw_texture_rect(DELTA_MAP, Rect2(EDGE, 312, 732, 732), false)
	var r := DELTA.reactor
	var steps := [["Break A Core", "Its two Core towers have to fall first."],
		["That Team Is Out", "No more respawns, minions or towers. Each player on the team that did it gets %d gold." % DELTA.elimination_gold],
		["The Other Two Fight On", "Every wave is super minions, and buildings take %s more damage." % BroadcastStats.percent(DELTA.final_duel_structure_damage_mult - 1.0)]]
	const X := 876.0
	const W := DESIGN.x - X - EDGE
	for i in 3:
		var y := 330.0 + i * 160.0
		draw_line(Vector2(X, y), Vector2(X + W, y), DarkRelay.HULL_EDGE, 3.0)
		head(X, y + 60, 60, str(i + 1), 64, DarkRelay.GOLD)
		head(X + 84, y + 44, W - 84, steps[i][0], 36)
		para(X + 84, y + 70, W - 84, steps[i][1], 26, BODY)
	draw_rect(Rect2(X, 832, W, 200), DarkRelay.INSET)
	head(X + 28, 872, W - 56, "The %s" % r.display_name, 34, DarkRelay.GOLD)
	para(X + 28, 902, W - 56, "Opens in the center at %s. Hold it alone for %s for gold, stronger waves and %s more damage to buildings." % [
		BroadcastStats.clock(r.open_seconds), seconds(r.capture_seconds), BroadcastStats.percent(r.structure_damage_bonus)], 26, BODY)


## "4 seconds" or "2.5 seconds".
static func seconds(s: float) -> String:
	return "%s seconds" % (str(int(s)) if is_equal_approx(s, roundf(s)) else "%.1f" % s)


static func thousands(n: int) -> String:
	return "%d,%03d" % [n / 1000, n % 1000] if n >= 1000 else str(n)
