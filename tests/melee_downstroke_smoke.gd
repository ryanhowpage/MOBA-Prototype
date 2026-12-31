extends Node3D
## Sample the actual weapon pivots at 60 Hz, including models with skin poses.
const DT := 1.0 / 60.0
var failures := 0


func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1


func tip(m: ChampionModel) -> Vector3:
	match m.voyager_id:
		"hawser": return m.get("_grapnel").global_position
		"meridian": return m.get("_lamp").global_position
		"rivet": return m.get("_driver").global_transform * Vector3(0, -0.63, 0)
		"keel": return m.get("_anchor").global_transform * Vector3(0, -0.9, 0)
	return m.hand_r.global_position


func swing(id: String, skin: String) -> void:
	var d: ChampionData = load("res://data/" + id + ".tres")
	var m := ChampionModel.create(d, Color.CYAN, skin)
	add_child(m)
	var frames := ceili(d.windup_fraction / d.attack_speed / DT)
	var peak := 0.0
	var previous := Vector3.ZERO
	var drawn := Vector3.ZERO
	var travel := 0.0
	for i in range(-frames, 10):
		if i == 0:
			m.on_attack()
		m.update_state(DT, 0, 0, i < 0, false)
		var point := tip(m)
		if i == -8:
			drawn = point
		if i == -1:
			travel = point.distance_to(drawn)
		if i > -8:
			peak = maxf(peak, point.distance_to(previous))
		previous = point
	check(m.skin_id == skin and travel > 0.5 and peak <= 1.2,
			"%s %s moved %.2f m before contact, peak %.2f m/frame" % [id, skin, travel, peak])
	m.free()


func champion_clock(puppet: bool) -> void:
	var c := Champion.new()
	c.apply_data(load("res://data/hawser.tres"), Game.TEAM_BLUE)
	c.puppet = puppet
	add_child(c)
	c.model = ChampionModel.create(c.data, Color.CYAN)
	c.add_child(c.model)
	c.attack_speed = c.windup_fraction / 0.3
	for i in 19:
		c._windup_left = 0.1 if puppet else 0.3 - i * DT
		c._update_model(DT)
		if i == 7:
			check(c.model._swing_weight == 0.0, "puppet=%s uses the full wind-up" % puppet)
		if i == 10:
			c.attack_speed *= 0.5
		if i == 15:
			check(is_equal_approx(c.model._swing_weight, 0.5), "puppet=%s keeps initial period through haste change" % puppet)
	check(tip(c.model).z > 2.0, "puppet=%s reaches contact on schedule" % puppet)
	c.free()


const ALTERNATING := ["bivouac", "cinder", "coil", "corvid", "stowaway", "summit", "zerus"]


func variant(m: ChampionModel) -> bool:
	return m.call("_strike_variant")


func event_order(m: ChampionModel, frames: int) -> void:
	var last := variant(m)
	var ok := true
	for timing in ["cancel", "early", "late", "instant"]:
		if timing != "instant":
			for i in (frames - 2 if timing == "early" else frames + 3):
				m.update_state(DT, 0, 0, true, false)
			ok = ok and variant(m) != last
		if timing == "late":
			m.update_state(DT, 0, 0, false, false)
			ok = ok and variant(m) != last
		if timing != "cancel":
			m.on_attack()
			last = not last
		for i in 30:
			m.update_state(DT, 0, 0, timing == "early" and i < 4, false)
			if timing != "cancel" or i >= 12:
				ok = ok and variant(m) == last
	check(ok, m.voyager_id + " cancel, early, late and unannounced releases")


func two_swings(d: ChampionData, id: String, skin: String) -> void:
	var m := ChampionModel.create(d, Color.CYAN, skin)
	add_child(m)
	if id == "zerus":
		m.call("_set_target", 1.0)
	for i in 30:
		m.update_state(DT, 0, 0, false, false)
	var label := skin if skin != "" else id
	if m.sculpted == null or m.skin_id != skin or m.melee_windup <= 0.0:
		check(false, label + " missing melee body or timing")
		m.free()
		return
	var frames := ceili(m.melee_windup / DT)
	var alternating := id in ALTERNATING
	var previous := {}
	var peak := 0.0
	var ok := true
	var first := false
	for attack in 2:
		var side := false
		for i in range(-frames, 40):
			if i == 0:
				m.on_attack()
			m.update_state(DT, 0, 0, i < 0, false)
			if alternating:
				if i == -1:
					side = variant(m)
					if attack == 0:
						first = side
					else:
						ok = ok and side != first
				elif i >= 0:
					ok = ok and variant(m) == side
			for n in m.sculpted.drivers:
				if not is_instance_valid(n):
					continue
				var pos := n.global_position
				ok = ok and pos.is_finite()
				if i >= -8 and previous.has(n) and n.global_transform.basis.get_scale().length() >= 0.1:
					peak = maxf(peak, pos.distance_to(previous[n]))
				previous[n] = pos
	check(ok and peak <= 1.2, "%s two swings, peak %.3f m/frame" % [label, peak])
	if alternating and skin == "":
		event_order(m, frames)
	# Detach the mesh before its per-surface overrides are freed.
	m.sculpted.body.mesh = null
	m.free()


