extends Node
## Global registry and match rules. Autoloaded as "Game".
## Every unit registers here so others can find enemies, and rewards
## (gold, XP) are handed out from one place when something dies.

signal unit_died(unit, killer)
signal match_ended(winner_team)
## Something happened that players should see or hear (core/audio.gd listens).
## `kind` names it ("cast", "attack", "hit", "level_up", "recall_start" ...),
## `unit` is who it happened to or who did it (may be null), `pos` is where.
## `info` carries details, e.g. {"ability": AbilityData} for "cast". The
## simulation only reports; it never waits on presentation. See emit_fx().
signal fx(kind: String, unit, pos: Vector3, info: Dictionary)

const TEAM_BLUE := 0
const TEAM_RED := 1
## Jungle monsters and other neutral units: enemies of both teams.
const TEAM_NEUTRAL := 2

## Map bounds of the single-lane map (the lane runs along X). The map in
## play sets `map_half` (see map/lane_map.gd and map/three_lane_map.gd).
const MAP_HALF_X := 48.0
const MAP_HALF_Z := 11.0
const NEUTRAL_COLOR := Color(0.85, 0.7, 0.35)

## Radius around a dying minion in which enemy champions earn XP.
const XP_SHARE_RADIUS := 12.0

var units: Array = []
var player = null
var camera: Camera3D = null
var world: Node3D = null
var match_time := 0.0
## Match time of the next passive gold payout (see _tick_passive_gold).
var _next_passive_gold := 0.0
## Highlights minions your next auto-attack would kill. Off by default (H toggles).
var last_hit_helper := false
var game_over := false
## True once a champion has been killed by an enemy champion this match.
var first_blood_taken := false
## Fog of war (core/vision.gd). Null means everyone sees everything.
var vision = null
## Per team: the enemy units that team could see at the last Vision.rebuild,
## and which rebuild that was (see visible_enemies_of). Visibility only
## changes when Vision rebuilds, so the list is worked out once per rebuild
## instead of on every call (towers, minions and bots ask many times a frame).
var _visible_cache: Array = [[], []]
var _visible_key: Array = [-1, -1]
## Chosen on the champion select screen. Kept across restarts (R) so you
## replay as the same champion; null shows the select screen again.
var picked_champion: ChampionData = null
## Champions per team chosen on the select screen (0 = data/match_setup.tres).
var picked_team_size := 0
## The map in play (a MatchSetup.MAP_* id), set when the map is built.
var map_id := ""
## Bot picks from the select screen, per team ([blue, red]), indexed by team
## slot. Champions: a ChampionData or null (the roster's usual champion).
## Lanes: a MatchSetup.LANE_* value or a lane index. Kept across restarts.
var picked_bot_champions: Array = [[], []]
var picked_bot_lanes: Array = [[], []]
## Relic loadout chosen on champion select: 3 relic ids (data/relics/). Empty
## means the default for the champion's class.
var picked_relics: Array = []
## Utility spells chosen on champion select: two spell ids (data/spells/), D
## then F. Empty means the pair for the champion's class (Spells.default_ids).
var picked_spells: Array = []
## Practice option from champion select: show enemy cooldowns over their heads.
## Off by default. It only takes effect in 1v1 single player (see
## enemy_cooldowns_allowed); show_enemy_cooldowns is whether it is on this match.
var picked_enemy_cooldowns := false
var show_enemy_cooldowns := false

## Set by the map when a match starts.
## Half-extents of the playable ground (x, z).
var map_half := Vector2(MAP_HALF_X, MAP_HALF_Z)
## Size of the floor and fog planes.
var floor_size := Vector2(170, 90)
## Lanes on the map (map/lane.gd), for minions, bots and the minimap.
var lanes: Array = []
## What the map built: fountains, cores, pits, camps (see the map scripts).
var map_info := {}
## Rocks that block walking, as (x, z, radius) on the ground plane. Filled by
## the map (map/terrain.gd); empty on the single lane. Dashes, blinks and
## knockbacks fly over them, and anyone left inside one is pushed out.
var obstacles := PackedVector3Array():
	set(v):
		obstacles = v
		_rock_grid = null
