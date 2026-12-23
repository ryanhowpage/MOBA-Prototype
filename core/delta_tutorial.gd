class_name DeltaTutorial
extends "res://core/main.gd"
## The second tutorial: an offline lesson on the real Delta map (three teams,
## the Reactor, relay cells, talents, knocking a team out). It is a normal
## match in which the lesson decides what happens: the bots' own AI is off
## until the last step, no waves spawn on their own, and the match clock jumps
## ahead between steps so nobody waits. Steps and lineups live in
## data/delta_tutorial.json; Tutorial (core/tutorial.gd) is the first lesson.
##
## Nothing here can lose the match: Blue's fallen Voyagers are back within
## seconds at the current step, and Blue's core can't fall. Skip Step leaves
## the match as if the step had been played (_leave_step).

const LESSON := "delta"
const BLUE := Game.TEAM_BLUE
const RED := Game.TEAM_RED
const GREEN := Game.TEAM_GREEN
const TO_RED := 0    ## Lane indices (map/triangle_map.gd).
const TO_GREEN := 2

## Match time shortly before the Reactor opens, when its step starts.
const REACTOR_LEAD := 8.0
## Most seconds a fallen Voyager waits: Blue, and a fighter at the Reactor.
const BLUE_RESPAWN := 4.0
const FIGHTER_RESPAWN := 6.0
## Benched teams (after the fight) show at least this much respawn time.
const BENCH_RESPAWN := 30.0
## A fighter's health never drops below this share before you have hit it in
## the last MARK_SECONDS, so the two teams can't finish the fight without you.
const FIGHT_FLOOR := 0.45
const MARK_SECONDS := 6.0
## How far from the center Blue enters the fight, just outside its sight.
const FIGHT_ENTRY := 10.0
## Neither enemy team charges the Reactor past this many seconds.
const ENEMY_CHARGE_CAP := 6.0
const ORDER_INTERVAL := 0.4
const SPELL_INTERVAL := 2.5
const LESSON_WAVE_INTERVAL := 20.0
const MARKER_RADIUS := 2.2
const NEUTRAL_MARK := DarkRelay.GOLD

var lesson: TutorialPanel
var steps: Array = []
var index := -1
var step_id := ""
var player: Champion
## Voyagers per team, in lineup order.
var teams := [[], [], []]
var ruin: TowerRuin
var takedowns := {}
var seen_rivals := 0.0

var _lesson_data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/delta_tutorial.json"))
var _ais := {}
var _kept := {}
var _marks: Array = []  ## {"at", "label", "node", "done"} per lane marker.
var _camp: JungleCamp
var _camp_empty := 0.0
var _benched := false
var _credit := 0
var _orders := 0.0
var _spells := {}
var _lesson_wave := 0.0
var _live := false  ## The last step: a normal match from here on.


func _ready() -> void:
	FirstMatches.leave()
	steps = _lesson_data.steps
	_borrow_picks()
	if Game.picked_champion == null:
		Game.picked_champion = load("res://data/%s.tres" % Tutorial.VOYAGERS[0])
	super._ready()


## The lesson starts a match with its own lineup; the player's picks for Play
## Vs Bots come back once it is loaded (or left).
func _borrow_picks() -> void:
	for key in ["picked_bot_champions", "picked_random_bots", "picked_bot_lanes", "picked_spells", "picked_relics",
			"picked_enemy_cooldowns", "picked_reactor_page"]:
		_kept[key] = Game.get(key)
	var setup: MatchSetup = SETUP
	_kept["mode"] = setup.mode
	setup.mode = MatchSetup.Mode.THREE_TEAMS
	Game.picked_bot_champions = lineup_for(_lesson_data, Game.picked_champion)
	Game.picked_random_bots = false
	Game.picked_bot_lanes = [[], [], []]
	Game.picked_spells = []
	Game.picked_relics = []
	Game.picked_enemy_cooldowns = false
	Game.use_recommended_reactor_page()


