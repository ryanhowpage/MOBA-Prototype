class_name ZerusKit
extends RefCounted
## Per-caster state. Only the simulation advances fields, marks and cast delays.

var fields: Array[Dictionary] = []
var marks := {}
var shells := {}
var assists := {}
var pending: Array[Dictionary] = []
var tether := {}
var empowered: AbilityData
var empower_until := 0.0
var seeping := false
var reset_ready := false
var dwell := {}
var lethal_marks := {}
var _labels := {}
var _rings := {}
var _tether_line: ZerusFx.WickThread
## Online copies: the abilities behind the fields drawn, by [key, rank, radius].
var _field_abilities := {}

func stacks(target) -> int:
	return marks.get(target, {}).get("n", 0)

func add_mark(c, target, amount: int) -> void:
	if not is_instance_valid(target) or not target.alive:
		return
	var old := stacks(target)
	var n := mini(old + amount, int(c.passive_value("count")))
	marks[target] = {"n": n, "fade": Game.match_time + c.data.passive.stack_duration}
	if n != old:
		Game.emit_fx("passive", c, target.global_position, {"effect": "residue", "target": target, "stacks": n})
		var threshold := condensed_e(c).execute_stacks
		if old < threshold and n >= threshold:
			Game.emit_fx("passive", c, target.global_position, {"effect": "residue_full", "target": target, "stacks": n})

func targets(c) -> Array:
	var result := []
	for u in Game.enemies_of(c.team):
		if u.counts_as_voyager() or u.is_monster or u is Minion:
			result.append(u)
	return result

func nearest(c, point: Vector3, reach: float):
	var best = null
	var distance := INF
	for u in targets(c):
		if not Game.can_see(c.team, u) or Game.flat_dist(c.global_position, u.global_position) > reach + u.radius:
			continue
		var d := Game.flat_dist(point, u.global_position)
		if d < distance:
			distance = d
			best = u
	return best

func inside(point: Vector3) -> bool:
	for f in fields:
		if Game.flat_dist(point, f.pos) <= f.a.radius:
			return true
	return false

func move_mult(c) -> float:
	var mult := 1.0
	if c.zerus_form == "condensed" and inside(c.global_position):
		mult += c.data.passive.move_speed_pct
	if not tether.is_empty() and is_instance_valid(tether.target):
		var goal = c.move_target
		if goal == null and is_instance_valid(c.attack_target):
			goal = c.attack_target.global_position
		if goal is Vector3 and (goal - c.global_position).dot(tether.target.global_position - c.global_position) > 0.0:
			mult += tether.a.move_speed_pct
	return mult

func winding_up() -> bool:
	for action in pending:
		if action.a.kind in ["phase_change", "crystallize"]:
			return true
	return false

func blocked(c, a: AbilityData, point: Vector3) -> String:
	if a.kind == "inversion":
		for f in fields:
			if Game.flat_dist(c.global_position, f.pos) <= a.radius:
				return ""
		return "No field in range"
	if a.kind == "wick" and nearest(c, point, a.cast_range) == null:
		return "No target in range"
	return ""

func cast(c, a: AbilityData, point: Vector3) -> bool:
	match a.kind:
		"phase_change", "dust_bank", "crystallize":
			var pos: Vector3 = c.global_position + (point - c.global_position).limit_length(a.cast_range) if a.kind == "dust_bank" else point
			pending.append({"a": a, "pos": pos, "at": Game.match_time + a.delay})
		"veil_ring":
			make_field(c, a, c.global_position + (point - c.global_position).limit_length(a.cast_range))
		"inversion":
			var hits := {}
			for f in fields.duplicate():
				if Game.flat_dist(c.global_position, f.pos) > a.radius:
					continue
				for u in targets(c):
					if hits.has(u) or Game.flat_dist(u.global_position, f.pos) > f.a.radius:
						continue
					hits[u] = true
					if not u.can_parry_hit(c):
						u.knock_to(u.global_position.move_toward(f.pos, a.pull_distance), a.pull_speed)
					if AbilityRunner.hit(c, u, AbilityRunner.scaled_damage(c, a), a):
						add_mark(c, u, a.residue_gain)
				fields.erase(f)
		"wick":
			var t = nearest(c, point, a.cast_range)
			if t != null:
				tether = {"a": a, "target": t, "next": Game.match_time + 0.5, "ticks": roundi(a.leash_duration / 0.5)}
		"seep":
			var dest := seep_destination(c.global_position, point, a.cast_range, a.field_reach, c.radius)
			seeping = true
			c.targetable = false
			c.start_dash(dest, maxf(0.01, Game.flat_dist(c.global_position, dest) / a.duration), func():
				seeping = false
				c.targetable = not c.in_stasis()
				empowered = a
				empower_until = Game.match_time + a.buff_duration)
		_:
			return false
	return true

