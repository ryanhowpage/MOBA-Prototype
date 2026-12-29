class_name JungleCamp
extends Node3D
## A jungle camp spot: spawns its monsters (data/camp_data.gd) at the first
## spawn time and again `respawn_seconds` after the last one dies. Draws a
## faint ring on the ground so the camp reads even when it is empty.

var data: CampData
var is_major := false
## Relay cell the team that clears this camp stores ("power", "signal" or "").
var cell_kind := ""
## 3v3v3: each team has one major camp, so it gives a Power Cell and a Signal
## Cell in turn (set from TriangleLayout.alternate_cells).
var alternate_cells := false
## Which model its monsters use (visuals/npc_models.gd); "" uses the data's.
var model_id := ""
## The camp's kind (its CampData.model_id), kept when `data` is dropped:
## online clients build the map themselves (so setup() runs there too) and
## then clear `data`, since the server owns the monsters.
var kind_id := ""
## Whose side of the map the camp sits on (-1 if nobody's), for the HUD.
var side := -1
## Per team: the match second that team expects the camp back, or -1 if it
## doesn't know (it neither cleared the camp nor saw it cleared). The first
## spawn is on a fixed clock, so every team knows it. Read by
## core/objective_timers.gd for fog-honest respawn timers on the HUD.
var known_spawn_at := [-1.0, -1.0, -1.0]
## Seconds a cleared camp takes to come back, kept for online clients after
## `data` is dropped.
var respawn_s := 0.0
## Match second of the camp's first spawn, kept the same way.
var first_s := 0.0
## Per team, for the minimap (shown_up): whether the camp was up the last
## time that team saw its spot, and the match second it looked.
var _seen_up := [true, true, true]
var _seen_at := [-1.0, -1.0, -1.0]
## known_spawn_at for someone watching every team on an online client, where
## the server says nothing about empty camps.
var _watch_back := -1.0
var monsters: Array = []
var _timer := 0.0

# Construct one camp per frame before the first spawn. Detached monsters
# cannot register, see, be targeted or tick. Configure them only at the
# original deadline (e.g. Koi health depends on the current match minute).
static var _built_frame := -1
var _pending_count := 0
var _prepared: Array[Monster] = []


func _prepare() -> void:
	if _built_frame == Engine.get_process_frames():
		return
	_built_frame = Engine.get_process_frames()
	var id := model_id if model_id != "" else kind_id
	for i in _pending_count:
		var m := Monster.new()
		m.set_model(id, i == 0)
		if Game.presentation:
			m.prepare_model()
		_prepared.append(m)
	_pending_count = 0
	if data == null:
		add_to_group(&"prepared_camps")


func _exit_tree() -> void:
	for m in _prepared:
		m.free()
	_prepared.clear()


# Clients don't know which camps are visible until the snapshot arrives.
# Any unused shell with the same appearance works, regardless of location.
static func puppet(tree: SceneTree, id: String, lead: bool) -> Monster:
	for c in tree.get_nodes_in_group(&"prepared_camps"):
		for m in c._prepared:
			if m.model_id() == id and m.is_lead() == lead:
				c._prepared.erase(m)
				if c._prepared.is_empty():
					c.remove_from_group(&"prepared_camps")
				return m
	var monster := Monster.new()
	monster.set_model(id, lead)
	return monster


func setup(d: CampData, major: bool) -> void:
	data = d
	kind_id = d.model_id
	is_major = major
	_timer = d.first_spawn_seconds
	_pending_count = d.count
	respawn_s = d.respawn_seconds
	first_s = d.first_spawn_seconds
	known_spawn_at = [d.first_spawn_seconds, d.first_spawn_seconds, d.first_spawn_seconds]
	_watch_back = d.first_spawn_seconds


func _ready() -> void:
	# The camp spot: dashed edge, inward chevrons and a few circling motes.
	var r := 2.4 if is_major else 1.8
	NpcCue.marker(self, r, Color(Game.neutral_color(), 0.8 if is_major else 0.6), 6 if is_major else 4)


