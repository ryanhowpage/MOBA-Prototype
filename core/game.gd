extends Node
## Global registry and match rules. Autoloaded as "Game".
## Every unit registers here so others can find enemies, and rewards
## (gold, XP) are handed out from one place when something dies.

signal bond_feed(label: String, team: int)
signal bond_callout(bond_id: String, template: String, label: String, unit, partner)
signal unit_died(unit, killer)
signal match_ended(winner_team)
## 3v3v3 (last team standing): `team` lost its core and is out of the match.
## `by_team` destroyed it (-1 if no team gets the credit).
signal team_eliminated(team, by_team)
## Game.lanes changed during a match: two lanes became the side lane, or a
## replay went back to before that (see refresh_lanes).
signal lanes_changed
## `team`'s fallen gate stands again (LaneGate.rebuild; not on online clients).
signal gate_rebuilt(team)
## Something happened that players should see or hear (core/audio.gd listens).
## `kind` names it ("cast", "attack", "hit", "level_up", "recall_start" ...),
## `unit` is who it happened to or who did it (may be null), `pos` is where.
## `info` carries details, e.g. {"ability": AbilityData} for "cast". The
## simulation only reports; it never waits on presentation. See emit_fx().
signal fx(kind: String, unit, pos: Vector3, info: Dictionary)
## A Reactor Module triggered (offline and online; FxDirector emits it): the
## HUD starts the Module's cooldown sweep.
signal reactor_cue(unit, module_id: String)

const TEAM_BLUE := 0
const TEAM_RED := 1
## The third team, only in play in 3v3v3 (see team_count).
const TEAM_GREEN := 2
## Jungle monsters and other neutral units: enemies of every team.
const TEAM_NEUTRAL := 3
## Every player team, in id order. Per-team arrays are sized to this, so they
## work in either mode; loops over the teams in play use teams() instead.
const TEAMS := [TEAM_BLUE, TEAM_RED, TEAM_GREEN]
## The names every machine agrees on; what this player reads is side_name().
const TEAM_NAMES := ["Blue", "Red", "Green"]

## Map bounds of the single-lane map (the lane runs along X). The map in
## play sets `map_half` (see map/lane_map.gd and map/three_lane_map.gd).
const MAP_HALF_X := 65.6  # The Spire: end walls behind the walled bases and fountain pads (map/lane_map.gd)
const MAP_HALF_Z := 17.5  # The Practice Range's deck, 35 m between the clamp lines (The Spire's own: LaneMap.HALF)

## Teams in play this match: 2 (5v5 and the small modes) or 3 (3v3v3). Set
## by the match setup before anything spawns.
var team_count := 2
## 3v3v3: teams whose core has fallen. They are out of the match: no waves,
## no respawns, and nobody counts them as an enemy. The last team left wins.
var eliminated: Array = []
const DELTA_RULES_PATH := "res://data/modes/delta.tres"
const SPIRE_RULES_PATH := "res://data/modes/spire.tres"
const HOLDOUT_RULES_PATH := "res://data/modes/holdout.tres"
var _mode_rules: ModeRules = null
var _mode_rules_key := ""

## Radius around a dying minion in which enemy champions earn XP.
const XP_SHARE_RADIUS := 12.0

var units: Array = []
## The Voyagers in `units`, in the same order. Checks that run every frame for
## every Voyager loop over these ten instead of every minion and tower.
var voyagers: Array = []
## Holdout's bosses and Raiders in `units` (see voyager_likes).
var elites: Array = []
## Towers in `units`, in the same order (enemy_towers_of).
var towers: Array = []
## Wards and buoys in `units`, in the same order.
var wards: Array = []
## False on the dedicated server (set by DedicatedServer.start_server), which
## has no screen: units skip health bars, name plates and model animation,
## and idle particles never start. Only presentation reads it; the
## simulation runs the same either way. Survives reset().
var presentation := true
var player = null
## True on an online client that watches as a spectator (no Game.player).
## Then the fog follows spectate_team: -1 shows every unit with no fog, a
## team id draws that team's fog of war and hides what it can't see.
var spectating := false
var spectate_team := -1
## Online tournament names for the teams (blue, red, green), from the
## server's lobby (net/competition.gd); "" keeps Blue / Red / Green. Not
## cleared by reset(): the online client sets and clears it.
var team_labels: Array = ["", "", ""]
## True while an online tournament match is paused (net/competition.gd): the
## clock and passive gold stop. The server also freezes the world.
var paused := false
var camera: Camera3D = null
var world: Node3D = null
var match_time := 0.0
var offline_loading := false
## Highlights minions your next auto-attack would kill. Off by default (H toggles).
var last_hit_helper := false
var game_over := false
## True once a champion has been killed by an enemy champion this match.
var first_blood_taken := false
## The match so far, for broadcasts (core/match_story.gd).
var story := MatchStory.new()
## Fog of war (core/vision.gd). Null means everyone sees everything.
var vision = null
## Per team: the enemy units that team could see at the last Vision.rebuild,
## and which rebuild that was (see visible_enemies_of). Visibility only
## changes when Vision rebuilds, so the list is worked out once per rebuild
## instead of on every call (towers, minions and bots ask many times a frame).
var _visible_cache: Array = [[], [], []]
var _visible_key: Array = [-1, -1, -1]
## Chosen on the champion select screen. Kept across restarts (R) so you
## replay as the same champion; null shows the select screen again.
var picked_champion: ChampionData = null
## Champions per team chosen on the select screen (0 = data/match_setup.tres).
var picked_team_size := 0
## Single player: the two-team map picked in the menu or on Voyager select
## (a MatchSetup.MAP_* id, "" for the size default). See MatchSetup.two_team_map.
var picked_map := ""
var picked_match_setup := {}
## Holdout: the HoldoutMapData id picked on the map screen, and whether it is
## played on Hard.
var picked_holdout := "shell"
var picked_holdout_hard := false
var jammers: Array = []
## The map in play (a MatchSetup.MAP_* id), set when the map is built.
var map_id := ""
## Bot picks from the select screen, per team ([blue, red]), indexed by team
## slot. Champions: a ChampionData or null (the roster's usual champion).
## Lanes: a MatchSetup.LANE_* value or a lane index. Kept across restarts.
var picked_spire_lineup := []
var picked_random_bots := false
var picked_bot_champions: Array = [[], [], []]
var picked_bot_lanes: Array = [[], [], []]
## Relic loadout chosen on champion select: 3 relic ids (data/relics/). Empty
## means the default for the champion's class.
var picked_relics: Array = []
## Utility spells chosen on champion select: two spell ids (data/spells/), D
## then F. Empty means the pair for the champion's class (Spells.default_ids).
var picked_spells: Array = []
var picked_reactor_page: Dictionary = {}
## Online: enemy Voyagers shown on your minimap only (Reactor Strain Loud
## Engine), as [x, z, team] rows from the server's props. Offline the
## minimap reads ReactorPageNodes.minimap_revealed itself.
var reactor_minimap_marks: Array = []
## Practice option from champion select: show enemy cooldowns over their heads.
## Off by default. It only takes effect in 1v1 single player (see
## enemy_cooldowns_allowed); show_enemy_cooldowns is whether it is on this match.
var picked_enemy_cooldowns := false
var show_enemy_cooldowns := false
## Single player in the DEV client: bots alone on a lane play it with the trained
## lane bot (core/trained_laner.gd). Switched off with a box in Voyager select.
var picked_trained_laners := true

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
		invalidate_walk_obstacles()
