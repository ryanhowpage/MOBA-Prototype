class_name GoldSources
extends RefCounted
## Shows where gold came from (MatchStats.gold_by_source): the results screen's
## Gold tab and the card that opens on a player's gold (ui/post_game_screen.gd).
## The 22 sources fall into six groups, always in this order and color. Drawn
## in the results screen's design units.

## Group name, color, its sources. The colors stay apart for colorblind
## viewers in this order (checked against the panel's dark background).
const GROUPS := [
	["Minions", Color("C08A12"), ["minion"]],
	["Towers", Color("8069E0"), ["structure", "ruin"]],
	["Jungle", Color("17A08A"), ["camp"]],
	["Fights", Color("E0662B"), ["kill", "bounty", "assist"]],
	["Objectives", Color("C95BB5"), ["drone", "hauler", "jammer", "leviathan", "siege_walker", "reactor", "elimination"]],
	["Income", Color("7D8AA5"), ["passive", "item", "ability", "ward", "pet", "bond", "reactor_page", "other"]],
]
## What the card calls each source.
const NAMES := {
	"minion": "Minions", "structure": "Towers and gates", "ruin": "Recaptured towers", "camp": "Jungle camps",
	"kill": "Voyager kills", "bounty": "Bounties", "assist": "Assists", "drone": "Salvage drones",
	"hauler": "Salvage Hauler", "jammer": "Jammers", "leviathan": "Relay Leviathan", "siege_walker": "Siege Walkers",
	"reactor": "The Reactor", "elimination": "Teams knocked out", "passive": "Passive income", "item": "Items",
	"ability": "Own passive", "ward": "Wards", "pet": "Pets", "bond": "Bonds", "reactor_page": "Reactor Modules", "other": "Other",
}
## The Gold tab's columns: the total, the bar, then one per group.
const GOLD_X := 232.0
const GOLD_W := 68.0
const BAR_X := 322.0
const BAR_W := 312.0
const GROUPS_X := 648.0
const GROUP_W := 96.0
const CARD_W := 372.0
const CARD_ROW := 22.0
const CARD_HEAD := 72.0


## True if any of these result rows says where its gold came from (matches
## from an older server don't).
static func known(rows: Array) -> bool:
	return rows.any(func(r: Dictionary) -> bool: return not r.get("gold_by_source", {}).is_empty())


## Gold per group (GROUPS order) in `sources`.
static func totals(sources: Dictionary) -> Array:
	sources = MatchStats.known_gold(sources)
	return GROUPS.map(func(g: Array) -> float:
		return MatchStats._sum(g[2].map(func(key: String) -> float: return float(sources.get(key, 0)))))


## The sources of one row that paid something: [name, gold, color], by group,
## the biggest first in each.
static func lines(sources: Dictionary) -> Array:
	sources = MatchStats.known_gold(sources)
	var out := []
	for g in GROUPS:
		var paid: Array = g[2].filter(func(key: String) -> bool: return float(sources.get(key, 0)) > 0.0)
		paid.sort_custom(func(a: String, b: String) -> bool: return sources[a] > sources[b])
		for key in paid:
			out.append([NAMES[key], float(sources[key]), g[1]])
	return out


## Group totals as one bar, `rect` wide in all, with a gap between the parts.
static func draw_bar(on: CanvasItem, rect: Rect2, groups: Array) -> void:
	var all := MatchStats._sum(groups)
	if all <= 0.0:
		return
	var x := rect.position.x
	for i in groups.size():
		var w: float = rect.size.x * groups[i] / all
		if w >= 0.5:
			on.draw_rect(Rect2(x, rect.position.y, maxf(1.0, w - 2.0), rect.size.y), GROUPS[i][1])
		x += w


