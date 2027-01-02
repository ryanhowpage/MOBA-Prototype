extends Node3D
## Match setup: builds the lane, spawns both teams (who plays is set in
## data/match_setup.tres), the camera, the HUD and the player's controls, and
## sends a minion wave every 30 seconds. Also sets up the fog of war. The first blue champion is the player;
## every other champion gets a BotAI (a JungleAI for bots set to the jungle). Before the first match it shows the
## champion select screen; restarts (R) reuse that pick, F1 picks again, and
## Esc goes back to the main menu (menu.tscn).

const SETUP: MatchSetup = preload("res://data/match_setup.tres")
## The three-lane map (Relay Prime). Single player uses it for 5v5
## and the single lane for smaller matches. Online, the server chooses
## the map (see _build_map).
const THREE_LANE: MapLayout = preload("res://data/map/three_lane.tres")
## The 3v3v3 triangle map. Used when data/match_setup.tres sets mode to
## THREE_TEAMS: three teams of MatchSetup.THREE_TEAM_SIZE.
const TRIANGLE: TriangleLayout = preload("res://data/map/triangle.tres")
## Team pool, ruins, Salvage drones and base teleport numbers (5v5 only).
const TEAM_RULES: TeamRules = preload("res://data/team_rules.tres")
## Hold positions (offset across the lane) for bots on the same team, so a
## shared lane doesn't stack them on one spot.
const BOT_HOLD_Z := [1.5, -1.5, 3.0, -3.0, 0.0]
## Spacing across the lane between teammates at the fountain.
const SPAWN_SPACING := 2.0

const FIRST_WAVE_DELAY := 5.0
const WAVE_INTERVAL := 30.0
## The Spire: from this team size, one bot a team also farms the flank camps.
const SPIRE_CAMP_BOT_SIZE := 3
const CANNON_EVERY := 3
const SPAWN_STAGGER := 0.6

var map_info := {}
var _wave_timer := FIRST_WAVE_DELAY
var _wave_count := 0
## The look this wave's minions wear (Minion.look_at_time).
var _wave_look := 0
# The training scene steps its waves on the physics clock.
var _physics_wave_timers := false
## Voyagers per team this match (set by _build_map, also on the server), for
## ModeRules' per-size wave tables.
var _map_size := 0
var _started := false
var _leave: LeavePrompt = null
var _env: Environment = null
## The post-processing outline and vignette pass (PostFx.outline_pass).
var _post_outline: MeshInstance3D = null
var _match_hud: Hud = null
## Offline surrender (core/surrender_vote.gd): the player is the only voter,
## so a vote passes as soon as the rules allow one.
var _surrender: SurrenderVote = null


func _ready() -> void:
	Game.reset()
	LeavePrompt.preload_menu()
	if FirstMatches.current > 0:
		FirstMatches.current = FirstMatches.stage()
	if Game.picked_champion == null:
		_open_select()
		return
	_start_match()


## Voyager select: the short one for a new player's first match, else the full
## one. `marked` is the Voyager picked when it opens.
func _open_select(marked := FirstMatches.take_mark()) -> void:
	var short := FirstMatches.hides("voyagers")
	var select: Node = FirstMatchSelect.new() if short else ChampionSelect.new()
	select.marked = marked
	if not short:
		select.setup = SETUP
	select.confirmed.connect(_on_champion_confirmed.bind(select))
	select.all_options_pressed.connect(func(voyager: String) -> void:
		FirstMatches.skip()
		select.queue_free()
		_open_select(voyager))
	add_child(select)


