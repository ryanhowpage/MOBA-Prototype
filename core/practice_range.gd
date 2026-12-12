class_name PracticeRange
extends "res://core/main.gd"
## The Practice Range (practice.tscn, Main menu > Practice Range): an offline
## sandbox for trying Voyager kits. An empty deck with no towers, minions or
## fog, a row of training dummies (entities/training_dummy.gd: stationary,
## moving, shielded, healing, and one that fights back), and the practice
## panel (ui/practice_panel.gd, F4) to swap Voyagers instantly, turn off
## cooldowns and mana costs, set level and gold, shop anywhere for free,
## toughen the dummies, spawn ally or enemy bots, and read the damage,
## healing and shield of each ability with a DPS meter (core/practice_log.gd).
##
## Everything still runs through the normal simulation (Champion, BotAI,
## AbilityRunner); the cheats only top up cooldowns, mana and gold each frame.
## Swapping Voyager or lowering the level reloads the scene; the settings,
## items and bots carry over in the static vars below.

## Where things stand on the deck (the lane runs along X).
const PLAYER_HOME := Vector3(-14, 0, 0)
const ENEMY_HOME := Vector3(26, 0, 0)
const DUMMY_X := 2.0
const DUMMY_SPACING := 4.5
## Gold that Free items keeps you at.
const FREE_GOLD := 99999

## Settings that outlive a reload (Voyager swap, level down, restart).
static var no_cooldowns := false
static var infinite_mana := false
## Every dummy (not just the fighter) fires Training Bolt at you in range.
static var dummies_cast := false
static var free_items := false
static var level := 1
static var gold := 0
## Kinetic and Energy Resist of every dummy, and their health multiplier.
static var dummy_resist := 0.0
static var dummy_hp_mult := 1.0
## Item ids the player held when the scene last reloaded (put back on start).
static var carried_items: Array = []
## Bots to put back on start: [team, ChampionData] each.
static var carried_bots: Array = []
## The Voyager practiced last (the menu reopens the range with it).
static var last_pick: ChampionData = null

var meter := PracticeLog.new()
var player: Champion = null
var dummies: Array = []
## [Champion, BotAI] for every bot spawned from the panel.
var bots: Array = []
## Pair bonds; rebuilt whenever bots join or leave.
var synergies: Synergies = null
var panel = null


func _ready() -> void:
	Game.reset()
	LeavePrompt.preload_menu()
	if Game.picked_champion == null:
		var all := ChampionSelect.find_champions()
		if all.is_empty():
			push_error("Practice Range: no Voyagers found in data/")
			return
		Game.picked_champion = all[0]
	_start_match()


func _start_match() -> void:
	Game.reset()
	Game.world = self
	Game.team_count = 2
	Game.practice = self
	var loading := _show_loading(_range_title())
	var rows := [[Game.picked_champion]]
	loading.lineups(rows)
	if not await loading.step(8, "Preparing " + _range_title()):
		return
	FxDirector.attach(self)
	CombatText.attach(self)
	_build_environment()
	if not await loading.step(30, "Building Arena"):
		return
	_build_arena()
	if not await loading.step(54, "Preparing Training Dummies"):
		return

	player = _spawn_champion(Game.picked_champion, Game.TEAM_BLUE)
	player.is_player = true
	player.player_name = PlayerProfile.player_name()
	player.relic_loadout = Relics.default_loadout(player.data.champion_class)
	give_spells(player, Game.picked_spells)
	Game.player = player
	meter.tracked = player

	_prepare_targets()

	var cam := CameraRig.new()
	cam.follow = player
	add_child(cam)
	Game.camera = cam

	var controller := PlayerController.new()
	controller.champ = player
	controller.cam = cam
	add_child(controller)

	synergies = Synergies.new()
	add_child(synergies)

	var hud := Hud.new()
	hud.champ = player
	hud.enemy = dummies[0]
	add_child(hud)
	controller.hud = hud
	hud.minimap_move.connect(controller.minimap_move)
	hud.team_buff_pressed.connect(controller.start_team_buff)

	_prepare_session(hud)
	if not await loading.warm(rows):
		return
	_finish_loading(loading)
	_started = true
	# Settings (Esc) shows Leave Match and Quit To Desktop here too.
	add_to_group(AudioSettings.LEAVE_GROUP)


