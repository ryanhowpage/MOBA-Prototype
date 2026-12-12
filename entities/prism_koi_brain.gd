class_name PrismKoiBrain
extends RefCounted

const ALONG := Vector3(0.70710678, 0.0, 0.70710678)
## How fast a hit fish dashes along the river.
const FLEE_SPEED := 6.0
var flee_until := -1.0
var last_hit := -INF
var direction := 1.0
var returning := false
var phase := 0.0


func damaged(m, _amount: float, source) -> void:
	last_hit = Game.match_time
	returning = false
	if last_hit < flee_until:
		return
	direction = -1.0 if (m.global_position - source.global_position).dot(ALONG) < 0.0 else 1.0
	flee_until = last_hit + 2.0
	m.koi_flee_until = flee_until
	Game.emit_fx("scout_scatter", m, m.global_position, {"point": m.global_position + ALONG * direction * 12.0})


func think(m, delta: float) -> bool:
	m.attack_target = null
	if Game.match_time < flee_until:
		m.move_speed = FLEE_SPEED
		var pos: Vector3 = m.global_position + ALONG * direction * 2.0
		if pos.dot(m.home) <= 0.0 or Game.flat_dist(pos, Game.clamp_to_map(pos)) > 0.1:
			direction *= -1.0
		m.move_target = Game.clamp_to_map(m.global_position + ALONG * direction * 2.0)
		return true
	m.move_speed = m.camp_data.move_speed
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