func _on_champion_confirmed(pick: ChampionData, team_size: int, select: Node) -> void:
	Game.picked_champion = pick
	var spots = select.get("jammer_spots")
	var team_spots := {}
	if spots is Array:
		for team in mini(2, spots.size()):
			if spots[team] is int:
				team_spots[team] = spots[team]
	Game.picked_match_setup = {"jammer_spot": team_spots}
	Game.picked_team_size = team_size
	var picked_map = select.get("picked_map")
	Game.picked_map = picked_map if picked_map is String else ""
	Game.picked_bot_champions = select.bot_champions.duplicate(true)
	# The Delta has no usual teams: bots you didn't pick play random Voyagers.
	Game.picked_random_bots = select.get("random_bots") == true or SETUP.team_count() == 3
	var prime := SETUP.team_count() == 2 and MatchSetup.two_team_map(team_size, Game.picked_map) == MatchSetup.MAP_PRIME
	Game.picked_bot_lanes = select.bot_lanes.duplicate(true) if prime else [[], [], []]
	var ids = select.get("relic_ids")
	Game.picked_relics = ids.duplicate() if ids is Array and ids.size() == 3 else []
	var spell_ids = select.get("spell_ids")
	Game.picked_spells = spell_ids.duplicate() if spell_ids is Array and select.get("_spells_custom") == true else []
	var reactor = select.get("reactor_page")
	Game.picked_reactor_page = reactor.duplicate(true) if reactor is Dictionary else {}
	Game.picked_enemy_cooldowns = select.get("show_enemy_cooldowns") == true
	Game.picked_trained_laners = select.get("trained_laners") != false
	select.queue_free()
	_start_match()


func _start_match() -> void:
	Game.reset()
	Game.world = self
	Game.team_count = SETUP.team_count()
	Game.show_enemy_cooldowns = Game.picked_enemy_cooldowns and Game.enemy_cooldowns_allowed(_team_size(), false)
	var map_id := MatchSetup.MAP_DELTA if Game.team_count == 3 else MatchSetup.two_team_map(_team_size(), Game.picked_map)
	var loading := _show_loading(MatchSetup.map_name(_team_size(), map_id))
	if not await loading.step(3, "Preparing Teams"):
		return
	# Each champion plays once per match, across every team.
	var lineups: Array
	var drafted := Game.picked_spire_lineup
	if Game.team_count == 2 and map_id == MatchSetup.MAP_SPIRE \
			and drafted.size() == Game.team_count and drafted.all(func(row): return row is Array and row.size() == _team_size()) \
			and drafted[0][0] == Game.picked_champion:
		lineups = drafted.duplicate(true)
	else:
		lineups = SETUP.match_lineups(Game.teams(), Game.picked_champion, _team_size(),
			Game.picked_bot_champions, ChampionSelect.find_champions(), Game.picked_random_bots)
	loading.lineups(lineups, map_id)
	if not await loading.step(12, "Preparing Environment"):
		return
	FxDirector.attach(self)
	CombatText.attach(self)
	_build_environment()
	if not await loading.step(22, "Building Map"):
		return
	_build_map(_team_size(), true, map_id)
	if not await loading.step(45, "Preparing Vision"):
		return

	var vision := Vision.new()
	add_child(vision)
	Game.vision = vision
	add_child(FogOverlay.new())
	add_child(LastSeen.new())

	var rosters := []
	for t in Game.teams():
		if not await loading.step(50 + 7 * t, "Preparing Team %d" % (t + 1)):
			return
		rosters.append(_spawn_team(t, lineups[t]))
	var blue: Array = rosters[Game.TEAM_BLUE]
	var red: Array = rosters[Game.TEAM_RED]

	var player: Champion = blue[0]
	player.is_player = true
	player.player_name = PlayerProfile.player_name()
	player.set_meta("ward_look", AccountProgress.worn_style("ward"))
	Game.player = player
	# Relay Gate relic loadouts: yours from champion select, bots by class.
	for team_list in rosters:
		for c in team_list:
			c.relic_loadout = Relics.default_loadout(c.data.champion_class)
	var mine: Array = Game.picked_relics.map(func(id): return Relics.by_id(id)).filter(func(r): return r != null)
	if mine.size() == 3:
		player.relic_loadout = mine
	# Utility spells: yours from champion select, bots by class.
	for team_list in rosters:
		for c in team_list:
			give_spells(c)
	give_spells(player, Game.picked_spells)
	ReactorPage.assign(player, Game.picked_reactor_page)
	player.hp = player.max_hp
	player.mana = player.max_mana

	for team_list in rosters:
		for i in team_list.size():
			if team_list[i] == player:
				continue
			add_child(_new_bot(team_list[i], i))

	if not await loading.step(71, "Preparing Match Interface"):

		return
	var cam := CameraRig.new()
	cam.follow = player
	add_child(cam)
	Game.camera = cam

	var controller := PlayerController.new()
	controller.champ = player
	controller.cam = cam
	add_child(controller)

	var hud := Hud.new()
	hud.champ = player
	add_child(hud)
	controller.hud = hud
	_match_hud = hud
	add_child(PerfCounter.new())
	# The HUD receives squad formation callouts during the initial rebuild.
	add_child(Synergies.new())
	if Game.practice == null:
		# The clickable Surrender button (a lone player's vote passes at once).
		var vote_box := SurrenderBanner.new()
		vote_box.scene = self
		add_child(vote_box)
	hud.minimap_move.connect(controller.minimap_move)
	hud.team_buff_pressed.connect(controller.start_team_buff)
	if not await loading.warm(lineups):
		return
	_finish_loading(loading)
	_started = true
	add_to_group(AudioSettings.LEAVE_GROUP)
	_play_intro()


