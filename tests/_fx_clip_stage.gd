extends "res://tests/voyager_fx_stage.gd"
## Films one Voyager's attack and abilities for Ryan's preview page.
## fx_clip.py copies this into tests/ for the run and takes it out again.
## Saves <out>/<key>_000.jpg and on, from just before the cast to the end of the effect.

const SIZE := Vector2i(960, 540)


func _build_deck() -> void:
	super()
	get_window().size = SIZE
	var cam: Camera3D = Game.camera
	cam.fov = 38.0
	cam.global_position = Vector3(0, 7.0, 7.4)
	cam.look_at(Vector3(0, 0.7, -0.1))


func _shoot(key: String, n: int) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s_%03d.jpg" % [_out, key, n], 0.93)


func _film(id: String) -> void:
	for key in _keys:
		var p := _voyager(id, Game.TEAM_BLUE, Vector3(-2.4, 0, 0))
		var ally := _voyager("rivet" if id != "rivet" else "keel", Game.TEAM_BLUE, Vector3(-4.0, 0, 1.3))
		var enemy := _voyager("bloom", Game.TEAM_RED, TARGET)
		Game.player = p
		AbilityFx.viewer_team = p.team
		while p.level < 18:
			p.gain_xp(p.xp_to_next())
		p.skill_points = 20
		for k in p.ability_order:
			while p.order_level_ability(k):
				pass
		enemy.max_hp = 9000.0
		enemy.hp = enemy.max_hp
		ally.hp = ally.max_hp * 0.5
		var a: AbilityData = p.abilities.get(key)
		var for_ally: bool = a != null and a.kind.begins_with("ally_")
		if for_ally:
			ally.global_position = Vector3(2.4, 0, 0.8)
			enemy.global_position = Vector3(1.4, 0, -4.0)
		if key == "A" and p.attack_range < 3.0:
			p.global_position.x = enemy.global_position.x - p.radius - enemy.radius - p.attack_range * 0.8
		p.face_point(ally.global_position if for_ally else enemy.global_position)
		enemy.face_point(p.global_position)
		await _frames(12)
		var n := 0
		for i in 6:
			await _shoot(key, n)
			n += 1
		var life := 1.3
		if key == "A":
			p.order_attack(enemy)
			life = clampf(2.0 / maxf(p.attack_speed, 0.4), 1.6, 3.0)
		elif key == "P":
			p._fire_passive(p.data.passive, ally if p.data.passive.trigger == "always" else enemy)
		else:
			p.cooldowns[key] = 0.0
			p.mana = p.max_mana
			if not p.cast(key, ally.global_position if for_ally else enemy.global_position):
				print("%s %s did not cast" % [id, key])
			life = a.delay + (clampf(a.duration, 1.1, 3.0) + 0.4 if a.kind in ["field", "shield"] else 1.5)
		if p.is_charging():
			life += 0.5
		for i in roundi(life * 30.0):
			if i == 15 and p.is_charging():
				# A charged ability: hold it half a second, then let it go.
				p.release_charge(enemy.global_position)
			await _shoot(key, n)
			n += 1
		print("%s %s filmed, %d frames" % [id, key, n])
		for x in get_tree().get_nodes_in_group("ability_fx"):
			x.queue_free()
		for c in [p, ally, enemy]:
			c.queue_free()
		await _frames(20)
