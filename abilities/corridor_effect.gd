class_name CorridorEffect
extends Node3D
## Slingshot Corridor: a one-way lane of light from `start` to `end` that
## lasts its ability's `duration`. Any champion who steps into its mouth
## (the first MOUTH meters), ally or enemy, rides it to the far end at
## ride_speed_mult times its move speed, over walls and off-lane space, and
## can't act until it arrives (it is knocked along, see Unit.knock_to). With
## `allies_only` enemies can't enter. Allies who reach the end get
## exit_move_speed_pct for exit_buff_duration seconds, and with
## exit_pulse_radius each arrival freezes nearby enemies (once per enemy).
## Online clients get a visual_only copy; the server moves the riders.

## Length of the mouth at the start where champions step in, in meters.
const MOUTH := 2.4
## Riders closer than this to the end when they stop count as arrived.
const ARRIVE := 1.6

var caster = null
var team := 0
var ability: AbilityData = null
var start := Vector3.ZERO
var end := Vector3.ZERO
var width := 2.0
var duration := 10.0
## Which effect recipe draws it (FxCatalog key); see Skillshot.fx_style.
var fx_style := ""
var visual_only := false
var _time := 0.0
## Champions riding it now -> true.
var riders := {}
## Enemies already frozen by an exit pulse -> true.
var _frozen := {}
## Champions who finished a ride and still stand in the mouth -> true. They
## can't board again until they step out, so a short corridor (cast into a
## wall or the map's edge, its end inside its own mouth) can't re-board its
## rider every frame and hold them in place for the whole duration.
var _landed := {}
var _strip_mat: StandardMaterial3D
var _chevrons: Array = []


func setup(c, from: Vector3, dir: Vector3, a: AbilityData) -> void:
	caster = c
	team = c.team
	ability = a
	start = Vector3(from.x, 0.0, from.z)
	var d := Vector3(dir.x, 0.0, dir.z)
	d = d.normalized() if d.length() > 0.001 else Vector3(1, 0, 0)
	end = Game.push_out_of_rocks(Game.clamp_near(start, start + d * maxf(a.cast_range, 1.0)), c.radius, start)
	width = maxf(a.width, 0.5)
	duration = a.duration


func _ready() -> void:
	if fx_style == "" and caster != null:
		fx_style = FxCatalog.key_for(caster, ability)
	if AbilityFx.enabled():
		_build_visual()


## Direction from start to end on the ground (unit length).
func direction() -> Vector3:
	var d := end - start
	d.y = 0.0
	return d.normalized() if d.length() > 0.001 else Vector3(1, 0, 0)


func length() -> float:
	return Game.flat_dist(start, end)


## True while champions can still step in.
func is_open() -> bool:
	return _time < duration


## True if a unit of radius `r` at `p` stands in the mouth.
func in_mouth(p: Vector3, r := 0.0) -> bool:
	var d := direction()
	var rel := Vector3(p.x - start.x, 0.0, p.z - start.z)
	var along := rel.dot(d)
	var side := absf(rel.dot(Vector3(-d.z, 0.0, d.x)))
	return along >= -0.6 - r and along <= MOUTH + r and side <= width * 0.5 + r


## True if champion `u` may ride it (team and state allow it).
func can_ride(u) -> bool:
	if not (is_instance_valid(u) and u.alive and u.is_champion) or riders.has(u) or _landed.has(u):
		return false
	if u.team != team and (u.cc_immune_time > 0.0 or (ability != null and ability.allies_only)):
		return false
	if u.knocked or u.get("dashing") == true or u.in_stasis():
		return false
	return true


func _process(delta: float) -> void:
	_time += delta
	if not visual_only:
		_tick_riders()
		_tick_landed()
		if is_open():
			for u in Game.units:
				if can_ride(u) and in_mouth(u.global_position, u.radius):
					_board(u)
	_animate()
	if _time >= duration and riders.is_empty():
		queue_free()


func _board(u) -> void:
	riders[u] = true
	var spd: float = u.current_move_speed() * maxf(ability.ride_speed_mult, 1.0)
	u.knock_to(end, maxf(spd, 6.0), 1.0, u.team != team)
	Game.emit_fx("buffed", u, null, {"ability": ability, "source": caster})


func _tick_riders() -> void:
	for u in riders.keys():
		if not is_instance_valid(u) or not u.alive:
			riders.erase(u)
			continue
		if u.knocked:
			continue
		riders.erase(u)
		_landed[u] = true
		if Game.flat_dist(u.global_position, end) > ARRIVE or u.team != team:
			continue
		if ability.exit_move_speed_pct > 0.0 and ability.exit_buff_duration > 0.0:
			u.apply_haste(ability.exit_move_speed_pct, 0.0, ability.exit_buff_duration)
		if ability.exit_pulse_radius > 0.0 and ability.exit_pulse_stun > 0.0:
			_pulse(u.global_position)


