extends Node
## Headless test for Bivouac's effects (visuals/bivouac_fx.gd). Run from the
## project folder:
##   godot --headless --path . res://tests/bivouac_fx_smoke.tscn
## Drives the effects through AbilityFx's hooks on a running match (any
## Voyager stands in for Bivouac, so it runs before the kit lands):
## recipes in Bivouac's hue, Burst Seal's foam line and crust, Patch's panel
## and cracking hex shell, Bounce's landing marker and shockwave, Inflate's
## dome (health bar, tears at 66% and 33%, adopted by the kit's dome entity,
## pop on break, quiet deflate on expiry, red rim for the enemy side) and the
## passive's seam glow (ripples on hits, hiss when it turns off).
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	_run()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _hue_gap(a: Color, b: Color) -> float:
	var d := absf(a.ok_hsl_h - b.ok_hsl_h) * 360.0
	return minf(d, 360.0 - d)


func _find(parent: Node, n: String) -> Node:
	return parent.find_child(n, true, false)


func _domes() -> Array:
	return get_tree().get_nodes_in_group("bivouac_dome_fx").filter(func(d): return is_instance_valid(d) and not d.is_queued_for_deletion())


func _run() -> void:
	_test_recipes()
	AbilityFx.force = true
	Game.picked_champion = load("res://data/bivouac.tres")
	Game.picked_team_size = 2
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	for n in get_tree().current_scene.get_children():
		if n is BotAI:
			n.process_mode = Node.PROCESS_MODE_DISABLED
	var p = Game.player
	var ally = null
	var enemy = null
	for u in Game.units:
		if u.is_champion and u != p:
			if u.team == p.team and ally == null:
				ally = u
			elif u.team != p.team and enemy == null:
				enemy = u
	for u in [p, ally, enemy]:
		u.move_target = null
		u.attack_target = null
	p.global_position = Vector3(-6, p.global_position.y, 0)
	ally.global_position = Vector3(-6, ally.global_position.y, 3)
	enemy.global_position = Vector3(-2, enemy.global_position.y, 0)
	await _frames(2)
	await _test_q(p, enemy)
	await _test_w(p, ally)
	await _test_e(p)
	await _test_r(p)
	await _test_passive(p)
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _test_recipes() -> void:
	print("\n== Recipes")
	var keys := ["bivouac:Q", "bivouac:W", "bivouac:E", "bivouac:R", "passive:bivouac",
		"passive:bivouac/ripple", "passive:bivouac/off"]
	var missing := keys.filter(func(k): return not FxCatalog.RECIPES.has(k))
	_check(missing.is_empty(), "Bivouac has every recipe %s" % [missing])
	_check(AbilityFx.MOTIFS.has("foam"), "the foam motif exists")
	var off := []
	for tint in [Color("fff5d7"), Color("ffe7a0")]:
		for k in keys:
			var c: Color = FxCatalog.recipe(k).color
			if _hue_gap(tint, c) > 40.0:
				off.append("%s %.0f deg" % [k, _hue_gap(tint, c)])
	_check(off.is_empty(), "every Bivouac spell color sits within 40 deg of the card tint %s" % [off])


func _test_q(p, enemy) -> void:
	print("\n== Q Burst Seal")
	AbilityFx.cast({"unit": p, "st": "bivouac:Q", "ak": "line", "px": enemy.global_position.x, "pz": enemy.global_position.z})
	await _frames(2)
	_check(_find(Game.world, "BurstSeal") == null, "foam waits for the cast wind-up")
	await _wait(0.26)
	var stream = _find(Game.world, "BurstSeal")
	_check(stream != null, "the foam stream sprays")
	if stream != null:
		var fwd: Vector3 = stream.global_transform.basis.z
		_check(fwd.dot(Vector3.RIGHT) > 0.95, "it sprays toward the aim (%s)" % fwd)
		var blobs := stream.get_children().filter(func(c): return c is MeshInstance3D and c.mesh is SphereMesh)
		_check(blobs.size() >= 8, "foam blobs lie along the 6 m line (%d)" % blobs.size())
	AbilityFx.impact({"unit": enemy, "st": "bivouac:Q", "ak": "line", "src": p})
	await _frames(2)
	_check(enemy.get_node_or_null("FoamCrust") != null, "foam crusts on the slowed enemy")
	await _wait(1.8)
	_check(enemy.get_node_or_null("FoamCrust") == null, "the crust melts away with the slow")


