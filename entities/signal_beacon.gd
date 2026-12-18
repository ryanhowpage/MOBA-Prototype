class_name SignalBeacon
extends Unit
## A planted Signal Cell (5v5): reveals a wide area for its team for 90 s and
## counts as a base-teleport destination. Enemies can see it and destroy it.
## Numbers come from data/team_rules.tres.

var life := 90.0


func configure(t: int, r: TeamRules) -> void:
	team = t
	unit_name = "Signal beacon"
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


## Lit Hull look (visuals/prop_look.gd): a painted antenna mast on a trim
## foot with a lit team band (enemies see whose it is), a caged signal lamp
## at the top that throws slow motes, and an NpcCue marker at its feet.
func _build_visual() -> void:
	var look: Array = PropLook.GEAR
	var paint := PropLook.body(look[0], look[3])
	var trim := PropLook.trim(look[1], look[3])
	PropLook.part(self, PropLook.cyl(0.42, 0.5, 0.22, 6), trim, Vector3(0, 0.11, 0)).set_meta("sharp", true)
	PropLook.part(self, PropLook.cyl(0.08, 0.26, 2.2), paint, Vector3(0, 1.3, 0))
	add_child(NpcLook.team_band(team_color, 0.3, 0.5, 12))
	# Three fins at the foot and a cage of three ribs round the lamp.
	for i in 3:
		var pivot := Node3D.new()
		pivot.rotation.y = TAU * i / 3.0
		add_child(pivot)
		PropLook.part(pivot, PropLook.box(Vector3(0.3, 0.5, 0.06)), paint, Vector3(0.3, 0.45, 0))
		PropLook.part(pivot, PropLook.box(Vector3(0.05, 0.62, 0.05)), trim, Vector3(0.24, 2.55, 0), Vector3(0, 0, 8))
	PropLook.part(self, PropLook.cyl(0.26, 0.18, 0.1), trim, Vector3(0, 2.86, 0))
	var tip := PropLook.part(self, PropLook.ball(0.2), PropLook.light(RelayCell.COL_SIGNAL, ArtDirection.CORE_ENERGY), Vector3(0, 2.52, 0), Vector3.ZERO, false)
	PropLook.soften(self, look[2])
	PropLook.motes(tip, RelayCell.COL_SIGNAL, {"sphere": 0.25, "amount": 8, "speed": 0.5, "life": 1.6})
	NpcCue.marker(self, 1.0, Color(RelayCell.COL_SIGNAL, 0.55), 4, 0.04, 0.12)


func _simulate(delta: float) -> void:
	if not alive:
		return
	life -= delta
	if life <= 0.0:
		alive = false
		queue_free()