## Forgets landed riders once they have stepped out of the mouth.
func _tick_landed() -> void:
	for u in _landed.keys():
		if not is_instance_valid(u) or not u.alive or not in_mouth(u.global_position, u.radius):
			_landed.erase(u)


## Zero-G pulse at an ally's arrival: freezes each enemy near it once.
func _pulse(at: Vector3) -> void:
	var previous = AirlockKit.effect_origin
	AirlockKit.effect_origin = at
	_pulse_at_origin(at)
	AirlockKit.effect_origin = previous


func _pulse_at_origin(at: Vector3) -> void:
	var src = caster if (caster != null and is_instance_valid(caster)) else null
	for e in Game.enemies_of(team):
		if not e.is_proc_target() or not e.alive or _frozen.has(e):
			continue
		if Game.flat_dist(at, e.global_position) > ability.exit_pulse_radius + e.radius:
			continue
		_frozen[e] = true
		e.apply_stun(ability.exit_pulse_stun)
		e.mark_cc(src, ability.exit_pulse_stun, true)
		Game.emit_fx("stunned", e, null, {"ability": ability, "source": src})
	var ring := AreaEffect.new()
	ring.team = team
	ring.radius = ability.exit_pulse_radius
	ring.delay = 0.0
	ring.fx_style = fx_style
	ring.visual_only = true
	Game.world.add_child(ring)
	ring.global_position = Vector3(at.x, 0.0, at.z)


# ---------------------------------------------------------------- visuals

func _build_visual() -> void:
	var r := FxCatalog.recipe(fx_style, "corridor", self)
	var col: Color = r.color
	var accent: Color = r.accent
	var team_col: Color = Game.team_color(team)
	var len := length()
	var d := direction()
	var holder := Node3D.new()
	add_child(holder)
	holder.rotation.y = atan2(d.x, d.z)
	var kit := FxKit.for_rec(r)
	var own := kit != null and kit.dress(self, holder, r)
	# The lane itself: a faint glowing strip, brighter at the edges.
	var strip := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(width, len)
	strip.mesh = plane
	strip.position = Vector3(0, 0.06, len * 0.5)
	_strip_mat = DarkRelay.glow_mat(col, 1.2)
	_strip_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_strip_mat.albedo_color.a = 0.18
	_strip_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	strip.material_override = _strip_mat
	holder.add_child(strip)
	var edge_mat := DarkRelay.glow_mat(team_col, 2.6)
	for s in [-1.0, 1.0]:
		var edge := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.08, 0.1, len)
		edge.mesh = b
		edge.position = Vector3(s * width * 0.5, 0.08, len * 0.5)
		edge.material_override = edge_mat
		holder.add_child(edge)
	if own:
		return
	# The mouth: a bright ring where champions step in.
	var mouth := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = width * 0.5 - 0.06
	t.outer_radius = width * 0.5 + 0.06
	mouth.mesh = t
	mouth.position = Vector3(0, 0.1, MOUTH * 0.5)
	mouth.scale = Vector3(1, 0.2, MOUTH / maxf(width, 0.1))
	mouth.material_override = DarkRelay.glow_mat(accent, 3.0)
	holder.add_child(mouth)
	# Chevrons that stream toward the far end.
	var chev_mat := DarkRelay.glow_mat(accent, 2.2)
	var count := clampi(int(len / 2.5), 4, 24)
	for i in count:
		var c := MeshInstance3D.new()
		var pm := PrismMesh.new()
		pm.size = Vector3(width * 0.55, 0.5, 0.05)
		c.mesh = pm
		c.rotation_degrees = Vector3(90, 0, 0)
		c.material_override = chev_mat
		c.set_meta("phase", float(i) / count)
		holder.add_child(c)
		_chevrons.append(c)


func _animate() -> void:
	if _strip_mat == null:
		return
	var fade := clampf(minf(_time * 4.0, (duration - _time) * 2.0), 0.0, 1.0)
	_strip_mat.albedo_color.a = 0.18 * fade
	var len := length()
	for c in _chevrons:
		var ph: float = fmod(c.get_meta("phase") + _time * 0.6, 1.0)
		c.position = Vector3(0, 0.12, ph * len)
		c.visible = fade > 0.05
		c.scale = Vector3.ONE * (0.6 + 0.4 * fade)