## Grid over `obstacles` (built on first use) so a unit only tests the rocks
## near it. Units wider than ROCK_GRID_REACH test every rock.
var _rock_grid: ShapeGrid = null
const ROCK_GRID_REACH := 3.0
## Walls lining the lanes (map/lane_walls.gd, filled by map/terrain.gd), or
## null. Like the rocks they block walking only; units walking to a point
## behind one go round through an entryway (Unit._move_toward).
var walls = null
## Towers take this share of damage until match_time reaches tower_early_seconds.
var tower_early_damage_taken := 1.0
## 5v5: the Relay gate arena on the ground plane (x, z), off the map. Zero
## size when there is none. Units there are clamped to it (clamp_to_map).
var arena_rect := Rect2()
const ARENA_MARGIN := 12.0
var tower_early_seconds := 0.0
## 5v5 team systems (core/team_pool.gd, data/team_rules.tres). Null on the
## single-lane map, where gold works as before.
var pool: TeamPool = null
var rules: TeamRules = null
## Ruins, Salvage drones and base teleport on the map (core/team_systems.gd).
var team_systems = null
## Pair synergies this match (core/synergies.gd).
var synergies = null
## Team pings this match (core/pings.gd), made on first use by Pings.ensure().
var pings = null


func _ready() -> void:
	_setup_input()
	unit_died.connect(_on_unit_died)


func _process(delta: float) -> void:
	if not game_over:
		match_time += delta
		_tick_passive_gold()


func reset() -> void:
	units.clear()
	player = null
	camera = null
	world = null
	vision = null
	_visible_cache = [[], []]
	_visible_key = [-1, -1]
	match_time = 0.0
	_next_passive_gold = 0.0
	game_over = false
	first_blood_taken = false
	map_half = Vector2(MAP_HALF_X, MAP_HALF_Z)
	floor_size = Vector2(170, 90)
	lanes = []
	map_info = {}
	obstacles = PackedVector3Array()
	walls = null
	tower_early_damage_taken = 1.0
	arena_rect = Rect2()
	tower_early_seconds = 0.0
	pool = null
	rules = null
	team_systems = null
	synergies = null
	pings = null
	show_enemy_cooldowns = false
	map_id = ""
	Crits.reset()


## Enemy cooldowns over heads are a practice aid for 1v1 single player only;
## every other mode (team matches, online) never shows them.
func enemy_cooldowns_allowed(team_size: int, is_online: bool) -> bool:
	return team_size == 1 and not is_online


func register(u) -> void:
	if not units.has(u):
		units.append(u)
		_visible_key = [-1, -1]


func unregister(u) -> void:
	units.erase(u)
	_visible_key = [-1, -1]


## Living, targetable units that are not on `team`.
func enemies_of(team: int) -> Array:
	var out := []
	for u in units:
		if is_instance_valid(u) and u.alive and u.targetable and u.team != team:
			out.append(u)
	return out


## True if `team` can see `u` through the fog of war. A team always sees its own units.
func can_see(team: int, u) -> bool:
	if vision == null or u.team == team or team == TEAM_NEUTRAL:
		return true
	return vision.is_visible_to(team, u)


## Like enemies_of, but only the ones `team` can currently see. Use this for
## choosing targets; abilities already in flight still hit hidden units.
func visible_enemies_of(team: int) -> Array:
	var out := []
	if not vision is Vision or team < 0 or team >= _visible_cache.size():
		for u in enemies_of(team):
			if can_see(team, u):
				out.append(u)
		return out
	var key: int = vision.serial
	if _visible_key[team] != key:
		var seen := []
		for u in units:
			if is_instance_valid(u) and u.team != team and vision.is_visible_to(team, u):
				seen.append(u)
		_visible_cache[team] = seen
		_visible_key[team] = key
	for u in _visible_cache[team]:
		if is_instance_valid(u) and u.alive and u.targetable:
			out.append(u)
	return out