func _process(delta: float) -> void:
	if Game.game_over:
		return
	if _pending_count > 0:
		var remaining := _timer if data != null else _timer - Game.match_time
		if remaining <= 5.0 and remaining > 0.0:
			_prepare()
		elif remaining <= 0.0:
			_pending_count = 0
	if data == null:
		return
	if is_alive():
		return
	_timer -= delta
	if _timer <= 0.0:
		_spawn()
		_timer = data.respawn_seconds


## True while any monster of the camp is alive.
func is_alive() -> bool:
	for m in monsters:
		if is_instance_valid(m) and m.alive:
			return true
	return false


## Whether `team` should see the camp as up on its minimap: the truth while
## the team sees the camp's spot, otherwise what it last saw, or "back" once
## a respawn it knows about (known_spawn_at) has come. Before the first
## spawn every team knows it is empty. A team that can't see the camp is
## never told an enemy cleared it. A `team` outside the match (spectating
## everything) sees the truth.
func shown_up(team: int) -> bool:
	var now: float = Game.match_time
	if team < 0 or team >= known_spawn_at.size():
		var there := _really_up()
		if data == null and there:
			_watch_back = -1.0
		return there
	if _spot_seen(team):
		var up := _really_up()
		if data == null and up:
			known_spawn_at[team] = -1.0  # Whatever we thought we knew was wrong.
		_seen_up[team] = up
		_seen_at[team] = now
		return up
	return _believed_up(team, now)


## Seconds until `team` expects the empty camp back, for the minimap: -1 when
## it doesn't know (an enemy cleared it unseen) or believes it is up. Never
## says more than known_spawn_at. Ask shown_up first, which notes what is seen.
func back_in(team: int) -> float:
	var at := _watch_back
	if team >= 0 and team < known_spawn_at.size():
		at = known_spawn_at[team]
	elif data != null:
		return -1.0 if is_alive() else maxf(0.0, _timer)
	var left: float = at - Game.match_time
	# A replay that jumped back past the clear knows nothing about it.
	if at < 0.0 or left <= 0.0 or (at > first_s and left > respawn_s):
		return -1.0
	return left


## What `team` believes about the camp while it can't see the spot: empty
## until a respawn it knows about, then back; otherwise what it last saw.
func _believed_up(team: int, now: float) -> bool:
	var at: float = known_spawn_at[team]
	if at > now:
		return false
	if at >= 0.0 and _seen_at[team] < at:
		return true
	return _seen_up[team]


## True while the camp has a live monster. Online clients have no `monsters`
## (the server owns them), so they look for one of its monsters among the
## puppets, however far it was pulled; the server only sends ones the team
## can see.
func _really_up() -> bool:
	if data != null:
		return is_alive()
	for u in Game.units:
		if is_instance_valid(u) and u is Monster and not u.is_queued_for_deletion() and u.alive and not u.fell and _puppet_camp(u) == self:
			return true
	return false


## Online: the camp a monster puppet belongs to (the server doesn't say): the
## nearest one with that creature when we first saw it, so pulling it toward
## another camp changes nothing. Null for other neutrals (Salvage drones).
static func _puppet_camp(m: Monster) -> JungleCamp:
	if not is_instance_valid(m.seen_camp):
		m.seen_camp = _nearest_camp(m.model_id(), m.global_position)
	return m.seen_camp


static func _nearest_camp(id: String, at: Vector3) -> JungleCamp:
	var best: JungleCamp = null
	var best_d := INF
	for c in Game.map_info.get("camps", []):
		if not is_instance_valid(c) or (c.model_id if c.model_id != "" else c.kind_id) != id:
			continue
		var d := Game.flat_dist(c.global_position, at)
		if d < best_d:
			best = c
			best_d = d
	return best


