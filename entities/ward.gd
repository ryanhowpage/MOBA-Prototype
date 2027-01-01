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
var _ring_fade := RingFade.new()
var _orb_mat: StandardMaterial3D
## Seconds between sensor pings (visual only).
const PING_EVERY := 2.5
var _ping := 0.0
## Seconds the sensor head rested out of the camera's view (Offstage).
var _missed := 0.0


func configure(t: int, placer, item: ItemData) -> void:
	team = t
	owner_champ = placer
	unit_name = "Ward"
	is_ward = true
	max_life = item.param("duration", 90.0) + ReactorPage.ward_life_bonus(placer)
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
	# The look its owner wears; the lens and ring still show the team.
	set_meta("skin", placer.get_meta("ward_look", "") if placer != null else "")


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


## Lens glow at rest and at the top of a sensor ping (team light, so it may
## reach ArtDirection.GLOW_CAP but never past it; buoys that reuse _orb_mat
## for a non-team lamp follow the same cap).
const LENS_REST := 1.1
## Seconds the sensor head takes for one full sweep.
const SWEEP_SECS := 6.0
## A ward this young (seconds since placed) plays its deploy when it appears:
## anything older is one that just came into sight, already standing.
const DEPLOY_WINDOW := 1.0

var _head: Node3D
var _model: Node3D
var _legs: Array = []
var _sight_mat: ShaderMaterial


## The ward's model with its moving nodes (see SharedGear.vision_ward).
func _gear() -> Node3D:
	return SharedGear.vision_ward(team_color, get_meta("skin", ""))


## The sentry (its lens sweeps and flashes on each sensor ping, a slow signal
## mote leaves its antenna) on a lit team ring. Team color only as light.
func _build_visual() -> void:
	_model = _gear()
	_model.name = "Model"
	add_child(_model)
	for k in 3:
		_legs.append(_model.get_node("Leg%d" % k))
	_head = _model.get_node("Head")
	_orb_mat = SharedGear.mat(_model, "Lens")
	var tip: Vector3 = (_head.get_node("Tip") as Node3D).position
	AbilityFx.particles(_head, {"tex": "dot", "col": Color(team_color.lightened(0.35), 0.7), "amount": 2, "life": 2.4,
		"speed": 0.3, "dir": Vector3.UP, "spread": 12.0, "size": 0.08, "pos": tip + Vector3(0, 0.02, 0)}).name = "Signal"
	add_child(ArtDirection.team_ring(team, team_color, 0.3))

	# Your own team sees what the ward sees: its sight cut by the terrain.
	var p = Game.player
	if p != null and is_instance_valid(p) and p.team == team:
		_ring = MeshInstance3D.new()
		_ring.name = "SightCue"
		_ring.position.y = 0.09
		_sight_mat = SightCue.material(Color(team_color, 0.8), 0.0, 0.18)
		_ring.material_override = _sight_mat
		_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_ring)
		_shape_ring.call_deferred()
	if max_life - life < DEPLOY_WINDOW:
		_deploy()