func _return_picks() -> void:
	if _kept.is_empty():
		return
	var setup: MatchSetup = SETUP
	setup.mode = _kept.mode
	_kept.erase("mode")
	for key in _kept:
		Game.set(key, _kept[key])
	_kept = {}


func _exit_tree() -> void:
	_return_picks()
	super._exit_tree()


## The lesson's bots per team as Game.picked_bot_champions wants them. The
## stand-in takes the seat of whoever the player picked.
static func lineup_for(lesson_data: Dictionary, pick: ChampionData) -> Array:
	var mine := pick.resource_path.get_file().get_basename() if pick != null else str(lesson_data.stand_in)
	var rows := []
	for row in [lesson_data.allies, lesson_data.red, lesson_data.green]:
		rows.append(row.map(func(id: String) -> ChampionData:
			return load("res://data/%s.tres" % (lesson_data.stand_in if id == mine else id))))
	rows[0].push_front(null)
	return rows


func _start_match() -> void:
	await super._start_match()
	if _started:
		_begin()


func _new_bot(champ, slot: int) -> BotAI:
	var ai := super._new_bot(champ, slot)
	ai.process_mode = Node.PROCESS_MODE_DISABLED
	_ais[champ] = ai
	return ai


func _begin() -> void:
	_return_picks()
	player = Game.player
	for c in Game.voyagers:
		teams[c.team].append(c)
		_outfit(c)
	Game.match_time = float(_lesson_data.start_seconds)
	# The camps' first spawn was before the lesson's clock.
	for camp in Game.map_info.camps:
		camp._spawn()
		camp._timer = camp.data.respawn_seconds
		if camp.side == BLUE:
			_camp = camp
	Game.unit_died.connect(_on_lesson_death)
	Game.fx.connect(_on_lesson_fx)
	Game.match_ended.connect(_on_lesson_over)
	lesson = TutorialPanel.new()
	lesson.side_card = true
	add_child(lesson)
	lesson.skip.pressed.connect(skip_step)
	lesson.exit_button.pressed.connect(leave_match)
	lesson.proceed.pressed.connect(_on_proceed)
	advance()


## Levels, learned abilities and items for one Voyager at the start.
func _outfit(c: Champion) -> void:
	PracticeRange._raise_to(c, int(_lesson_data.level))
	learn_all(c)
	var given := 0
	for id in Shop.recommended_build(c):
		var item := Shop.get_item(id)
		if given >= int(_lesson_data.items):
			break
		if item != null and not item.is_consumable() and not item.ward_slot and not c.inventory.has_item(id):
			c.inventory.add(item)
			given += 1
	c.recalculate_stats()
	c.inventory_changed.emit(c)
	c.hp = c.max_hp
	c.mana = c.max_mana


## Spends every skill point on ability ranks, the ultimate first.
static func learn_all(c: Champion) -> void:
	var keys: Array = ["R"] + c.ability_order.filter(func(k: String) -> bool: return k != "R")
	var spent := true
	while spent and c.skill_points > 0:
		spent = false
		for k in keys:
			spent = c.order_level_ability(k) or spent


# ---------------------------------------------------------------- steps

func skip_step() -> void:
	if index + 1 < steps.size():
		_leave_step(true)
		advance()


func advance() -> void:
	if index + 1 >= steps.size():
		return
	index += 1
	var step: Dictionary = steps[index]
	step_id = step.id
	_enter_step()
	lesson.present(index + 1, steps.size(), Tutorial.render_prompt(step.title, player.data), Tutorial.render_prompt(step.prompt, player.data),
		{"reward": "continue", "finish": "finish"}.get(step_id, step_id))
	_show_checks()