func seep_destination(origin: Vector3, point: Vector3, reach: float, field_reach: float, radius: float) -> Vector3:
	var dest: Vector3 = origin + (point - origin).limit_length(reach)
	if inside(origin):
		var best := INF
		for f in fields:
			var d := Game.flat_dist(point, f.pos)
			if d <= f.a.radius and d < best and Game.flat_dist(origin, f.pos) <= field_reach:
				best = d
				dest = f.pos
	dest = Game.clamp_near(origin, dest)
	# Check along the whole dash so a clear endpoint cannot skip a wall or rock.
	var steps := maxi(1, ceili(Game.flat_dist(origin, dest) / maxf(radius * 0.5, 0.05)))
	var clear := origin
	for i in range(1, steps + 1):
		var next := origin.lerp(dest, float(i) / steps)
		if not Game.push_out_of_rocks(next, radius, clear, false).is_equal_approx(next):
			break
		clear = next
	return clear

func change_form(c, form: String) -> void:
	if c.zerus_form == form:
		return
	c.zerus_form = form
	for key in c.inactive_cooldowns.keys():
		var old: float = c.cooldowns[key]
		c.cooldowns[key] = c.inactive_cooldowns[key]
		c.inactive_cooldowns[key] = old
		c._refresh_ability(key)
	c.recalculate_stats()

func make_field(c, a: AbilityData, pos: Vector3) -> void:
	var f := {"a": a, "pos": pos, "end": Game.match_time + a.duration, "crossed": {}, "previous": {}, "dwell": {}}
	if a.kind == "dust_bank":
		var banks := fields.filter(func(other): return other.a.kind == "dust_bank")
		if a.field_limit > 0 and banks.size() >= a.field_limit:
			fields.erase(banks[0])
	for u in targets(c):
		var distance := Game.flat_dist(u.global_position, pos)
		f.previous[u] = u.global_position
		if a.kind == "dust_bank" and distance <= a.radius:
			AbilityRunner.hit(c, u, AbilityRunner.scaled_damage(c, a), a)
	fields.append(f)

func tick_fields(c, delta: float) -> void:
	var enemies := targets(c)
	var occupied := {}
	for f in fields.duplicate():
		var a: AbilityData = f.a
		for u in enemies:
			var d := Game.flat_dist(u.global_position, f.pos)
			var within := d <= a.radius
			if a.kind == "veil_ring":
				var last: Vector3 = f.previous.get(u, u.global_position)
				var before := Game.flat_dist(last, f.pos)
				var inner: float = a.radius - a.width * 0.5
				var outer: float = a.radius + a.width * 0.5
				var touched := maxf(before, d) >= inner and AbilityRunner._seg_dist(last, u.global_position, f.pos) <= outer
				if touched and last.distance_squared_to(u.global_position) > 0.000001 and not f.crossed.has(u):
					f.crossed[u] = true
					if AbilityRunner.hit(c, u, AbilityRunner.scaled_damage(c, a), a):
						add_mark(c, u, a.residue_gain)
				f.previous[u] = u.global_position
			elif within:
				u.apply_slow(a.slow_pct, 0.15)
				# Count the field's slow for combo bonds and CC stats, re-marking
				# only as the last mark runs out so time in the field is counted once.
				if a.slow_pct > 0.0 and not (u.cc_was_stun and u.cc_until > Game.match_time) \
						and (u.cc_by != c or u.cc_until - Game.match_time < 0.25):
					u.mark_cc(c, 0.15, false)
				occupied[u] = a.residue_gain
				f.dwell[u] = float(f.dwell.get(u, 0.0)) + delta
				while f.dwell[u] + 0.0001 >= 1.0 and u.alive:
					f.dwell[u] -= 1.0
					AbilityRunner.hit(c, u, a.trail_dps + a.field_tick_ap_ratio * c.ability_power, a)
			else:
				f.dwell.erase(u)
		if Game.match_time >= f.end:
			fields.erase(f)
	for u in dwell.keys():
		if not occupied.has(u):
			dwell.erase(u)
	for u in occupied.keys():
		dwell[u] = float(dwell.get(u, 0.0)) + delta
		while dwell[u] + 0.0001 >= 1.0:
			dwell[u] -= 1.0
			add_mark(c, u, occupied[u])

