class_name GeminiKit
extends RefCounted

var far := false
var attacks := 0
var handoff_left := 0
var handoff_until := 0.0
var hop_bonus := 0.0
var hop_until := 0.0
var half: GeminiTwin

func set_form(c, new_far: bool) -> void:
	if far == new_far:
		return
	far = new_far
	c.cancel_attack()
	c._attack_cooldown = 1.0 / c.current_attack_speed()
	for key in ["Q", "W"]:
		c._refresh_ability(key)
	c.recalculate_stats()

func cast(c, a: AbilityData, dir: Vector3) -> void:
	match a.kind:
		"splitter":
			if far:
				var shot := Skillshot.new()
				shot.setup(c, dir, AbilityRunner.scaled_damage(c, a), a.speed, a.cast_range, a.width, a)
				Game.world.add_child(shot)
				shot.global_position = c.global_position + Vector3.UP
			else:
				var start: Vector3 = c.global_position
				c.start_dash(start + dir * a.cast_range, a.speed, _line_hit.bind(c, a, start))
		"rendezvous":
			if far:
				c.start_dash(c.global_position - dir * a.cast_range, a.speed)
				hop_bonus = a.gemini_attack_bonus
				hop_until = Game.match_time + a.duration
			else:
				c.add_shield(a.self_shield + a.bonus_ad_ratio * c.bonus_attack_damage(), a.duration, c)
		"crossover":
			set_form(c, not far)
			handoff_left = a.max_hits
			handoff_until = Game.match_time + a.duration
		"undock":
			set_form(c, false)
			half = GeminiTwin.new()
			half.configure(c, a)
			Game.world.add_child(half)
			half.global_position = c.global_position
			c._recast_until["R"] = Game.match_time + a.duration
			Game.emit_fx("passive", c, half.global_position, {"effect": "undock", "target": half})

func _line_hit(c, a: AbilityData, start: Vector3) -> void:
	var end: Vector3 = c.global_position
	for u in Game.enemies_of(c.team):
		if not u.is_proc_target():
			continue # Towers, cores, wards and shelter shells are not lunged through.
		var nearest := start
		if not start.is_equal_approx(end):
			nearest = Geometry3D.get_closest_point_to_segment(u.global_position, start, end)
		if Game.flat_dist(nearest, u.global_position) <= u.radius + a.width * 0.5:
			AbilityRunner.hit(c, u, AbilityRunner.scaled_damage(c, a), a)

func rejoin(c) -> bool:
	if not is_instance_valid(half) or not half.alive:
		return false
	var at := half.global_position
	c.teleport_to(at)
	Game.emit_fx("passive", c, at, {"effect": "rejoin", "px": at.x, "pz": at.z})
	half.end()
	return true

func reset(c) -> void:
	if is_instance_valid(half):
		half.end()
	set_form(c, false)
	attacks = 0
	handoff_left = 0
	hop_until = 0.0

## Capture the state at release so a bolt in flight retains its original form.
func prepare(c, damage: float) -> Dictionary:
	var e: AbilityData = c.abilities.E
	var handoff := handoff_left > 0 and Game.match_time < handoff_until
	var bonus := hop_bonus if Game.match_time < hop_until else 0.0
	hop_until = 0.0
	if handoff:
		handoff_left -= 1
		bonus += e.gemini_attack_bonus
	attacks = (attacks + 1) % c.data.passive.count
	var copilot := 0.0
	if attacks == 0:
		copilot = c.data.passive.amount_for(c) + c.passive_value("gemini_bonus_kin") * c.bonus_attack_damage()
	return {"damage": damage * (1.0 + bonus), "copilot": copilot, "far": far, "handoff": handoff, "e": e}

static func landed(c, t, attack: Dictionary) -> void:
	if attack.is_empty() or not is_instance_valid(t) or not is_instance_valid(c):
		return
	var heal_share := 0.0 if attack.far else float(c.passive_value("gemini_near_heal"))
	if attack.handoff:
		var e: AbilityData = attack.e
		if attack.far:
			t.apply_slow(e.slow_pct, e.slow_duration)
		else:
			heal_share += e.gemini_heal_missing
			for u in Game.enemies_of(c.team):
				if u != t and u.is_proc_target() and Game.flat_dist(t.global_position, u.global_position) <= e.radius:
					u.take_damage(attack.damage, c, Unit.DMG_KINETIC)
		Game.emit_fx("passive", c, t.global_position, {"effect": "handoff", "target": t, "n": int(attack.far)})
	if heal_share > 0.0 and c.alive:
		c.heal((c.max_hp - c.hp) * heal_share, c)
	if attack.copilot > 0.0:
		t.take_damage(attack.copilot, c, Unit.DMG_KINETIC)
		Game.emit_fx("passive", c, t.global_position, {"effect": "copilot", "target": t, "n": int(attack.far)})
