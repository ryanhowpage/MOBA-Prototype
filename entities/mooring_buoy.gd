class_name MooringBuoy
extends Ward
## Lagrange's Mooring (Mooring Line, abilities/orbit_kit.gd): a small amber
## buoy left where the reel stops. It reveals the fog around it for its team
## like a ward, but enemies can always see it, so they can break it (a few
## hits, whatever their damage). Transfer Orbit can land beside it. Lasts
## `life` seconds; the oldest goes when Lagrange plants one too many.

const AMBER := Color(1.0, 0.72, 0.3)

var _ring_mat: StandardMaterial3D = null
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


## Lit Hull look (visuals/prop_look.gd): a trim mast on a weighted foot with
## a painted amber buoy whose lamp band glows, a painted gimbal ring with two
## lit pips turning round it, and Lagrange's team ring on the ground (enemies
## always see it, so whose it is reads from light).
func _build_visual() -> void:
	var trim := PropLook.trim(PropLook.GEAR[1], 0.025)
	PropLook.part(self, PropLook.cyl(0.2, 0.26, 0.12, 6), trim, Vector3(0, 0.06, 0)).set_meta("sharp", true)
	PropLook.part(self, PropLook.cyl(0.05, 0.1, 0.7), trim, Vector3(0, 0.45, 0))
	var orb := Node3D.new()
	orb.position.y = 0.95
	add_child(orb)
	PropLook.part(orb, PropLook.ball(0.2), PropLook.body(AMBER.darkened(0.25), 0.025)).scale = Vector3(1.0, 0.85, 1.0)
	_orb_mat = PropLook.light(AMBER)
	PropLook.part(orb, PropLook.cyl(0.215, 0.215, 0.07), _orb_mat, Vector3.ZERO, Vector3.ZERO, false)
	PropLook.part(orb, PropLook.cyl(0.03, 0.06, 0.16), trim, Vector3(0, 0.22, 0))

	_spin = Node3D.new()
	_spin.position.y = 0.95
	add_child(_spin)
	var tilt := Node3D.new()
	tilt.rotation.x = 1.2
	_spin.add_child(tilt)
	var tor := TorusMesh.new()
	tor.inner_radius = 0.33
	tor.outer_radius = 0.39
	tor.rings = 40
	tor.ring_segments = 8
	PropLook.part(tilt, tor, PropLook.body(PropLook.GEAR[0], 0.02))
	_ring_mat = PropLook.light(AMBER.lightened(0.2))
	for k in 2:
		PropLook.part(tilt, PropLook.ball(0.05, 12), _ring_mat, Vector3(0.36 if k == 0 else -0.36, 0, 0), Vector3.ZERO, false)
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