func crystal_damage(c, u, a: AbilityData, n: int) -> float:
	var raw: float = AbilityRunner.scaled_damage(c, a) + n * (a.per_stack_damage + a.per_stack_ap_ratio * c.ability_power)
	return raw * (1.0 + minf(a.missing_health_bonus_cap, 1.0 - u.hp / maxf(1.0, u.max_hp)))

func lethal(c, u, a: AbilityData, n: int) -> bool:
	if not u.alive or n < a.shell_min_stacks or not u.targetable or u.in_stasis() or u.can_parry_hit(c):
		return false
	var damage: float = u.preview_damage(crystal_damage(c, u, a, n) + c.amplify_bonus(), c, Unit.DMG_ENERGY)
	var after: float = u.hp - maxf(0.0, damage - u.shield)
	return after <= 0.0 or (u.counts_as_voyager() and n >= a.execute_stacks and after <= u.max_hp * c.abilities.R.execute_threshold)

func resolve(c, a: AbilityData, pos: Vector3) -> void:
	match a.kind:
		"phase_change":
			change_form(c, "condensed" if c.zerus_form == "shroud" else "shroud")
			if c.zerus_form == "condensed":
				reset_ready = false
				c.apply_haste(a.move_speed_pct, 0.0, a.buff_duration, true)
			else:
				c.grant_shield(AbilityRunner.scaled_damage(c, a), a.duration, c)
			Game.emit_fx("cast", c, null, {"ability": a, "key": "R", "form": c.zerus_form, "point": pos})
			Game.emit_fx("passive", c, null, {"effect": "form_" + c.zerus_form})
		"dust_bank":
			make_field(c, a, pos)
		"crystallize":
			for u in targets(c):
				var n := stacks(u)
				if n >= a.shell_min_stacks and Game.flat_dist(c.global_position, u.global_position) <= a.radius:
					shells[u] = {"a": a, "n": n, "at": Game.match_time + a.duration}
					marks.erase(u)
					Game.emit_fx("passive", c, u.global_position, {"effect": "crystallize", "target": u, "n": n, "dur": a.duration})

func unit_died(c, victim, killer) -> void:
	if victim == c:
		pending.clear()
		tether.clear()
		empowered = null
		if seeping:
			seeping = false
			c.dashing = false
			c._dash_arrive = Callable()
			c.targetable = true
	if tether.get("target") == victim:
		tether.clear()
	if victim.counts_as_voyager() and is_instance_valid(killer) and killer.team == c.team and Game.match_time <= assists.get(victim, -1.0):
		var cds: Dictionary = c.cooldowns if c.zerus_form == "condensed" else c.inactive_cooldowns
		var a := condensed_e(c)
		cds.E = maxf(0.0, cds.E - c.cooldown_after_haste(a) * a.refund_on_kill)
		c.cooldowns.R = 0.0
		reset_ready = true
	assists.erase(victim)
	marks.erase(victim)
	shells.erase(victim)

func condensed_e(c) -> AbilityData:
	return c.abilities.E if c.zerus_form == "condensed" else c.inactive_abilities.E