func _range_title() -> String:
	return "Practice Range"


func _prepare_targets() -> void:
	for k in TrainingDummy.NAMES.size():
		_spawn_dummy(k, (k - (TrainingDummy.NAMES.size() - 1) * 0.5) * DUMMY_SPACING)


func _prepare_session(_hud: Hud) -> void:
	last_pick = Game.picked_champion
	# Put back what the last reload carried.
	_raise_to(player, level)
	_restore_items()
	for b in carried_bots:
		if b[1] is ChampionData:
			add_bot(b[0], b[1])
	if not free_items:
		player.gold = gold
	panel = PracticePanel.new()
	panel.practice = self
	add_child(panel)


## The deck: the Spire's nebula floor and center strip, a docking pad at
## each end (no turrets), one lane for the bots, and the Spire's rim wall.
func _build_arena() -> void:
	LaneMap._ground(self)
	LaneMap.edge(self)
	_pad(PLAYER_HOME, Game.TEAM_BLUE)
	_pad(ENEMY_HOME, Game.TEAM_RED)
	var lane := Lane.new("Range", PackedVector3Array([PLAYER_HOME, ENEMY_HOME]), 7.0)
	map_info = {
		Game.TEAM_BLUE: {"fountain": PLAYER_HOME, "minion_spawn": PLAYER_HOME, "minion_spawns": [PLAYER_HOME], "lanes": [0]},
		Game.TEAM_RED: {"fountain": ENEMY_HOME, "minion_spawn": ENEMY_HOME, "minion_spawns": [ENEMY_HOME], "lanes": [0]},
		"lanes": [lane],
	}
	Game.lanes = [lane]
	Game.map_id = MatchSetup.MAP_SPIRE
	Game.map_half = Vector2(Game.MAP_HALF_X, Game.MAP_HALF_Z)
	Game.floor_size = LaneMap.FLOOR_SIZE
	Game.map_info = map_info


func _pad(pos: Vector3, t: int) -> void:
	var col := Game.team_color(t)
	var disc := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = Champion.FOUNTAIN_RADIUS
	cyl.bottom_radius = Champion.FOUNTAIN_RADIUS
	cyl.height = 0.04
	disc.mesh = cyl
	disc.position = pos + Vector3(0, 0.03, 0)
	disc.material_override = Unit.make_ground_mat(Color(col, 0.08))
	add_child(disc)
	var rim := MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = Champion.FOUNTAIN_RADIUS - 0.1
	ring.outer_radius = Champion.FOUNTAIN_RADIUS + 0.05
	rim.mesh = ring
	rim.position = pos + Vector3(0, 0.05, 0)
	rim.scale.y = 0.3
	rim.material_override = DarkRelay.glow_mat(col, 2.0)
	rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rim)


func _spawn_dummy(k: int, z: float) -> TrainingDummy:
	var d := TrainingDummy.make(k, dummy_resist, dummy_hp_mult)
	var at := Vector3(DUMMY_X, 0, z)
	d.home = at
	d.spawn_point = at
	add_child(d)
	d.global_position = at
	d._last_pos = at
	d.face_point(PLAYER_HOME)
	dummies.append(d)
	return d


# --------------------------------------------------------------- no waves

func _physics_process(_delta: float) -> void:
	pass


func _process(_delta: float) -> void:
	if not _started or player == null or not is_instance_valid(player):
		return
	if no_cooldowns:
		for k in player.cooldowns.keys():
			player.cooldowns[k] = 0.0
			var a = player.abilities.get(k)
			if a != null and a.charges > 1:
				player.charges[k] = a.charges
		player.spell_cooldowns.fill(0.0)
		if player.inventory != null:
			player.inventory.active_cooldowns.clear()
	if infinite_mana:
		player.mana = player.max_mana
	if free_items:
		player.gold = FREE_GOLD


func _unhandled_input(event: InputEvent) -> void:
	# F1 here opens the Voyager list on the panel instead of champion select.
	if _started and Keybinds.pressed(event, "champion_select"):
		get_viewport().set_input_as_handled()
		change_voyager()
		return
	super._unhandled_input(event)


