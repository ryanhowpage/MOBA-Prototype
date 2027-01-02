class_name HoldoutMatch
extends "res://core/main.gd"
## Holdout (holdout.tscn, Main menu > Play > Holdout): one to five Voyagers hold
## their Core against twenty waves and four bosses, offline, alone or with bots.
## This scene sets the match up on the map picked on the map screen
## (Game.picked_holdout) and hands it to the HoldoutDirector, which runs the
## waves; the map itself is HoldoutMap's, the numbers are HoldoutRules'.

const SCENE := "res://holdout.tscn"
## Bots on the team by the seat they take, when none were picked.
const TEAM_MAX := 5

var director: HoldoutDirector = null
## What this match has opened so far (HoldoutProgress.held), for the results.
var opened := {}
## The best on this map and difficulty before the match.
var best_before := 0


## Opens Voyager select in the Holdout scene for `map_id` with `size` players.
static func open(from: Node, map_id: String, hard: bool, size: int, failed: Callable) -> void:
	Game.picked_holdout = map_id
	Game.picked_holdout_hard = hard
	Game.picked_team_size = clampi(size, 1, TEAM_MAX)
	Game.picked_champion = null
	MatchLoading.change(from, SCENE, HoldoutRules.get_rules().map_named(map_id).display_name, failed)


func _ready() -> void:
	FirstMatches.leave()
	Game.reset()
	LeavePrompt.preload_menu()
	if Game.picked_champion == null:
		_open_select()
		return
	_start_match()


func map_data() -> HoldoutMapData:
	var rules := HoldoutRules.get_rules()
	var m := rules.map_named(Game.picked_holdout)
	return m if m != null else rules.maps[0]


## Voyager select for the picked map (main.gd opens its own for the others).
func _open_select(mark := "") -> void:
	var select := HoldoutSelect.new()
	select.map = map_data()
	select.setup = SETUP
	select.marked = mark
	select.confirmed.connect(_on_champion_confirmed.bind(select))
	add_child(select)


## The Voyagers on the team: yours, then the ones picked for the bots, then
## random ones.
static func lineup(pick: ChampionData, size: int, mates: Array, all: Array) -> Array:
	var out := [pick]
	for m in mates:
		if m is ChampionData and not out.has(m) and out.size() < size:
			out.append(m)
	var rest := all.filter(func(d): return not out.has(d))
	rest.shuffle()
	while out.size() < size and not rest.is_empty():
		out.append(rest.pop_back())
	return out


func _start_match() -> void:
	Game.reset()
	Game.world = self
	Game.team_count = 2
	var data := map_data()
	var rules := HoldoutRules.get_rules()
	director = HoldoutDirector.new()
	Game.holdout = director
	Game.map_id = data.map_id()
	var loading := _show_loading(data.display_name)
	if not await loading.step(3, "Preparing Teams"):
		return
	var row := lineup(Game.picked_champion, _team_size(), Game.picked_bot_champions[0], ChampionSelect.find_champions())
	loading.lineups([row])
	if not await loading.step(12, "Preparing Environment"):
		return
	FxDirector.attach(self)
	CombatText.attach(self)
	_build_environment()
	if not await loading.step(22, "Building Map"):
		return
	_build_holdout(data, rules)
	if not await loading.step(50, "Preparing Teams"):
		return

	var team := _spawn_team(Game.TEAM_BLUE, row)
	var player: Champion = team[0]
	player.is_player = true
	player.player_name = PlayerProfile.player_name()
	player.set_meta("ward_look", AccountProgress.worn_style("ward"))
	Game.player = player
	for c in team:
		c.relic_loadout = Relics.default_loadout(c.data.champion_class)
		give_spells(c)
		c.gold = rules.start_gold
	var mine: Array = Game.picked_relics.map(func(id): return Relics.by_id(id)).filter(func(r): return r != null)
	if mine.size() == 3:
		player.relic_loadout = mine
	give_spells(player, Game.picked_spells)
	ReactorPage.assign(player, Game.picked_reactor_page)
	player.hp = player.max_hp
	player.mana = player.max_mana
	for i in range(1, team.size()):
		add_child(_holdout_bot(team[i], i, team.size()))

	add_child(director)
	director.setup(data, Game.picked_holdout_hard, team.size())
	director.wave_over.connect(_on_wave_over)
	opened = {}
	best_before = HoldoutProgress.best(data.id, director.hard)

	if not await loading.step(71, "Preparing Match Interface"):
		return
	_build_screens(player)
	if not await loading.warm([row]):
		return
	_finish_loading(loading)
	_started = true
	add_to_group(AudioSettings.LEAVE_GROUP)
	_play_intro()


func _holdout_bot(champ, slot: int, size: int) -> HoldoutBot:
	var ai := HoldoutBot.new()
	ai.champ = champ
	ai.stagger_decisions(slot, size)
	ai.hold_z = BOT_HOLD_Z[slot % BOT_HOLD_Z.size()]
	return ai


func _build_screens(player: Champion) -> void:
	var cam := CameraRig.new()
	cam.follow = player
	add_child(cam)
	Game.camera = cam
	var controller := PlayerController.new()
	controller.champ = player
	controller.cam = cam
	add_child(controller)
	var hud := HoldoutHud.new()
	hud.champ = player
	hud.director = director
	add_child(hud)
	controller.hud = hud
	_match_hud = hud
	add_child(PerfCounter.new())
	add_child(Synergies.new())
	hud.minimap_move.connect(controller.minimap_move)


func _build_holdout(data: HoldoutMapData, rules: HoldoutRules) -> void:
	_map_size = _team_size()
	if _env != null and Game.presentation:
		PostFx.apply_grade(_env, Game.map_id)
	Game.rules = TEAM_RULES
	# The purse stays empty (waves pay without the pool's share): ruins read it.
	Game.pool = TeamPool.new(TEAM_RULES)
	map_info = HoldoutMap.build(self, data, rules.reactor)
	FxLights.mark_ground(self)


func _team_size() -> int:
	return clampi(Game.picked_team_size if Game.picked_team_size > 0 else TEAM_MAX, 1, TEAM_MAX)


func _physics_process(delta: float) -> void:
	if Game.game_over or not _started:
		return
	director.tick(delta)


func _on_wave_over(wave: int) -> void:
	opened.merge(HoldoutProgress.held(director.map.id, director.hard, wave), true)


## There is nobody to surrender to: Leave Match ends it.
func can_surrender() -> bool:
	return false


func leave_note() -> String:
	return "Back to the main menu. The maps you opened stay open."