## Visual only: the ward being placed. It drops in with its legs folded,
## they snap open as it lands, dust kicks up, a team shock ring with sparks
## runs out, and its sight outline grows out from it. Shown only where the
## ward is: it is a child of the ward, so it hides with it in the fog.
func _deploy() -> void:
	_model.position.y = 0.7
	_model.scale = Vector3.ONE * 0.6
	for leg in _legs:
		leg.rotation.x = deg_to_rad(4.0)
	var tw := _model.create_tween().set_parallel()
	tw.tween_property(_model, "position:y", 0.0, 0.22).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(_model, "scale", Vector3.ONE, 0.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	for leg in _legs:
		tw.tween_property(leg, "rotation:x", deg_to_rad(SharedGear.LEG_SPLAY), 0.16).set_delay(0.2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tw.chain().tween_callback(_landed)
	if _ring != null:
		_ring.scale = Vector3(0.05, 1.0, 0.05)
		_ring.create_tween().tween_property(_ring, "scale", Vector3.ONE, 0.55).set_delay(0.22) \
			.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)


func _landed() -> void:
	if not Game.presentation or not is_inside_tree():
		return
	AbilityFx.particles(self, {"tex": "smoke", "col": Color(0.62, 0.64, 0.7, 0.45), "amount": 8, "life": 0.6, "once": true,
		"ring": [0.15, 0.3], "radial": 2.5, "speed": 0.3, "size": 0.3, "add": false, "grow": 1.6, "pos": Vector3(0, 0.05, 0)})
	AbilityFx.shock_ring(self, Vector3.ZERO, team_color, 1.3, 0.45, 0.08)
	_ping = 0.0


## Draws the sight outline along the edge of what this ward sees from where
## it stands (it never moves, so once is enough), with a few motes rising
## off it.
func _shape_ring() -> void:
	if _ring == null or not is_instance_valid(self):
		return
	var o := Vector2(global_position.x, global_position.z)
	var poly := SightBlockers.current().visibility_polygon(o, sight_radius)
	_ring.mesh = SightCue.mesh(poly, o)
	var col := team_color
	if not _ring.material_override is ShaderMaterial:
		# A subclass's own flat ring material (the Mooring Buoy's amber):
		# keep its color, drawn in the sight cue style.
		var flat := _ring.material_override as StandardMaterial3D
		if flat != null:
			col = Color(flat.albedo_color, 1.0)
		_ring.material_override = SightCue.material(Color(col, 0.8), 0.0, 0.18)
	SightCue.edge_motes(_ring, poly, o, col, 6)


## Visual only: the sensor head sweeps and its lens flashes once every
## PING_EVERY seconds.
func _process(delta: float) -> void:
	super._process(delta)
	if _ring != null and Game.presentation:
		_ring_fade.step(_ring, sight_radius, delta)
	if _ring != null:
		_ring.visible = reveals_fog()
	if _orb_mat == null:
		return
	if Offstage.away(global_position):
		_missed += delta
		return
	delta += _missed
	_missed = 0.0
	_ping = fmod(_ping + delta, PING_EVERY)
	var flash := maxf(0.0, 1.0 - _ping / 0.35)
	_orb_mat.emission_energy_multiplier = LENS_REST + (ArtDirection.GLOW_CAP - LENS_REST) * flash
	if _head != null:
		_head.rotation.y = fmod(_head.rotation.y + delta * TAU / SWEEP_SECS, TAU)


## The bar over a ward: one block per hit it takes to break (a spent one goes
## dark), over a thin line for the time it has left if it runs out.
const HIT_GAP := 0.04
const TIME_COLOR := Color(0.92, 0.94, 0.98, 0.9)

var _hit_blocks: Array[MeshInstance3D] = []
var _time_line: MeshInstance3D = null


func _build_bar() -> void:
	super._build_bar()
	# The blocks replace the plain fill.
	_bar_fill.visible = false
	if max_life < INF:
		_bar_quad(Vector2(bar_width + 0.08, 0.1), Color(0, 0, 0, 0.75), 0, Vector3(0, -0.14, 0))
		_time_line = _bar_quad(Vector2(bar_width, 0.045), TIME_COLOR, 1, Vector3(0, -0.14, 0))


func _bar_quad(size: Vector2, col: Color, layer: int, at: Vector3) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size
	m.mesh = q
	m.material_override = make_overlay_mat(col, bar_priority + layer)
	m.position = at
	_bar_root.add_child(m)
	return m


## One block for each hit. Redone if the number of hits changes (online it
## arrives with the first snapshot).
func _build_hit_blocks(count: int) -> void:
	for b in _hit_blocks:
		b.queue_free()
	_hit_blocks.clear()
	var w := (bar_width - HIT_GAP * (count - 1)) / count
	for i in count:
		_hit_blocks.append(_bar_quad(Vector2(w, 0.13), _bar_color(), 1,
			Vector3(-bar_width * 0.5 + w * 0.5 + i * (w + HIT_GAP), 0, 0)))


## Hits this ward can still take.
func hits_left() -> int:
	return maxi(0, ceili(hp - 0.001))


func _update_bar() -> void:
	super._update_bar()
	if _bar_root == null:
		return
	var count := maxi(1, roundi(max_hp))
	if _hit_blocks.size() != count:
		_build_hit_blocks(count)
	var col := _bar_color()
	for i in count:
		var mat := _hit_blocks[i].material_override as StandardMaterial3D
		var want := col if i < hits_left() else Color(col.darkened(0.75), 0.6)
		if mat.albedo_color != want:
			mat.albedo_color = want
	if _time_line != null:
		var r := clampf(life / max_life, 0.0, 1.0) if max_life > 0.0 else 0.0
		_time_line.scale.x = maxf(r, 0.001)
		_time_line.position.x = -(1.0 - r) * bar_width * 0.5