## Settings > Change Voyager here opens the Voyager list on the panel.
func change_voyager() -> void:
	if panel != null:
		panel.show_panel()


## Settings > Leave Match's tooltip.
func leave_note() -> String:
	return "Back to the main menu."


## Settings > Leave Match: back to the main menu. Bots and items stay
## behind; the next visit starts fresh with the last Voyager.
func leave_match() -> void:
	carried_items = []
	carried_bots = []
	super.leave_match()


# ----------------------------------------------------- panel actions

## True while Free items is on: the shop opens anywhere and costs nothing.
func shop_anywhere() -> bool:
	return free_items


func set_free_items(on: bool) -> void:
	free_items = on
	if not on and player != null:
		player.gold = gold


func set_gold(amount: int) -> void:
	gold = maxi(0, amount)
	if player != null and not free_items:
		player.gold = gold


## Swaps to Voyager `d`: the range reloads with it, keeping the settings,
## the items and the bots.
func swap_to(d: ChampionData) -> void:
	if d == null:
		return
	Game.picked_champion = d
	restart()


## Reloads the range as it is now (Voyager, level, items, bots).
func restart() -> void:
	_carry_over()
	get_tree().reload_current_scene()


## Raises the player to `lv`; a lower level reloads the range at it.
func set_level(lv: int) -> void:
	lv = clampi(lv, 1, Champion.max_level())
	if lv < player.level:
		level = lv
		restart()
		return
	level = lv
	_raise_to(player, lv)


## Levels `c` up to `lv` (skill points to spend as usual).
static func _raise_to(c, lv: int) -> void:
	while c.level < mini(lv, Champion.max_level()):
		c._level_up()
	c.xp = 0.0
	c.hp = c.max_hp
	c.mana = c.max_mana


## Clears every item but the ward.
func clear_items() -> void:
	for i in player.inventory.slots.size():
		player.inventory.slots[i] = null
	player.recalculate_stats()
	player.inventory_changed.emit(player)


func set_dummy_toughness(resist: float, hp_mult: float) -> void:
	dummy_resist = resist
	dummy_hp_mult = hp_mult
	for d in dummies:
		if is_instance_valid(d):
			d.set_toughness(resist, hp_mult)


func reset_dummies() -> void:
	for d in dummies:
		if is_instance_valid(d):
			d.kills_taken = 0
			d.global_position = d.home
			d.reset_dummy()


## Adds a bot playing `d` on `team` (blue: with you, red: against you) at
## its pad, at your level, run by the normal bot AI.
func add_bot(team: int, d: ChampionData) -> Champion:
	var side := bots.filter(func(b): return is_instance_valid(b[0]) and b[0].team == team).size()
	var c := _spawn_champion(d, team, Vector3(0, 0, (side % 2 * 2 - 1) * (1.5 + side)))
	c.relic_loadout = Relics.default_loadout(d.champion_class)
	give_spells(c)
	_raise_to(c, player.level if player != null else level)
	var ai := BotAI.new()
	ai.champ = c
	ai.hold_z = BOT_HOLD_Z[side % BOT_HOLD_Z.size()]
	ai.lane = Game.lanes[0]
	add_child(ai)
	bots.append([c, ai])
	if synergies != null:
		synergies.rebuild()
	return c


func clear_bots() -> void:
	for b in bots:
		for n in b:
			if is_instance_valid(n):
				n.queue_free()
	bots.clear()
	if synergies != null:
		synergies.rebuild()


## Voyagers in play (you and the bots), so the panel can skip them.
func voyagers_in_play() -> Array:
	var out := [player.data]
	for b in bots:
		if is_instance_valid(b[0]):
			out.append(b[0].data)
	return out


func _carry_over() -> void:
	carried_items = []
	if player != null and is_instance_valid(player) and player.inventory != null:
		for it in player.inventory.slots:
			if it != null:
				carried_items.append(it.id)
	carried_bots = []
	for b in bots:
		if is_instance_valid(b[0]):
			carried_bots.append([b[0].team, b[0].data])


func _restore_items() -> void:
	if carried_items.is_empty():
		return
	var had: int = player.gold
	for id in carried_items:
		player.gold = FREE_GOLD
		player.order_buy(id)
	player.gold = had
	carried_items = []