func _test_w(p, ally) -> void:
	print("\n== W Patch")
	ally.shield = 200.0
	AbilityFx.buff({"unit": ally, "st": "bivouac:W", "e": "shielded", "src": p, "dur": 2.5})
	await _frames(2)
	_check(_find(Game.world, "PatchPanel") != null, "a hex panel flies to the ally")
	await _wait(0.45)
	var shell = ally.get_node_or_null("PatchShell")
	_check(shell != null, "a hex shell snaps on round the ally")
	if shell == null:
		return
	ally.shield = 90.0
	await _frames(2)
	_check(shell.cracks >= 2, "the shell cracks as the shield drains (%d cracks)" % shell.cracks)
	ally.shield = 0.0
	await _frames(3)
	_check(not is_instance_valid(shell) or shell.is_queued_for_deletion(), "the shell shatters when the shield is gone")


func _test_e(p) -> void:
	print("\n== E Bounce")
	AbilityFx.viewer_team = 1 - p.team
	AbilityFx.cast({"unit": p, "st": "bivouac:E", "ak": "dash", "px": p.global_position.x + 9.0, "pz": p.global_position.z, "rng": 5.0})
	await _frames(2)
	var m = _find(Game.world, "BounceMarker")
	_check(m != null, "a landing marker shows")
	if m != null:
		var at: Vector3 = m.global_position
		_check(absf(at.x - (p.global_position.x + 5.0)) < 0.1, "it sits at the 5 m landing spot (%.1f m out)" % (at.x - p.global_position.x))
		var mat = null
		for c in m.get_children():
			if c is MeshInstance3D and c.material_override is ShaderMaterial and c.mesh is PlaneMesh and c.material_override.get_shader_parameter("pattern") != null:
				mat = c.material_override
				break
		_check(mat != null and float(mat.get_shader_parameter("hostile")) == 1.0, "enemies see it with the hostile team band")
		var e = p.abilities.get("E")
		var want: float = e.radius if e != null and e.radius > 0.0 else 2.0
		_check(absf(m.get_child(0).scale.x - want) < 0.01, "it is as wide as Bounce's landing (%.1f m)" % m.get_child(0).scale.x)
	await _wait(0.55)
	_check(_find(Game.world, "BounceLand") == null, "the effect alone throws no shockwave: only a real landing does")
	AbilityFx.viewer_team = -1
	await _wait(1.0)
	await _test_e_land(p)
	await _test_e_interrupted(p)


## Ground-level effect roots (BounceLand, or a generic area_land() ring and
## flash) within 1 m of `at`; units, the hop's marker and the air it leaves
## behind are left out.
func _land_roots(at: Vector3) -> Array:
	var out := []
	for n in Game.world.get_children():
		if not n is Node3D or n.is_queued_for_deletion() or n.get_script() != null:
			continue
		if str(n.name).contains("BounceMarker") or str(n.name).contains("TrailPuffs") or absf(n.global_position.y) > 0.05:
			continue
		if Game.flat_dist(n.global_position, at) < 1.0:
			out.append(n)
	return out


func _cast_e(p, at: Vector3) -> void:
	var a = p.abilities.E
	AbilityFx.cast({"unit": p, "st": "bivouac:E", "ak": "dash", "px": at.x, "pz": at.z,
		"rng": a.cast_range, "dur": a.leap_seconds})
	AbilityRunner.execute(p, a, at)


func _test_e_land(p) -> void:
	print("\n== E Bounce lands (N42)")
	p.global_position = Vector3(-6, p.global_position.y, -6)
	await _frames(2)
	var dest := Vector3(-1, 0.0, -6)
	_cast_e(p, dest)
	await _wait(0.75)
	var roots := _land_roots(dest)
	var shocks := roots.filter(func(n): return str(n.name).contains("BounceLand"))
	_check(shocks.size() == 1, "a real landing throws exactly one shockwave (%d)" % shocks.size())
	_check(roots.size() == shocks.size(), "no generic area ring or ground flash on top of it (%d extra)" % (roots.size() - shocks.size()))