func attack_landed(c, t) -> void:
	if not is_instance_valid(t):
		return
	if t.alive and c.zerus_form == "condensed" and marks.has(t):
		marks[t].fade = Game.match_time + c.data.passive.stack_duration
	if empowered != null and Game.match_time < empower_until and not t.is_ward and not t.is_structure:
		var a := empowered
		empowered = null
		if not t.alive:
			return
		if AbilityRunner.hit(c, t, AbilityRunner.scaled_damage(c, a), a):
			add_mark(c, t, a.residue_gain)

func tick(c, delta: float) -> void:
	var interrupted: bool = c.is_stunned() or c.is_silenced() or c.is_taunted() or c.is_frightened() or c.knocked or c.in_stasis()
	for action in pending.duplicate():
		if interrupted and action.a.kind in ["phase_change", "crystallize"]:
			# Hard crowd control or stasis cancels the Phase Change and Crystallize wind-ups.
			pending.erase(action)
		elif Game.match_time >= action.at:
			pending.erase(action)
			if c.alive:
				resolve(c, action.a, action.pos)
	if not fields.is_empty() or not dwell.is_empty():
		tick_fields(c, delta)
	for u in marks.keys():
		if not is_instance_valid(u) or not u.alive:
			marks.erase(u)
		elif Game.match_time >= marks[u].fade:
			var count := maxi(0, stacks(u) - 1 - floori(Game.match_time - marks[u].fade))
			marks[u].fade += stacks(u) - count
			marks[u].n = count
			if count == 0:
				marks.erase(u)
			Game.emit_fx("passive", c, u.global_position, {"effect": "residue", "target": u, "stacks": count, "decay": true})
	if seeping and not c.dashing:
		seeping = false
		if c.alive and not c.in_stasis():
			c.targetable = true
	if not tether.is_empty():
		var t = tether.target
		var a: AbilityData = tether.a
		if not is_instance_valid(t) or not t.alive or not t.targetable or not c.alive or Game.flat_dist(c.global_position, t.global_position) > a.leash_range:
			tether.clear()
		else:
			while not tether.is_empty() and tether.ticks > 0 and Game.match_time >= tether.next:
				tether.next += 0.5
				tether.ticks -= 1
				if AbilityRunner.hit(c, t, AbilityRunner.scaled_damage(c, a), a):
					add_mark(c, t, a.residue_gain)
					if a.slow_pct > 0.0 and t.alive:
						t.apply_slow(a.slow_pct, 0.5)
						t.mark_cc(c, 0.5, false)
				if not t.alive or tether.ticks == 0:
					tether.clear()
	for u in shells.keys():
		if not shells.has(u):
			continue
		var shell: Dictionary = shells[u]
		if Game.match_time < shell.at:
			continue
		shells.erase(u)
		if not is_instance_valid(u) or not u.alive or not u.targetable or u.in_stasis():
			continue
		var parried: bool = u.can_parry_hit(c)
		if not parried:
			assists[u] = Game.match_time + shell.a.shatter_assist_window
		AbilityRunner.hit(c, u, crystal_damage(c, u, shell.a, shell.n), shell.a)
		# The execute counts as a lethal hit: a target Shimmer just saved (veiled) is
		# left alone, and Shimmer gets its chance to save the target from the execute.
		if not parried and u.alive and u.targetable and u.counts_as_voyager() and shell.n >= shell.a.execute_stacks and u.hp <= u.max_hp * c.abilities.R.execute_threshold \
				and not u._on_lethal(c):
			Game.emit_fx("passive", c, u.global_position, {"effect": "execute", "target": u})
			if u is Champion:
				u.recap.executed = true
			u.die(c)
	for u in assists.keys():
		if not is_instance_valid(u) or Game.match_time > assists[u]:
			assists.erase(u)

func bot_should_crystallize(c) -> bool:
	var a := condensed_e(c)
	var heavy_voyagers := 0
	for t in targets(c):
		if not t.counts_as_voyager():
			continue
		var n := stacks(t)
		if n < a.shell_min_stacks or Game.flat_dist(c.global_position, t.global_position) > a.radius or not Game.can_see(c.team, t):
			continue
		if lethal(c, t, a, n) or n >= int(c.passive_value("count")) or (n >= 5 and t.hp < t.max_hp * 0.5):
			return true
		if n >= 4:
			heavy_voyagers += 1
			if heavy_voyagers >= 2:
				return true
	return false