func flat_dist(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func clamp_to_map(p: Vector3) -> Vector3:
	# Points in or near the Relay gate arena stay inside the arena instead.
	if in_arena(p):
		return Vector3(clampf(p.x, arena_rect.position.x, arena_rect.end.x), 0.0, clampf(p.z, arena_rect.position.y, arena_rect.end.y))
	return Vector3(clampf(p.x, -map_half.x, map_half.x), 0.0, clampf(p.z, -map_half.y, map_half.y))


## Like clamp_to_map, but decided by where the unit is (`from`): a unit in the
## Relay gate arena stays in it, a unit on the map stays on the map, however
## far the point is.
func clamp_near(from: Vector3, p: Vector3) -> Vector3:
	if in_arena(from):
		return Vector3(clampf(p.x, arena_rect.position.x, arena_rect.end.x), 0.0, clampf(p.z, arena_rect.position.y, arena_rect.end.y))
	return Vector3(clampf(p.x, -map_half.x, map_half.x), 0.0, clampf(p.z, -map_half.y, map_half.y))


## True if `p` is in (or within ARENA_MARGIN of) the Relay gate arena, the
## separate fighting area off the edge of the 5v5 map.
func in_arena(p: Vector3) -> bool:
	if arena_rect.size == Vector2.ZERO:
		return false
	return arena_rect.grow(ARENA_MARGIN).has_point(Vector2(p.x, p.z))


## `p` moved to the edge of any rock or lane wall it is inside, for a unit of
## `radius`. Use it on destinations so nobody is sent into a rock. `from`
## (where the unit stands), if given, picks the wall face a point on a wall's
## center line goes to.
func push_out_of_rocks(p: Vector3, radius := 0.0, from = null) -> Vector3:
	if walls != null:
		p = walls.push_out(p, radius, from)
	for i in range(_first_rock_inside(p, radius), obstacles.size()):
		var o := obstacles[i]
		var d := Vector2(p.x - o.x, p.z - o.y)
		var rr := o.z + radius
		var dl := d.length()
		if dl < rr:
			var n := d / dl if dl > 0.001 else Vector2(1, 0)
			p = Vector3(o.x + n.x * rr, p.y, o.y + n.y * rr)
	return p


## One step of walking from `from` to `to` for a unit of `radius`, sliding
## along any rock or lane wall in the way instead of stopping at it.
func slide_past_rocks(from: Vector3, to: Vector3, radius := 0.0) -> Vector3:
	if obstacles.is_empty() and walls == null:
		return to
	if walls != null:
		to = walls.push_out(to, radius, from)
	var mv := Vector2(to.x - from.x, to.z - from.z)
	var p := to
	for i in range(_first_rock_inside(p, radius, true), obstacles.size()):
		var o := obstacles[i]
		var c := Vector2(o.x, o.y)
		var rr := o.z + radius
		var d := Vector2(p.x, p.z) - c
		var dl := d.length()
		if dl >= rr:
			continue
		var n := d / dl if dl > 0.001 else (Vector2(from.x, from.z) - c).normalized()
		var q := c + n * rr
		# Walking straight at the rock's center: step around it instead of stalling.
		if mv.length() > 0.0001 and n.dot(mv.normalized()) < -0.92:
			q += Vector2(-n.y, n.x) * mv.length()
		p = Vector3(q.x, p.y, q.y)
	return push_out_of_rocks(p, radius)


## Index of the first rock (in `obstacles` order) that `p` is inside, for a
## unit of `radius`, or obstacles.size() if none. The push loops above start
## there: rocks before it leave `p` alone, so skipping them changes nothing,
## and once a rock moves `p` every later rock is checked as before.
## `sliding` uses slide_past_rocks' own arithmetic for the test, so the
## answer matches that loop's to the last bit.
func _first_rock_inside(p: Vector3, radius: float, sliding := false) -> int:
	if obstacles.is_empty():
		return 0
	if radius > ROCK_GRID_REACH:
		return 0
	if _rock_grid == null:
		var boxes: Array[Rect2] = []
		for o in obstacles:
			var r := o.z + ROCK_GRID_REACH + 0.01
			boxes.append(Rect2(o.x - r, o.y - r, r * 2.0, r * 2.0))
		_rock_grid = ShapeGrid.new(boxes)
	for i in _rock_grid.candidates(Vector2(p.x, p.z)):
		var o := obstacles[i]
		var d := (Vector2(p.x, p.z) - Vector2(o.x, o.y)) if sliding else Vector2(p.x - o.x, p.z - o.y)
		if d.length() < o.z + radius:
			return i
	return obstacles.size()


## Gives `champ` gold they earned. With the team pool on, a small share
## (TeamRules.pool_skim) goes to their team's pool instead. `skim` false pays
## the full amount (objective rewards, refunds). Fractions carry over so
## small gains aren't rounded away.
func award_gold(champ, amount: float, skim := true) -> void:
	if champ == null or not is_instance_valid(champ) or amount <= 0.0:
		return
	var keep := amount
	if skim and pool != null and champ.team <= TEAM_RED:
		var cut := amount * rules.pool_skim
		pool.add(champ.team, cut)
		keep -= cut
	champ.gold_carry += keep
	if champ.stats != null:
		champ.stats.gold_earned += keep
	var whole := int(floor(champ.gold_carry + 0.0001))
	champ.gold += whole
	champ.gold_carry -= whole


## Passive income: every champion (players and bots, alive or dead) gets
## ShopRules.passive_gold each passive_gold_interval seconds. Puppets on an
## online client are skipped: the server pays and sends the gold.
func _tick_passive_gold() -> void:
	var r := Shop.rules()
	if r.passive_gold <= 0.0 or r.passive_gold_interval <= 0.0:
		return
	if _next_passive_gold <= 0.0:
		_next_passive_gold = r.passive_gold_interval
	while match_time >= _next_passive_gold:
		_next_passive_gold += r.passive_gold_interval
		for u in units:
			if is_instance_valid(u) and u.is_champion and not u.puppet:
				award_gold(u, r.passive_gold, false)


## Champions who earn an assist on `victim`'s death: enemies of the victim
## (other than the killer) who damaged, stunned or slowed them within
## ShopRules.assist_window seconds, plus allies who healed or shielded the
## killer or one of those champions in that time.
func _assisters(victim, killer_champ) -> Array:
	var since := match_time - Shop.rules().assist_window
	var fighters := []
	if killer_champ != null:
		fighters.append(killer_champ)
	for c in victim.assist_marks:
		if is_instance_valid(c) and c.team != victim.team and victim.assist_marks[c] >= since and not fighters.has(c):
			fighters.append(c)
	var out := []
	for c in fighters:
		if c != killer_champ and not out.has(c):
			out.append(c)
		for h in c.assist_marks:
			if is_instance_valid(h) and h.team == c.team and h != killer_champ \
					and c.assist_marks[h] >= since and not out.has(h):
				out.append(h)
	return out


## Comeback XP for `earner` taking down `victim`, as a share of the
## victim's kill XP (see BountyRules): earners at least comeback_min_gap
## levels below the victim, on a team whose average level is lower than the
## victim's team (when comeback_needs_team_behind is on). Works for any
## number of teams.
func comeback_share(earner, victim) -> float:
	var r := BountyRules.get_rules()
	var share := r.comeback_share(int(victim.level) - int(earner.level))
	if share <= 0.0:
		return 0.0
	if r.comeback_needs_team_behind and team_average_level(earner.team) >= team_average_level(victim.team):
		return 0.0
	return share


## Average champion level on `team` (0 with no champions).
func team_average_level(team: int) -> float:
	var total := 0
	var n := 0
	for c in units:
		if is_instance_valid(c) and c.is_champion and c.team == team:
			total += c.level
			n += 1
	return float(total) / n if n > 0 else 0.0


## Reports a presentation event (sound, later effects and replication).
## Cheap when nothing listens.
func emit_fx(kind: String, unit = null, pos = null, info := {}) -> void:
	var p: Vector3 = Vector3.ZERO
	if pos != null:
		p = pos
	elif unit != null and is_instance_valid(unit):
		p = unit.global_position
	fx.emit(kind, unit, p, info)


## Color for a team (blue, red, or neutral gold for monsters).
func team_color(t: int) -> Color:
	match t:
		TEAM_BLUE:
			return Color(0.3, 0.55, 1.0)
		TEAM_RED:
			return Color(1.0, 0.32, 0.28)
	return NEUTRAL_COLOR


## The lane closest to `p`, or null on a map without lanes.
func nearest_lane(p: Vector3):
	var best = null
	var best_d := INF
	for l in lanes:
		var d: float = l.distance_to(p)
		if d < best_d:
			best_d = d
			best = l
	return best


func end_match(winner_team: int) -> void:
	if game_over:
		return
	game_over = true
	match_ended.emit(winner_team)


func _on_unit_died(u, killer) -> void:
	# Online clients only replay deaths for the kill feed; the server pays rewards.
	if u.puppet:
		return
	var killer_champ = null
	if killer != null and is_instance_valid(killer) and killer.is_champion:
		killer_champ = killer

	if u.is_champion:
		var econ := Shop.rules()
		var bounty_rules := BountyRules.get_rules()
		var rules := LevelingRules.get_rules()
		var kill_xp: float = rules.kill_xp_base + rules.kill_xp_per_level * u.level
		# The victim's kill streak bounty, collected below by whoever ends it.
		var bounty: int = u.bounty
		u.bounty = 0
		u.last_shutdown = 0
		u.stats.note_death()
		var enemy_kill: bool = killer_champ != null and killer_champ.team != u.team
		if enemy_kill:
			killer_champ.stats.note_kill(match_time)
			killer_champ.bounty = bounty_rules.bounty_for(killer_champ.stats.spree())
			if not first_blood_taken:
				first_blood_taken = true
				killer_champ.stats.first_blood = true
		if killer_champ != null:
			award_gold(killer_champ, econ.kill_gold)
			var xp_gain: float = kill_xp
			if enemy_kill:
				xp_gain += kill_xp * comeback_share(killer_champ, u)
				killer_champ.on_takedown(u)
			killer_champ.gain_xp(xp_gain)
		# Assists: a share of the kill gold (and of any bounty) split between
		# helpers, also when a tower or minion landed the last hit. Helpers
		# who are behind also earn comeback XP.
		if killer_champ == null or enemy_kill:
			var helpers := _assisters(u, killer_champ)
			for c in helpers:
				c.assists += 1
				c.refund_takedown_cooldowns()
				award_gold(c, (econ.kill_gold * econ.assist_gold_share + bounty * bounty_rules.assist_share) / helpers.size())
				var bonus: float = kill_xp * comeback_share(c, u)
				if bonus > 0.0:
					c.gain_xp(bonus)
			if bounty > 0 and (enemy_kill or not helpers.is_empty()):
				if enemy_kill:
					award_gold(killer_champ, bounty)
				u.last_shutdown = bounty
		u.assist_marks.clear()
		return

	if u.is_monster:
		if killer_champ != null:
			award_gold(killer_champ, u.gold_value)
			killer_champ.gain_xp(float(u.xp_value))
			killer_champ.stats.monsters += 1
		# Objectives: the Relay creature, and the drone that carries the salvage.
		if u is RelayBeast or (u is SalvageDrone and u.is_last):
			if killer_champ != null:
				for c in MatchStats.takedown_champions(u, killer_champ, u.team, killer_champ.team):
					c.stats.objectives += 1
		return

	if u.is_ward:
		if killer_champ != null and killer_champ.team != u.team:
			award_gold(killer_champ, u.gold_value)
			killer_champ.stats.wards_destroyed += 1
		return

	if u.is_structure:
		if u is Tower or u is LaneGate:
			for c in MatchStats.takedown_champions(u, killer_champ, u.team):
				c.stats.towers += 1
		for c in units:
			if is_instance_valid(c) and c.is_champion and c.team != u.team:
				award_gold(c, u.gold_value)
		return

	# Minion: gold only for the last hit.
	if killer_champ != null and killer_champ.team != u.team:
		award_gold(killer_champ, u.gold_value)
		killer_champ.cs += 1

	# XP is split between enemy champions nearby. Sharing a lane costs XP,
	# with a small bonus so it is a trade-off rather than a pure loss.
	var near := []
	for c in units:
		if is_instance_valid(c) and c.is_champion and c.alive and c.team != u.team:
			if flat_dist(c.global_position, u.global_position) <= XP_SHARE_RADIUS:
				near.append(c)
	if near.size() > 0:
		var bonus := 1.0 if near.size() == 1 else 1.15
		var share: float = float(u.xp_value) / near.size() * bonus
		for c in near:
			c.gain_xp(share)


func _setup_input() -> void:
	_add_key("ability_q", KEY_Q)
	_add_key("ability_w", KEY_W)
	_add_key("ability_e", KEY_E)
	_add_key("ability_r", KEY_R)
	# Ctrl + Q/W/E/R spends a skill point on that ability (see PlayerController).
	_add_key("level_ability_q", KEY_Q, true)
	_add_key("level_ability_w", KEY_W, true)
	_add_key("level_ability_e", KEY_E, true)
	_add_key("level_ability_r", KEY_R, true)
	_add_key("talent_1", KEY_1, true)
	_add_key("talent_2", KEY_2, true)
	# Ctrl + 1-4 also buy a stat with a leftover skill point.
	_add_key("talent_3", KEY_3, true)
	_add_key("talent_4", KEY_4, true)
	_add_key("attack_move", KEY_A)
	_add_key("stop", KEY_S)
	_add_key("recall", KEY_B)
	_add_key("center_camera", KEY_SPACE)
	_add_key("toggle_camera_lock", KEY_Y)
	_add_key("toggle_range", KEY_C)
	_add_key("restart", KEY_R)
	_add_key("toggle_last_hit_helper", KEY_H)
	_add_key("toggle_shop", KEY_P)
	# Item slots 1-6 (drink a consumable or fire an item's active). Each slot
	# is its own action so a keybind menu can remap them later.
	for i in Inventory.ITEM_SLOTS:
		_add_key("item_slot_%d" % (i + 1), KEY_1 + i)
	_add_key("place_ward", KEY_7)
	_add_key("item_active_1", KEY_Z)
	_add_key("item_active_2", KEY_X)
	# Utility spells (data/spells/), picked at champion select.
	_add_key("spell_1", KEY_D)
	_add_key("spell_2", KEY_F)
	_add_key("scoreboard", KEY_TAB)
	_add_key("champion_select", KEY_F1)
	_add_key("interact", KEY_G)
	# Hold for the ping wheel, tap for a quick ping (core/pings.gd).
	_add_key("ping", KEY_V)
	_add_key("base_teleport", KEY_T)
	_add_key("team_buff_1", KEY_F5)
	_add_key("team_buff_2", KEY_F6)
	_add_key("team_buff_3", KEY_F7)
	_add_key("team_buff_4", KEY_F8)
	_add_key("relic_active", KEY_8)
	_add_key("main_menu", KEY_ESCAPE)
	_add_key("audio_settings", KEY_F10)
	_add_key("toggle_controls", KEY_F2)
	_add_key("toggle_fullscreen", KEY_F11)
	_add_key("toggle_fullscreen", KEY_ENTER, false, true)
	# The player's own keys (Settings > Key bindings) replace these defaults.
	# Headless runs (the dedicated server, smoke tests) keep the defaults.
	Keybinds.capture_defaults()
	if DisplayServer.get_name() != "headless":
		Keybinds.load_saved()


## Binds `key` to `action`, registering the action if it's new. Call it again
## with the same action to add a second key (F11 and Alt+Enter).
func _add_key(action: String, key: Key, ctrl := false, alt := false) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var ev := InputEventKey.new()
	ev.physical_keycode = key
	ev.ctrl_pressed = ctrl
	ev.alt_pressed = alt
	for old in InputMap.action_get_events(action):
		if old is InputEventKey and old.physical_keycode == key and old.ctrl_pressed == ctrl and old.alt_pressed == alt:
			return
	InputMap.action_add_event(action, ev)
