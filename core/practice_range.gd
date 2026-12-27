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
## Swapping Voyager reloads the scene; the settings,
## items and bots carry over in the static vars below.

## Where things stand on the deck (the lane runs along X).
const PLAYER_HOME := Vector3(-14, 0, 0)
const ENEMY_HOME := Vector3(26, 0, 0)
const DUMMY_X := 2.0
const DUMMY_SPACING := 4.5
## Gold that Free items keeps you at.
const FREE_GOLD := 99999

## Settings that outlive a reload (Voyager swap, restart).
static var no_cooldowns := false
static var infinite_mana := false
## Keep the regular H-key preference through range reloads and Reset Everything.
static var _saved_last_hit_helper = null
## Every dummy (not just the fighter) fires Training Bolt at you in range.
static var dummies_cast := false
static var free_items := false
static var level := 1
static var gold := 0
## Kinetic and Energy Resist of every dummy, and their health multiplier.
static var dummy_resist := 0.0
static var dummy_hp_mult := 1.0
## Slots (including gaps), stack sizes and the ward survive a scene reload.
static var carried_counts: Array = []
static var carried_ward: ItemData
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
	FirstMatches.leave()
	Game.use_recommended_reactor_page()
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

	player = _spawn_champion(Game.picked_champion, Game.TEAM_BLUE, Vector3.ZERO, AccountProgress.worn_skin(Game.picked_champion))
	player.is_player = true
	player.player_name = PlayerProfile.player_name()
	player.set_meta("ward_look", AccountProgress.worn_style("ward"))
	player.relic_loadout = Relics.default_loadout(player.data.champion_class)
	give_spells(player, Game.picked_spells)
	ReactorPage.assign(player, {} if self is Tutorial else Game.picked_reactor_page)
	player.hp = player.max_hp
	player.mana = player.max_mana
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

	var hud := Hud.new()
	hud.champ = player
	hud.enemy = dummies[0]
	add_child(hud)
	add_child(PerfCounter.new())
	controller.hud = hud
	synergies = Synergies.new()
	add_child(synergies)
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


func _prepare_session(hud: Hud) -> void:
	if _saved_last_hit_helper == null:
		_saved_last_hit_helper = Game.last_hit_helper
	_restore_dummies(hud)
	last_pick = Game.picked_champion
	# Put back what the last reload carried.
	_raise_to(player, level)
	_restore_items()
	for b in carried_bots:
		if b[1] is ChampionData:
			add_bot(b[0], b[1])
	if not free_items:
		player.gold = gold
	_restore_world()
	panel = PracticePanel.new()
	panel.practice = self
	panel.hud = hud
	add_child(panel)


## The arena: the Spire's deck and center strip, a docking pad at
## each end (no turrets), a firing line and range rulers by the dummies,
## one lane for the bots, and the Spire's rim wall.
func _build_arena() -> void:
	LaneMap._ground(self)
	LaneMap.edge(self)
	_pad(PLAYER_HOME, Game.TEAM_BLUE)
	_pad(ENEMY_HOME, Game.TEAM_RED)
	# Firing line under the dummy row and range rulers down both sides.
	var row_half := (TrainingDummy.NAMES.size() - 1) * 0.5 * DUMMY_SPACING
	PracticeDeck.markings(self, DUMMY_X, row_half, signf(PLAYER_HOME.x - DUMMY_X))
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


## A Lit Hull docking pad (visuals/practice_deck.gd), no turret.
func _pad(pos: Vector3, t: int) -> void:
	PracticeDeck.pad(self, pos, t)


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
	_tick_voyager()
	_tick_world(_delta)
	if no_cooldowns:
		reset_cooldowns()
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


## Both Settings and the leave prompt return through this method.
func _to_main_menu() -> bool:
	if not super._to_main_menu():
		return false
	_clear_visit()
	if _saved_last_hit_helper != null:
		Game.last_hit_helper = _saved_last_hit_helper
		_saved_last_hit_helper = null
	return true


func _clear_visit() -> void:
	_clear_dummy_visit()
	carried_items = []
	carried_counts = []
	carried_ward = null
	carried_bots = []
	_clear_voyager_toggles()
	no_cooldowns = false
	infinite_mana = false
	free_items = false
	level = 1
	gold = 0
	_reset_world()