## The Gold tab: every Voyager's gold as a bar and by group, from `y` down.
static func draw_table(screen: PostGameScreen, font: Font, y: float) -> void:
	var caps := DarkRelay.ui_font(700)
	var right := HORIZONTAL_ALIGNMENT_RIGHT
	var per_row := {}
	var most_gold := 0.0
	for r in screen.rows:
		per_row[r.id] = totals(r.get("gold_by_source", {}))
		most_gold = maxf(most_gold, r.gold_earned)
	screen._text(caps, Vector2(20, y + 19), "Voyager", DarkRelay.FS_MICRO, DarkRelay.TEXT_3)
	screen._text(caps, Vector2(GOLD_X, y + 19), "Gold", DarkRelay.FS_MICRO, DarkRelay.TEXT_3, right, GOLD_W)
	screen._text(caps, Vector2(BAR_X, y + 19), "Where It Came From", DarkRelay.FS_MICRO, DarkRelay.TEXT_3)
	# The group's most gold, or -1 when players share it (team rewards).
	var best := []
	for i in GROUPS.size():
		var end := GROUPS_X + (i + 1) * GROUP_W
		var w := PostGameScreen._text_w(caps, GROUPS[i][0], DarkRelay.FS_MICRO)
		screen.draw_rect(Rect2(end - w - 15, y + 10, 9, 9), GROUPS[i][1])
		screen._text(caps, Vector2(end - w, y + 19), GROUPS[i][0], DarkRelay.FS_MICRO, DarkRelay.TEXT_2)
		var values := per_row.values().map(func(v: Array) -> float: return v[i])
		best.append(values.max() if values.count(values.max()) == 1 else -1.0)
	y += PostGameScreen.HEAD_H
	for t in screen._team_ids():
		var team_rows := screen.rows.filter(func(r: Dictionary) -> bool: return int(r.team) == t)
		var top := y
		var gold := 0.0
		var team := GROUPS.map(func(_g: Array) -> float: return 0.0)
		for r in team_rows:
			gold += r.gold_earned
			for i in team.size():
				team[i] += per_row[r.id][i]
		var title := PostGameScreen.team_name(t)
		screen._text(caps, Vector2(20, y + 21), title, DarkRelay.FS_BODY, Game.team_color(t).lightened(0.3))
		screen._text(font, Vector2(36 + PostGameScreen._text_w(caps, title, DarkRelay.FS_BODY), y + 21), "%s gold" % PostGameScreen.fmt(gold), 12, DarkRelay.TEXT_2)
		for i in team.size():
			screen._text(font, Vector2(GROUPS_X + i * GROUP_W, y + 21), "%d%%" % roundi(100.0 * team[i] / maxf(1.0, MatchStats._sum(team))), 12, DarkRelay.TEXT_2, right, GROUP_W)
		y += PostGameScreen.TEAM_H
		for k in team_rows.size():
			var r: Dictionary = team_rows[k]
			var groups: Array = per_row[r.id]
			screen._draw_who(font, r, y, k)
			screen._note_gold(Rect2(GOLD_X, y, BAR_X + BAR_W - GOLD_X, PostGameScreen.ROW_H), r)
			screen._text(font, Vector2(GOLD_X, y + 22), PostGameScreen.fmt(r.gold_earned), 14, DarkRelay.GOLD if r.gold_earned >= most_gold and most_gold > 0.0 else DarkRelay.SIGNAL, right, GOLD_W)
			draw_bar(screen, Rect2(BAR_X, y + 11, BAR_W * r.gold_earned / maxf(1.0, most_gold), 12), groups)
			for i in groups.size():
				var tint := DarkRelay.TEXT_3 if groups[i] <= 0.0 else (DarkRelay.GOLD if groups[i] == best[i] else DarkRelay.SIGNAL)
				screen._text(font, Vector2(GROUPS_X + i * GROUP_W, y + 22), PostGameScreen.fmt(groups[i]), 14, tint, right, GROUP_W)
			y += PostGameScreen.ROW_H
		screen.draw_rect(Rect2(8, top + 4, 3, y - top - 6), Game.team_color(t))


## The card's place beside `gold` (a row's gold cell), kept inside the panel
## and above the footer, whose buttons would cover it.
static func card_rect(screen: PostGameScreen, gold: Rect2, r: Dictionary) -> Rect2:
	var h := CARD_HEAD + lines(r.gold_by_source).size() * CARD_ROW + 12.0
	var y := clampf(gold.position.y - 14.0, 8.0, maxf(8.0, screen.height() - PostGameScreen.FOOT_H - h - 4.0))
	return Rect2(gold.end.x + 14.0, y, CARD_W, h)


## Every source of one player's gold, on a card.
static func draw_card(screen: PostGameScreen, font: Font, gold: Rect2, r: Dictionary) -> void:
	var c := card_rect(screen, gold, r)
	var paid := lines(r.gold_by_source)
	var all := MatchStats._sum(paid.map(func(l: Array) -> float: return l[1]))
	var most: float = paid.map(func(l: Array) -> float: return l[1]).max()
	screen.draw_rect(c.grow(6.0), Color(DarkRelay.VOID, 0.55))
	screen.draw_rect(c, DarkRelay.INSET)
	screen.draw_rect(c, DarkRelay.UI_LINE, false, 1.0)
	var x := c.position.x + 16.0
	var w := c.size.x - 32.0
	var head := DarkRelay.display_font(true)
	var total := PostGameScreen.fmt(r.gold_earned)
	var room := w - PostGameScreen._text_w(head, total, 18) - 12.0
	screen._text(head, Vector2(x, c.position.y + 30), "%s's Gold" % r.name, 18, DarkRelay.SIGNAL, HORIZONTAL_ALIGNMENT_LEFT, room)
	screen._text(head, Vector2(x, c.position.y + 30), total, 18, DarkRelay.GOLD, HORIZONTAL_ALIGNMENT_RIGHT, w)
	draw_bar(screen, Rect2(x, c.position.y + 44, w, 10), totals(r.gold_by_source))
	var y := c.position.y + CARD_HEAD
	for l in paid:
		screen.draw_rect(Rect2(x, y + 3, 10, 10), l[2])
		screen._text(font, Vector2(x + 18, y + 13), l[0], 13, DarkRelay.SIGNAL)
		screen.draw_rect(Rect2(x + 152, y + 5, 92, 6), DarkRelay.HULL)
		screen.draw_rect(Rect2(x + 152, y + 5, maxf(1.0, 92.0 * l[1] / most), 6), l[2])
		screen._text(DarkRelay.ui_font(600), Vector2(x, y + 13), PostGameScreen.fmt(l[1]), 13, DarkRelay.SIGNAL, HORIZONTAL_ALIGNMENT_RIGHT, w - 44)
		screen._text(font, Vector2(x, y + 13), "%d%%" % roundi(100.0 * l[1] / all), 13, DarkRelay.TEXT_2, HORIZONTAL_ALIGNMENT_RIGHT, w)
		y += CARD_ROW