## Grid over `obstacles` (built on first use) so a unit only tests the rocks
## near it. Units wider than ROCK_GRID_REACH test every rock.
var _rock_grid: ShapeGrid = null
var _walk_circles := PackedVector3Array()
## Where the walls Voyagers raise (Blast Wall, solid kit zones) begin in it.
var _raised_from := 0
var walk_obstacle_version := 0
var _circle_version := -1
# A one-metre cell, including its corners, fits within 0.708 m of its
# centre. Certify whole cells for ordinary walkers, never a sampled path.
const WALK_CELL_RADIUS := 0.8
const WALK_CELL_REACH := WALK_CELL_RADIUS + 0.71
var _clear_cells := {}
## The C++ walking kernel (NativeWalk), or null to walk in GDScript. `_walk` is
## the same one while it holds the current obstacles; ask walk_kernel() for it.
var _walk_native = NativeWalk.make(&"WalkKernel")
var _walk = null

func invalidate_walk_obstacles() -> void:
	_clear_cells.clear()
	walk_obstacle_version += 1
	_rock_grid = null


func is_walk_structure(unit) -> bool:
	return unit is Tower or unit is CoreStructure or unit is LaneGate


func _refresh_walk_circles() -> void:
	if _circle_version == walk_obstacle_version:
		return
	_circle_version = walk_obstacle_version
	_walk_circles = obstacles.duplicate()
	for unit in units:
		if is_instance_valid(unit) and is_walk_structure(unit) and unit.alive:
			# Towers and gates walk-block their drawn footprint (walk_circles),
			# which can differ from the radius used for attacks and hits.
			if unit.has_method("walk_circles"):
				_walk_circles.append_array(unit.walk_circles())
			else:
				var at: Vector3 = unit.global_position
				_walk_circles.append(Vector3(at.x, at.z, unit.radius))
	for jammer in jammers:
		# A Jammer is solid only once it's online (or done): before 8:30 the
		# enemy can't see it, so an invisible wall would give its spot away.
		if not is_instance_valid(jammer) or not (jammer.active or jammer.captured or jammer.enemy_unlocked):
			continue
		var pos: Vector3 = jammer.position
		_walk_circles.append(Vector3(pos.x, pos.z, jammer.FOOTPRINT))
	# A raised wall blocks walking for everyone while it stands. These stay last.
	_raised_from = _walk_circles.size()
	if not Construct.barriers.is_empty():
		_walk_circles.append_array(Construct.blast_circles())
	if not KitZone.active.is_empty():
		_walk_circles.append_array(KitZone.solid_circles())
	_walk = null
	if _walk_native != null and (walls == null or walls.get("native") != null):
		_walk_native.set_world(_walk_circles, obstacles.size(), map_bounds, arena_rect,
			null if walls == null else walls.native, LaneGate.PYLON_WALK_RADIUS, LaneGate.PYLON_OFFSET)
		_walk = _walk_native


## The C++ walking kernel, holding the obstacles as they are now, or null when
## GDScript does the walking.
func walk_kernel():
	if _circle_version != walk_obstacle_version:
		_refresh_walk_circles()
	return _walk


## The walls a unit of `team` finds its way round: Game.walls, plus the doors
## that are closed to it (map/team_doors.gd).
func walls_for(team: int):
	return walls if team_walls.is_empty() else team_walls[clampi(team, 0, TEAM_NEUTRAL)]


const ROCK_GRID_REACH := 3.0
## Walls lining the lanes (map/lane_walls.gd, filled by map/terrain.gd), or
## null. Like the rocks they block walking only; units walking to a point
## behind one go round through an entryway (Unit._move_toward).
var walls = null:
	set(value):
		walls = value
		invalidate_walk_obstacles()
## Doors only one team walks through (map/team_doors.gd): {"team", "a", "b"}
## on the ground plane. Empty on maps without them.
var team_doors: Array[Dictionary] = []
## With doors: the walls as each team finds them (index by team, neutral
## included), every other team's doors closed. See walls_for().
var team_walls: Array = []
## Static clouds (the map's brush), as polygons on the ground plane, filled
## by map/terrain.gd from MapLayout.clouds. Units inside one are hidden from
## enemies outside it (core/vision.gd, core/sight_blockers.gd).
var clouds: Array[PackedVector2Array] = []
## Walkable outline of the map on the ground plane (x, z), convex, when the
## deck isn't the map_half box (The Delta's triangle). Empty: the box only.
## clamp_to_map, clamp_near and push_out_of_rocks keep points inside it.
var map_bounds := PackedVector2Array():
	set(value):
		map_bounds = value
		_bounds_inward.clear()
		var n := map_bounds.size()
		if n >= 3:
			var ccw := _bounds_ccw()
			for i in n:
				var e := map_bounds[(i + 1) % n] - map_bounds[i]
				_bounds_inward.append(Vector2(-e.y, e.x).normalized() if ccw else Vector2(e.y, -e.x).normalized())
		invalidate_walk_obstacles()
## The inward normal of each map_bounds edge (empty with fewer than 3 points).
var _bounds_inward := PackedVector2Array()
## The deck's true outline (x, z) on maps whose deck isn't convex (Holdout's):
## a ring round each part of it and one round each hole. clamp_to_map and
## clamp_near bring a point beyond it back over the rail, so nobody dashes
## into open space. Empty elsewhere: map_bounds says it all.
var map_floor: Array[PackedVector2Array] = []
## How far inside map_floor's edge a point brought back stands.
const FLOOR_MARGIN := 0.5
## Towers take this share of damage until match_time reaches tower_early_seconds.
var tower_early_damage_taken := 1.0
## 5v5: the Relay Gate arena on the ground plane (x, z), off the map. Zero
## size when there is none. Units there are clamped to it (clamp_to_map).
var arena_rect := Rect2():
	set(value):
		arena_rect = value
		invalidate_walk_obstacles()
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
## The Practice Range (core/practice_range.gd) while one runs, else null. Its
## meter gets every hit, heal and shield (MatchStats) for the per-ability readout.
var practice = null
## The wave director of a Holdout match (core/holdout_director.gd), null in
## every other mode.
var holdout = null


## Match pauses disable the world without pausing the SceneTree.
## Keep delays independent of the caster, whose lifetime each callback checks.
func match_timer(seconds: float, physics := false) -> Timer:
	var timer := Timer.new()
	timer.one_shot = true
	timer.process_callback = Timer.TIMER_PROCESS_PHYSICS if physics else Timer.TIMER_PROCESS_IDLE
	timer.timeout.connect(timer.queue_free)
	world.add_child(timer)
	# Wave lists start with a zero delay: fire on the next tick.
	timer.start(maxf(seconds, 0.000001))
	return timer