# ----------------------------------------------------- panel actions

## True while Free items is on: the shop opens anywhere and costs nothing.
func shop_anywhere() -> bool:
	return free_items


func set_free_items(on: bool) -> void:
	if free_items == on:
		return
	if is_instance_valid(player):
		if on:
			gold = player.gold
		else:
			player.gold = gold
			player.inventory._undo.clear()
	free_items = on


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
	_reload_match()


## Change the live Voyager's level without rebuilding the range.
func set_level(lv: int) -> void:
	level = clampi(lv, 1, Champion.max_level())
	if level < player.level:
		_lower_to(player, level)
	else:
		_raise_to(player, level)


## Keep eligible talents and learned ranks, preferring earlier unlocks when
## several skills qualify but the new level cannot pay for all of them.
static func _lower_to(c: Champion, lv: int) -> void:
	c.level = lv
	c.xp = 0.0
	for tier in c.talent_picks.keys():
		if tier > lv:
			c.talent_picks.erase(tier)
	c.skill_points = lv - c.talent_picks.size()
	var learned := c.ranks.duplicate()
	for key in c.ability_order:
		c.ranks[key] = 1 if key == "R" and c.data.free_ult_rank else 0
	for unlock in range(1, lv + 1):
		for key in c.ability_order:
			while c.skill_points > 0 and c.ranks[key] < learned[key] and c.next_rank_level(key) == unlock:
				c.ranks[key] += 1
				c.skill_points -= 1
	# Stat picks are only legal after all available ranks and talents.
	for id in c.stat_point_picks.keys():
		var keep := mini(c.stat_point_picks[id], c.skill_points) if c.has_leftover_point() else 0
		if keep > 0:
			c.stat_point_picks[id] = keep
			c.skill_points -= keep
		else:
			c.stat_point_picks.erase(id)
	for key in c.ability_order:
		c._refresh_ability(key)
	c.recalculate_stats()
	if c.alive:
		c.hp = c.max_hp
		c.mana = c.max_mana


## Levels `c` up to `lv` (skill points to spend as usual).
static func _raise_to(c, lv: int) -> void:
	while c.level < mini(lv, Champion.max_level()):
		c._level_up()
	c.xp = 0.0
	if c.alive:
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
	ai.fixed_post = PLAYER_HOME.lerp(ENEMY_HOME, 0.5)
	# The post leash is half the awareness range. Give practice fights
	# more room than the tutorial duel while keeping both pads outside it.
	ai.awareness_range = 24.0
	ai.hold_z = BOT_HOLD_Z[side % BOT_HOLD_Z.size()]
	ai.lane = Game.lanes[0]
	add_child(ai)
	bots.append([c, ai])
	if synergies != null:
		synergies.rebuild()
	return c


func clear_bots() -> void:
	for b in bots:
		var bot: Champion = b[0]
		if is_instance_valid(bot):
			_remove_bot_effects(bot)
			# Detach now so _exit_tree unregisters the bot before the
			# bond rebuild and a deferred _spawn_pet sees no parent.
			bot.queue_free()
			remove_child(bot)
		if is_instance_valid(b[1]):
			b[1].queue_free()
	bots.clear()
	if synergies != null:
		synergies.rebuild()


## Abilities put their units, pickups and zones directly on the deck.
## Detach them immediately so barriers and other registries clear this frame.
func _remove_bot_effects(bot: Champion) -> void:
	for node in get_children():
		var owned: bool = node.get("maker") == bot or node.get("owner_champ") == bot \
			or node.get("caster") == bot or node.get("owner_unit") == bot or node.get("dropper") == bot
		# A Mirage decoy can copy another Voyager. Its maker takes priority.
		if node is Decoy and node.maker == null:
			owned = node.source == bot
		elif node is Projectile or node is SignalHop:
			owned = node.source == bot
		if not owned:
			continue
		if node is Unit:
			_remove_range_unit(node)
		else:
			node.queue_free()
		remove_child(node)


## Voyagers in play (you and the bots), so the panel can skip them.
func voyagers_in_play() -> Array:
	var out := [player.data]
	for b in bots:
		if is_instance_valid(b[0]):
			out.append(b[0].data)
	return out


