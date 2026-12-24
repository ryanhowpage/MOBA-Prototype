class_name MooringBuoy
extends Ward
## Lagrange's Mooring (Mooring Line, abilities/orbit_kit.gd): a small amber
## buoy left where the reel stops. It reveals the fog around it for its team
## like a ward, but enemies can always see it, so they can break it (a few
## hits, whatever their damage). Transfer Orbit can land beside it. Lasts
## `life` seconds; the oldest goes when Lagrange plants one too many.

const AMBER := Color(1.0, 0.72, 0.3)

var _spin: Node3D = null


func configure_mooring(t: int, placer, seconds: float, sight: float, hits: float) -> void:
	team = t
	owner_champ = placer
	unit_name = "Mooring"
	is_ward = true
	max_life = seconds
	life = seconds
	sight_radius = sight
	stealthed = false
	reveal_radius = 0.0
	max_hp = maxf(hits, 1.0)
	hp = max_hp
	gold_value = 10
	kill_reveal = 1.0
	attack_damage = 0.0
	attack_range = 0.0
	move_speed = 0.0
	radius = 0.35
	bar_width = 0.7
	bar_height_offset = 1.5


## One of the marker buoys from Lagrange's shoulders on a weighted foot
## (PlacedGear.lagrange_buoy): its lamp flashes with the ward's sensor ping, a
## balance ring turns round it, and Lagrange's team ring lies on the ground
## (enemies always see it, so whose it is reads from light).
func _build_visual() -> void:
	var model := PlacedGear.lagrange_buoy(team_color)
	add_child(model)
	_orb_mat = PlacedGear.mat(model, "Lamp")
	_spin = model.get_node("Spin")
	add_child(ArtDirection.team_ring(team, team_color, 0.36))

	var p = Game.player
	if p != null and is_instance_valid(p) and p.team == team:
		_ring = MeshInstance3D.new()
		_ring.position.y = 0.09
		var rm := make_ground_mat(Color(AMBER, 0.2))
		rm.cull_mode = BaseMaterial3D.CULL_DISABLED
		_ring.material_override = rm
		add_child(_ring)
		_shape_ring.call_deferred()


func _process(delta: float) -> void:
	super._process(delta)
	if _spin != null:
		_spin.rotation.y += delta * 1.4
		_spin.position.y = 0.95 + sin(Time.get_ticks_msec() / 400.0) * 0.05
