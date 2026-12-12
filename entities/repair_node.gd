class_name RepairNode
extends Node3D
## A Repair Node (Relay Prime): a heal pickup inside each of the four loops
## around mid. Any Voyager who walks over a lit node is healed for a share of
## their max health and mana, and the node goes dark until it respawns.
## Numbers come from the map layout (data/map/three_lane.tres, repair_node_*).
##
## Only the simulation (offline, or the dedicated server: Game.team_systems is
## set there) takes pickups; an online client just shows what the server's
## props say (`ready_at`, net/client_world.gd). Each team only learns a
## node's relight time while it sees the node (`known_ready_at`), like jungle
## camp timers, so a node used in the fog still looks lit to them.

const PAD_COL := Color("5FF2E6")

var first_spawn := 180.0
var respawn := 90.0
var heal_pct := 0.15
var pickup_radius := 1.2
## Match time (Game.match_time) when the node lights up.
var ready_at := 180.0
## Per team (Game.TEAMS order): the relight time that team last saw.
var known_ready_at: Array = []
## Team observations supplied to online spectators and replay playback.
var watcher_ready_at: Array = []

var _core: MeshInstance3D
var _ring: MeshInstance3D
var _ring_mat: StandardMaterial3D


func configure(layout: MapLayout) -> void:
	first_spawn = layout.repair_node_first_spawn
	respawn = layout.repair_node_respawn
	heal_pct = layout.repair_node_heal_pct
	pickup_radius = layout.repair_node_radius
	ready_at = first_spawn
	known_ready_at.clear()
	for t in Game.TEAMS:
		known_ready_at.append(first_spawn)


func is_ready() -> bool:
	return Game.match_time >= ready_at


## The relight time `team` believes in (the true one for spectators, -1, and
## on an online client, whose `ready_at` the server already masked).
func known_for(team: int) -> float:
	if team >= 0 and team < watcher_ready_at.size():
		return watcher_ready_at[team]
	if team < 0 or team >= known_ready_at.size() or Game.team_systems == null:
		return ready_at
	return known_ready_at[team]


func _note_seen() -> void:
	if Game.vision == null:
		for t in known_ready_at.size():
			known_ready_at[t] = ready_at
		return
	var p := Vector2(global_position.x, global_position.z)
	for t in Game.teams():
		if t < known_ready_at.size() and Game.vision.point_seen(t, p):
			known_ready_at[t] = ready_at


func _ready() -> void:
	var pad := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = pickup_radius + 0.25
	disc.bottom_radius = pickup_radius + 0.35
	disc.height = 0.08
	pad.mesh = disc
	pad.position.y = 0.04
	var hull := DarkRelay.hull_mat()
	DarkRelay.add_rim(hull, PAD_COL, 0.04, 1.4)
	pad.material_override = hull
	add_child(pad)

	_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = pickup_radius - 0.05
	torus.outer_radius = pickup_radius + 0.1
	_ring.mesh = torus
	_ring.position.y = 0.1
	_ring_mat = DarkRelay.glow_mat(PAD_COL, 2.0)
	_ring.material_override = _ring_mat
	add_child(_ring)

	_core = MeshInstance3D.new()
	var gem := SphereMesh.new()
	gem.radius = 0.38
	gem.height = 0.76
	gem.radial_segments = 6
	gem.rings = 2
	_core.mesh = gem
	_core.position.y = 1.0
	_core.material_override = DarkRelay.glow_mat(PAD_COL, 3.0)
	add_child(_core)


func _process(delta: float) -> void:
	if Game.team_systems != null:
		_note_seen()
	var lit := Game.match_time >= known_for(Game.viewer_team())
	if _core != null:
		_core.visible = lit
		_core.rotation.y += delta * 1.8
		_core.position.y = 1.0 + sin(Game.match_time * 2.2) * 0.12
	if _ring_mat != null:
		_ring_mat.emission_energy_multiplier = 2.0 if lit else 0.25
	# Online clients only draw; the server takes pickups.
	if not is_ready() or Game.game_over or Game.team_systems == null:
		return
	for u in Game.units:
		if not (u is Champion) or not is_instance_valid(u) or not u.alive or u.puppet:
			continue
		# Not while untargetable or in stasis (long jumps, cocoons): the body
		# isn't really standing on the node.
		if not u.targetable or u.in_stasis():
			continue
		if Game.flat_dist(u.global_position, global_position) > pickup_radius + u.radius:
			continue
		# A Voyager on full health and mana walks over it without using it up.
		if u.hp >= u.max_hp and (u.max_mana <= 0.0 or u.mana >= u.max_mana):
			continue
		take(u)
		return


## Heals `champ` and darkens the node until it respawns.
func take(champ) -> void:
	ready_at = Game.match_time + respawn
	_note_seen()
	champ.heal(champ.max_hp * heal_pct)
	if champ.max_mana > 0.0:
		champ.mana = minf(champ.max_mana, champ.mana + champ.max_mana * heal_pct)
