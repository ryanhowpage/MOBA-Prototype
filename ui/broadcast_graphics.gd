class_name BroadcastGraphics
extends Node
## Runs the Relay Spectator's stats graphics for ui/spectator_hud.gd: one at a
## time over the match (the band in the scoreboard's place, or As It Stands
## down the left), and the full-screen scenes Standings and Player Of The
## Match. The Control Window, the keyboard and a Stream Deck
## (core/caster_deck.gd) all go through press() and press_scene().
##
## A graphic leaves by itself after SECONDS, at once when a fight starts (the
## caster can switch either off), and when its button is pressed again.

const TITLES := {"team": "Team Stats", "player": "Player Card", "duel": "Head To Head", "damage": "Damage", "gold": "Gold Story", "sources": "Gold Sources", "stands": "As It Stands", "bonds": "Bonds",
	"tower": "Tower Bought Back", "ordnance": "Team Ordnance"}
const ACTIONS := {"team": "spectate_stats_team", "player": "spectate_stats_player", "duel": "spectate_stats_duel",
	"damage": "spectate_stats_damage", "gold": "spectate_gold_graph", "sources": "spectate_stats_sources", "stands": "spectate_stats_stands"}
const STANDINGS := "standings"
const PLAYER := "player_of_the_match"
const SECONDS := 12.0
## The Standings scene comes up this long after a match ends.
const STANDINGS_AFTER := 10.0
## A fight this big (SpectatorHud.fight_score) takes a graphic down: about two
## against two with somebody hurt. Two players trading in a lane don't.
const FIGHT := 7.0
const LOOK_EVERY := 0.25
const FADE := 0.2
## A mechanic that just happened is offered to the caster for this long.
const OFFER_SECONDS := 30.0
## When a match with marked bonds explains them to the viewers by itself, in
## match seconds.
const BONDS_FROM := 15.0
const BONDS_TO := 60.0
const DESIGN := BroadcastCanvas.DESIGN

static var hide_in_fights := true
## Tests switch this off, to bring graphics up one at a time.
static var explain_bonds := true

var hud: SpectatorHud
## Which graphic is up, or "".
var up := ""
## Seconds it has left.
var left := 0.0
var keep := false
## Which full-screen scene is up, or "".
var scene := ""
## The players the Player Card and Head To Head are about, or null for the
## app's own choice.
var picked = null
var rival = null

var feed: EventFeed
var _band := StatsBand.new()
var _stands := StandsPanel.new()
var _caster := CasterFrame.new()
var _standings := StandingsBoard.new()
var _mvp := MatchPlayerBoard.new()
var _over := CanvasLayer.new()
var _look_left := 0.0
var _fighting := false
var _bonds_said := false
var _standings_in := -1.0


func _ready() -> void:
	feed = EventFeed.instance(get_tree())
	# Layers of their own: a Clean Shot hides the HUD, not a graphic the caster
	# asked for, and the scenes go over the results.
	var layer := CanvasLayer.new()
	layer.layer = 2
	add_child(layer)
	layer.add_child(_caster)
	_band.hud = hud
	layer.add_child(_band)
	layer.add_child(_stands)
	_over.layer = 20
	add_child(_over)
	_standings.feed = feed
	_over.add_child(_standings)
	_over.add_child(_mvp)
	for board: Control in [_caster, _band, _stands, _standings, _mvp]:
		board.hide()
	Game.match_ended.connect(_on_match_ended)


func _process(delta: float) -> void:
	# Replays slow the game down, not this.
	var real := delta / maxf(Engine.time_scale, 0.01)
	if _standings_in >= 0.0:
		_standings_in -= real
		if _standings_in < 0.0 and scene == "" and feed.has_event():
			show_scene(STANDINGS)
	for who in ["picked", "rival"]:
		if get(who) != null and not is_instance_valid(get(who)):
			set(who, null)
	if up != "" and not keep:
		left -= real
		if left <= 0.0:
			take_down()
	_look_left -= real
	if _look_left <= 0.0:
		_look_left = LOOK_EVERY
		_look()
	_place(real)


func _look() -> void:
	var most := 0.0
	var everyone := hud.voyagers()
	for c in everyone:
		most = maxf(most, SpectatorHud.fight_score(c, everyone))
	var fighting := most >= FIGHT
	if fighting and not _fighting and hide_in_fights and up != "":
		take_down()
	_fighting = fighting
	if explain_bonds and not _bonds_said and not fighting and Game.match_time >= BONDS_FROM and Game.match_time <= BONDS_TO \
			and up == "" and scene == "" and not hud.watching_replay() and problem("bonds") == "":
		_bonds_said = true
		press("bonds")
	if up == "stands":
		_stands.table = stands()
		if _stands.table.is_empty():
			take_down()