## The flight over the map to the player's team (visuals/match_intro.gd).
func _play_intro() -> void:
	MatchIntro.begin(_match_hud)


## This scene's loading screen is up and holds the clock.
var _loading := false


func _show_loading(caption: String) -> MatchLoading:
	_loading = true
	Game.match_time = 0.0
	Game.offline_loading = true
	var screen := MatchLoading.new()
	add_child(screen)
	screen.title.text = caption
	screen.set_meta("previous_mode", process_mode)
	process_mode = Node.PROCESS_MODE_DISABLED
	return screen


func _finish_loading(screen: MatchLoading) -> void:
	_loading = false
	Game.offline_loading = false
	process_mode = int(screen.get_meta("previous_mode"))
	screen.hide()
	screen.queue_free()


func _unhandled_input(event: InputEvent) -> void:
	# F1 at any point in a match: back to champion select (the match restarts).
	if _started and Keybinds.pressed(event, "champion_select"):
		change_voyager()
	# Esc: back to the main menu before the match starts. In a match it opens
	# Settings (Leave Match is a button there); open panels, the shop and
	# targeting see Esc first and close or cancel instead.
	elif _started and Keybinds.pressed(event, "surrender"):
		get_viewport().set_input_as_handled()
		surrender()
	elif event.is_action_pressed("main_menu") and _leave == null:
		get_viewport().set_input_as_handled()
		if not _started:
			_to_main_menu()
			return
		Audio.toggle_settings()


## Settings > Change Voyager (and the post-game button) shows only when this
## is true: single player, once the match has started.
func can_change_voyager() -> bool:
	return _started


## Settings > Change Voyager, the post-game Change Voyager button and the
## champion_select key: back to Voyager select (the match restarts).
func change_voyager() -> void:
	Game.picked_champion = null
	Game.picked_spire_lineup = []
	_reload_match()


## The post-game Play Again button and the restart key: the same match again
## with the same pick.
func play_again() -> void:
	# The plan's later matches open new choices on Voyager select.
	if FirstMatches.current > 0 and FirstMatches.stage() > maxi(2, FirstMatches.current):
		change_voyager()
		return
	_reload_match()


func _reload_match() -> void:
	var scene := get_tree().current_scene
	if scene != null and not scene.scene_file_path.is_empty():
		var packed := load(scene.scene_file_path) as PackedScene
		if packed != null:
			MatchLoading.leave_match(get_tree(), packed)


## Settings > Pause: single player has no pause (the key is online only).
func can_pause() -> bool:
	return false


## Settings > Leave Match: back to the main menu. If the menu can't be
## loaded, the leave box comes up saying why, with Quit To Desktop.
func leave_match() -> void:
	if _to_main_menu():
		return
	open_leave_prompt()
	if _leave != null:
		_leave.fail()


