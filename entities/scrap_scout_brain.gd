class_name ScrapScoutBrain
extends RefCounted
## Scrap scouts (data/map/scrap_scouts_camp.tres) are skittish scavengers:
## the first time a scout drops below SCATTER_HP of its health it scatters,
## darting SCATTER_DISTANCE away from whoever hit it (never past its leash),
## then turns back to fight. Once per life, so a scout is never unkillable.
## Readable: the dash plays the "scout_scatter" effect (visuals and sound live
## with the camp monster effects) and the scout's model ducks into a sprint.

## Share of max health below which a scout scatters.
const SCATTER_HP := 0.4
## How far the dash goes, in meters.
const SCATTER_DISTANCE := 3.0
## Dash speed, meters per second.
const SCATTER_SPEED := 11.0

var scattered := false


func think(_m, _delta: float) -> bool:
	return false


func damaged(m, _amount: float, source) -> void:
	if scattered or not m.alive or m.hp > m.max_hp * SCATTER_HP or m.is_resetting():
		return
	scattered = true
	var away := Vector3(m.global_position.x, 0.0, m.global_position.z)
	if source != null and is_instance_valid(source):
		away -= Vector3(source.global_position.x, 0.0, source.global_position.z)
	if away.length() < 0.05:
		away = Vector3(m.global_position.x - m.home.x, 0.0, m.global_position.z - m.home.z)
	if away.length() < 0.05:
		away = Vector3.FORWARD
	var dest: Vector3 = m.global_position + away.normalized() * SCATTER_DISTANCE
	# Stay inside the leash, so the dash never makes the camp reset.
	var from_home := Vector3(dest.x - m.home.x, 0.0, dest.z - m.home.z)
	var max_r: float = maxf(1.0, m.leash_radius - 1.5)
	if from_home.length() > max_r:
		dest = m.home + from_home.normalized() * max_r
	dest.y = m.global_position.y
	Game.emit_fx("scout_scatter", m, m.global_position, {"point": dest})
	m.knock_to(dest, SCATTER_SPEED, 1.0, false)