# ------------------------------------------------------------- the graphics

## Why `what` can't be shown now, or "".
func problem(what: String) -> String:
	if hud.match_over():
		return "The match is over"
	if what == "stands" and stands().is_empty():
		return "Only for a tournament's Stage 1 matches, with the Tournament Page set on the home screen"
	var everyone := hud.voyagers()
	if everyone.is_empty():
		return "The match hasn't started"
	if what == "sources" and BroadcastStats.gold_sources(hud.stats()).is_empty():
		return "This match doesn't say where its gold came from"
	if what == "bonds" and MatchBonds.of(everyone).is_empty():
		return "No rivals or crews in this match"
	if what == "tower" and hud.stats().get("rebuilt", []).is_empty():
		return "Nobody has bought back a tower yet"
	if what == "ordnance" and (Game.map_id != MatchSetup.MAP_PRIME or hud.voyagers().size() < 10 or not hud.stats().has("ordnance")):
		return "Ordnance is only in 5v5 matches"
	return ""


## The mechanic that happened a moment ago, for the caster to explain: ["tower"
## or "ordnance", what happened], or [].
func offer() -> Array:
	var best: Array = []
	var newest := Game.match_time - OFFER_SECONDS
	var stats := hud.stats()
	var r: Array = stats.get("rebuilt", [])
	if not r.is_empty() and r[0] > newest:
		newest = r[0]
		best = ["tower", "%s bought back a tower" % hud.team_name(r[1])]
	var used: Array = stats.get("ordnance", [])
	for t in used.size():
		for id in used[t]:
			if used[t][id] > newest:
				newest = used[t][id]
				best = ["ordnance", "%s used Ordnance" % hud.team_name(t)]
	return best if best.is_empty() or best[0] != up else []


## Brings `what` up, or takes it down when it is up. False when it can't.
func press(what: String) -> bool:
	if up == what:
		take_down()
		return true
	if not TITLES.has(what):
		return false
	var why := problem(what)
	if why != "":
		hud.notice(why)
		return false
	up = what
	left = SECONDS
	if what == "stands":
		_stands.table = stands()
	else:
		_band.board = what
		_band.subject = subject()
		_band.rival = opponent()
	return true


func take_down() -> void:
	up = ""
	left = 0.0


func set_keep(on: bool) -> void:
	keep = on
	if not on:
		left = SECONDS


## The player the caster picked by following them: a card that is up moves on
## to them.
func pick(c) -> void:
	picked = c
	if is_same(rival, c):
		rival = null
	if up in ["player", "duel"]:
		_band.subject = subject()
		_band.rival = opponent()


## The second player for Head To Head.
func pick_rival(c) -> void:
	rival = null if is_same(c, rival) or is_same(c, subject()) else c
	if up == "duel":
		_band.rival = opponent()


## Who the player graphics are about: the picked player, else whoever the
## camera follows, else the richest player.
func subject():
	if picked != null and is_instance_valid(picked):
		return picked
	if hud.following != null and is_instance_valid(hud.following):
		return hud.following
	return _richest(-1)


## Who Head To Head puts them against: the caster's second player, else the
## richest enemy.
func opponent():
	var who = subject()
	if rival != null and is_instance_valid(rival) and not is_same(rival, who):
		return rival
	return _richest(who.team) if who != null else null


## The richest Voyager not on team `but`.
func _richest(but: int):
	var best = null
	for c in hud.voyagers():
		if c.team != but and (best == null or Scoreboard.net_worth(c) > Scoreboard.net_worth(best)):
			best = c
	return best


## The Stage 1 table if this match ended now, or {} outside one.
func stands() -> Dictionary:
	if Game.team_count != 3 or not feed.has_event():
		return {}
	var stats := hud.stats()
	return EventFeed.as_it_stands(feed.data, hud.event_names(), stats.get("cores", [0, 0, 0]), stats.get("reactors", [0, 0, 0]),
		Game.eliminated, [0, 1, 2].map(func(t: int) -> int: return Scoreboard.team_gold(t)))


## Whether the band stands where the scoreboard was.
func covers_scoreboard() -> bool:
	return up != "" and up != "stands"


# --------------------------------------------------------------- the scenes

func scene_problem(what: String) -> String:
	if what == STANDINGS and not feed.has_event():
		return "Set the Tournament Page on the home screen first"
	if what == PLAYER and MatchStats.mvp_of(hud.final_rows()).is_empty():
		return "Ready once the match is over"
	return ""