## Sets the match up for the step that begins.
func _enter_step() -> void:
	match step_id:
		"lanes":
			var from: float = TRIANGLE.lane_tower_distances[0][0] + 5.0
			for lane in [TO_RED, TO_GREEN]:
				var at: Vector3 = Game.lanes[lane].team_point(BLUE, from)
				var ring := Node3D.new()
				add_child(ring)
				ring.global_position = at
				NpcCue.marker(ring, MARKER_RADIUS, NEUTRAL_MARK, 6, 0.06, 0.3)
				_marks.append({"at": at, "label": "%s Lane" % Game.side_name(RED if lane == TO_RED else GREEN), "node": ring, "done": false})
			# Your allies hold a lane each, behind its outer tower.
			for i in 2:
				teams[BLUE][i + 1].order_move(Game.lanes[[TO_RED, TO_GREEN][i]].team_point(BLUE, from - 9.0))
		"cell":
			_clear_cells()
			_camp.cell_kind = "power"
			if not _camp.is_alive():
				_respawn_camp()
		"rebuild":
			var outer = Game.lanes[TO_RED].structures[BLUE][0]
			if is_instance_valid(outer) and outer.alive:
				outer.die(null)
			for r in Game.team_systems.ruins:
				if r.lane == Game.lanes[TO_RED] and r.origin_team == BLUE:
					ruin = r
			Game.team_systems.lesson_ruin = ruin
			_hold_cell()
		"talent":
			PracticeRange._raise_to(player, maxi(player.level, int(_lesson_data.talent_level)))
			_hold_talent_point()
		"reactor":
			if _reactor().state == "closed":
				_clock_to(_reactor().opens_at - REACTOR_LEAD)
		"fight":
			_start_fight()
		"break":
			_start_push()
		"finish":
			PlayerProfile.finish_lesson(LESSON, player.data.resource_path.get_file().get_basename())
			_play_on()


## Cleans up after a step. `skipped`: also does what the player would have.
func _leave_step(skipped: bool) -> void:
	match step_id:
		"lanes":
			for m in _marks:
				m.node.queue_free()
			_marks.clear()
		"rebuild":
			Game.team_systems.lesson_ruin = null
			if skipped and is_instance_valid(ruin) and not ruin.has_tower():
				ruin.place_recaptured(player, 0)
			_clear_cells()
		"reactor":
			if skipped and not _reactor().holds(BLUE):
				_reactor()._capture(BLUE)
		"break":
			if skipped:
				for s in Game.lanes[TO_GREEN].structures[GREEN]:
					if is_instance_valid(s) and s.alive:
						s.die(player)
		"knockout":
			if skipped:
				Game.eliminate_team(GREEN, BLUE)


func _complete_step() -> void:
	_leave_step(false)
	advance()


func _process(delta: float) -> void:
	if not _started or lesson == null or Game.game_over:
		return
	_hold_respawns()
	lesson.set_top(_card_top())
	match step_id:
		"rivals":
			if Input.is_action_pressed("scoreboard"):
				seen_rivals += delta
			elif seen_rivals > 0.0:
				_complete_step()
		"lanes":
			for m in _marks:
				if not m.done and player.alive and Game.flat_dist(player.global_position, m.at) <= MARKER_RADIUS:
					m.done = true
					m.node.hide()
					_show_checks()
			if _marks.all(func(m: Dictionary) -> bool: return m.done):
				_complete_step()
		"cell":
			_keep_cells()
			if _carries_cell():
				_complete_step()
			elif not _camp.is_alive() and Game.team_systems.cells.is_empty():
				# The cell was used up some other way: the camp comes back.
				_camp_empty += delta
				if _camp_empty >= 1.0:
					_respawn_camp()
		"rebuild":
			_keep_cells()
			if ruin == null or ruin.has_tower():
				_complete_step()
			elif player.alive and not player.is_channeling():
				_hold_cell()
		"talent":
			if player.open_talent_tier() == null:
				_complete_step()
			else:
				_hold_talent_point()
		"reactor":
			if _reactor().holds(BLUE):
				_complete_step()
		"fight":
			for t in [RED, GREEN]:
				_reactor().charge[t] = minf(_reactor().charge[t], ENEMY_CHARGE_CAP)
			if takedowns.has_all([RED, GREEN]):
				_complete_step()
		"break":
			if Game.lanes[TO_GREEN].gate_down[GREEN]:
				_complete_step()
		"knockout":
			if Game.is_eliminated(GREEN):
				_complete_step()
	# The talent step comes at its own level, not whenever a camp pays out. A
	# level-up happens inside the award, so none may add up before it.
	if index < _index_of("talent"):
		player.xp = 0.0
	lesson.point_at(get_viewport().get_camera_3d(), _goal())