func roster() -> void:
	for id in ["kite", "strafe", "beepis", "zerus"]:
		var ranged := ChampionModel.create(load("res://data/" + id + ".tres"), Color.CYAN)
		add_child(ranged)
		for i in 25:
			ranged.update_state(DT, 0, 0, true, false)
		check(ranged.melee_windup == 0.0 and not ranged._preview_hit, id + " ranged wind-up")
		ranged.free()
	for file in DirAccess.get_files_at("res://data"):
		if not file.ends_with(".tres"):
			continue
		var d = load("res://data/" + file)
		var id := file.get_basename()
		if not d is ChampionData or (d.attack_style() != "Melee" and id != "zerus"):
			continue
		two_swings(d, id, "")
		for skin in VoyagerSkins.catalog():
			if VoyagerSkins.catalog()[skin].voyager == id:
				two_swings(d, id, skin)


func _ready() -> void:
	Game.reset()
	Game.presentation = false
	Game.world = self
	champion_clock(false)
	champion_clock(true)
	VoyagerSkins.show_unfinished()
	for skin in ["hawser_spider_rig", "meridian_star_atlas", "rivet_thunderhead", "keel_ghost_fleet", "umbra_the_count"]:
		var id: String = skin.get_slice("_", 0)
		swing(id, "")
		swing(id, skin)
	var m := ChampionModel.create(load("res://data/hawser.tres"), Color.CYAN)
	add_child(m)
	for i in 8:
		m.update_state(DT, 0, 0, true, false)
	for i in 15:
		m.update_state(DT, 0, 0, false, false)
	check(m.attack_kick == 0.0 and m.windup_blend == 0.0 and tip(m).z < 1.5, "cancel returns without hitting")
	for i in 14:
		m.update_state(DT, 0, 0, true, false)
	var stopped := tip(m)
	m.update_state(DT, 0, 0, false, false)
	check(stopped.distance_to(tip(m)) < 0.6, "cancel during stroke eases away from the displayed pose")
	for i in 15:
		m.update_state(DT, 0, 0, false, false)
	check(m.attack_kick == 0.0 and tip(m).z < 1.5, "interrupted stroke settles")
	for i in 20:
		m.update_state(DT, 0, 0, true, false)
	var contact := tip(m)
	for i in 4:
		m.update_state(DT, 0, 0, true, false)
	check(contact.z > 2.0 and contact.distance_to(tip(m)) < 0.1, "late event holds contact")
	m.on_attack()
	for i in 24:
		m.update_state(DT, 0, 0, true, false)
	check(m.attack_kick == 0.0 and tip(m).z < 1.5, "stale winding flag cannot replay a hit")
	m.update_state(DT, 0, 0, false, false)
	for i in 20:
		m.update_state(DT, 0, 0, true, false)
	contact = tip(m)
	m.update_state(DT, 0, 0, false, false)
	check(contact.distance_to(tip(m)) < 0.1, "flag clears just before event without retracting")
	m.on_attack()
	for i in 24:
		m.update_state(DT, 0, 0, false, false)
	for i in 14:
		m.update_state(DT, 0, 0, true, false)
	var midway := tip(m)
	m.on_attack()
	m.update_state(DT, 0, 0, true, false)
	check(midway.distance_to(tip(m)) <= 1.2, "early event continues the same stroke")
	for i in 24:
		m.update_state(DT, 0, 0, false, false)
	m.melee_windup = 0.08
	for i in 5:
		m.update_state(DT, 0, 0, true, false)
	check(m._swing_weight > 0.0 and m._swing_weight < 1.0, "short wind-up reserves time to draw")
	m.on_attack()
	m.update_state(DT, 0, 0, false, false)
	check(tip(m).z > 2.0, "short wind-up reaches contact")
	m.free()
	roster()
	print("RESULT failures ", failures)
	get_tree().quit(int(failures > 0))
