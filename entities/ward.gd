class_name Ward
extends Unit
## A placed ward: a small stationary unit that reveals the fog of war around
## it for its team until it expires. Its sight follows the terrain like any
## unit's (walls and rocks block it, and it sees into a static cloud only
## from inside it), so its ring on the ground shows the shape it really sees.
## Enemies only see it with true sight (Null Buoy, Sweep Flare, Sweeper Lens,
## Survey Drone), or within its reveal_radius if that is above 0 (0 by
## default), and it breaks after a few hits no matter how hard they are.
## Breaking it shows the breaker to the ward's team for kill_reveal seconds.
## Minions, towers and abilities ignore it.
## Numbers come from the ward-slot item's effect_params (effect "ward").

var owner_champ = null
var life := 90.0
var max_life := 90.0
## Seconds the champion who breaks this ward is shown to its team.
var kill_reveal := 1.5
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
	reveal_radius = item.param("reveal_radius", 0.0)
	max_hp = item.param("hits_to_kill", 3.0)
	hp = max_hp
	gold_value = int(item.param("kill_gold", 15.0))
	kill_reveal = item.param("kill_reveal", 1.5)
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

	# Your own team sees what the ward sees: its sight cut by the terrain.
	var p = Game.player
	if p != null and is_instance_valid(p) and p.team == team:
		_ring = MeshInstance3D.new()
		_ring.position.y = 0.09
		var rm := make_ground_mat(Color(team_color, 0.22))
		rm.cull_mode = BaseMaterial3D.CULL_DISABLED
		_ring.material_override = rm
		add_child(_ring)
		_shape_ring.call_deferred()


## Draws the ring along the edge of what this ward sees from where it
## stands (it never moves, so once is enough).
func _shape_ring() -> void:
	if _ring == null or not is_instance_valid(self):
		return
	var o := Vector2(global_position.x, global_position.z)
	var poly := SightBlockers.current().visibility_polygon(o, sight_radius)
	_ring.mesh = Ward.outline_mesh(poly, o, 0.1)


## A thin flat band along `poly` (ground points), in local space around `o`,
## for sight shapes on the ground.
static func outline_mesh(poly: PackedVector2Array, o: Vector2, width: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := poly.size()
	for i in n:
		var a := poly[i] - o
		var b := poly[(i + 1) % n] - o
		var na := a.normalized() * width * 0.5
		var nb := b.normalized() * width * 0.5
		var q := [a - na, a + na, b + nb, b - nb]
		for k in [0, 1, 2, 0, 2, 3]:
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(q[k].x, 0.0, q[k].y))
	return st.commit()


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
	if _bar_fill != null and max_life > 0.0 and max_life < INF:
		var r := clampf(life / max_life, 0.0, 1.0)
		_bar_fill.scale.x = maxf(r, 0.001)
		_bar_fill.position.x = -(1.0 - r) * bar_width * 0.5