## Ctrl+F or Settings > Surrender: the player's team gives up, once the
## match clock passes SurrenderRules.earliest_seconds. Not in the Practice
## Range (Leave Match ends it).
func surrender() -> void:
	if not can_surrender() or Game.player == null:
		return
	if _surrender == null:
		_surrender = SurrenderVote.new()
	var team: int = Game.player.team
	var why := _surrender.start(team, 1, PlayerProfile.player_name(), Game.match_time)
	if why == "" and _surrender.evaluate(team, [1], Game.match_time) == SurrenderVote.Result.PASSED:
		if _match_hud != null:
			_match_hud.notice("%s team surrendered." % Game.team_name(team), Game.team_color(team))
		Game.eliminate_team(team, SurrenderVote.winner_credit(team))
	elif why != "" and _match_hud != null:
		_match_hud.notice(why, DarkRelay.UI_LINE)


## Settings shows Surrender only in a running match (not the Practice Range).
func can_surrender() -> bool:
	return _started and not Game.game_over and Game.practice == null \
		and Game.player != null and not Game.is_eliminated(Game.player.team)


## Settings > Quit To Desktop.
func quit_to_desktop() -> void:
	get_tree().quit()


## Settings > Leave Match's tooltip.
func leave_note() -> String:
	return "Back to the main menu. The match ends."


## The leave box (Leave Match, Quit To Desktop, Stay); shown by leave_match()
## when the main menu can't be loaded.
func open_leave_prompt() -> void:
	if _leave != null or not _started:
		return
	_leave = LeavePrompt.new()
	_leave.message = "Quit this match and go back to the main menu?"
	_leave.confirmed.connect(func() -> void:
		if not _to_main_menu():
			_leave.fail())
	_leave.tree_exited.connect(func() -> void: _leave = null)
	add_child(_leave)


## Back to the main menu. False if the menu can't be loaded (the game's
## files changed while it ran); the leave box then offers Quit to Desktop.
func _to_main_menu() -> bool:
	if not LeavePrompt.go_to_menu(get_tree()):
		return false
	Game.picked_champion = null
	Game.picked_spire_lineup = []
	return true


func _physics_process(delta: float) -> void:
	if Game.game_over or not _started:
		return
	# The Spire's Beacon: no team systems there to tick it.
	if Game.team_systems == null and Game.reactor() != null:
		Game.reactor().tick(delta)
	if Game.mode_rules().gate_rebuild_seconds > 0.0:
		LaneGate.tick_rebuilds(self)
	_wave_timer -= delta
	if _wave_timer <= 0.0:
		_wave_timer = WAVE_INTERVAL
		_spawn_wave()


## Builds the map for a match of `size` per team on map `map` (a
## MatchSetup.MAP_* id; "" picks by size and mode: The Delta in 3v3v3, Relay
## Prime for 5v5, otherwise The Spire). Relay Prime is the three-lane map with
## the team systems, The Delta the triangle (three teams, with the same team
## systems), The Spire the single lane. Sets Game.map_id, and Game.team_count
## to the map's team count. Also used by the dedicated server, and by the
## online client with `systems` false (it only draws the map; the server runs
## camps, ruins and drones).
func _build_map(size: int, systems := true, map := "") -> void:
	_map_size = size
	if map == "" and Game.team_count == 3:
		map = MatchSetup.MAP_DELTA
	Game.map_id = MatchSetup.checked_map(map, size)
	Game.team_count = MatchSetup.teams_on(Game.map_id)
	if _env != null and Game.presentation:
		PostFx.apply_grade(_env, Game.map_id)
	if Game.map_id != MatchSetup.MAP_SPIRE:
		if Game.map_id == MatchSetup.MAP_DELTA:
			map_info = TriangleMap.build(self, TRIANGLE)
		else:
			map_info = ThreeLaneMap.build(self, THREE_LANE)
		Game.rules = TEAM_RULES
		Game.pool = TeamPool.new(TEAM_RULES)
		if systems:
			var ts := TeamSystems.new()
			ts.jammers_enabled = JammerRules.enabled(Game.map_id, size, Game.team_count)
			ts.team_size = size
			ts.rules = TEAM_RULES
			add_child(ts)
			Game.team_systems = ts
	else:
		map_info = LaneMap.build(self)
	# Dust, light shafts, ripples and creatures (presentation only; skipped
	# on a headless server).
	MapAtmosphere.attach(self, Game.map_id, map_info,
		THREE_LANE.river_width * 0.5 if Game.map_id == MatchSetup.MAP_PRIME else 0.0)
	MapSkin.apply(self, AccountProgress.worn_style("map"))
	FxLights.mark_ground(self)
	# Yards and passing ships outside the bases, brush that parts and snow that
	# keeps footprints (presentation only).
	BaseLife.attach(self, Game.map_id, map_info)
	BrushSway.attach(self)
	SnowPrints.attach(self)
	# Sky and light that grow tense late in a match and when a base is about
	# to fall. Last: it starts from the light everything above left.
	MapMood.attach(self, Game.map_id)


