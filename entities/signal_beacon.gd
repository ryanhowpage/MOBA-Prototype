class_name SignalBeacon
extends Unit
## A planted Signal Cell (5v5): reveals a wide area for its team for 90 s and
## counts as a base-teleport destination. Enemies can see it and destroy it.
## Numbers come from data/team_rules.tres.

var life := 90.0


func configure(t: int, r: TeamRules) -> void:
	team = t
	unit_name = "Signal Beacon"
	life = r.beacon_seconds
	sight_radius = r.beacon_sight
	max_hp = r.beacon_hp
	hp = max_hp
	armor = 0.0
	energy_resist = 0.0
	attack_damage = 0.0
	attack_range = 0.0
	move_speed = 0.0
	radius = 0.6
	gold_value = 0
	bar_width = 1.4
	bar_height_offset = 3.0


## The mast (SharedGear.signal_beacon): a lit team band (enemies see whose it
## is), the caged cell at the top throwing slow motes, and an NpcCue marker at
## its feet.
func _build_visual() -> void:
	var model := SharedGear.signal_beacon(team_color)
	add_child(model)
	PropLook.motes(model.get_node("Lamp"), TeamCells.COL_SIGNAL, {"sphere": 0.25, "amount": 8, "speed": 0.5, "life": 1.6})
	NpcCue.marker(self, 1.0, Color(TeamCells.COL_SIGNAL, 0.55), 4, 0.04, 0.12)


func _simulate(delta: float) -> void:
	if not _tick_status(delta):
		return
	life -= delta
	if life <= 0.0:
		alive = false
		queue_free()
