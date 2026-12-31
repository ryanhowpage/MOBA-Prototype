class_name AllyStorm
extends Node3D
## A storm wrapped around a unit, in one reusable script (Gyre's Storm Wall
## and Great Red Spot). It follows `target` for `duration` seconds with
## `radius`:
##   push_every 0   any enemy inside is shoved straight back out past the
##                  edge, so divers can't walk in (Storm Wall).
##   push_every > 0 every push_every seconds each enemy inside is pushed out
##                  to the rim and takes `damage` (Great Red Spot).
## The caster's "from_buffed_allies" passive (Pressure Front) counts the
## target as buffed while the storm lasts (Champion.note_buffed).
## Online clients get a visual_only copy ("storm" effect message) that follows
## the target and draws; the server pushes and hits.

const TICK := 0.1
## Gyre's clouds: their colors live with the rest of her effects.
const Gyre := preload("res://visuals/fx_kits/gyre.gd")

## Every live storm (tests and bots look here).
static var storms: Array = []

var caster = null
var team := 0
var target = null
var ability: AbilityData = null
var radius := 3.0
var duration := 4.0
var push_every := 0.0
var damage := 0.0
var fx_style := ""
var visual_only := false
## Set by a skin's effects that draw the gusts too (FxKit.dress).
var own_gusts := false
var _time := 0.0
var _next_tick := 0.0
var _next_push := 0.0
var _next_gust := 0.0
var _root: Node3D
## The floor under it, and the colors of its cloud.
var _mat: ShaderMaterial
var _tones: Array = []


func _ready() -> void:
	if fx_style == "" and caster != null and is_instance_valid(caster) and ability != null:
		fx_style = FxCatalog.key_for(caster, ability)
	storms.append(self)
	_next_push = push_every if push_every > 0.0 else 0.0
	_next_gust = _next_push
	_follow()
	_build_visual()


func _exit_tree() -> void:
	storms.erase(self)


## The time left, for an online client joining partway.
func time_left() -> float:
	return maxf(0.0, duration - _time)


func _target_ok() -> bool:
	return target != null and is_instance_valid(target) and target.alive


func _follow() -> void:
	if _target_ok():
		global_position = Vector3(target.global_position.x, 0.0, target.global_position.z)


func _process(delta: float) -> void:
	_time += delta
	if not _target_ok() and (not visual_only or is_instance_valid(target)):
		queue_free()
		return
	_follow()
	# Presentation only: a storm on someone the viewer can't see stays hidden.
	visible = _target_ok() and AbilityFx.viewer_sees(target)
	_animate()
	if not visual_only:
		while _time >= _next_tick:
			_next_tick += TICK
			_tick()
	if _time >= duration:
		queue_free()


func _tick() -> void:
	AirlockKit.at_origin(global_position, _tick_from_center)


func _tick_from_center() -> void:
	var src = caster if (caster != null and is_instance_valid(caster)) else null
	if src != null and src.has_method("note_buffed"):
		src.note_buffed(target, TICK * 3.0)
	var c := global_position
	if ability != null and ability.display_name == "Storm Wall":
		LoreBondsB.storm_crossing(self)
	if push_every <= 0.0:
		for e in _enemies_inside(c, 0.5):
			_shove(e, c, radius + e.radius + 0.3, src)
		return
	if _time < _next_push:
		return
	_next_push += push_every
	for e in _enemies_inside(c, 1.0):
		if not AbilityRunner.hit(src, e, damage, ability):
			continue
		if e.alive:
			_shove(e, c, maxf(radius - 0.45, 0.5), src)


## Enemy units inside the storm (`body` of their radius counts).
func _enemies_inside(c: Vector3, body: float) -> Array:
	var out := []
	for e in Game.enemies_of(team):
		if not is_instance_valid(e) or not e.alive or e.is_structure or e.is_ward or not e.targetable:
			continue
		if not AirlockKit.separated(c, e.global_position) and Game.flat_dist(e.global_position, c) <= radius + e.radius * body:
			out.append(e)
	return out


## Pushes `e` straight away from `c` until it stands `to` meters out (if it
## is closer than that).
func _shove(e, c: Vector3, to: float, src) -> void:
	if not e.is_proc_target():
		return
	var away := Vector3(e.global_position.x - c.x, 0.0, e.global_position.z - c.z)
	if away.length() >= to - 0.05:
		return
	if away.length() < 0.05:
		away = Vector3(1, 0, 0)
	e.knock_to(c + away.normalized() * to, 16.0)
	if not e.knocked:
		return
	e.mark_cc(src, 0.25, false)
	if ability != null and push_every <= 0.0:
		Game.emit_fx("ability_hit", e, null, {"ability": ability, "source": src})