func _ready() -> void:
	AccountSession.token()
	_setup_input()
	# Solid buttons in every menu and screen (DarkRelay.ui_theme).
	var theme := DarkRelay.ui_theme()
	get_tree().root.theme = theme
	# The design system's UI font (Inter) for anything that falls back to the
	# engine font, including text measured with ThemeDB.fallback_font.
	ThemeDB.fallback_font = theme.default_font
	ThemeDB.fallback_font_size = theme.default_font_size
	# Screens on a CanvasLayer (Settings, Key Bindings, Feedback, the HUD and
	# shop) don't inherit the root window's theme, so the default theme takes
	# the same buttons and check boxes.
	var fallback := ThemeDB.get_default_theme()
	if fallback != null:
		fallback.merge_with(theme)
	unit_died.connect(_on_unit_died)


func _process(delta: float) -> void:
	if not game_over and not paused and not offline_loading:
		match_time += delta
		# Holdout pays by the wave (HoldoutRules), and nothing in between.
		if holdout == null:
			_tick_passive_gold(delta)


## Release scene-owned objects before the next scene starts using the autoload.
func clear_world_references() -> void:
	SkinKit.clear_match()
	offline_loading = false
	CouplerFx.release_world()
	Minion.release_world()
	FogOverlay.tinted.clear()
	jammers.clear()
	units.clear()
	voyagers.clear()
	elites.clear()
	towers.clear()
	wards.clear()
	player = null
	camera = null
	world = null
	vision = null
	_visible_cache = [[], [], []]
	_visible_key = [-1, -1, -1]
	lanes = []
	map_info = {}
	walls = null
	team_doors = []
	team_walls = []
	pool = null
	rules = null
	team_systems = null
	synergies = null
	pings = null
	practice = null
	holdout = null


## Matches that skip Voyager Select use the chosen Voyager's Recommended page.
func use_recommended_reactor_page() -> void:
	picked_reactor_page = {}


func reset() -> void:
	clear_world_references()
	# The next world is built in the color set picked in Settings.
	Display.apply_team_colors()
	spectating = false
	spectate_team = -1
	match_time = 0.0
	game_over = false
	first_blood_taken = false
	story = MatchStory.new()
	reactor_minimap_marks = []
	team_count = 2
	eliminated = []
	map_half = Vector2(MAP_HALF_X, MAP_HALF_Z)
	map_bounds = PackedVector2Array()
	map_floor = []
	floor_size = Vector2(170, 90)
	obstacles = PackedVector3Array()
	clouds = []
	tower_early_damage_taken = 1.0
	arena_rect = Rect2()
	tower_early_seconds = 0.0
	show_enemy_cooldowns = false
	map_id = ""
	Crits.reset()


## Enemy cooldowns over heads are a practice aid for 1v1 single player only;
## every other mode (team matches, online) never shows them.
func enemy_cooldowns_allowed(team_size: int, is_online: bool) -> bool:
	return team_size == 1 and not is_online


## Every Voyager, and Holdout's bosses and Raiders: what
## Unit.counts_as_voyager() is true for. For effects that look for an enemy
## Voyager; Game.voyagers holds only real ones.
func voyager_likes() -> Array:
	return voyagers if elites.is_empty() else voyagers + elites


func register(u) -> void:
	if not units.has(u):
		units.append(u)
		if u is Champion:
			voyagers.append(u)
		elif u is Unit and u.elite:
			elites.append(u)
		elif u is Tower:
			towers.append(u)
		elif u is Ward:
			wards.append(u)
		if is_walk_structure(u):
			invalidate_walk_obstacles()
		_visible_key = [-1, -1, -1]


func unregister(u) -> void:
	units.erase(u)
	voyagers.erase(u)
	elites.erase(u)
	towers.erase(u)
	wards.erase(u)
	# Clear Practice Range attackers before their object keys become invalid.
	if u.is_champion:
		for other in units:
			if is_instance_valid(other):
				other.assist_marks.erase(u)
				other.stat_hitters.erase(u)
	if is_walk_structure(u):
		invalidate_walk_obstacles()
	_visible_key = [-1, -1, -1]


## The towers among enemies_of(team), without walking every unit.
func enemy_towers_of(team: int) -> Array:
	var out := []
	for t in towers:
		if is_instance_valid(t) and t.alive and t.targetable and t.team != team:
			out.append(t)
	return out


## Living, targetable units that are not on `team`.
func enemies_of(team: int) -> Array:
	var out := []
	for u in units:
		if is_instance_valid(u) and u.alive and u.targetable and u.team != team:
			out.append(u)
	return out


## The team whose fog of war the screen shows: the player's, or the team a
## spectator chose; -1 when nothing is hidden (spectating everything, or a
## bots-only match).
func viewer_team() -> int:
	if player != null and is_instance_valid(player):
		return -1 if is_eliminated(player.team) else player.team
	return spectate_team if spectating else -1


func viewer_sees_landing(owner_team: int, point: Vector3) -> bool:
	var team := viewer_team()
	return team < 0 or team == owner_team or vision == null or vision.point_seen(team, Vector2(point.x, point.z))


## True if `team` can see `u` through the fog of war. A team always sees its own units.
func can_see(team: int, u) -> bool:
	if team < 0 or vision == null or u.team == team or team == TEAM_NEUTRAL:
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
		var ids: Dictionary = vision.seen_ids(team)
		for u in units:
			if is_instance_valid(u) and u.team != team and ids.has(u.get_instance_id()) \
					and not (u is Champion and u.hidden_in_peak_drop()):
				seen.append(u)
		_visible_cache[team] = seen
		_visible_key[team] = key
	for u in _visible_cache[team]:
		if is_instance_valid(u) and u.alive and u.targetable:
			out.append(u)
	return out


## visible_enemies_of(team), only the ones within `reach` plus their own
## radius of `p` along both ground axes: a cheap box that never drops a unit
## within that distance, so callers still make their exact range check.
## Towers and minions ask every frame; most enemies are across the map.
func visible_enemies_near(team: int, p: Vector3, reach: float) -> Array:
	var out := []
	if not vision is Vision or team < 0 or team >= _visible_cache.size():
		for u in visible_enemies_of(team):
			var r: float = reach + u.radius
			if absf(u.global_position.x - p.x) <= r and absf(u.global_position.z - p.z) <= r:
				out.append(u)
		return out
	if _visible_key[team] != vision.serial:
		visible_enemies_of(team)  # refreshes _visible_cache[team]
	for u in _visible_cache[team]:
		if not is_instance_valid(u):
			continue
		var r: float = reach + u.radius
		var up: Vector3 = u.global_position
		if absf(up.x - p.x) <= r and absf(up.z - p.z) <= r and u.alive and u.targetable:
			out.append(u)
	return out