func _team_size() -> int:
	if Game.team_count == 3:
		return MatchSetup.THREE_TEAM_SIZE
	return Game.picked_team_size if Game.picked_team_size > 0 else SETUP.team_size


## Gives `champ` the utility spells `ids` (D then F), filling any gap with
## its class's pair (Spells.default_ids). Empty `ids`: the class pair.
static func give_spells(champ, ids: Array = []) -> void:
	var fallback := Spells.default_ids(champ.data.champion_class if champ.data != null else "")
	champ.set_spells(Spells.from_ids(Spells.checked_ids(ids if not ids.is_empty() else fallback, fallback)))


## The bot for `champ` in team slot `slot`: a JungleAI if that slot plays the
## jungle, otherwise a laning BotAI on its lane.
func _new_bot(champ, slot: int) -> BotAI:
	var route := _bot_route(champ.team, slot)
	var ai: BotAI = JungleAI.new() if route == MatchSetup.LANE_JUNGLE else BotAI.new()
	ai.champ = champ
	var size := _map_size if _map_size > 0 else _team_size()
	ai.stagger_decisions(slot * Game.team_count + champ.team, size * Game.team_count)
	ai.hold_z = BOT_HOLD_Z[slot % BOT_HOLD_Z.size()]
	ai.lane = _bot_lane(champ.team, slot)
	if route != MatchSetup.LANE_JUNGLE:
		TrainedLaner.give(ai)
	return ai


## Where the bot in `team`'s slot `slot` plays: a lane index or
## MatchSetup.LANE_JUNGLE. The select screen's pick wins; "Auto" uses the map
## data's bot_lanes (positionless: only a starting spread, never a role). The
## single-lane map plays its one lane (see below for its flank camps).
func _bot_route(team: int, slot: int) -> int:
	if Game.lanes.size() <= 1:
		# The Spire: everyone plays its one lane, except that at 3v3 and up the
		# last bot of each team also farms the two flank camps (a JungleAI,
		# which falls back to the lane when they are down). Only a starting
		# spread, never a role.
		var size := _map_size if _map_size > 0 else _team_size()
		if size >= SPIRE_CAMP_BOT_SIZE and slot == size - 1 and not Game.map_info.get("camps", []).is_empty():
			return MatchSetup.LANE_JUNGLE
		return 0
	var picks: Array = Game.picked_bot_lanes[team] if team < Game.picked_bot_lanes.size() else []
	var route: int = picks[slot] if slot < picks.size() and picks[slot] != null else MatchSetup.LANE_AUTO
	if route == MatchSetup.LANE_AUTO:
		var order: PackedInt32Array = TRIANGLE.bot_lanes if Game.team_count == 3 else THREE_LANE.bot_lanes
		route = order[slot % order.size()] if order.size() > 0 else slot
		# Triangle: bot_lanes count the team's own lanes (0 outgoing, 1
		# incoming, 2 or more the jungle), since every team plays different ones.
		if Game.team_count == 3:
			var own: Array = Game.map_info[team]["lanes"]
			route = own[route] if route < own.size() else MatchSetup.LANE_JUNGLE
	# A lane the team doesn't play (triangle) becomes its nearer own lane.
	if route >= 0 and route < Game.lanes.size() and not Game.lanes[route].has_team(team):
		route = Game.map_info[team]["lanes"][0]
	if route >= Game.lanes.size():
		route = MatchSetup.LANE_JUNGLE
	if route == MatchSetup.LANE_JUNGLE and Game.map_info.get("camps", []).is_empty():
		route = slot % Game.lanes.size()
	return route