func press_scene(what: String) -> bool:
	if scene == what:
		show_scene("")
		return true
	var why := scene_problem(what)
	if why != "":
		hud.notice(why)
		return false
	show_scene(what)
	return true


## Puts a scene over everything, or goes back to the match with "".
func show_scene(what: String) -> void:
	scene = what
	_standings_in = -1.0
	if what == STANDINGS:
		feed.expect_result()
	elif what == PLAYER:
		_fill_player()


func _fill_player() -> void:
	var rows := hud.final_rows()
	var r := MatchStats.mvp_of(rows)
	var kills := 0
	for o in rows:
		if o.team == r.team:
			kills += int(o.kills)
	r = r.duplicate()
	r.part = minf(1.0, float(r.kills + r.assists) / kills) if kills > 0 else 0.0
	_mvp.row = r
	_mvp.player = str(r.name)
	_mvp.art = null
	for c in hud.voyagers():
		if c.get_meta("net_id", 0) == r.id:
			_mvp.player = c.player_name if str(c.player_name) != "" else c.unit_name
			_mvp.art = AbilityIcons.splash(c.data, c.get_meta("skin", ""))
	if _mvp.art == null and ResourceLoader.exists(str(r.champion)):
		_mvp.art = AbilityIcons.splash(load(r.champion))
	_mvp.team_name = hud.team_name(int(r.team))
	_mvp.title = str(feed.data.name) if feed.has_event() else "The Relay"
	_mvp.under = hud.match_label()
	_mvp.line = "In On %d Of %s's %d Kills" % [r.kills + r.assists, _mvp.team_name, kills] if kills > 0 else ""


func _on_match_ended(_winner: int) -> void:
	take_down()
	feed.expect_result()
	if not hud.watching_replay():
		_standings_in = STANDINGS_AFTER + (MatchEnding.LENGTH if MatchEnding.playing != null or MatchEnding.wanted(get_tree()) else 0.0)


## A replay went back to before the end.
func rewound() -> void:
	_standings_in = -1.0
	if scene == PLAYER:
		show_scene("")


# ------------------------------------------------------------- on the screen

func _place(delta: float) -> void:
	var view := get_viewport().get_visible_rect().size
	var airing := hud.replay != null and hud.replay.on_air()
	_fade(_band, covers_scoreboard() and not airing, delta)
	_fade(_stands, up == "stands" and not airing, delta)
	_standings.visible = scene == STANDINGS
	_mvp.visible = scene == PLAYER
	_caster.visible = scene == "" and not airing and (not hud.match_over() or MatchEnding.playing != null) and not ObsLink.cameras(get_tree(), ObsLink.MATCH).is_empty()
	# Clear of the minimap's corner on both sides, like the scoreboard, and of
	# the caster's camera.
	var s := minf(1.0, minf(view.x / DESIGN.x, view.y / DESIGN.y))
	var box := ObsLooks.MATCH_BOX
	var corner := maxf(hud.corner_width(), (box.end.x + 12.0) * view.x / DESIGN.x) if _caster.visible else hud.corner_width()
	var k := clampf(minf((view.x - corner * 2.0) / StatsBand.SIZE.x, 1.0), 0.5, 1.0)
	_band.size = StatsBand.SIZE
	_band.scale = Vector2(k, k)
	_band.position = Vector2((view.x - StatsBand.SIZE.x * k) / 2.0, view.y - StatsBand.SIZE.y * k - hud.bottom_margin())
	# Clear of the followed player's panel, which may have a line for bonds.
	var top := maxf(200.0 * s, hud.follow_bottom() + 8.0)
	_stands.size = StandsPanel.SIZE
	_stands.scale = Vector2(s, s) * (minf(1.0, (box.position.y - 12.0 - top / s) / StandsPanel.SIZE.y) if _caster.visible else 1.0)
	_stands.position = Vector2(24 * s, top)
	for board: Control in [_caster, _standings, _mvp]:
		fit(board, view)


## Fills the window with a 1920 x 1080 board, keeping its shape.
static func fit(board: Control, view: Vector2) -> void:
	var k := minf(view.x / DESIGN.x, view.y / DESIGN.y)
	board.size = DESIGN
	board.scale = Vector2(k, k)
	board.position = (view - DESIGN * k) / 2.0


func _fade(board: Control, on: bool, delta: float) -> void:
	board.modulate.a = move_toward(board.modulate.a if board.visible else 0.0, 1.0 if on else 0.0, delta / FADE)
	board.visible = board.modulate.a > 0.0