func _carry_over() -> void:
	_carry_dummies()
	if is_instance_valid(player):
		level = player.level
		if not free_items:
			gold = player.gold
	carried_items = []
	if player != null and is_instance_valid(player) and player.inventory != null:
		carried_items = player.inventory.slots.duplicate()
		carried_counts = player.inventory.counts.duplicate()
		carried_ward = player.inventory.ward
	carried_bots = []
	for b in bots:
		if is_instance_valid(b[0]):
			carried_bots.append([b[0].team, b[0].data])


func _restore_items() -> void:
	if carried_items.is_empty():
		return
	var inv := player.inventory
	inv.slots = carried_items
	inv.counts = carried_counts
	inv.ward = carried_ward
	carried_items = []
	carried_counts = []
	carried_ward = null
	inv._undo.clear()
	inv.notify_changed()


# ----- A: Voyager tools

static var invulnerable := false
static var lock_health := false


func _clear_voyager_toggles() -> void:
	invulnerable = false
	lock_health = false


func _tick_voyager() -> void:
	if lock_health and player.alive:
		player.hp = player.max_hp


## Block damage to the player while keeping hit events and crowd control.
func set_invulnerable(on: bool) -> void:
	invulnerable = on


## Refill health each frame without preventing damage or death.
func set_lock_health(on: bool) -> void:
	lock_health = on


## Restore health and mana and cleanse crowd control.
func refill() -> void:
	if player.alive:
		player.cleanse(0.0)
		player.hp = player.max_hp
		player.mana = player.max_mana


## Cancel the current action and move to a walkable spot on the deck.
func teleport_to(point: Vector3) -> void:
	if not player.alive:
		return
	player.cancel_recall()
	player.cancel_charge()
	player.end_beam_channel()
	player.cancel_dash()
	player.knocked = false
	player.stop()
	player.teleport_to(Game.clamp_near(player.global_position, point))
	player._last_pos = player.global_position


## Respawn immediately at the home pad if dead.
func revive() -> void:
	player.revive_now()


## Die with the normal respawn timer and no kill credit.
func kill_self() -> void:
	if player.alive:
		player.last_hit_by = null
		player.hp = 0.0
		player.die(null)


## Refund all skill, talent and stat picks at the current level.
func reset_skills() -> void:
	player.talent_picks.clear()
	player.stat_point_picks.clear()
	player.skill_points = player.level
	for key in player.ranks:
		player.ranks[key] = 1 if key == "R" and player.data.free_ult_rank else 0
		player._refresh_ability(key)
	player.recalculate_stats()


## Add to the actual wallet, including earnings and purchases since the last edit.
func add_gold(amount: int) -> void:
	if not free_items:
		set_gold(player.gold + amount)


## Zero the wallet restored when Free Items is switched off.
func reset_gold() -> void:
	set_gold(0)


## Return this Voyager's saved builds in reverse creation order.
func saved_build_names() -> PackedStringArray:
	var names := PackedStringArray()
	for path in SavedBuilds.paths_for(player.data):
		names.append(path.name)
	names.reverse()
	return names


## Equip the newest matching build's completed items for free, anywhere.
func load_build(build_name: String) -> bool:
	var paths := SavedBuilds.paths_for(player.data)
	paths.reverse()
	for path in paths:
		if path.name != build_name:
			continue
		clear_items()
		var was_free := free_items
		free_items = true
		var had := player.gold
		for id in ChampionBuilds.path_items(path):
			var item := Shop.get_item(id)
			if item != null and item.tier == "completed":
				player.gold = FREE_GOLD
				player.order_buy(id)
		player.gold = had
		free_items = was_free
		# A practice load must not be refundable for real gold.
		player.inventory._undo.clear()
		return true
	return false


## Start a clean session with the current Voyager.
func reset_everything() -> void:
	Game.last_hit_helper = false
	_clear_visit()
	_reload_match()


## Reset active and alternate form abilities, spells and item actives.
func reset_cooldowns() -> void:
	for key in player.inactive_cooldowns:
		player.inactive_cooldowns[key] = 0.0
	for key in player.cooldowns:
		player.cooldowns[key] = 0.0
		var a = player.abilities.get(key)
		if a != null and a.charges > 1:
			player.charges[key] = a.charges
	player.spell_cooldowns.fill(0.0)
	ReactorPage.reset_cooldowns(player)
	if player.inventory != null:
		player.inventory.active_cooldowns.clear()


