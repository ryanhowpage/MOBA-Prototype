class_name JungleCamp
extends Node3D
## A jungle camp spot: spawns its monsters (data/camp_data.gd) at the first
## spawn time and again `respawn_seconds` after the last one dies. Draws a
## faint ring on the ground so the camp reads even when it is empty.

var data: CampData
var is_major := false
## Relay cell this camp drops when cleared ("power", "signal" or "").
var cell_kind := ""
## 3v3v3: each team has one major camp, so it drops a Power Cell and a Signal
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
var monsters: Array = []
var _timer := 0.0


func setup(d: CampData, major: bool) -> void:
	data = d
	kind_id = d.model_id
	is_major = major
	_timer = d.first_spawn_seconds
	known_spawn_at = [d.first_spawn_seconds, d.first_spawn_seconds, d.first_spawn_seconds]


func _ready() -> void:
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	var r := 2.4 if is_major else 1.8
	torus.inner_radius = r - 0.06
	torus.outer_radius = r + 0.06
	ring.mesh = torus
	ring.scale.y = 0.05
	ring.position.y = 0.03
	ring.material_override = Unit.make_ground_mat(Color(Game.NEUTRAL_COLOR, 0.35 if is_major else 0.22))
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)


func _process(delta: float) -> void:
	if Game.game_over or data == null:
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
	for i in data.count:
		var m := Monster.new()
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
		Game.team_systems.spawn_cell(cell_kind, Vector3(m.global_position.x, 0.0, m.global_position.z))
		if alternate_cells:
			cell_kind = "signal" if cell_kind == "power" else "power"


## The camp was just cleared: the killer's team, and any team that could see
## the last monster fall, now know when it comes back.
func _note_cleared(m, killer) -> void:
	var back := Game.match_time + _timer
	var killer_team := -1
	if killer != null and is_instance_valid(killer):
		killer_team = killer.team
	for t in Game.teams():
		# A team that missed it loses whatever it thought it knew.
		known_spawn_at[t] = back if t == killer_team or Game.can_see(t, m) else -1.0
