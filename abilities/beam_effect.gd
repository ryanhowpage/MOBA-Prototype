class_name BeamEffect
extends Node3D
## A straight beam of energy along a path of ground points. Reusable for any
## Voyager with a line beam (Quasar's Pulse and Quasar).
##
## Line mode (channel false): after `delay` (a thin aiming line along the path
## shows where it will strike), it hits every enemy within width / 2 of any
## segment of `points` once, then lingers briefly so AbilityFx can draw it.
## A bent beam (Lensing) is simply a path with three points.
##
## Channel mode (channel true): the beam starts at the caster and runs
## `length` meters along `dir`. After `delay` it deals damage_per_second in
## ticks of TICK seconds to every enemy on it, for `duration` seconds, and
## turns toward the caster's beam_aim at sweep_speed degrees a second (the
## caster faces along it). It ends early if the caster dies or is stunned,
## silenced, knocked up or put in stasis (Champion.end_beam_channel).
##
## Online clients get a visual_only copy: a line beam draws its path, and a
## channel beam follows its caster's facing (snapshots carry it), so the sweep
## shows without extra messages. DedicatedServer._collect_effects describes it
## as "beam".

## Seconds a line beam stays after it fires, for its effects.
const LINGER := 0.4
## Seconds between a channel beam's damage ticks.
const TICK := 0.25

var caster = null
var team := 0
var points: PackedVector3Array = PackedVector3Array()
var width := 1.0
var delay := 0.0
var damage := 0.0
var ability: AbilityData = null
## Which effect recipe draws it (FxCatalog key); see Skillshot.fx_style.
var fx_style := ""
var visual_only := false
var channel := false
var dir := Vector3.FORWARD
var length := 10.0
var duration := 0.0
var sweep_speed := 35.0
## Channel: true once the caster's channel is over (AbilityFx fades it out).
var ended := false
var _time := 0.0
var _fired := false
var _tick_left := 0.0


## A line beam from `from` along `path` (ground points after `from`).
func setup_line(c, from: Vector3, path: Array, dmg: float, a: AbilityData) -> void:
	caster = c
	team = c.team
	ability = a
	damage = dmg
	width = a.width
	delay = a.delay
	points = PackedVector3Array([Vector3(from.x, 0.0, from.z)])
	for p in path:
		points.append(Vector3(p.x, 0.0, p.z))


## A channel beam from the caster along `d`.
func setup_channel(c, d: Vector3, dps: float, a: AbilityData) -> void:
	caster = c
	team = c.team
	ability = a
	channel = true
	damage = dps
	width = a.width
	delay = a.delay
	length = a.cast_range
	duration = a.duration
	sweep_speed = a.sweep_speed
	var flat := Vector3(d.x, 0.0, d.z)
	dir = flat.normalized() if flat.length() > 0.001 else Vector3.FORWARD
	_update_channel_points()


func _ready() -> void:
	if fx_style == "" and caster != null and ability != null:
		fx_style = FxCatalog.key_for(caster, ability)
	if AbilityFx.enabled():
		BeamFx.dress_beam.call_deferred(self)


## Seconds before it fires (0 once it has).
func time_left() -> float:
	return maxf(0.0, delay - _time)


## True once a line beam has struck, or while a channel beam is dealing damage.
func is_live() -> bool:
	return _fired and not ended


func _process(delta: float) -> void:
	_time += delta
	if channel:
		_process_channel(delta)
		return
	if not _fired and _time >= delay:
		_fired = true
		if not visual_only:
			_strike_line(damage)
	if _fired and _time >= delay + LINGER:
		queue_free()


func _process_channel(delta: float) -> void:
	var c = caster if (caster != null and is_instance_valid(caster)) else null
	if c != null:
		if visual_only:
			# Online: the server turns the caster along the beam; follow it.
			dir = Vector3(sin(c.rotation.y), 0.0, cos(c.rotation.y))
		else:
			_sweep(c, delta)
	_update_channel_points()
	if ended:
		if _time >= _ended_at + LINGER:
			queue_free()
		return
	if visual_only:
		# The far end may be visible before the caster. Keep the packet's
		# position and direction until the caster appears or the server stops it.
		if (c != null and not c.alive) or _time >= delay + duration:
			_end()
		elif _time >= delay:
			_fired = true
		return
	if c == null or not c.alive:
		_end()
		return
	if _time < delay:
		return
	_fired = true
	# Count only active time on the frame the warning ends. Compare each
	# scheduled tick against the duration, even if this frame crosses it.
	var elapsed := _time - delay
	_tick_left -= minf(delta, elapsed)
	while _tick_left <= 0.0 and elapsed + _tick_left < duration - 0.000001:
		_tick_left += TICK
		_strike_line(damage * TICK)
	if _time >= delay + duration:
		_end()


