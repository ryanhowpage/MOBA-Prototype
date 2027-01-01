class_name RedshiftKit
extends VoyagerKit
## Redshift: Blur's speed is an ordinary haste. This sends her afterimage
## (entities/afterimage.gd) running at the same speed toward the cursor.


func cast_done(a: AbilityData, point: Vector3) -> void:
	if a.key != "W":
		return
	var img = Afterimage.live_of(c)
	if img == null:
		img = Afterimage.spawn(c, a.duration)
	if img == null:
		return
	var way := Vector3(point.x - img.global_position.x, 0.0, point.z - img.global_position.z)
	img.run_off(way if way.length() > 0.1 else AbilityRunner.cast_direction(c, point), c.current_move_speed(), a.duration, a.num("twin"))
	# The same light streams off both of them.
	img.apply_haste(a.move_speed_pct, a.attack_speed_pct, a.duration)
	Game.emit_fx("buffed", img, null, {"ability": a, "source": c})


func _foe_near(ai, reach: float) -> Champion:
	return ai.enemy if ai._enemy_valid() and ai.enemy is Champion and Game.flat_dist(ai.enemy.global_position, c.global_position) <= reach else null


## Getting out: the image runs at the enemy while she runs home.
func bot_urgent(ai) -> bool:
	if not c.can_cast("W") or not ai._needs_retreat(c.hp / maxf(c.max_hp, 1.0)) or c.at_fountain():
		return false
	var foe := _foe_near(ai, 9.0)
	return foe != null and c.cast("W", foe.global_position)


## Going in: the image runs the other way.
func bot(ai, hp_ratio: float) -> bool:
	if not c.can_cast("W"):
		return false
	var foe := _foe_near(ai, 9.0)
	if foe == null or hp_ratio <= 0.4 or (c.in_attack_range(foe) and c.abilities["W"].attack_speed_pct <= 0.0):
		return false
	return c.cast("W", c.global_position * 2.0 - foe.global_position)


func bot_keeps(_ai, key: String) -> bool:
	return key == "W"