func _index_of(id: String) -> int:
	for i in steps.size():
		if steps[i].id == id:
			return i
	return -1


## Where the gold arrow points this frame (null hides it).
func _goal() -> Variant:
	var at: Variant = null
	match step_id:
		"lanes":
			var best := INF
			for m in _marks:
				var d := Game.flat_dist(player.global_position, m.at)
				if not m.done and d < best:
					best = d
					at = m.at
		"cell":
			at = _camp.global_position
			var dropped = _loose_cell()
			if dropped != null:
				at = dropped.global_position
		"rebuild":
			# If you fall, the cell stays where you dropped it.
			var dropped = _loose_cell()
			if dropped != null:
				at = dropped.global_position
			elif is_instance_valid(ruin):
				at = ruin.global_position
		"reactor":
			at = _reactor().global_position
		"fight":
			var foe = _fight_target(player, func(u) -> bool: return u.team != BLUE and not takedowns.has(u.team))
			# The fog still hides them until you are close: go to the ring.
			at = foe.global_position if foe != null and Game.can_see(BLUE, foe) else _reactor().global_position
		"break", "knockout":
			var s = _push_target()
			if s != null:
				at = s.global_position
	return at


## The objective timers sit in the same corner: the card stays below them.
func _card_top() -> float:
	if _match_hud == null or _match_hud._objectives == null:
		return 0.0
	var rows: int = _match_hud._objectives.entries().size()
	return 0.0 if rows == 0 else 8.0 + 26.0 + rows * ObjectiveTimersPanel.ROW_H + DarkRelay.SP_2


func _show_checks() -> void:
	match step_id:
		"lanes":
			lesson.set_checks(_marks.map(func(m: Dictionary) -> Array: return [m.label, m.done]))
		"fight":
			lesson.set_checks([RED, GREEN].map(func(t: int) -> Array: return ["%s Takedown" % Game.side_name(t), takedowns.has(t)]))
		_:
			lesson.set_checks([])


func _reactor() -> CaptureReactor:
	return Game.team_systems.reactor


## The clock only ever jumps ahead.
func _clock_to(seconds: float) -> void:
	var skipped := seconds - Game.match_time
	if skipped <= 0.0:
		return
	# Camps count real play seconds. Move only the return times teams already know.
	for camp in Game.map_info.camps:
		for team in camp.known_spawn_at.size():
			if camp.known_spawn_at[team] > Game.match_time:
				camp.known_spawn_at[team] += skipped
	Game.match_time = seconds


# ------------------------------------------------------------ relay cell

func _carries_cell() -> bool:
	return is_instance_valid(player.carried_cell) and player.carried_cell.kind == "power"


## The Power Cell lying on the ground, or null.
func _loose_cell():
	for c in Game.team_systems.cells:
		if is_instance_valid(c) and c.kind == "power" and c.carrier == null:
			return c
	return null


func _clear_cells() -> void:
	for c in Game.team_systems.cells.duplicate():
		if is_instance_valid(c):
			c.consume()


## A cell doesn't fade while its steps run.
func _keep_cells() -> void:
	for c in Game.team_systems.cells:
		if is_instance_valid(c):
			c.time_left = c.rules.cell_lifetime


func _respawn_camp() -> void:
	_camp_empty = 0.0
	_camp.cell_kind = "power"
	_camp._spawn()
	_camp._timer = _camp.data.respawn_seconds