var _ended_at := 0.0


## Stops a channel beam (its caster was interrupted, or time ran out).
func _end() -> void:
	if ended:
		return
	ended = true
	_ended_at = _time
	if not visual_only and caster != null and is_instance_valid(caster) and caster.has_method("on_beam_channel_ended"):
		caster.on_beam_channel_ended(self)


## Ends a channel beam early (Champion.end_beam_channel calls it).
func interrupt() -> void:
	_end()


## Turns the beam toward the caster's aim, sweep_speed degrees a second.
func _sweep(c, delta: float) -> void:
	var aim = c.get("beam_aim")
	if aim is Vector3:
		var to := Vector3(aim.x - c.global_position.x, 0.0, aim.z - c.global_position.z)
		if to.length() > 0.3:
			var want := to.normalized()
			var ang := dir.signed_angle_to(want, Vector3.UP)
			var step := deg_to_rad(sweep_speed) * delta
			dir = dir.rotated(Vector3.UP, clampf(ang, -step, step)).normalized()
	c.face_point(c.global_position + dir)


func _update_channel_points() -> void:
	var from: Vector3 = global_position if is_inside_tree() else Vector3.ZERO
	if caster != null and is_instance_valid(caster) and caster.is_inside_tree():
		from = caster.global_position
		if is_inside_tree():
			global_position = Vector3(from.x, 0.0, from.z)
	from.y = 0.0
	var start := from + dir * 0.6
	points = PackedVector3Array([start, start + dir * length])


## Damages every enemy on the beam's path once.
func _strike_line(dmg: float) -> void:
	for e in Game.enemies_of(team):
		if not is_instance_valid(e) or e.is_structure or e.is_ward or not e.alive or not e.targetable:
			continue
		if covers(points, width, e.global_position, e.radius):
			AbilityRunner.hit(caster, e, dmg, ability)


## True if a unit at `p` with radius `r` touches the beam along `pts`.
static func covers(pts: PackedVector3Array, w: float, p: Vector3, r: float) -> bool:
	var flat := Vector3(p.x, 0.0, p.z)
	for i in range(pts.size() - 1):
		var a := pts[i]
		var end := pts[i + 1]
		var b := AirlockKit.clip(a, end)
		var ab := b - a
		var t := 0.0
		if ab.length_squared() > 0.0001:
			t = clampf((flat - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		if not AirlockKit.separated(a, p) and flat.distance_to(a + ab * t) <= w * 0.5 + r:
			return true
		if not b.is_equal_approx(end):
			return false
	return false


## The path of a Pulse from `from` toward `aim`, `length` long. With a lens at
## `lens` (or null), it runs to the lens, then turns 90 degrees toward the side
## `aim` is on and goes on for what is left of `length` (at least min_after).
static func lensed_path(from: Vector3, aim: Vector3, length: float, lens, min_after := 5.0) -> Array:
	var f := Vector3(from.x, 0.0, from.z)
	var to := Vector3(aim.x - f.x, 0.0, aim.z - f.z)
	var d := to.normalized() if to.length() > 0.01 else Vector3.FORWARD
	if not (lens is Vector3):
		return [f + d * length]
	var l := Vector3(lens.x, 0.0, lens.z)
	var leg1 := l - f
	if leg1.length() < 0.5:
		return [f + d * length]
	var d1 := leg1.normalized()
	# Turn toward the side of the first leg the cursor is on.
	var side := Vector3(-d1.z, 0.0, d1.x)
	var aim_rel := Vector3(aim.x - l.x, 0.0, aim.z - l.z)
	if aim_rel.dot(side) < 0.0:
		side = -side
	var rest := maxf(length - leg1.length(), min_after)
	return [l, l + side * rest]