# ----- C: Placeable training dummies

const MAX_DUMMIES := 16
const DUMMY_BASE := {
	"kind": TrainingDummy.Kind.STATIONARY, "team": Game.TEAM_RED, "level": 1,
	"hp": TrainingDummy.BASE_HP, "k_res": 0.0, "e_res": 0.0,
	"move_speed": TrainingDummy.STRAFE, "casts": false, "walks": false,
}
static var dummy_defaults := DUMMY_BASE.duplicate()
static var carried_dummies: Array = []
# An empty layout is a valid choice, distinct from the first visit.
static var _has_dummy_layout := false
var _dummy_hud: Hud


## Places one target at the nearest walkable deck point, up to the range cap.
func place_dummy(settings: Dictionary, point: Vector3) -> TrainingDummy:
	if dummies.size() >= MAX_DUMMIES:
		return null
	var config := dummy_defaults.duplicate()
	config.merge(settings, true)
	if config.kind == TrainingDummy.Kind.MOVING and not settings.has("walks"):
		config.walks = true
	var d := TrainingDummy.make_with(config)
	var at := Game.push_out_of_rocks(Game.clamp_near(PLAYER_HOME, point), d.radius)
	d.home = at
	d.spawn_point = at
	add_child(d)
	d.global_position = at
	d._last_pos = at
	d.face_point(PLAYER_HOME if d.team == Game.TEAM_RED else ENEMY_HOME)
	dummies.append(d)
	_sync_dummy_hud()
	return d


## Gets a detached settings dictionary, or an empty one for a stale selection.
func dummy_settings(d) -> Dictionary:
	return d.settings() if is_instance_valid(d) and dummies.has(d) else {}


## Edits a selected target in place and refills its health.
func set_dummy_settings(d, settings: Dictionary) -> void:
	if is_instance_valid(d) and dummies.has(d):
		d.apply_settings(settings)


## Unregisters the target immediately, without awarding a takedown.
func remove_dummy(d) -> void:
	if not is_instance_valid(d) or not dummies.has(d):
		return
	dummies.erase(d)
	_sync_dummy_hud()
	d.alive = false
	d.targetable = false
	remove_child(d)
	d.queue_free()


## Clears the deck of dummies, leaving the player and bots alone.
func remove_all_dummies() -> void:
	for d in dummies.duplicate():
		remove_dummy(d)


## Recreates the original five targets at their original spacing.
func restore_default_row() -> void:
	remove_all_dummies()
	_prepare_targets()
	_sync_dummy_hud()


## Copies the adjustable stats and behavior, preserving each kind and team.
func copy_settings_to_all(settings: Dictionary) -> void:
	var changes := settings.duplicate()
	changes.erase("kind")
	changes.erase("team")
	for d in dummies:
		if is_instance_valid(d):
			d.apply_settings(changes)


## Restores health without clearing effects or moving the target.
func refill_dummy(d) -> void:
	if is_instance_valid(d) and dummies.has(d):
		d.hp = d.max_hp
		if d.kind == TrainingDummy.Kind.SHIELDED:
			d.shield = TrainingDummy.SHIELD_AMOUNT
			d.shield_time = 9999.0
			d._no_shield_for = 0.0


## Picks the nearest dummy on the ground, breaking ties in placement order.
func dummy_near(point: Vector3, radius := 1.5) -> TrainingDummy:
	var best: TrainingDummy = null
	for d in dummies:
		if not is_instance_valid(d):
			continue
		var distance := Game.flat_dist(point, d.global_position)
		if distance <= radius and (best == null or distance < radius):
			best = d
			radius = distance
	return best


func _sync_dummy_hud() -> void:
	if is_instance_valid(_dummy_hud):
		_dummy_hud.enemy = dummies[0] if not dummies.is_empty() else null


func _carry_dummies() -> void:
	carried_dummies = []
	_has_dummy_layout = true
	for d in dummies:
		if not is_instance_valid(d):
			continue
		carried_dummies.append({"settings": d.settings(), "position": d.global_position, "home": d.home})