func _test_e_interrupted(p) -> void:
	print("\n== E Bounce interrupted (N42)")
	await _wait(1.0)
	p.global_position = Vector3(-6, p.global_position.y, 6)
	await _frames(2)
	var dest := Vector3(-1, 0.0, 6)
	_cast_e(p, dest)
	await _wait(0.1)
	p.knock_to(p.global_position + Vector3(0, 0, 2), 12.0)
	await _wait(0.75)
	_check(_land_roots(dest).is_empty(), "a hop knocked out of the air throws no landing shockwave")


func _test_r(p) -> void:
	print("\n== R Inflate")
	for d in _domes():
		d.queue_free()
	await _frames(1)
	AbilityRunner.execute(p, p.abilities.R, p.global_position)
	await _frames(2)
	_check(_domes().is_empty(), "the dome waits for the ripcord delay")
	await _wait(0.4)
	var domes := _domes()
	_check(domes.size() == 1, "the canvas dome inflates (%d)" % domes.size())
	if domes.is_empty():
		return
	var dome: BivouacFx.DomeFx = domes[0]
	_check(dome.get_node_or_null("HealthBar") != null, "a health bar floats over the dome")
	_check(dome.find_child("Ribs", true, false) != null, "orange tape ribs run over the canvas")
	var ent: ShelterDome = ShelterDome.active[0]
	ent.set_process(false)
	ent.max_hp = 1000.0
	_check(dome.entity == ent and _domes().size() == 1, "the real shelter owns exactly one canvas dome")
	ent.hp = 600.0
	await _frames(2)
	_check(dome.tears == 1, "the canvas tears at 66%% (%d tears)" % dome.tears)
	ent.hp = 300.0
	await _frames(2)
	_check(dome.tears == 2, "and again at 33%% (%d tears)" % dome.tears)
	_check(absf(dome.frac - 0.3) < 0.01, "the bar follows the dome's health (%.2f)" % dome.frac)
	await _wait(5.5)
	_check(is_instance_valid(dome) and not dome.finished, "a bound dome stands as long as its entity")
	ent.hp = 0.0
	ent.die(p)
	await _frames(2)
	_check((not is_instance_valid(dome) or dome.popped) and _find(Game.world, "DomePop") != null, "breaking it pops it into strips with a white ring")
	# Natural expiry: a quiet deflate, no pop.
	var d2 := BivouacFx.dome_at(p.global_position, p.team, 5.0, 0.4)
	await _wait(0.6)
	_check(d2 != null and is_instance_valid(d2) and d2.finished and not d2.popped, "on expiry it deflates quietly")
	await _wait(1.0)
	_check(not is_instance_valid(d2), "the deflated dome folds away")
	# The enemy side sees a red rim.
	AbilityFx.viewer_team = 1 - p.team
	var d3 := BivouacFx.dome_at(p.global_position, p.team, 5.0, 0.2)
	var rim := d3.get_node("Rim") as MeshInstance3D
	var col: Color = rim.material_override.albedo_color
	_check(col.r > 0.9 and col.g < 0.4, "the enemy side sees a red rim (%s)" % col)
	AbilityFx.viewer_team = -1
	var d4 := BivouacFx.dome_at(p.global_position, p.team, 5.0, 0.2)
	col = (d4.get_node("Rim") as MeshInstance3D).material_override.albedo_color
	_check(col.g > 0.8, "allies see a cream rim (%s)" % col)
	await _wait(1.5)


func _test_passive(p) -> void:
	print("\n== Passive Pressurized")
	p.hp = p.max_hp
	var sg = p.find_child("SeamGlow", true, false)
	if sg == null:
		sg = AbilityFx.passive_idle(p, "passive:bivouac").get_node_or_null("SeamGlow")
	_check(sg != null, "the seam glow is on the suit")
	if sg == null:
		return
	await _frames(2)
	_check(sg.on and sg.visible, "it glows while Pressurized holds")
	p.hp = p.max_hp * 0.9
	await _frames(2)
	_check(p.get_node_or_null("SeamRipple") != null, "a hit leaves a hex ripple")
	p.hp = p.max_hp * 0.5
	await _frames(2)
	_check(not sg.on and p.find_child("SeamHiss", true, false) != null, "below 70% it turns off with a hiss")
	await _wait(0.5)
	_check(not sg.visible, "the seams go dark")
	p.hp = p.max_hp
	await _frames(3)
	_check(sg.on, "healed above 70% it comes back")