## Hands the player a Power Cell when none is left (the step before was
## skipped, or the cell went into a standing tower or the fountain).
func _hold_cell() -> void:
	if _carries_cell() or Game.team_systems.cells.any(func(c) -> bool: return is_instance_valid(c) and c.kind == "power"):
		return
	if is_instance_valid(player.carried_cell):
		player.carried_cell.consume()
	Game.team_systems.spawn_cell("power", player.global_position).carry(player)


## Spending the point on an ability can't lock the talent step.
func _hold_talent_point() -> void:
	if player.open_talent_tier() != null:
		player.skill_points = maxi(player.skill_points, 1)


# ------------------------------------------------------- fight and push

## The clock jumps to the Reactor's next opening: Red and Green fight over it,
## you and your allies arrive from your side.
func _start_fight() -> void:
	_clock_to(_reactor().opens_at)
	takedowns = {}
	_credit = _takedown_count()
	for t in Game.TEAMS:
		var side := _side(t)
		for i in teams[t].size():
			var c: Champion = teams[t][i]
			var across: Vector3 = Vector3(side.z, 0.0, -side.x) * (i - 1) * 2.4
			_place(c, side * (FIGHT_ENTRY if t == BLUE else 3.4) + across)
	lesson.cut()


## Red and Green lost the fight and wait to respawn. Blue holds the Reactor
## and its first stronger wave stands where Green's outer tower fell.
func _start_push() -> void:
	if not _reactor().holds(BLUE):
		_reactor()._capture(BLUE)
	_benched = true
	for t in [RED, GREEN]:
		for c in teams[t]:
			_bench(c)
	var lane: Lane = Game.lanes[TO_GREEN]
	var outer = lane.structures[GREEN][0]
	if is_instance_valid(outer) and outer.alive:
		outer.die(player)
	for i in teams[BLUE].size():
		_place(teams[BLUE][i], _green_lane(8.0, (i - 1) * 2.4))
	_send_wave(-2.0)
	lesson.cut()


## A spot on the Green lane, `back` meters on our side of Green's outer tower.
func _green_lane(back: float, across := 0.0) -> Vector3:
	var lane: Lane = Game.lanes[TO_GREEN]
	var at: float = TRIANGLE.lane_tower_distances[TO_GREEN][0] + back
	var dir := lane.team_dir(GREEN, at)
	return lane.team_point(GREEN, at) + Vector3(dir.z, 0.0, -dir.x) * across


## One Blue wave on the Green lane, with the Reactor's boost while it lasts.
func _send_wave(back: float) -> void:
	_lesson_wave = LESSON_WAVE_INTERVAL
	var mults := {}
	Game.team_systems.take_reinforced_wave(BLUE, mults)
	var kinds := ["melee", "melee", "melee", "caster", "caster", "caster"]
	for i in kinds.size():
		var before := get_child_count()
		_spawn_minion(kinds[i], BLUE, TO_GREEN, mults)
		if get_child_count() > before:
			(get_child(-1) as Minion).global_position = _green_lane(back + i / 3 * 2.0, (i % 3 - 1) * 1.3)


## From the center toward `team`'s base.
func _side(team: int) -> Vector3:
	var f: Vector3 = Game.map_info[team].fountain
	return Vector3(f.x, 0.0, f.z).normalized()


## Puts a Voyager somewhere at full health, standing still. A dash or knockback
## still under way would carry it back to where it came from.
func _place(c: Champion, at: Vector3) -> void:
	if not c.alive:
		c.respawn_left = 0.0
		c._respawn()
	c.cancel_recall()
	c.cancel_dash()
	c.knocked = false
	c.stop()
	c.teleport_to(at)
	c._last_pos = c.global_position
	c.face_point(Vector3.ZERO)
	c.hp = c.max_hp
	c.mana = c.max_mana
	if c == player:
		Game.camera.look_at_point(c.global_position)