func _restore_dummies(hud: Hud) -> void:
	_dummy_hud = hud
	if not _has_dummy_layout and carried_dummies.is_empty():
		return
	# The original row seeds the HUD before this hook, even for an empty reload.
	remove_all_dummies()
	for saved in carried_dummies:
		var d := place_dummy(saved.settings, saved.home)
		if d != null:
			d.global_position = d.walk_destination(saved.position)
			d._last_pos = d.global_position
	carried_dummies = []
	_has_dummy_layout = false


func _clear_dummy_visit() -> void:
	PracticePanel.place_kind = TrainingDummy.Kind.FIGHTER
	PracticePanel.place_team = Game.TEAM_RED
	carried_dummies = []
	_has_dummy_layout = false
	dummy_defaults = DUMMY_BASE.duplicate()
	dummy_resist = 0.0
	dummy_hp_mult = 1.0
	dummies_cast = false


## Resets placement defaults and the global cast override, then restores the row.
func _reset_dummies_to_default() -> void:
	_clear_dummy_visit()
	restore_default_row()


# ----- B: Game clock, minion waves and practice turrets

static var auto_waves := false
static var wave_side := 0 # Both, allies, enemies.
static var wave_kind := 0 # Normal, cannon, super.
static var freeze_minions := false
static var minions_ignore_you := false
static var practice_turrets := false
static var turrets_never_die := false
static var clock_paused := false

const RANGE_WAVE_DELAY := 3.0


# Keep practice-only rules out of normal matches and the tutorial.
class RangeMinion extends Minion:
	func _may_fight(e) -> bool:
		if PracticeRange.minions_ignore_you and e == Game.player:
			return false
		return super._may_fight(e)

	func _tick_combat(delta: float) -> void:
		# Taunts and direct orders can bypass normal target acquisition.
		if PracticeRange.minions_ignore_you and attack_target == Game.player:
			cancel_attack()
			attack_target = null
		super._tick_combat(delta)

	func _process(delta: float) -> void:
		if PracticeRange.freeze_minions or PracticeRange.clock_paused:
			# Keep burns and health bars live, but skip walking, knockback,
			# crowd separation and attacks.
			_tick_status(delta)
			if Game.presentation:
				_update_bar()
			return
		super._process(delta)


class RangeTower extends Tower:
	func _on_lethal(_killer) -> bool:
		if not PracticeRange.turrets_never_die:
			return false
		hp = max_hp
		return true


# Only the range display freezes. Combat timestamps always use Game.match_time.
var _paused_at := 0.0
var _paused_seconds := 0.0


func _restore_world() -> void:
	_paused_at = Game.match_time
	_wave_timer = RANGE_WAVE_DELAY
	if practice_turrets:
		set_practice_turrets(true)


func _tick_world(delta: float) -> void:
	if not auto_waves or clock_paused or Game.game_over:
		return
	_wave_timer -= delta
	while _wave_timer <= 0.0:
		_wave_timer += WAVE_INTERVAL
		spawn_wave_now()


## Start a fresh countdown when automatic waves are switched on.
func set_auto_waves(on: bool) -> void:
	if on and not auto_waves:
		_wave_timer = RANGE_WAVE_DELAY
	auto_waves = on


## Send a full wave immediately. Manual waves leave the automatic timer alone.
func spawn_wave_now() -> void:
	_wave_count += 1
	_send_range_wave()


func _send_range_wave() -> void:
	# Practice uses the default mode's three melee, three casters and
	# every third wave's cannon. Super uses the same multipliers as a gate.
	var kinds := ["melee", "melee", "melee"]
	if wave_kind != 0 or _wave_count % CANNON_EVERY == 0:
		kinds.append("cannon")
	kinds.append_array(["caster", "caster", "caster"])
	for team in Game.teams():
		if (wave_side == 1 and team != Game.TEAM_BLUE) or (wave_side == 2 and team != Game.TEAM_RED):
			continue
		var lane: Lane = Game.lanes[0]
		for i in kinds.size():
			var m := RangeMinion.new()
			m.configure(kinds[i], team)
			m.set_lane(lane)
			if wave_kind == 2:
				m.make_super(THREE_LANE.super_minion_hp_mult, THREE_LANE.super_minion_damage_mult)
			# Start in ranks instead of queuing timers that could outlive Clear.
			m.lane_z = float(i % 3 - 1) * 1.2
			var spawn: Vector3 = map_info[team].minion_spawn
			m.position = spawn + Vector3(-m.lane_dir * floori(i / 3.0) * 1.4, 0, -m.lane_z)
			add_child(m)