## The lane the bot in `team`'s slot `slot` plays. A jungle bot gets the
## middle lane, which it falls back to when there is nothing to do in the jungle.
func _bot_lane(team: int, slot: int):
	if Game.lanes.is_empty():
		return null
	var route := _bot_route(team, slot)
	if route == MatchSetup.LANE_JUNGLE:
		route = Game.lanes.size() / 2
		if Game.team_count == 3:
			route = Game.map_info[team]["lanes"][0]
	return Game.lanes[clampi(route, 0, Game.lanes.size() - 1)]


## Spawns `list` (team's champions, from MatchSetup.match_lineups) spread
## across `team`'s fountain.
func _spawn_team(team: int, list: Array) -> Array:
	var out := []
	for i in list.size():
		var z := (i - (list.size() - 1) * 0.5) * SPAWN_SPACING
		var skin := AccountProgress.worn_skin(list[i]) if team == Game.TEAM_BLUE and i == 0 else ""
		out.append(_spawn_champion(list[i], team, FountainTurret.spawn_offset(map_info[team]["fountain"], z), skin))
	return out


## `skin` is the look it wears ("" for the default); its model is built in it.
func _spawn_champion(d: ChampionData, team: int, offset := Vector3.ZERO, skin := "") -> Champion:
	var c := Champion.new()
	# Left unset for the default look: the match server gives a player's
	# Voyager its skin later, once (DedicatedServer._assign_champion).
	if skin != "":
		c.set_meta("skin", skin)
	c.apply_data(d, team)
	ReactorPage.assign(c, {})
	c.hp = c.max_hp
	c.mana = c.max_mana
	var spawn: Vector3 = map_info[team]["fountain"] + offset
	c.spawn_point = spawn
	add_child(c)
	c.global_position = spawn
	c._last_pos = spawn
	c.face_point(Vector3.ZERO)
	# Everyone starts with the free Sensor Buoy in the ward slot.
	c.order_buy("scout_ward")
	return c


func _spawn_wave() -> void:
	_wave_count += 1
	var rules := Game.mode_rules()
	var size := _map_size if _map_size > 0 else _team_size()
	var kinds := ["melee", "melee", "melee"]
	var cannon_every := ModeRules.by_size(rules.cannon_every_by_size, size, CANNON_EVERY)
	if _wave_count % maxi(cannon_every if cannon_every > 0 else CANNON_EVERY, 1) == 0:
		kinds.append("cannon")
	kinds.append_array(["caster", "caster", "caster"])
	# Bigger teams on one lane (The Spire): extra minions so the wave still
	# feeds everyone (ModeRules.wave_extra_minions). Casters first, then melee.
	for i in ModeRules.by_size(rules.wave_extra_minions, size, 0):
		kinds.append("caster" if i % 2 == 0 else "melee")
	_wave_look = Minion.look_at_time(Game.match_time)
	for team in Game.alive_teams():
		# Reinforced Wave team buff: this whole wave (every lane) comes out stronger.
		var mults := {}
		if Game.team_systems != null:
			Game.team_systems.take_reinforced_wave(team, mults)
		elif Game.reactor() != null:
			# The Spire's Beacon empowers its holder's next waves.
			Game.reactor().take_wave(team, mults)
		for li in Game.lanes.size():
			# Triangle: each base sends waves down its own two lanes only.
			# (The side lane fills two slots; each team spawns at its own end.)
			if not Game.lanes[li].has_team(team) or map_info[team]["minion_spawns"][li] == null:
				continue
			# Last team standing without a side lane (ModeRules.final_duel_side_lane):
			# nothing left to push toward a knocked-out team.
			if Game.is_eliminated(Game.lanes[li].enemy_of(team)):
				continue
			for i in kinds.size():
				var timer := Game.match_timer(i * SPAWN_STAGGER, _physics_wave_timers)
				timer.timeout.connect(_spawn_minion.bind(kinds[i], team, li, mults))


