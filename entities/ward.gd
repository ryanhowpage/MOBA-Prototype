class_name Ward
extends Unit
## A placed ward: a small stationary unit that reveals the fog of war around
## it for its team until it expires. Enemies only see it when one of their
## units comes within its reveal_radius, and it breaks after a few hits no
## matter how hard they are. Minions, towers and abilities ignore it.
## Numbers come from the ward-slot item's effect_params (effect "ward").

var owner_champ = null
var life := 90.0
var max_life := 90.0
var _ring: MeshInstance3D
var _orb_mat: StandardMaterial3D
## Seconds between sensor pings (visual only).
const PING_EVERY := 2.5
var _ping := 0.0


func configure(t: int, placer, item: ItemData) -> void:
	team = t
	owner_champ = placer
	unit_name = "Ward"
	is_ward = true
	max_life = item.param("duration", 90.0)
	life = max_life
	sight_radius = item.param("sight_radius", 9.0)
	stealthed = true
	reveal_radius = item.param("reveal_radius", 5.0)
	max_hp = item.param("hits_to_kill", 3.0)
	hp = max_hp
	gold_value = int(item.param("kill_gold", 15.0))
	attack_damage = 0.0
	attack_range = 0.0
	move_speed = 0.0
	radius = 0.3
	bar_width = 0.6
	bar_height_offset = 1.4


## Each hit takes away one point, whatever its damage.
func take_damage(_amount: float, source, _kind: int = DMG_KINETIC) -> float:
	if not alive:
		return 0.0
	hp -= 1.0
	if hp <= 0.0:
		hp = 0.0
		die(source)
	return 1.0


func _simulate(delta: float) -> void:
	if not alive:
		return
	if blind_time > 0.0:
		blind_time = maxf(0.0, blind_time - delta)
	life -= delta
	if life <= 0.0:
		die(null)


func _build_visual() -> void:
	var stick := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.06
	cyl.bottom_radius = 0.1
	cyl.height = 0.8
	stick.mesh = cyl
	stick.position.y = 0.4
	stick.material_override = DarkRelay.hull_mat(DarkRelay.HULL_EDGE)
	add_child(stick)

	var orb := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.2
	sph.height = 0.4
	orb.mesh = sph
	orb.position.y = 0.95
	_orb_mat = DarkRelay.glow_mat(team_color, 2.0)
	orb.material_override = _orb_mat
	add_child(orb)

	# Your own team sees how far the ward reaches.
	var p = Game.player
	if p != null and is_instance_valid(p) and p.team == team:
		_ring = MeshInstance3D.new()
		var ring := TorusMesh.new()
		ring.inner_radius = sight_radius - 0.05
		ring.outer_radius = sight_radius + 0.05
		_ring.mesh = ring
		_ring.position.y = 0.09
		_ring.scale.y = 0.05
		_ring.material_override = make_ground_mat(Color(team_color, 0.18))
		add_child(_ring)


## Visual only: the buoy's light flashes once every PING_EVERY seconds.
func _process(delta: float) -> void:
	super._process(delta)
	if _orb_mat == null:
		return
	_ping = fmod(_ping + delta, PING_EVERY)
	var flash := maxf(0.0, 1.0 - _ping / 0.35)
	_orb_mat.emission_energy_multiplier = 1.6 + 4.0 * flash


## The health bar shows time left instead of hits left, since hits are few.
func _update_bar() -> void:
	super._update_bar()
	if _bar_fill != null and max_life > 0.0:
		var r := clampf(life / max_life, 0.0, 1.0)
		_bar_fill.scale.x = maxf(r, 0.001)
		_bar_fill.position.x = -(1.0 - r) * bar_width * 0.5