## Online: the server told us a monster died (its "monster_died" event, sent
## only to those who could see it). Only this starts a respawn timer: a
## monster that just leaves our sight tells us nothing. Its puppet may still
## stand here for a moment, or be gone already.
static func note_death(ev: Dictionary) -> void:
	var at := Vector3(float(ev.get("x", 0.0)), 0.0, float(ev.get("z", 0.0)))
	var m = ev.get("unit")
	var camp: JungleCamp
	if is_instance_valid(m) and m is Monster:
		m.fell = true
		camp = _puppet_camp(m)
	else:
		camp = _nearest_camp(str(ev.get("mid", "")), at)
	if camp == null or camp.data != null or camp._really_up():
		return
	var back := Game.match_time + camp.respawn_s
	camp._watch_back = back
	# A spectator is sent every death, so each team's view needs its own check.
	camp._tell_teams(back, func(t: int) -> bool:
		return not Game.spectating or Game.vision == null or Game.vision.point_seen(t, Vector2(at.x, at.z)))


## True if `team` sees the camp's spot now (core/vision.gd point_seen; an
## online client tests its team's sight sources and the walls itself).
func _spot_seen(team: int) -> bool:
	var vision = Game.vision
	if vision == null:
		return true
	var p := Vector2(global_position.x, global_position.z)
	if vision.has_method("point_seen"):
		return vision.point_seen(team, p)
	var blk := SightBlockers.current()
	for u in vision.sight_sources(team):
		var o := Vector2(u.global_position.x, u.global_position.z)
		if o.distance_to(p) > u.effective_sight():
			continue
		if blk == null or u.is_structure or blk.can_see_point(o, p, 0.0):
			return true
	return false


## Seconds until the camp spawns (0 while it is up).
func time_to_spawn() -> float:
	return 0.0 if is_alive() else maxf(0.0, _timer)


## Every monster in the camp turns on `u`.
func aggro(u) -> void:
	for m in monsters:
		if is_instance_valid(m) and m.alive:
			m.take_aggro(u)


func _spawn() -> void:
	monsters.clear()
	_pending_count = 0
	for i in data.count:
		var m: Monster = _prepared.pop_front() if not _prepared.is_empty() else Monster.new()
		m.configure(data, i == 0)
		m.camp = self
		var offset := Vector3.ZERO
		if data.count > 1:
			var a := TAU * i / data.count
			offset = Vector3(cos(a), 0.0, sin(a)) * 1.3
		m.home = global_position + offset
		m.died.connect(_on_monster_died)
		get_parent().add_child(m)
		m.global_position = m.home
		m.face_point(Vector3.ZERO)
		monsters.append(m)
		Game.emit_fx("monster_spawn", m, m.home, {"model": m.model_id(), "lead": m.is_lead(), "radius": m.radius})


func _on_monster_died(m, killer) -> void:
	if not is_alive():
		_note_cleared(m, killer)
	if cell_kind != "" and not is_alive() and Game.team_systems != null:
		Game.team_systems.store_cell(cell_kind, killer, Vector3(m.global_position.x, 0.0, m.global_position.z))
		if alternate_cells:
			cell_kind = "signal" if cell_kind == "power" else "power"


## The camp was just cleared: the killer's team, and any team that could see
## the last monster fall, now know when it comes back.
func _note_cleared(m, killer) -> void:
	var back := Game.match_time + _timer
	var killer_team := -1
	if killer != null and is_instance_valid(killer):
		killer_team = killer.team
	_tell_teams(back, func(t: int) -> bool: return t == killer_team or Game.can_see(t, m))


## The camp was cleared and is back at match second `back`: `knows` says which
## teams learn it.
func _tell_teams(back: float, team_knows: Callable) -> void:
	for t in Game.teams():
		var knows: bool = team_knows.call(t)
		if not knows and t < _seen_up.size():
			# A team that missed the clear keeps believing what it believed
			# (shown_up), so its minimap icon doesn't flip and leak the clear.
			_seen_up[t] = _believed_up(t, Game.match_time)
			_seen_at[t] = Game.match_time
		# A team that missed it loses whatever it thought it knew.
		known_spawn_at[t] = back if knows else -1.0