## Takes a Voyager out until the last step, without a kill for anyone.
func _bench(c: Champion) -> void:
	if c.alive:
		c.stop()
		c.alive = false
		c.hp = 0.0
		c._on_death(null)
	c.respawn_left = BENCH_RESPAWN


func _hold_respawns() -> void:
	if _live:
		return
	for c in Game.voyagers:
		if c.alive:
			continue
		if c.team == BLUE:
			c.respawn_left = minf(c.respawn_left, BLUE_RESPAWN)
		elif _benched:
			c.respawn_left = maxf(c.respawn_left, BENCH_RESPAWN)
		else:
			c.respawn_left = minf(c.respawn_left, FIGHTER_RESPAWN)


## Blue comes back near the step it fell in; a fighter walks back into the ring.
func _on_lesson_fx(kind: String, unit, _pos: Vector3, _info: Dictionary) -> void:
	if kind != "respawn" or _live or not unit is Champion:
		return
	var at: Variant = null
	match step_id:
		"cell", "rebuild":
			at = _side(BLUE) * 33.0
		"reactor":
			at = _side(BLUE) * 11.0
		"fight":
			at = _side(unit.team) * (FIGHT_ENTRY if unit.team == BLUE else 13.0)
		"break", "knockout":
			at = _green_lane(4.0)
	if at != null and (unit.team == BLUE or step_id == "fight"):
		unit.teleport_to(at)
		unit._last_pos = unit.global_position


func _takedown_count() -> int:
	return player.kills + player.assists


## Game has already paid the kill and its assists when this runs.
func _on_lesson_death(u, _killer) -> void:
	if step_id != "fight" or not u.is_champion or u.team == BLUE:
		return
	var now := _takedown_count()
	if now > _credit:
		takedowns[u.team] = true
		_show_checks()
	_credit = now


func _physics_process(delta: float) -> void:
	if not _started or Game.game_over:
		return
	if _live:
		# The last step can't be lost either.
		var core = Game.map_info[BLUE].core
		if is_instance_valid(core) and core.alive:
			core.hp = core.max_hp
		super._physics_process(delta)
		return
	if step_id in ["break", "knockout"]:
		_lesson_wave -= delta
		if _lesson_wave <= 0.0:
			_send_wave(24.0)
	_orders -= delta
	for c in _spells:
		_spells[c] -= delta
	if _orders > 0.0:
		return
	_orders = ORDER_INTERVAL
	match step_id:
		"cell":
			_help_with_camp()
		"reactor":
			_guard_reactor()
		"fight":
			for t in Game.TEAMS:
				for c in teams[t]:
					if c != player and c.alive:
						_order_fighter(c)
		"break", "knockout":
			for c in teams[BLUE]:
				if c != player and c.alive:
					_order_pusher(c)


## The ally from the Red lane joins in once you are at the camp.
func _help_with_camp() -> void:
	var c: Champion = teams[BLUE][1]
	if not c.alive or not _camp.is_alive() or Game.flat_dist(player.global_position, _camp.global_position) > 9.0:
		return
	if Game.flat_dist(c.global_position, _camp.global_position) > 6.0:
		c.order_move(_camp.global_position)
		return
	for m in _camp.monsters:
		if is_instance_valid(m) and m.alive:
			c.order_attack(m)
			return


## Your allies wait at the edge of the ring and step in with you.
func _guard_reactor() -> void:
	var inside := player.alive and Game.flat_dist(player.global_position, _reactor().global_position) <= _reactor().rules.radius
	for i in [1, 2]:
		var c: Champion = teams[BLUE][i]
		var at := _side(BLUE).rotated(Vector3.UP, 0.9 if i == 1 else -0.9) * (4.0 if inside else 8.5)
		if c.alive and Game.flat_dist(c.global_position, at) > 0.8:
			c.order_move(at)