## Clear the lane without triggering deaths, last-hit rewards or XP.
func kill_all_minions() -> void:
	for u in Game.units.duplicate():
		if is_instance_valid(u) and u is Minion:
			if is_instance_valid(u.stow_rider) and u.stow_rider.stow_carrier == u:
				StowawayKit.leave(u.stow_rider, false)
			_remove_range_unit(u)


func _remove_range_unit(u: Unit) -> void:
	u.alive = false
	u.targetable = false
	u.set_process(false)
	Game.unregister(u)
	u.queue_free()


## Stop movement and attacks without making the minions untargetable.
func set_freeze_minions(on: bool) -> void:
	freeze_minions = on


## Drop the player as a target, including attacks still winding up.
func set_minions_ignore_you(on: bool) -> void:
	minions_ignore_you = on
	if on:
		for u in Game.units:
			if is_instance_valid(u) and u is Minion and u.attack_target == player:
				u.cancel_attack()
				u.attack_target = null


## Pause the range clock, waves and minions while combat keeps running.
func set_clock_paused(on: bool) -> void:
	if clock_paused == on:
		return
	if on:
		_paused_at = Game.match_time
	else:
		_paused_seconds += Game.match_time - _paused_at
	clock_paused = on


## Skip elapsed waves without flooding the deck. Only the most recent
## scheduled wave arrives, and the next wave keeps its remaining delay.
func fast_forward(seconds: float) -> void:
	if not is_finite(seconds) or seconds <= 0.0:
		return
	Game.match_time += seconds
	if clock_paused:
		_paused_at += seconds
	if not free_items and is_instance_valid(player):
		var rules := Shop.rules()
		if rules.passive_gold > 0.0 and rules.passive_gold_interval > 0.0:
			player.accrue_passive_gold(seconds * rules.passive_gold / rules.passive_gold_interval)
	if not auto_waves or clock_paused:
		_wave_count += floori(seconds / WAVE_INTERVAL)
		return
	# A short skip can still cross the next scheduled wave. Count that
	# first boundary, then all full intervals beyond it.
	_wave_timer -= seconds
	if _wave_timer <= 0.0:
		_wave_count += 1 + floori(-_wave_timer / WAVE_INTERVAL)
		_wave_timer = WAVE_INTERVAL - fposmod(-_wave_timer, WAVE_INTERVAL)
		_send_range_wave()


## Elapsed match time in minutes and seconds.
func clock_text() -> String:
	var elapsed := floori((_paused_at if clock_paused else Game.match_time) - _paused_seconds)
	return "%02d:%02d" % [floori(elapsed / 60.0), elapsed % 60]


## Put one normal outer turret just beyond each pad, or clear both.
func set_practice_turrets(on: bool) -> void:
	practice_turrets = on
	for team in Game.teams():
		var existing := false
		for u in Game.units.duplicate():
			if is_instance_valid(u) and u is RangeTower and u.team == team and u.alive:
				if not on:
					_remove_range_unit(u)
				existing = true
		if on and not existing:
			var turret := RangeTower.new()
			turret.configure(team)
			var home: Vector3 = map_info[team].fountain
			var direction := Vector3.RIGHT if team == Game.TEAM_BLUE else Vector3.LEFT
			turret.position = home + direction * (Champion.FOUNTAIN_RADIUS + Tower.WALK_RADIUS)
			add_child(turret)


## Refill a turret on a lethal hit instead of paying a destruction reward.
func set_turrets_never_die(on: bool) -> void:
	turrets_never_die = on


func _reset_world() -> void:
	set_auto_waves(false)
	wave_side = 0
	wave_kind = 0
	set_freeze_minions(false)
	set_minions_ignore_you(false)
	set_clock_paused(false)
	set_turrets_never_die(false)
	set_practice_turrets(false)
	kill_all_minions()
	_wave_count = 0
	_wave_timer = RANGE_WAVE_DELAY
	_paused_seconds = 0.0
	_paused_at = 0.0
	Game.match_time = 0.0
