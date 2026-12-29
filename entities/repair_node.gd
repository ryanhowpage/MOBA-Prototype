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
var _marker: MeshInstance3D
var _motes: CPUParticles3D
var _lamp: StandardMaterial3D
## Whether the visuals last showed it lit (null before the first frame), so
## the take and relight moments play once.
var _shown_lit = null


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
		if t < known_ready_at.size() and known_ready_at[t] != ready_at and Game.vision.point_seen(t, p):
			known_ready_at[t] = ready_at


## The service pad and its repair arms holding a lit cross
## (SharedGear.repair_node); an NpcCue marker (dashed edge, inward chevrons,
## circling motes) shows the pickup reach, and the lights on the arms go dark
## with the cross.
func _ready() -> void:
	if not Game.presentation:
		return
	var model := SharedGear.repair_node(PAD_COL)
	model.scale = Vector3.ONE * pickup_radius / SharedGear.NODE_REACH
	add_child(model)
	_lamp = SharedGear.mat(model, "Lamp")
	_core = model.get_node("Core")
	_marker = NpcCue.marker(self, pickup_radius, Color(PAD_COL, 0.7), 6, 0.16)
	_motes = PropLook.motes(_core, PAD_COL, {"sphere": 0.35, "amount": 8, "speed": 0.45, "life": 1.4})


func _process(delta: float) -> void:
	if Game.team_systems != null:
		_note_seen()
	var lit := Game.match_time >= known_for(Game.viewer_team())
	if _core != null:
		_core.visible = lit
		_core.rotation.y += delta * 1.8
		_core.position.y = 1.0 + sin(Game.match_time * 2.2) * 0.12
		if _shown_lit != null and lit != _shown_lit:
			_play_lit_change(lit)
		if _shown_lit != lit:
			_lamp.emission_energy_multiplier = PropLook.LIGHT_ENERGY if lit else PropLook.DIM_ENERGY
			NpcCue.set_marker_color(_marker, Color(PAD_COL, 0.7) if lit else Color(DarkRelay.SIGNAL, 0.18))
			_motes.emitting = lit
		_shown_lit = lit
	# Online clients only draw; the server takes pickups.
	if not is_ready() or Game.game_over or Game.team_systems == null:
		return
	for u in Game.voyagers:
		if not is_instance_valid(u) or not u.alive or u.puppet:
			continue
		# Not while untargetable or in stasis (long jumps, cocoons): the body
		# isn't really standing on the node.
		if not u.targetable or u.in_stasis():
			continue
		if Game.flat_dist(u.global_position, global_position) > pickup_radius + u.radius:
			continue
		# A Voyager on full health and mana walks over it without using it up.
		if u.hp >= u.max_hp and (u.shark != null or u.max_mana <= 0.0 or u.mana >= u.max_mana):
			continue
		take(u)
		return


## Heals `champ` and darkens the node until it respawns.
func take(champ) -> void:
	ready_at = Game.match_time + respawn
	_note_seen()
	champ.heal(champ.max_hp * heal_pct)
	if champ.shark == null and champ.max_mana > 0.0:
		champ.mana = minf(champ.max_mana, champ.mana + champ.max_mana * heal_pct)


## Visual only. Taken: the cross bursts into rising repair motes and a ring
## rolls out. Relit: motes draw in to the cradle and the cross flashes back.
func _play_lit_change(lit: bool) -> void:
	if not AbilityFx.enabled() or not is_inside_tree():
		return
	var root := AbilityFx.spawn_root(global_position, 1.6)
	if root == null:
		return
	if lit:
		NpcFx._emit(root, {"pos": Vector3(0, 0.15, 0), "col": PAD_COL, "amount": 18, "once": true, "life": 0.6,
			"ring": [pickup_radius * 0.8, pickup_radius], "radial": -pickup_radius * 4.0, "speed": 0.0, "size": 0.1, "tex": "spark"})
		AbilityFx.flash(root, Vector3(0, 1.0, 0), PAD_COL, 0.8, 0.3)
	else:
		AbilityFx.shock_ring(root, Vector3.ZERO, PAD_COL, pickup_radius * 1.6, 0.5, 0.1)
		AbilityFx.particles(root, {"tex": "plus", "col": PAD_COL.lightened(0.3), "amount": 12, "once": true, "life": 0.9,
			"speed": 2.2, "size": 0.2, "sphere": 0.3, "pos": Vector3(0, 1.0, 0), "dir": Vector3.UP, "spread": 45.0, "gravity": Vector3(0, -1, 0)})