## Red and Green go for each other first, and for Blue only when Blue is
## much closer. Your allies fight whoever you fight.
func _order_fighter(c: Champion) -> void:
	var foe = null
	if c.team == BLUE:
		if player.attack_target is Champion and is_instance_valid(player.attack_target) and player.attack_target.alive:
			foe = player.attack_target
		elif player.alive and player.global_position.length() <= FIGHT_ENTRY - 0.5:
			foe = _fight_target(c, func(u) -> bool: return u.team != BLUE)
		else:
			c.order_move(player.global_position + _side(BLUE) * 2.0)
			return
	else:
		foe = _fight_target(c, func(u) -> bool: return u.team != c.team)
		var hit_at: float = c.assist_marks.get(player, -INF)
		if Game.match_time - hit_at > MARK_SECONDS:
			c.hp = maxf(c.hp, c.max_hp * FIGHT_FLOOR)
	if foe == null or c.global_position.length() > 15.0:
		c.order_move(_reactor().global_position + _side(c.team) * 3.0)
		return
	_strike(c, foe)


func _order_pusher(c: Champion) -> void:
	var s = _push_target()
	if s == null or not s.targetable or not player.alive or Game.flat_dist(player.global_position, s.global_position) > 14.0:
		if Game.flat_dist(c.global_position, player.global_position) > 4.0:
			c.order_move(player.global_position)
		return
	c.order_attack(s)


## Basic attacks on `foe`, and now and then an ability picked by the bot AI.
func _strike(c: Champion, foe) -> void:
	if not Game.can_see(c.team, foe):
		c.order_move(foe.global_position)  # an attack order on a hidden target is dropped
		return
	c.order_attack(foe)
	if _spells.get(c, 0.0) > 0.0 or not _ais.has(c):
		return
	_spells[c] = SPELL_INTERVAL
	var ai: BotAI = _ais[c]
	ai.enemy = foe
	ai._try_abilities(c.hp / c.max_hp)


## The living Voyager `ok` accepts that `c` should fight: the nearest, with
## Blue counted as farther away for Red and Green.
func _fight_target(c: Champion, ok: Callable):
	var best = null
	var best_d := INF
	for u in Game.voyagers:
		if not u.alive or not u.targetable or not ok.call(u):
			continue
		var d := Game.flat_dist(c.global_position, u.global_position)
		if u.team == BLUE:
			d += 5.0
		if d < best_d:
			best_d = d
			best = u
	return best


## The next Green building in the way, or null.
func _push_target():
	var info: Dictionary = Game.map_info[GREEN]
	var order: Array = Game.lanes[TO_GREEN].structures[GREEN] + info.core_towers + [info.core]
	for s in order:
		if is_instance_valid(s) and s.alive:
			return s
	return null


# ------------------------------------------------------------- last step

## The match carries on for as long as the player likes: normal waves, and
## the bots' own AI for everyone.
func _play_on() -> void:
	_live = true
	_benched = false
	_wave_timer = 2.0
	for c in teams[RED]:
		c.respawn_left = minf(c.respawn_left, FIGHTER_RESPAWN)
	for ai in _ais.values():
		if is_instance_valid(ai):
			ai.process_mode = Node.PROCESS_MODE_INHERIT


func _on_lesson_over(_winner: int) -> void:
	lesson.hide()


func _on_proceed() -> void:
	if step_id == "reward":
		_complete_step()
	elif step_id == "finish":
		var setup: MatchSetup = SETUP
		setup.mode = MatchSetup.Mode.THREE_TEAMS
		Game.picked_map = ""
		Game.picked_champion = null
		Game.picked_spire_lineup = []
		MatchLoading.change(self, "res://main.tscn", "Voyager Select", func(message): push_warning(str(message)))


# --------------------------------------------------- not part of a lesson

func can_change_voyager() -> bool:
	return false


func change_voyager() -> void:
	pass


func can_surrender() -> bool:
	return false


func leave_note() -> String:
	return "Back to the main menu. The lesson ends."


func _to_main_menu() -> bool:
	_return_picks()
	return super._to_main_menu()