# ------------------------------------------------------------ visuals

## Great Red Spot throws a gust out to its rim with every push.
func _animate() -> void:
	if _root == null:
		return
	_mat.set_shader_parameter("fade", clampf(minf(_time / 0.25, (duration - _time) / 0.4), 0.0, 1.0))
	if push_every <= 0.0 or _time < _next_gust:
		return
	_next_gust += push_every
	if visible and _time < duration - 0.1 and not own_gusts:
		_gust()


## Walls of cloud that turn around the target, over a floor that says whose
## storm it is and that it pushes. The clouds stay low on the camera's side.
func _build_visual() -> void:
	if not AbilityFx.enabled():
		return
	var rec := FxCatalog.recipe(fx_style, "storm", self)
	var spot := push_every > 0.0
	_root = Node3D.new()
	add_child(_root)
	_mat = AbilityFx.ground_decal(_root, Vector3.ZERO, rec, radius, AbilityFx.STUN_EDGE, rec.ground)
	FxLights.glow(_root, rec.color, radius, 0.6)
	AbilityFx.mark_zone(_mat, team, null)
	_mat.set_shader_parameter("edge_color", AbilityFx.STUN_EDGE)
	_mat.set_shader_parameter("rim_style", 1)
	_mat.set_shader_parameter("edge_width", 0.12 / radius)
	_tones = Gyre.AMBER if spot else Gyre.CREAM
	_mat.set_shader_parameter("color", Color(_tones[1]))
	# A skin may put something else round them (FxKit.dress).
	var kit := FxKit.for_rec(rec)
	if kit != null and kit.dress(self, _root, rec):
		return
	if spot:
		VeilFx.raise(_root, Gyre.AMBER, radius * 0.93, 2.5, duration, {"spin": 1.3, "climb": 0.9, "cover": 0.78, "thick": 0.95, "flare": 0.10})
		VeilFx.raise(_root, Gyre.CREAM, radius * 0.84, 1.7, duration, {"spin": 2.0, "climb": 1.2, "cover": 0.30, "thick": 0.6, "flare": 0.06, "seed": 4.0})
	else:
		VeilFx.raise(_root, Gyre.CREAM, radius * 0.93, 1.9, duration, {"spin": 2.6, "climb": 1.1, "cover": 0.74, "thick": 0.9, "flare": 0.08})
		VeilFx.raise(_root, Gyre.AMBER, radius * 0.86, 1.2, duration, {"spin": 3.6, "climb": 1.4, "cover": 0.25, "thick": 0.55, "seed": 4.0})
	# Threads of wind race round the outside.
	var lines := []
	var count := 8 if spot else 6
	for i in count:
		var odd := RiseFx.odd(i * 3 + count)
		var size := radius * (0.9 + 0.12 * odd)
		lines.append([Transform3D(Basis(Vector3.UP, TAU * (i + odd) / count) * Basis.from_scale(Vector3(size, 1, size)), Vector3(0, 0.2 + 1.5 * RiseFx.odd(i * 7), 0)), 0.0, 0.22])
	StrandFx.up(_root, StrandFx.arc(1.3), Gyre.WIND, lines, duration, {"spin": -3.6 if spot else -4.6, "wisp": 0.6})
	# Cloud keeps boiling off the foot of the wall.
	var puffs := []
	var waves := int(duration / 0.4)
	for w in waves:
		puffs.append_array(PuffFx.ring(9 if spot else 7, radius * 0.94, 1.7 if spot else 1.3, 0.4, 0.3, 0.4 * w))
	for i in puffs.size():
		# Carried along by the wind.
		var out: Vector3 = puffs[i][0]
		puffs[i][1] += Vector3(-out.z, 0, out.x).normalized() * 3.0
	PuffFx.burst(_root, Color(_tones[0]), Color(_tones[1]), puffs, 1.2, 0.34, {"drag": 1.6, "dense": 0.0})


func _gust() -> void:
	StrandFx.up(_root, StrandFx.hoop(), Gyre.WIND, [[Transform3D(Basis.from_scale(Vector3(radius, 1, radius) * 0.95), Vector3(0, 0.5, 0)), 0.0, 0.5],
		[Transform3D(Basis.from_scale(Vector3(radius, 1, radius) * 0.9), Vector3(0, 0.9, 0)), 0.05, 0.35]], 0.55, {"swell": Vector2(0.25, 1.0), "taper": 0.0, "wisp": 0.5})
	PuffFx.burst(_root, Color(_tones[0]), Color(_tones[1]), PuffFx.ring(14, radius * 0.3, 0.9, radius * 2.0, 0.5), 0.75, 0.5)