func bot_cast(c, enemy) -> bool:
	if not is_instance_valid(enemy) or not Game.can_see(c.team, enemy):
		return false
	var d := Game.flat_dist(c.global_position, enemy.global_position)
	if c.zerus_form == "shroud":
		if enemy.counts_as_voyager() and c.ranks.E > 0 and c.inactive_cooldowns.E <= 0 and c.mana >= condensed_e(c).mana_cost and bot_should_crystallize(c) and c.cast("R", enemy.global_position):
			return true
		for f in fields:
			if Game.flat_dist(c.global_position, f.pos) <= c.abilities.E.radius:
				for t in targets(c):
					if t.counts_as_voyager() and Game.can_see(c.team, t) and Game.flat_dist(f.pos, t.global_position) <= f.a.radius and c.cast("E", t.global_position):
						return true
		if enemy is Minion and c.mana < c.max_mana * 0.5:
			for t in targets(c):
				if t.counts_as_voyager() and Game.can_see(c.team, t) and Game.flat_dist(c.global_position, t.global_position) <= 12.0:
					return false
		for key in ["Q", "W"]:
			if d <= c.abilities[key].cast_range and c.cast(key, enemy.global_position):
				return true
	else:
		if c.ranks.E > 0 and c.cooldowns.E <= 0 and bot_should_crystallize(c) and c.cast("E", c.global_position):
			return true
		var most = null
		for t in targets(c):
			var dist := Game.flat_dist(c.global_position, t.global_position)
			if not Game.can_see(c.team, t):
				continue
			if dist <= c.abilities.Q.cast_range and (most == null or stacks(t) > stacks(most)):
				most = t
		if enemy.counts_as_voyager() and d <= c.abilities.Q.cast_range and (reset_ready or (c.cooldowns.Q > 0 and c.cooldowns.W > 0 and c.cooldowns.E > 0)) and c.cast("R", c.global_position):
			return true
		if enemy.counts_as_voyager() and d <= c.abilities.Q.cast_range:
			most = enemy
		if most != null and c.cast("Q", most.global_position):
			return true
	return false

static func _field_seen(team: int, center: Vector3, radius: float, point_seen: Callable) -> bool:
	if point_seen.call(team, center):
		return true
	for i in 12:
		var offset := Vector2.RIGHT.rotated(TAU * i / 12.0) * radius
		if point_seen.call(team, center + Vector3(offset.x, 0.0, offset.y)):
			return true
	return false


## Snapshot data is per viewer. The execute indicator belongs to the owner.
func snapshot(c, team: int, viewer, id_of: Callable, point_seen: Callable) -> Dictionary:
	var state := {"marks": {}, "fields": [], "shells": {}, "wick": 0}
	var caster_seen: bool = team < 0 or Game.can_see(team, c)
	if caster_seen:
		state.form = c.zerus_form
	var a := condensed_e(c)
	for u in marks.keys():
		if is_instance_valid(u) and (team < 0 or Game.can_see(team, u)):
			state.marks[id_of.call(u)] = [stacks(u), viewer == c and lethal(c, u, a, stacks(u))]
	for f in fields:
		if team < 0 or team == c.team or _field_seen(team, f.pos, f.a.radius, point_seen):
			state.fields.append([f.a.key, f.pos, f.a.radius, f.end])
	for u in shells.keys():
		if is_instance_valid(u) and (team < 0 or Game.can_see(team, u)):
			state.shells[id_of.call(u)] = [shells[u].n, shells[u].at]
	if caster_seen and not tether.is_empty() and is_instance_valid(tether.target) and (team < 0 or Game.can_see(team, tether.target)):
		state.wick = id_of.call(tether.target)
	return state

