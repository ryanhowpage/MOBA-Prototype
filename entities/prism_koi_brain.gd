class_name PrismKoiBrain
extends RefCounted

const ALONG := Vector3(0.70710678, 0.0, 0.70710678)
## Dart speed: a bit faster than a Voyager's base 3.4 m/s, so a chaser keeps up.
const FLEE_SPEED := 4.2
## Seconds after a dart ends before another hit can start a new one.
const FLEE_COOLDOWN := 3.0
## A dart never takes the Koi more than this far up or down the river from home.
const FLEE_LEASH := 12.0
var flee_until := -1.0
var last_hit := -INF
var direction := 1.0
var returning := false
var phase := 0.0


func damaged(m, _amount: float, source) -> void:
	last_hit = Game.match_time
	returning = false
	if last_hit < flee_until + FLEE_COOLDOWN:
		return
	direction = -1.0 if (m.global_position - source.global_position).dot(ALONG) < 0.0 else 1.0
	direction = _free_direction(m, direction)
	flee_until = last_hit + 2.0
	m.koi_flee_until = flee_until
	Game.emit_fx("scout_scatter", m, m.global_position, {"point": m.global_position + ALONG * direction * 12.0})


func think(m, delta: float) -> bool:
	m.attack_target = null
	if Game.match_time < flee_until:
		m.move_speed = FLEE_SPEED
		direction = _free_direction(m, direction)
		m.move_target = _swim_target(m, m.global_position + ALONG * direction * 2.0)
		return true
	m.move_speed = m.camp_data.move_speed
	# Knocked or pulled out of its stretch of river: swim straight back in.
	var inside := _swim_target(m, m.global_position)
	if Game.flat_dist(inside, m.global_position) > 0.05:
		m.move_target = inside
		return true
	if last_hit != -INF and Game.match_time - last_hit >= 8.0:
		returning = true
		last_hit = -INF
	if last_hit != -INF:
		m.move_target = null
		return true
	if returning:
		m.move_target = m.home
		if Game.flat_dist(m.global_position, m.home) < 0.3:
			m.hp = m.max_hp
			returning = false
	else:
		phase += delta * m.move_speed / 3.0
		m.move_target = m.home + Vector3(cos(phase), 0.0, sin(phase)) * 3.0
	return true


## `dir` if a dart that way stays in bounds, else the other way if that one
## does, else back toward home (knocked out past the leash or swim range).
func _free_direction(m, dir: float) -> float:
	if _can_swim(m, m.global_position + ALONG * dir * 2.0):
		return dir
	if _can_swim(m, m.global_position - ALONG * dir * 2.0):
		return -dir
	return 1.0 if (m.home - m.global_position).dot(ALONG) >= 0.0 else -1.0


## True while `p` is inside the Koi's swim range and its dart leash.
func _can_swim(m, p: Vector3) -> bool:
	if absf((p - m.home).dot(ALONG)) > FLEE_LEASH:
		return false
	if m.camp is PrismKoiCamp:
		var span: Vector2 = m.camp.swim_range(m.radius)
		var s := signf(m.camp.position.x) * p.dot(ALONG)
		return s >= span.x and s <= span.y
	return p.dot(m.home) > 0.0 and Game.flat_dist(p, Game.clamp_to_map(p)) <= 0.1


func _swim_target(m, p: Vector3) -> Vector3:
	if m.camp is PrismKoiCamp:
		return m.camp.clamp_swim_position(p, m.radius)
	return Game.clamp_to_map(p)