func _spawn_minion(kind: String, team: int, lane_index := 0, mults := {}) -> void:
	if Game.game_over or lane_index >= Game.lanes.size():
		return
	var lane: Lane = Game.lanes[lane_index]
	# Staggered minions are queued up front: on The Delta, skip them if this
	# team or the one down this lane was knocked out since the wave began.
	if Game.is_eliminated(team) or Game.is_eliminated(lane.enemy_of(team)):
		return
	var spawn = map_info[team]["minion_spawns"][lane_index]
	if spawn == null:
		return
	var m := Minion.new()
	m.configure(kind, team)
	m.look = _wave_look
	m.lane_z = randf_range(-1.2, 1.2)
	m.set_lane(lane)
	# Behind a fallen enemy gate, this team's minions come out as super minions.
	var enemy := lane.enemy_of(team)
	var layout: MapLayout = TRIANGLE if Game.team_count == 3 else THREE_LANE
	var rules := Game.mode_rules()
	var final_duel: bool = Game.in_final_duel() and (rules.final_duel_super_minions if lane.parts.is_empty() else rules.final_duel_side_super_minions)
	if lane.gate_down[enemy] or final_duel or Game.in_overtime():
		m.make_super(layout.super_minion_hp_mult, layout.super_minion_damage_mult)
	if not mults.is_empty():
		m.reinforce(mults["hp"], mults["damage"])
	# Per-mode lane gold (ModeRules.minion_gold_mult; The Delta pays more).
	var gold_mult: float = rules.minion_gold_mult
	if gold_mult != 1.0:
		m.gold_value = int(round(m.gold_value * gold_mult))
	add_child(m)
	m.global_position = spawn + lane.normal_at(lane.progress(spawn)) * m.lane_z


## Lit Hull lighting (map/map_look.gd): near-black space, a warm key light
## with a faint cool fill, AgX tone mapping, ambient occlusion and glow, so
## anything self-lit (team edges, reactors, shots) blooms. Post-processing
## (visuals/post_fx.gd) adds the map's color grade and, at Settings >
## Post-Processing Low or High, ambient occlusion and the ink outline pass.
## The player's Brightness setting (Display, Settings > Brightness) scales
## the whole picture on top.
func _build_environment() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = MapLook.KEY_ANGLES
	sun.shadow_enabled = Display.shadow_quality != 0
	Display.shadows_enabled_changed.connect(sun.set_shadow)
	if Game.presentation:
		SunShadow.fit(sun)
	add_child(sun)

	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.glow_enabled = true
	env.glow_strength = 1.0
	env.glow_bloom = 0.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.adjustment_enabled = true
	env.adjustment_brightness = Display.brightness
	MapLook.apply_environment(env, sun)
	add_child(MapLook.fill_light())
	_env = env
	# Post-processing (visuals/post_fx.gd): ambient occlusion and the ink
	# outline pass at the player's Post-Processing level, and the map's color
	# grade (set in _build_map once the map is known; the practice range,
	# which builds no map, gets its grade here). A headless server builds none
	# of it.
	if Game.presentation:
		if Game.practice == self:
			PostFx.apply_grade(env, "")
		_post_outline = PostFx.outline_pass(self)
		PostFx.sync(env, _post_outline, Display.post_quality)
		Display.post_quality_changed.connect(_on_post_quality_changed)
	else:
		env.ssao_enabled = false
	Display.brightness_changed.connect(_on_brightness_changed)
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)


func _on_brightness_changed(v: float) -> void:
	if _env:
		_env.adjustment_brightness = v


func _on_post_quality_changed(level: int) -> void:
	PostFx.sync(_env, _post_outline, level)


## Leaving the match: stop following the Display settings at once, so a
## change in the frame before this node is freed doesn't reach it.
func retire_match_state() -> void:
	if _loading:  # left while it was still loading
		_loading = false
		Game.offline_loading = false


func _exit_tree() -> void:
	retire_match_state()
	if Display.post_quality_changed.is_connected(_on_post_quality_changed):
		Display.post_quality_changed.disconnect(_on_post_quality_changed)
	if Display.brightness_changed.is_connected(_on_brightness_changed):
		Display.brightness_changed.disconnect(_on_brightness_changed)