func flat_dist(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func clamp_to_map(p: Vector3) -> Vector3:
	# Points in or near the Relay Gate arena stay inside the arena instead.
	if in_arena(p):
		return Vector3(clampf(p.x, arena_rect.position.x, arena_rect.end.x), 0.0, clampf(p.z, arena_rect.position.y, arena_rect.end.y))
	return _on_floor(inside_bounds(Vector3(clampf(p.x, -map_half.x, map_half.x), 0.0, clampf(p.z, -map_half.y, map_half.y))))


## Like clamp_to_map, but decided by where the unit is (`from`): a unit in the
## Relay Gate arena stays in it, a unit on the map stays on the map, however
## far the point is.
func clamp_near(from: Vector3, p: Vector3) -> Vector3:
	if in_arena(from):
		return Vector3(clampf(p.x, arena_rect.position.x, arena_rect.end.x), 0.0, clampf(p.z, arena_rect.position.y, arena_rect.end.y))
	return _on_floor(inside_bounds(Vector3(clampf(p.x, -map_half.x, map_half.x), 0.0, clampf(p.z, -map_half.y, map_half.y))), from)


## True if `p` is on the deck, on a map with a map_floor.
func on_floor(p: Vector3) -> bool:
	var inside := false
	for ring in map_floor:
		if Geometry2D.is_point_in_polygon(Vector2(p.x, p.z), ring):
			inside = not inside
	return inside


## `p`, brought back onto the deck when it is beyond map_floor's outline: to
## where the way from `from` last leaves the deck, or without one (or when
## `from` is off the deck too) to the nearest spot.
func _on_floor(p: Vector3, from = null) -> Vector3:
	if map_floor.is_empty() or on_floor(p):
		return p
	var q := Vector2(p.x, p.z)
	var start = Vector2(from.x, from.z) if from is Vector3 and on_floor(from) else null
	var best := q
	var gap := INF
	for ring in map_floor:
		for i in ring.size():
			var a := ring[i]
			var b := ring[(i + 1) % ring.size()]
			var c = Geometry2D.get_closest_point_to_segment(q, a, b) if start == null else Geometry2D.segment_intersects_segment(start, q, a, b)
			if c != null and q.distance_squared_to(c) < gap:
				gap = q.distance_squared_to(c)
				best = c
	if start != null:
		best = best.move_toward(start, FLOOR_MARGIN)
	else:
		best += q.direction_to(best) * FLOOR_MARGIN
	return Vector3(best.x, p.y, best.y)


## `p` moved inside map_bounds, at least `margin` from its edges (unchanged
## when there are no bounds or it is already inside). Pushes in along each
## edge's inward normal, which is exact for a convex outline.
func inside_bounds(p: Vector3, margin := 0.0) -> Vector3:
	if _bounds_inward.is_empty():
		return p
	var q := Vector2(p.x, p.z)
	for pass_i in 2:
		var moved := false
		for i in _bounds_inward.size():
			var inward := _bounds_inward[i]
			var d := inward.dot(q - map_bounds[i])
			if d < margin:
				q += inward * (margin - d)
				moved = true
		if not moved:
			break
	return Vector3(q.x, p.y, q.y)


## True if map_bounds winds counter-clockwise in (x, z) (positive signed area).
func _bounds_ccw() -> bool:
	var area := 0.0
	var n := map_bounds.size()
	for i in n:
		area += map_bounds[i].cross(map_bounds[(i + 1) % n])
	return area > 0.0


## True if `p` is in (or within ARENA_MARGIN of) the Relay Gate arena, the
## separate fighting area off the edge of the 5v5 map.
func in_arena(p: Vector3) -> bool:
	if arena_rect.size == Vector2.ZERO:
		return false
	return arena_rect.grow(ARENA_MARGIN).has_point(Vector2(p.x, p.z))


## `p` moved to the edge of any rock or lane wall it is inside, for a unit of
## `radius`. Use it on destinations so nobody is sent into a rock. `from`
## (where the unit stands), if given, picks the wall face a point on a wall's
## center line goes to.
func push_out_of_rocks(p: Vector3, radius := 0.0, from = null, include_towers := true) -> Vector3:
	var native = walk_kernel()
	if native != null:
		return native.push_out(p, radius, from, include_towers)
	if radius <= WALK_CELL_RADIUS and _clear_walk_cell(p):
		return p
	_refresh_walk_circles()
	var arena := in_arena(p)
	for attempt in 4:
		if _walk_point_clear(p, radius, include_towers, arena):
			return p
		var clear := _resolve_walk_constraints(p, radius, from, include_towers, arena)
		if p.is_equal_approx(clear):
			break
		p = clear
	# A narrow gap may have no solution along the original push direction.
	if from is Vector3 and flat_dist(p, from) <= radius and in_arena(from) == arena and _walk_point_clear(from, radius, include_towers, arena):
		return from
	for ring in range(1, 9):
		for side in 16:
			var offset := Vector2.RIGHT.rotated(side * TAU / 16.0) * ring * maxf(radius, 0.25)
			var candidate := p + Vector3(offset.x, 0, offset.y)
			if _walk_point_clear(candidate, radius, include_towers, arena):
				return candidate
	return _walk_bounds(p, radius, arena)


# The ordinary solver still handles every cell touching terrain. In
# particular, the face chosen for a blocked goal can depend on the caller.
func _clear_walk_cell(p: Vector3) -> bool:
	if absf(p.x) > 256.0 or absf(p.z) > 256.0:
		return false
	var cell := Vector2i(floori(p.x), floori(p.z))
	var known = _clear_cells.get(cell)
	if known != null:
		return known
	var center := Vector3(cell.x + 0.5, 0.0, cell.y + 0.5)
	_refresh_walk_circles()
	var clear: bool = (arena_rect.size == Vector2.ZERO or not arena_rect.grow(ARENA_MARGIN + 1.0).has_point(Vector2(center.x, center.z))) \
		and inside_bounds(center, WALK_CELL_REACH) == center \
		and (walls == null or walls.disk_clear(Vector2(center.x, center.z), WALK_CELL_REACH)) \
		and _first_rock_inside(center, WALK_CELL_REACH) == _walk_circles.size()
	_clear_cells[cell] = clear
	return clear


func _walk_bounds(p: Vector3, radius: float, arena: bool) -> Vector3:
	if arena:
		var bounds := arena_rect.grow(-radius)
		return Vector3(clampf(p.x, bounds.position.x, bounds.end.x), p.y, clampf(p.z, bounds.position.y, bounds.end.y))
	return inside_bounds(p, radius) if not map_bounds.is_empty() else p


## True if a disk of `radius` at `p` is clear of walls, blocks, rocks and
## towers and inside the map (or the Relay Gate arena, if `p` is in it).
func spot_clear(p: Vector3, radius := 0.0) -> bool:
	var native = walk_kernel()
	if native != null:
		return native.spot_clear(p, radius)
	return _walk_point_clear(p, radius, true, in_arena(p))


func _walk_point_clear(p: Vector3, radius: float, include_towers: bool, arena: bool) -> bool:
	if not _walk_bounds(p, radius, arena).is_equal_approx(p):
		return false
	if walls != null and not walls.push_out(p, radius).is_equal_approx(p):
		return false
	var count := _walk_circles.size() if include_towers else obstacles.size()
	for i in range(_first_rock_inside(p, radius), count):
		var circle := _walk_circles[i]
		if Vector2(p.x - circle.x, p.z - circle.y).length() < circle.z + radius - 0.0001:
			return false
	return true


func _resolve_walk_constraints(p: Vector3, radius: float, from, include_towers: bool, arena: bool) -> Vector3:
	p = _walk_bounds(p, radius, arena)
	if walls != null:
		p = walls.push_out(p, radius, from)
	var count := _walk_circles.size() if include_towers else obstacles.size()
	for i in range(_first_rock_inside(p, radius), count):
		var o := _walk_circles[i]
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
	var native = walk_kernel()
	if native != null:
		return native.slide(from, to, radius)
	if _walk_circles.is_empty() and walls == null:
		return _walk_bounds(to, radius, in_arena(from))
	if radius <= WALK_CELL_RADIUS and _clear_walk_cell(to):
		return to
	if walls != null:
		to = walls.push_out(to, radius, from)
	var mv := Vector2(to.x - from.x, to.z - from.z)
	var p := to
	for i in range(_first_rock_inside(p, radius, true), _walk_circles.size()):
		var o := _walk_circles[i]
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
			var tangent := Vector2(-n.y, n.x)
			if tangent.dot(mv) < 0.0:
				tangent = -tangent
			q += tangent * mv.length()
		p = Vector3(q.x, p.y, q.y)
	return push_out_of_rocks(p, radius, from)


func _ensure_rock_grid() -> void:
	if _rock_grid == null:
		var boxes: Array[Rect2] = []
		for o in _walk_circles:
			var r := o.z + ROCK_GRID_REACH + 0.01
			boxes.append(Rect2(o.x - r, o.y - r, r * 2.0, r * 2.0))
		_rock_grid = ShapeGrid.new(boxes)


const STEER_MARGIN := 0.08


## Keep the extra clearance from closing a physically passable gate.
func steer_radius(c: Vector3, radius: float) -> float:
	var size := c.z + radius
	if is_equal_approx(c.z, LaneGate.PYLON_WALK_RADIUS) and size < LaneGate.PYLON_OFFSET:
		return size + minf(STEER_MARGIN, (LaneGate.PYLON_OFFSET - size) * 0.8)
	return size + STEER_MARGIN


func near_structure(p: Vector3, radius: float) -> bool:
	var native = walk_kernel()
	if native != null:
		return native.near_structure(p, radius)
	var i := _first_rock_inside(p, radius)
	return i >= obstacles.size() and i < _walk_circles.size()


## Local steering considers structures, not terrain rocks. The midpoint
## query covers the next few metres within the existing grid padding.
func structure_ahead(a: Vector2, dir: Vector2, distance: float, radius: float, skip := -1) -> int:
	var native = walk_kernel()
	if native != null:
		return native.structure_ahead(a, dir, distance, radius, skip)
	if _walk_circles.size() == obstacles.size():
		return -1
	_ensure_rock_grid()
	var reach := minf(distance, 2.0 * maxf(0.0, ROCK_GRID_REACH - radius - STEER_MARGIN))
	var nearest := INF
	var hit := -1
	# The grid returns indices in order, terrain before structures.
	var candidates := _rock_grid.candidates(a + dir * (0.5 * reach))
	var first := obstacles.size()
	if candidates.is_empty() or candidates[-1] < first:
		return -1
	for i in candidates:
		if i < first or i == skip:
			continue
		var c := _walk_circles[i]
		var v := Vector2(c.x, c.y) - a
		var along := v.dot(dir)
		if along <= 0.0 or along - c.z - radius - STEER_MARGIN >= minf(nearest, reach):
			continue
		var size := steer_radius(c, radius) - 0.001
		if (v - dir * minf(along, reach)).length_squared() >= size * size:
			continue
		# The destination itself may be on the rim. Accept an approach
		# from this side, but still route to a goal on the far side.
		if along >= distance:
			continue
		nearest = along - size
		hit = i
	return hit


## Connected footprints act as one barrier for a walker of this size.
func structure_group(hit: int, radius: float) -> PackedInt32Array:
	_ensure_rock_grid()
	var group := PackedInt32Array([hit])
	var k := 0
	while k < group.size():
		var c := _walk_circles[group[k]]
		k += 1
		for i in _rock_grid.candidates(Vector2(c.x, c.y)):
			if i < obstacles.size() or group.has(i):
				continue
			var other := _walk_circles[i]
			if Vector2(c.x - other.x, c.y - other.y).length() <= c.z + other.z + 2.0 * radius:
				group.append(i)
	return group


## Index of the first rock (in `obstacles` order) that `p` is inside, for a
## unit of `radius`, or _walk_circles.size() if none. The push loops above start
## there: rocks before it leave `p` alone, so skipping them changes nothing,
## and once a rock moves `p` every later rock is checked as before.
## `sliding` uses slide_past_rocks' own arithmetic for the test, so the
## answer matches that loop's to the last bit.
func _first_rock_inside(p: Vector3, radius: float, sliding := false) -> int:
	if _walk_circles.is_empty():
		return 0
	if radius > ROCK_GRID_REACH:
		return 0
	_ensure_rock_grid()
	for i in _rock_grid.candidates(Vector2(p.x, p.z)):
		var o := _walk_circles[i]
		var d := (Vector2(p.x, p.z) - Vector2(o.x, o.y)) if sliding else Vector2(p.x - o.x, p.z - o.y)
		if d.length() < o.z + radius:
			return i
	return _walk_circles.size()


## Gives `champ` gold they earned, in full. With the team pool on, their
## team's pool also gains a bonus on top (TeamRules.pool_bonus, a share of
## the gain); nothing is taken from `champ`. `skim` false (the name is kept
## for older call sites) adds no pool bonus (objective rewards, refunds,
## passive income). Fractions carry over so small gains aren't rounded away.
## The gain is recorded in the champion's stats under `source`, or `source_kind`
## when empty: one of MatchStats.GOLD_SOURCES. `source_kind` also decides which
## reactor page bonuses apply.
## Returns what `champ` kept.
func award_gold(champ, amount: float, skim := true, source_kind := "other", victim = null, source := "") -> float:
	if champ == null or not is_instance_valid(champ) or amount <= 0.0:
		return 0.0
	amount = amount * ReactorPage.gold_mult(champ, source_kind) + ReactorPage.bonus_gold(champ, source_kind, victim)
	if skim and pool != null and is_team(champ.team):
		pool.add(champ.team, amount * rules.pool_bonus, "bonus")
	champ.gold_carry += amount
	if champ.stats != null:
		champ.stats.note_gold(source if source != "" else source_kind, amount)
	var whole := int(floor(champ.gold_carry + 0.0001))
	champ.gold += whole
	champ.gold_carry -= whole
	return amount


## Pays `champ` for landing the last hit on `victim` and reports it as a
## "last_hit_gold" fx event (the "+N gold" popup and coin sound,
## visuals/combat_text.gd). `source` replaces the source the victim gives (see
## award_gold). Returns what `champ` kept.
func award_last_hit(champ, victim, amount: float, source := "") -> float:
	var kept := award_gold(champ, amount, true, last_hit_kind(victim), victim, source)
	if kept > 0.0:
		emit_fx("last_hit_gold", victim, null, {"champ": champ, "amount": kept})
	return kept


## The `source_kind` of a last hit on `victim` (see award_gold).
func last_hit_kind(victim) -> String:
	if victim is SalvageDrone:
		return "drone"
	if victim is Monster and victim.camp != null:
		return "camp"
	if victim is RelayBeast:
		return "leviathan"
	if victim is Minion:
		return "minion"
	if victim.is_structure:
		return "structure"
	if victim.is_ward:
		return "ward"
	if victim.is_pet:
		return "pet"
	return "other"


## Passive income: every champion (players and bots, alive or dead) gets
## ShopRules.passive_gold each passive_gold_interval seconds. Puppets on an
## online client are skipped: the server pays and sends the gold.
func _tick_passive_gold(delta: float) -> void:
	var r := Shop.rules()
	if r.passive_gold <= 0.0 or r.passive_gold_interval <= 0.0:
		return
	var income := delta * r.passive_gold / r.passive_gold_interval
	for u in voyagers:
		if is_instance_valid(u) and u.is_champion and not u.puppet:
			u.accrue_passive_gold(income)


## Champions who earn an assist on `victim`'s death: enemies of the victim
## (other than the killer) who damaged, stunned or slowed them within
## ShopRules.assist_window seconds, plus allies who healed or shielded the
## killer or one of those champions in that time.
func _assisters(victim, killer_champ) -> Array:
	var since := match_time - Shop.rules().assist_window
	var fighters := []
	if killer_champ != null:
		fighters.append(killer_champ)
	for c in victim.assist_marks.keys():
		if is_instance_valid(c) and c.team != victim.team and victim.assist_marks[c] >= since and not fighters.has(c):
			fighters.append(c)
	var out := []
	for c in fighters:
		if c != killer_champ and not out.has(c):
			out.append(c)
		for h in c.assist_marks.keys():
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
	for c in voyagers:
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


## Color for a team, or for neutral monsters, in the player's color set
## (core/team_colors.gd; Classic is blue, red, green and gold).
func team_color(t: int) -> Color:
	return TeamColors.color(t)


func neutral_color() -> Color:
	return TeamColors.color(TEAM_NEUTRAL)


## The team's color name in the player's color set ("Blue", "Red", "Green" in
## Classic), whatever a tournament calls the team.
func side_name(t: int) -> String:
	return TeamColors.name_of(t)


## A tournament's name for the team, or its color name ("Neutral" for anything
## that isn't a team).
func team_name(t: int) -> String:
	if t >= 0 and t < team_labels.size() and str(team_labels[t]) != "":
		return team_labels[t]
	return side_name(t)


## The name of the map this match plays (The Delta, Relay Prime or The Spire).
func map_name() -> String:
	if map_id != "":
		return MatchSetup.map_title(map_id)
	if team_count == 3:
		return MatchSetup.map_title(MatchSetup.MAP_DELTA)
	return MatchSetup.map_title(MatchSetup.MAP_PRIME if lanes.size() > 1 else MatchSetup.MAP_SPIRE)


## The teams in play this match, in id order.
func teams() -> Array:
	return TEAMS.slice(0, team_count)


## True if `t` is a player team (not neutral, not -1).
func is_team(t: int) -> bool:
	return t >= 0 and t < TEAMS.size()


## The other teams in play, from `t`'s point of view.
func enemy_teams(t: int) -> Array:
	return teams().filter(func(o): return o != t and not eliminated.has(o))


## True once `t` has lost its core in 3v3v3 and is out of the match.
func is_eliminated(t: int) -> bool:
	return eliminated.has(t)


## The teams still in the match (all of them in two-team play).
func alive_teams() -> Array:
	return teams().filter(func(o): return not eliminated.has(o))


## The per-mode numbers (data/mode_rules.gd): The Delta's file with three
## teams, the defaults otherwise.
func mode_rules() -> ModeRules:
	# The Practice Range plays on the Spire's deck but keeps the defaults
	# (no overtime or Beacon there).
	var key := "holdout" if holdout != null else "delta" if team_count == 3 else ("spire" if map_id == MatchSetup.MAP_SPIRE and practice == null else "default")
	if _mode_rules == null or _mode_rules_key != key:
		_mode_rules_key = key
		match key:
			"delta": _mode_rules = load(DELTA_RULES_PATH)
			"spire": _mode_rules = load(SPIRE_RULES_PATH)
			"holdout": _mode_rules = load(HOLDOUT_RULES_PATH)
			_: _mode_rules = ModeRules.new()
	return _mode_rules


## Last team standing (3v3v3): `t` lost its core to `by_team`. Pays the
## destroyers ModeRules.elimination_gold each, takes `t`'s champions, minions
## and buildings off the map (its champions stay dead), keeps both core tower prerequisites
## for the remaining teams, and ends the match once one team
## is left. Online clients get the list through the snapshot.
func eliminate_team(t: int, by_team: int) -> void:
	if game_over or eliminated.has(t) or not is_team(t):
		return
	eliminated.append(t)
	var reward := mode_rules().elimination_gold
	var keep_waves := mode_rules().final_duel_side_lane and eliminated.size() == 1
	for u in units.duplicate():
		if not is_instance_valid(u):
			continue
		if u.is_champion:
			if u.team == by_team and reward > 0:
				award_gold(u, reward, false, "elimination")
			elif u.team == t and u.alive:
				u.die(null)
			continue
		# Its buildings, minions and wards go. Other teams' minions in the lanes
		# that lead to it walk on down the side lane (refresh_lanes), or go too
		# when the mode has none.
		var gone: bool = u.team == t and (u.is_structure or u is Minion or u.is_ward or u is SignalBeacon or u is ScanProbe or u is MooringBuoy \
			or u is TrussBuild or u is Pet or u is Decoy or u is ShelterDome)
		if not gone and not keep_waves and u is Minion and u.lane != null and u.lane.has_team(t):
			gone = true
		if gone and not u.puppet:
			if u is Tower and is_instance_valid(u.ruin):
				u.ruin.on_tower_destroyed(-1)
			unregister(u)
			u.queue_free()
	refresh_lanes()
	# Each core still needs both of its core towers down, even the one that
	# faces the team that is now out (see CoreStructure).
	team_eliminated.emit(t, by_team)
	var left := alive_teams()
	if left.size() == 1:
		end_match(left[0])


## Last team standing: true once a team is out and two are left to fight it
## out (see ModeRules' final_duel_* settings).
func in_final_duel() -> bool:
	return not eliminated.is_empty() and not game_over


## The map's capture objective (The Delta's Reactor, The Spire's Beacon), or
## null. TeamSystems holds it where the map has team systems; The Spire has
## none, so it lives in map_info there.
func reactor() -> CaptureReactor:
	if team_systems != null:
		return team_systems.reactor
	var r = map_info.get("reactor")
	return r if r is CaptureReactor else null


## Overtime (ModeRules.overtime_seconds, The Spire): true once the match has
## run that long. Every wave comes out as super minions and structures take
## more damage, so even matches end. Online clients follow the server's
## match_time, so the HUD can announce it too.
func in_overtime() -> bool:
	var at := mode_rules().overtime_seconds
	return at > 0.0 and match_time >= at and not game_over


## Damage multiplier for structures right now (final duel and overtime
## boosts, else 1).
func structure_damage_taken_mult() -> float:
	var m := 1.0
	if in_final_duel():
		m *= mode_rules().final_duel_structure_damage_mult
	if in_overtime():
		var mr := mode_rules()
		m *= mr.overtime_structure_damage_mult + mr.overtime_ramp_per_minute * (match_time - mr.overtime_seconds) / 60.0
	return m


## Online clients: the server's list of knocked-out teams. Reports each
## newly eliminated team for the kill feed (no rewards: the server pays).
func set_eliminated_from_server(list: Array) -> void:
	for t in list:
		if not eliminated.has(int(t)):
			eliminated.append(int(t))
			refresh_lanes()
			team_eliminated.emit(int(t), -1)


## The team credited with destroying `u`: the killer's team when the killer
## is on a player team other than `u`'s. With two teams in play an unclear
## kill (no killer, or a neutral one) goes to the only other team, as it
## always did; with three it goes to nobody (-1).
func destroyer_team(u, killer) -> int:
	if killer != null and is_instance_valid(killer) and is_team(killer.team) and killer.team != u.team:
		return killer.team
	if team_count == 2 and is_team(u.team):
		return 1 - u.team
	return -1


## Last team standing (ModeRules.final_duel_side_lane): once a team is out,
## the two lanes that led to it become one long side lane between the teams
## left. It takes both their places in `lanes`, so lane indexes keep their
## meaning (each team's minion spawns and map_info lanes). The lanes the map
## was built with stay in map_info["lanes"], so a replay that goes back in
## time gets them back. Runs on the server and on every client.
func refresh_lanes() -> void:
	var built: Array = map_info.get("lanes", [])
	if team_count != 3 or built.size() != 3:
		return
	var now := built.duplicate()
	if not eliminated.is_empty() and mode_rules().final_duel_side_lane:
		var out: int = eliminated[0]
		var ends := []
		for i in built.size():
			if built[i].has_team(out):
				ends.append(i)
		var side: Lane = side_lane()
		if side == null or side.parts != [built[ends[0]], built[ends[1]]]:
			side = Lane.joined(built[ends[0]], built[ends[1]], out)
		for i in ends:
			now[i] = side
	if now == lanes:
		return
	lanes = now
	for u in units:
		if is_instance_valid(u) and (u is Minion or u is LaneGate) and u.lane != null:
			u.lane = live_lane(u.lane)
	for r in get_tree().get_nodes_in_group("tower_ruins"):
		if r.lane != null:
			r.lane = live_lane(r.lane)
	lanes_changed.emit()


## The long side lane while two teams are left on The Delta, or null.
func side_lane() -> Lane:
	for l in lanes:
		if not l.parts.is_empty():
			return l
	return null


## The lane in play that `l` is part of: the side lane for the two lanes it
## was joined from, `l` itself otherwise.
func live_lane(l):
	var side := side_lane()
	return side if side != null and side.parts.has(l) else l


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
	if u.puppet or u is SupplyPod:
		return
	var killer_champ = null
	# A pet's kills count for its owner.
	if killer != null and is_instance_valid(killer) and killer.is_pet:
		killer = killer.owner_champ
	# A Mirage decoy's kills count for Mirage.
	if killer is Decoy and killer.maker != null and is_instance_valid(killer.maker):
		killer = killer.maker
	if killer != null and is_instance_valid(killer) and killer.is_champion:
		killer_champ = killer

	# A pet pays its gold to the champion who killed it: no XP, no streak.
	if u.is_pet:
		if killer_champ != null and killer_champ.team != u.team:
			award_last_hit(killer_champ, u, u.gold_value)
		return

	if u.is_champion:
		var econ := Shop.rules()
		var bounty_rules := BountyRules.get_rules()
		var rules := LevelingRules.get_rules()
		# A Voyager called back to life is worth less for a while.
		var worth: float = u.worth_mult()
		var kill_xp: float = (rules.kill_xp_base + rules.kill_xp_per_level * u.level) * worth
		# The victim's kill streak bounty, collected below by whoever ends it.
		var bounty: int = u.bounty
		u.bounty = 0
		u.last_shutdown = 0
		u.stats.note_death()
		var enemy_kill: bool = killer_champ != null and killer_champ.team != u.team
		if enemy_kill:
			story.on_kill(match_time, killer_champ.team)
			killer_champ.stats.note_kill(match_time)
			killer_champ.bounty = bounty_rules.bounty_for(killer_champ.stats.spree())
			if not first_blood_taken:
				first_blood_taken = true
				killer_champ.stats.first_blood = true
		# The killer's kill gold and any bounty show as one "+N gold".
		var killer_paid := 0.0
		if killer_champ != null:
			killer_paid += award_gold(killer_champ, econ.kill_gold * worth, true, "champion", u)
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
			if is_instance_valid(synergies):
				synergies.on_takedown(u, killer_champ, helpers)
			for c in helpers:
				c.assists += 1
				c.on_assist(u)
				award_gold(c, (econ.kill_gold * worth * econ.assist_gold_share + bounty * bounty_rules.assist_share) / helpers.size(), true, "assist", u)
				var bonus: float = kill_xp * comeback_share(c, u)
				if bonus > 0.0:
					c.gain_xp(bonus)
			if bounty > 0 and (enemy_kill or not helpers.is_empty()):
				if enemy_kill:
					killer_paid += award_gold(killer_champ, bounty, true, "bounty")
				u.last_shutdown = bounty
		if killer_paid > 0.0:
			emit_fx("last_hit_gold", u, null, {"champ": killer_champ, "amount": killer_paid})
		u.assist_marks.clear()
		return

	if u.is_monster:
		if killer_champ != null:
			award_last_hit(killer_champ, u, u.gold_value)
			killer_champ.gain_xp(float(u.xp_value))
		var finisher = killer_champ
		if u is RelayBeast or u is SalvageHauler or (u is SalvageDrone and u.is_last):
			var actor = TeamSystems._gate_actor(killer)
			if is_instance_valid(actor) and Game.is_team(actor.team):
				finisher = actor if actor.is_champion else null
				story.on_objective(match_time, actor.team, u.unit_name)
				for c in MatchStats.takedown_champions(u, finisher, u.team, actor.team):
					c.stats.objectives += 1
					ReactorPage.on_epic_kill(c, u)
		if finisher != null:
			finisher.stats.monsters += 1
		return

	if u.is_ward:
		if killer_champ != null and killer_champ.team != u.team:
			award_last_hit(killer_champ, u, u.gold_value)
			if not u is KitProp:
				killer_champ.stats.wards_destroyed += 1
			# The ward's team sees who broke it for a moment (Ward.kill_reveal).
			var reveal: float = u.get("kill_reveal") if u.get("kill_reveal") != null else 0.0
			killer_champ.reveal_to(u.team, reveal)
		return

	# Structures pay every champion of the team that destroyed them, and only
	# that team (3v3v3: the third team gets nothing).
	var credited := destroyer_team(u, killer)
	if u.is_structure:
		if u is Tower or u is LaneGate:
			story.on_tower(match_time, credited)
			for c in MatchStats.takedown_champions(u, killer_champ, u.team):
				c.stats.towers += 1
		# Everyone on the team is paid; the champion who landed the last hit
		# also sees it as "+N gold".
		for c in voyagers:
			if is_instance_valid(c) and c.is_champion and c.team == credited:
				if c == killer_champ:
					award_last_hit(c, u, u.gold_value)
				else:
					award_gold(c, u.gold_value, true, "structure")
		return

	# Minion: gold only for the last hit.
	if killer_champ != null and killer_champ.team != u.team:
		award_last_hit(killer_champ, u, u.gold_value)
		if u is Minion:
			killer_champ.cs += 1

	# XP is split between nearby champions of the team that killed the minion.
	# Sharing a lane costs XP, with a small bonus so it is a trade-off rather
	# than a pure loss.
	var near := []
	for c in voyagers:
		if is_instance_valid(c) and c.is_champion and c.alive and c.team == credited:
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
	# Hold: right-clicks and attack-moves only take enemy Voyagers.
	_add_key("target_champions_only", KEY_QUOTELEFT)
	_add_key("recall", KEY_B)
	_add_key("center_camera", KEY_SPACE)
	_add_key("toggle_camera_lock", KEY_Y)
	# Settings > Camera extras (core/camera_rig.gd): hold to look at an ally
	# or at the newest alert.
	for i in 4:
		_add_key("camera_ally_%d" % (i + 1), KEY_1 + i, false, true)
	_add_key("camera_alert", KEY_BACKSPACE)
	# Pan the camera (core/camera_rig.gd): arrow keys, or drag with the
	# middle mouse button. Locked, the camera comes back when let go.
	_add_key("camera_pan_up", KEY_UP)
	_add_key("camera_pan_down", KEY_DOWN)
	_add_key("camera_pan_left", KEY_LEFT)
	_add_key("camera_pan_right", KEY_RIGHT)
	_add_mouse("camera_drag", MOUSE_BUTTON_MIDDLE)
	_add_key("toggle_range", KEY_C)
	_add_key("restart", KEY_R)
	_add_key("toggle_last_hit_helper", KEY_H)
	_add_key("death_recap", KEY_N)
	_add_key("toggle_shop", KEY_P)
	# Item slots 1-6 (drink a consumable or fire an item's active). Each slot
	# is its own action so a keybind menu can remap them later.
	for i in Inventory.ITEM_SLOTS:
		_add_key("item_slot_%d" % (i + 1), KEY_1 + i)
	_add_key("place_ward", KEY_7)
	# Utility spells (data/spells/), picked at champion select.
	_add_key("spell_1", KEY_D)
	_add_key("spell_2", KEY_F)
	_add_key("scoreboard", KEY_TAB)
	_add_key("champion_select", KEY_F1)
	_add_key("interact", KEY_G)
	# Hold for the ping wheel, tap for a quick ping (core/pings.gd).
	_add_key("ping", KEY_V)
	_add_key("base_teleport", KEY_T)
	for i in 4:
		var action := "team_buff_%d" % (i + 1)
		if not InputMap.has_action(action):
			InputMap.add_action(action)
	_add_key("relic_active", KEY_8)
	_add_key("main_menu", KEY_ESCAPE)
	_add_key("audio_settings", KEY_F10)
	_add_key("toggle_controls", KEY_F2)
	_add_key("toggle_perf_counter", KEY_F2, false, false, true)
	_add_key("pause_match", KEY_F9)
	_add_key("surrender", KEY_F, true)
	_add_key("surrender_no", KEY_F, true, false, true)
	# Text chat (ui/chat_box.gd): Enter for team, Shift+Enter for all.
	_add_key("chat_team", KEY_ENTER)
	_add_key("chat_team", KEY_KP_ENTER)
	_add_key("chat_all", KEY_ENTER, false, false, true)
	_add_key("playtest_note", KEY_F3)
	_add_key("practice_panel", KEY_F4)
	# Practice Range only (ui/practice_panel.gd): F5-F8 are free in a match.
	_add_key("practice_meter", KEY_F4, false, false, true)
	_add_key("practice_refill", KEY_F5)
	_add_key("practice_teleport", KEY_F6)
	_add_key("practice_place_dummy", KEY_F7)
	_add_key("practice_spawn_wave", KEY_F8)
	_add_key("toggle_fullscreen", KEY_F11)
	_add_key("toggle_fullscreen", KEY_ENTER, false, true)
	# Spectate mode (its own Settings section; the defaults are the keys it
	# has always used).
	var follow_keys := [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9, KEY_0]
	for i in Keybinds.SPECTATE_FOLLOW.size():
		_add_key(Keybinds.SPECTATE_FOLLOW[i], follow_keys[i])
	_add_key("spectate_free_camera", KEY_SPACE)
	_add_key("spectate_pan_up", KEY_W)
	_add_key("spectate_pan_up", KEY_UP)
	_add_key("spectate_pan_down", KEY_S)
	_add_key("spectate_pan_down", KEY_DOWN)
	_add_key("spectate_pan_left", KEY_A)
	_add_key("spectate_pan_left", KEY_LEFT)
	_add_key("spectate_pan_right", KEY_D)
	_add_key("spectate_pan_right", KEY_RIGHT)
	_add_key("spectate_director", KEY_O)
	_add_key("spectate_vision", KEY_V)
	_add_key("spectate_gold_graph", KEY_I)
	# The Relay Spectator's stats graphics (ui/broadcast_graphics.gd).
	_add_key("spectate_stats_team", KEY_T)
	_add_key("spectate_stats_player", KEY_P)
	_add_key("spectate_stats_duel", KEY_H)
	_add_key("spectate_stats_damage", KEY_Y)
	_add_key("spectate_stats_stands", KEY_N)
	_add_key("spectate_stats_sources", KEY_M)
	_add_key("spectate_explain_tower", KEY_F5)
	_add_key("spectate_explain_ordnance", KEY_F6)
	_add_key("spectate_explain_pool", KEY_F7)
	_add_key("spectate_explain_delta", KEY_F8)
	_add_key("spectate_explain_draft", KEY_F)
	_add_key("spectate_explain_voyagers", KEY_G)
	for i in Keybinds.SPECTATE_CAMERAS.size():
		_add_key(Keybinds.SPECTATE_CAMERAS[i], [KEY_F1, KEY_F2, KEY_F3, KEY_F4][i])
	_add_key("spectate_replay_recent", KEY_Z)
	_add_key("spectate_replay_kill", KEY_X)
	_add_key("spectate_live", KEY_Q)
	_add_key("spectate_control", KEY_C)
	_add_key("spectate_scoreboard", KEY_TAB)
	_add_key("spectate_hide_hud", KEY_U)
	_add_key("spectate_broadcast", KEY_B)
	# The player's own keys (Settings > Key bindings) replace these defaults.
	# Headless runs (the dedicated server, smoke tests) keep the defaults.
	Keybinds.capture_defaults()
	if DisplayServer.get_name() != "headless":
		Keybinds.load_saved()


## Binds mouse button `button` to `action`, registering the action if it's new.
func _add_mouse(action: String, button: MouseButton) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for old in InputMap.action_get_events(action):
		if old is InputEventMouseButton and old.button_index == button:
			return
	var ev := InputEventMouseButton.new()
	ev.button_index = button
	InputMap.action_add_event(action, ev)


## Binds `key` to `action`, registering the action if it's new. Call it again
## with the same action to add a second key (F11 and Alt+Enter).
func _add_key(action: String, key: Key, ctrl := false, alt := false, shift := false) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var ev := InputEventKey.new()
	ev.physical_keycode = key
	ev.ctrl_pressed = ctrl
	ev.alt_pressed = alt
	ev.shift_pressed = shift
	for old in InputMap.action_get_events(action):
		if old is InputEventKey and old.physical_keycode == key and old.ctrl_pressed == ctrl and old.alt_pressed == alt \
				and old.shift_pressed == shift:
			return
	InputMap.action_add_event(action, ev)
