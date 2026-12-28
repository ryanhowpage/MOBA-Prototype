class_name SalvageHauler
extends Monster
## The neutral Salvage Hauler: a big armored war drone that hovers at the
## Salvage pit. Threat is actual damage over five seconds: every four seconds
## it slams the biggest damage dealer. Each slam is telegraphed: a ring shows
## on the target's spot for WINDUP seconds while the drone rears up, then it
## crashes its clamps down there (visuals/hauler_anim.gd draws the poses from
## the "npc_move" and "npc_impact" events, offline and online).

## Seconds the warning ring shows before a slam lands.
const WINDUP := 0.75
## Radius of the slam in meters.
const SLAM_RADIUS := 3.0

var hits: Array = []
var last_damage := -INF
var next_slam := INF
## Where the slam winding up will land, or null when none is winding up.
var slam_at = null


func configure_hauler(at: float) -> void:
	team = Game.TEAM_NEUTRAL
	is_monster = true
	unit_name = "Salvage Hauler"
	_model_id = "salvage_hauler"
	max_hp = 6000.0 + 150.0 * maxf(0.0, floorf(at / 60.0) - 12.0)
	hp = max_hp
	armor = 40.0
	energy_resist = 40.0
	attack_damage = 90.0
	move_speed = 0.0  # Docked units reject displacement in Unit.knock_to.
	radius = 1.8
	bar_width = 4.0
	bar_height_offset = 4.0
	gold_value = 0
	xp_value = 0


func _on_damaged(amount: float, source) -> void:
	if amount <= 0 or not is_instance_valid(source) or not Game.is_team(source.team):
		return
	hits.append([Game.match_time, weakref(source), amount])
	last_damage = Game.match_time
	if next_slam == INF:
		next_slam = last_damage + 4.0


func _simulate(delta: float) -> void:
	if slam_at == null:
		super(delta)
		return
	# Only finish the already announced slam while stunned.
	if not _tick_status(delta):
		return
	if knocked:
		_tick_knock(delta)
	_think(delta)


func _think(_delta: float) -> void:
	attack_target = null
	move_target = null
	if last_damage == -INF:
		return
	if slam_at != null and Game.match_time >= next_slam:
		var at: Vector3 = slam_at
		slam_at = null
		next_slam = Game.match_time + 4.0
		slam(self, at)
		return
	if Game.match_time >= last_damage + 10.0 and slam_at == null:
		hp = max_hp
		hits.clear()
		last_damage = -INF
		next_slam = INF
		return
	while not hits.is_empty() and hits[0][0] < Game.match_time - 5.0:
		hits.pop_front()
	if slam_at != null or Game.match_time < next_slam - WINDUP or hits.is_empty():
		return
	var totals := {}
	var target = null
	var best := 0.0
	for hit in hits:
		var u = hit[1].get_ref()
		if u == null or not u.alive or not u.targetable:
			continue
		totals[u] = totals.get(u, 0.0) + hit[2]
		if totals[u] > best:
			best = totals[u]
			target = u
	if target != null:
		# Wind up: the ring marks the spot now, the slam lands WINDUP later.
		slam_at = Vector3(target.global_position.x, 0.0, target.global_position.z)
		next_slam = Game.match_time + WINDUP
		face_point(slam_at)
		Game.emit_fx("npc_move", self, slam_at, {"mv": "hauler_slam", "dur": WINDUP, "r": SLAM_RADIUS})


## Is a slam winding up? (MonsterAnim reads this for the wind-up pose.)
func is_winding_up() -> bool:
	return slam_at != null or super()


## A Hauler's slam (the neutral one and a captured one pushing a lane): its
## clamps crash down on `at`, hurting every team unit within three meters
## that isn't on its side (double against structures for a captured one).
static func slam(ship, at: Vector3) -> void:
	Game.emit_fx("npc_impact", ship, at, {"mv": "hauler_slam", "r": SLAM_RADIUS})
	for u in Game.units.duplicate():
		if is_instance_valid(u) and u.alive and u.targetable and not u.is_ward and Game.is_team(u.team) and u.team != ship.team and Game.flat_dist(at, u.global_position) <= SLAM_RADIUS + u.radius:
			var mult := 2.0 if u.is_structure and Game.is_team(ship.team) else 1.0
			u.take_damage(ship.attack_damage * mult, ship, DMG_KINETIC)
