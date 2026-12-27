extends Node3D
## Run headless with res://tests/sweep22_effects_a_smoke.tscn.
var failures := 0


func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1


func champ(id: String, team := 0) -> Champion:
	var c := Champion.new()
	c.apply_data(load("res://data/%s.tres" % id), team)
	add_child(c)
	c.set_process(false)
	return c


## Send the effective ability to a puppet with only the base data.
func remote(id: String, key: String, mods: Dictionary, kind := "cast") -> Dictionary:
	var src := champ(id)
	var puppet := champ(id)
	puppet.puppet = true
	var a: AbilityData = src.abilities[key].duplicate()
	for field in mods:
		a.set(field, a.get(field) + mods[field])
	var info := {"ability": a, "key": key, "point": Vector3.RIGHT * 3.0}
	if kind == "buffed":
		info["source"] = src
	var ev := FxDirector.describe(kind, src, Vector3.ZERO, info)
	var msg := FxDirector.encode(ev, func(u): return 1 if u != null else -1)
	return FxDirector.decode(msg, func(n): return puppet if n == 1 else null)


func _ready() -> void:
	Game.reset()
	Game.presentation = false
	Game.world = self
	AbilityFx.force = true
	_charged()
	_marks()
	_trail()
	await _shields()
	await _casts()
	print("sweep22_effects_a_smoke: %d failure(s)" % failures)
	get_tree().quit(1 if failures else 0)


func _casts() -> void:
	var drop := remote("drogue", "R", {"flight_time": -0.25})
	AbilityFx.cast(drop)
	var pod = get_child(-1)
	check(pod.get("wait") == 1.0, "V14 Hard Burn lands in one second")

	var bloom := remote("bloom", "R", {"ally_radius": 4.0})
	var ring := Node3D.new()
	add_child(ring)
	FxKit.of(bloom.st).acted(bloom, bloom.unit, ring, FxCatalog.recipe(bloom.st))
	var hoop = ring.get_node("Strands")
	# Compare with the same hoop built at the healing radius, including its culling margin.
	var ref := StrandFx.up(self, StrandFx.hoop(), StrandFx.tint(Color.WHITE),
		[[Transform3D(Basis.from_scale(Vector3(12, 1, 12)), Vector3(0, 0.25, 0)), 0.0, 0.3]], 0.7)
	check(is_equal_approx(hoop.custom_aabb.size.x, ref.custom_aabb.size.x), "V15 Overgrowth reaches 12 m")

	var overwatch := remote("payload", "W", {"duration": 1.0}, "buffed")
	AbilityFx.buff(overwatch)
	var spotter = overwatch.unit.get_child(-1).get_child(-1)
	check(spotter.get("life") == 5.0, "V16 Long Overwatch spotter lasts five seconds")

	var provoke := remote("parsec", "W", {"self_damage_cut_duration": 1.0})
	AbilityFx.cast(provoke)
	var plates = provoke.unit.get_node_or_null("FxOn")
	var base := remote("parsec", "W", {})
	check(base.dur == 3.0 and provoke.dur == 4.0, "V20 Provoke sends its actual protection time")

	AbilityFx.cast(remote("lumen", "R", {}))
	var waves = get_child(-1).get_node("Waves")
	check(is_equal_approx(waves.custom_aabb.end.x - 0.3, 12.0) and waves.multimesh.instance_count == 2,
		"V47 both Mass Reboot waves reach the heal radius")

	AbilityFx.cast(remote("truss", "W", {"wall_length": 2.0}))
	var posts = get_child(-1).get_node("Strands")
	check(posts.multimesh.instance_count == 8, "V48 Long Wall blueprint spans seven metres")
	await get_tree().create_timer(3.6).timeout
	check(is_instance_valid(plates), "V20 Bracing still has plates after 3.6 seconds")
	await get_tree().create_timer(0.9).timeout
	check(is_instance_valid(spotter), "V16 spotter parent survives past four seconds")


func _shields() -> void:
	var ward := champ("crucible")
	ward.shield = 60.0
	AbilityFx.buff({"unit": ward, "src": ward, "e": "buffed", "st": "crucible:W", "dur": 3.0})
	var armor = ward.find_child("Rise", true, false)
	check(is_instance_valid(armor), "V18 Forge Ward raises plates")
	var hold := remote("ballast", "W", {"duration": 1.0})
	AbilityFx.cast(hold)
	var hull = hold.unit.find_child("Rise", true, false)
	await get_tree().create_timer(0.1).timeout
	ward.shield = 0.0
	hold.unit.shield = 250.0
	await get_tree().create_timer(0.55).timeout
	check(not is_instance_valid(armor), "V18 Forge Ward stops on shield loss")
	await get_tree().create_timer(3.0).timeout
	check(is_instance_valid(hull), "V19 Reinforced Hold survives late shield sync and lasts past 3.5 s")
	hold.unit.shield = 0.0
	await get_tree().process_frame
	await get_tree().process_frame
	check(not is_instance_valid(hull), "V19 plates stop when the shield breaks")


func _trail() -> void:
	var c := champ("cinder")
	var t := TrailZone.lay(c, Vector3.ZERO, Vector3.RIGHT * 5.0, 3.0, 1.6, 0.0, 19.0, "burn", "passive:cinder")
	t.visual_only = true
	t._process(2.75)
	var rail = t._edges.get_child(0)
	check(t.covers(Vector3.RIGHT * 0.2) and rail.global_basis.z.length() * rail.mesh.size.z >= 5.0
		and is_equal_approx(absf(rail.global_position.z), 0.8), "V25 rails cover the final damaging tick")
	t.queue_free()


func _marks() -> void:
	var src := champ("coil")
	var victim := champ("bloom", 1)
	Game.match_time = 20.0
	src.inventory.slots[0] = load("res://data/items/fracture_emitter.tres")
	src.inventory.passives_b._fault_hits[victim.get_instance_id()] = [16.25, 19.5]
	var rows := MarkFx.rows(victim)
	check(rows.size() == 1 and rows[0][1] == 2 and is_equal_approx(rows[0][3], 0.25), "V26 blink before first hit expires")
	Game.match_time += 0.3
	rows = MarkFx.rows(victim)
	check(rows.size() == 1 and rows[0][1] == 1 and is_equal_approx(rows[0][3], 3.2), "V26 remaining hit gets its own expiry")

	src.inventory.slots[0] = load("res://data/items/hullbreaker_lance.tres")
	ItemPassivesA.split_plating(src.inventory, victim, 100.0, true)
	src.inventory.slots[0] = null
	rows = MarkFx.rows(victim)
	check(rows.size() == 1 and rows[0][0] == "split" and rows[0][1] == 1, "V44 split plates survive a sale")
	Game.match_time += 4.1
	check(MarkFx.rows(victim).is_empty(), "V44 plates go when Kinetic Resist returns")


func _charged() -> void:
	var c := champ("accretor")
	c.passive_stacks = 5
	check(not StatusFx.active(c).has("charged"), "V45 debris is not a charged attack")
	c.passive_stacks = 6
	check(not StatusFx.active(c).has("charged"), "V45 full debris is still not a charged attack")
	var coil := champ("coil")
	coil.passive_stacks = coil.data.passive.count
	check(StatusFx.active(coil).has("charged"), "V45 full Polarity still charges")
	coil.passive_stacks = 0
	coil.charged_until = Game.match_time + 1.0
	check(StatusFx.active(coil).has("charged"), "V45 online charge event still works")
