class_name ServerMain
extends "res://core/main.gd"
## The dedicated server's match scene (net/server.tscn). It builds the same
## match as core/main.gd (lane, towers, both teams, fog of war, minion waves)
## but with no camera, HUD, input, fog drawing or champion select. The scene
## starts empty: DedicatedServer runs the lobby and draft, then calls
## start_drafted_match() with the picks. Every champion starts as a bot;
## DedicatedServer hands each player their seat's champion and gives it back
## to a bot when they leave.

## champion -> its BotAI, while a bot is playing it.
var _bots := {}


func _ready() -> void:
	TeamColors.locked = true
	TeamColors.use(TeamColors.CLASSIC)
	Game.reset()
	_boot.call_deferred()


func _boot() -> void:
	# Tests build maps with a ServerMain that must not open a port.
	if has_meta("no_boot"):
		return
	var net := DedicatedServer.instance(get_tree())
	if not net.is_server:
		# Open the port first, then warm up: the box's deploy check gives a new
		# build 30 s to log "listening on UDP", and the warm-up alone takes
		# longer than that on the 1-vCPU DEV server, so every new build was
		# rolled back to the old one. Nobody can be seated during the warm-up:
		# connections wait in the socket until the first frame after it.
		var result := net.start_server()
		if result != OK:
			# A capped extra is intentionally idle. Avoid Restart=on-failure.
			get_tree().quit(0 if result == ERR_SKIP else 1)
			return
		_warm_up_maps()
		net.restart_idle_clock()
	net.world_ready(self)


## Builds every map once and throws it away, so the walls' waypoint graph
## (LaneWalls' cache, the slow part of a map build) is ready before the
## first match. Without it the first match on each map froze the server
## for seconds (about 8 s on the 1-vCPU DEV server) right as clients
## loaded in, long enough for them to time out.
func _warm_up_maps() -> void:
	var t0 := Time.get_ticks_msec()
	# A server never draws: skip the visual-only work (start_server sets this
	# too).
	Game.presentation = false
	for map in MatchSetup.MAPS:
		Game.reset()
		Game.world = self
		_build_map(MatchSetup.max_size_on(map), false, map)
		for child in get_children():
			remove_child(child)
			child.free()
		map_info = {}
	Game.reset()
	# The thrown-away maps registered their materials for fog tinting.
	FogOverlay.tinted.clear()
	print("ServerMain: maps warmed up in %d ms" % (Time.get_ticks_msec() - t0))


## Builds the match: `picks[team][seat]` is the ChampionData drafted for that
## seat (bot_slot = seat, so the server can find each player's champion), and
## `spells[team][seat]` its two utility spell ids (empty: the class pair).
## `map` is a MatchSetup.MAP_* id ("" picks by team size).
func start_drafted_match(per_team: int, picks: Array, spells: Array = [], map := "", pages: Array = []) -> void:
	_start_server_match(per_team, picks, spells, map, pages)
	DedicatedServer.instance(get_tree()).attach_world(self)


func _start_server_match(per_team: int, picks: Array = [], spells: Array = [], map := "", pages: Array = []) -> void:
	Game.reset()
	Game.world = self
	_build_environment()
	_build_map(per_team, true, map)

	var vision := Vision.new()
	add_child(vision)
	Game.vision = vision

	# Without draft picks, the rosters fill in with each champion once per match.
	# _build_map set Game.team_count for the map (three teams on The Delta).
	var fallback := SETUP.match_lineups(Game.teams(), null, per_team, [], ChampionSelect.find_champions())
	for team in Game.teams():
		var list: Array = picks[team] if team < picks.size() else fallback[team]
		for i in list.size():
			var z := (i - (list.size() - 1) * 0.5) * SPAWN_SPACING
			var c := _spawn_champion(list[i], team, FountainTurret.spawn_offset(map_info[team]["fountain"], z))
			c.set_meta("hold_z", BOT_HOLD_Z[i % BOT_HOLD_Z.size()])
			c.set_meta("bot_slot", i)
			var row: Array = spells[team] if team < spells.size() else []
			give_spells(c, row[i] if i < row.size() and row[i] is Array else [])
			if team < pages.size() and i < pages[team].size():
				ReactorPage.assign(c, pages[team][i])
				c.hp = c.max_hp
				c.mana = c.max_mana
			# Tournament seats are all players, so no bots there, except in a
			# match with nobody seated (Watch Bots), where the bots play it.
			var server := DedicatedServer.instance(get_tree())
			if not server._tournament() or server._human_count() == 0:
				give_bot(c)
	# Pair synergies (bonds), as in core/main.gd: without this node no bond
	# ever switched on or fired online, and players got no bond rows.
	add_child(Synergies.new())
	_started = true


## A bot plays `champ` (at the start, and when its player leaves).
func give_bot(champ) -> void:
	if _bots.has(champ):
		return
	var ai := _new_bot(champ, champ.get_meta("bot_slot", 0))
	ai.hold_z = champ.get_meta("hold_z", 0.0)
	add_child(ai)
	_bots[champ] = ai


## Stops the bot playing `champ` so a player can take over.
func take_bot(champ) -> void:
	if _bots.has(champ):
		_bots[champ].queue_free()
		_bots.erase(champ)


## The server has no keyboard: ignore main.gd's F1 handler.
func _unhandled_input(_event: InputEvent) -> void:
	pass