func apply_snapshot(c, state: Dictionary, units: Dictionary) -> void:
	if state.has("form"):
		change_form(c, state.form)
	marks.clear()
	lethal_marks.clear()
	for id in state.marks:
		var t = units.get(id)
		if is_instance_valid(t):
			marks[t] = {"n": state.marks[id][0], "fade": INF}
			lethal_marks[t] = state.marks[id][1]
	fields.clear()
	for f in state.fields:
		var made := [f[0], c.ranks[f[0]], f[2]]
		if not _field_abilities.has(made):
			_field_abilities[made] = c.base_abilities[f[0]].at_rank(c.ranks[f[0]])
			_field_abilities[made].radius = f[2]
		var a: AbilityData = _field_abilities[made]
		fields.append({"a": a, "pos": f[1], "end": f[3]})
	tether.clear()
	var target = units.get(state.wick)
	if is_instance_valid(target):
		tether = {"a": c.base_abilities.Q.form_variant, "target": target}
	shells.clear()
	for id in state.shells:
		var t = units.get(id)
		if is_instance_valid(t):
			shells[t] = {"n": state.shells[id][0], "at": state.shells[id][1]}

func present(c) -> void:
	var team := Game.viewer_team()
	var visible_marks := {}
	var shown := marks.keys()
	for u in shells.keys():
		if is_instance_valid(u) and not marks.has(u):
			shown.append(u)
	for u in shown:
		if not is_instance_valid(u):
			continue
		if not u.alive or not Game.can_see(team, u):
			ZerusFx.clear_residue(u, ZerusFx.residue_slot(u, c))
			continue
		# Marks already reflect simulation decay or the viewer's latest snapshot.
		var slot := ZerusFx.residue_slot(u, c)
		ZerusFx.pin_residue(u, stacks(u), slot)
		visible_marks[u] = true
		var label: Label3D = _labels.get(u)
		if not is_instance_valid(label):
			label = Label3D.new()
			label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			label.pixel_size = 0.009
			label.font_size = 22
			label.position.y = u.bar_height_offset + (0.45 if slot.is_empty() else 0.8)
			u.add_child(label)
			_labels[u] = label
		var can_execute: bool = lethal_marks.get(u, false) if c.puppet else (c == Game.player and lethal(c, u, condensed_e(c), stacks(u)))
		if c == Game.player:
			ZerusFx.show_lethal(u, can_execute)
		label.text = str(stacks(u))
		if shells.has(u):
			label.text = "Crystallize ×%d" % shells[u].n
	for u in _labels.keys():
		if not visible_marks.has(u):
			ZerusFx.clear_residue(u, ZerusFx.residue_slot(u, c))
			if c == Game.player and is_instance_valid(u):
				ZerusFx.show_lethal(u, false)
			if is_instance_valid(_labels[u]):
				_labels[u].queue_free()
			_labels.erase(u)
	var active := {}
	for f in fields:
		if team >= 0 and team != c.team and Game.vision is Vision and not _field_seen(team, f.pos, f.a.radius, func(t, p): return Game.vision.point_seen(t, Vector2(p.x, p.z))):
			continue
		var id := Vector3(f.pos.x, f.end, f.pos.z)
		active[id] = true
		# A jump in a replay clears the map, rings included.
		if not is_instance_valid(_rings.get(id)):
			var ring := ZerusFx.DustField.new()
			ring.name = "ZerusField"
			Game.world.add_child(ring)
			ring.global_position = f.pos
			ring.build(c, f.a, f.end)
			_rings[id] = ring
	for id in _rings.keys():
		if not active.has(id):
			if is_instance_valid(_rings[id]):
				_rings[id].queue_free()
			_rings.erase(id)

	var target = tether.get("target")
	if not is_instance_valid(target) or not c.alive or not target.alive:
		target = null
	elif team >= 0 and (not Game.can_see(team, c) or not Game.can_see(team, target)):
		target = null
	if is_instance_valid(_tether_line) and _tether_line.target != target:
		_tether_line.queue_free()
		_tether_line = null
	if is_instance_valid(target) and not is_instance_valid(_tether_line):
		_tether_line = ZerusFx.wick(c, target)


func clear_labels() -> void:
	if is_instance_valid(_tether_line):
		_tether_line.queue_free()
		_tether_line = null
	for label in _labels.values():
		if is_instance_valid(label):
			label.queue_free()
	_labels.clear()
	for ring in _rings.values():
		if is_instance_valid(ring):
			ring.queue_free()
	_rings.clear()
