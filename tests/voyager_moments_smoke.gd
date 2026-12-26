extends Node
## Headless test for each Voyager's own recall and death (visuals/
## voyager_moments.gd). Run from the project folder:
##   godot --headless --path . res://tests/voyager_moments_smoke.tscn
## 1. Every Voyager has a style row naming a known channel, departure and
##    death, and no two Voyagers share both a channel and a death.
## 2. Every channel, departure and death form is used by some Voyager.
## 3. Every Voyager's channel builds in a match, shows, grows as the recall
##    charges and hides when it stops.
## 4. Every departure and every death form plays (its effect root fills with
##    particles or meshes) and cleans itself up afterward, and the death's
##    second beat lands when the body vanishes.
## 5. The style comes from the Voyager's data alone, so a server unit and an
##    online puppet of the same Voyager pick the same one.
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


func _run() -> void:
	AbilityFx.force = true
	_test_table()
	Game.picked_champion = load("res://data/flashpoint.tres")
	Game.picked_team_size = 1
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	for n in get_tree().current_scene.get_children():
		if n is BotAI:
			n.process_mode = Node.PROCESS_MODE_DISABLED
	await _wait(0.4)
	await _test_channels()
	await _test_departs()
	await _test_deaths()
	_test_online()
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _ids() -> Array:
	var out := []
	for d in ChampionSelect.find_champions():
		out.append(d.resource_path.get_file().get_basename())
	return out


func _test_table() -> void:
	print("\n== Styles")
	var ids := _ids()
	var missing := []
	var bad := []
	var pairs := {}
	var clash := []
	var used := {"chan": {}, "out": {}, "death": {}}
	for id in ids:
		if not VoyagerMoments.STYLES.has(id):
			missing.append(id)
			continue
		var st := VoyagerMoments.style(id)
		if not st.chan in VoyagerMoments.CHANNELS or not st.out in VoyagerMoments.DEPARTS or not st.death in VoyagerMoments.DEATHS:
			bad.append(id)
		var key := "%s/%s" % [st.chan, st.death]
		if pairs.has(key):
			clash.append("%s = %s (%s)" % [id, pairs[key], key])
		pairs[key] = id
		for k in used:
			used[k][st[k]] = true
	_check(ids.size() >= 70 and missing.is_empty(), "every Voyager (%d) has its own style row (missing %s)" % [ids.size(), missing])
	_check(bad.is_empty(), "every row names a known channel, departure and death (bad %s)" % [bad])
	_check(clash.is_empty(), "no two Voyagers share a channel and a death (%s)" % [clash])
	var unused := []
	for f in VoyagerMoments.CHANNELS:
		if not used.chan.has(f):
			unused.append(f)
	for f in VoyagerMoments.DEPARTS:
		if not used.out.has(f):
			unused.append(f)
	for f in VoyagerMoments.DEATHS:
		if not used.death.has(f):
			unused.append(f)
	_check(unused.is_empty(), "every form is someone's (unused %s)" % [unused])
	# What they're made of (visuals/moment_kit.gd): two that share a form still
	# look their own.
	var bare := ids.filter(func(id): return not MomentKit.STUFF.has(id))
	_check(bare.is_empty(), "every Voyager has its own matter and thing (missing %s)" % [bare])
	var plain := {}
	for id in MomentKit.STUFF:
		var thing: String = MomentKit.STUFF[id][1]
		if thing != "shard" and MomentKit.mesh(thing) == TossFx.shard():
			plain[thing] = true
		var a := MomentKit.mesh(thing).surface_get_arrays(0)
		if a[Mesh.ARRAY_COLOR] != null and not (a[Mesh.ARRAY_COLOR] as PackedColorArray).is_empty():
			plain[thing + " (vertex colors)"] = true
	_check(plain.is_empty(), "every thing has its own mesh, without vertex colors that would send its corners flying apart (bad %s)" % [plain.keys()])
	var twins := []
	for form in 3:
		var looks := {}
		for id in VoyagerMoments.STYLES:
			var look := "%s/%s/%s" % [VoyagerMoments.STYLES[id][form], MomentKit.STUFF.get(id, []), FxCatalog.recipe("passive:" + id).color.to_html()]
			if looks.has(look):
				twins.append("%s = %s (%s)" % [id, looks[look], look])
			looks[look] = id
	_check(twins.is_empty(), "no two Voyagers share a form in the same matter, thing and color (%s)" % [twins])


func _test_channels() -> void:
	print("\n== Channels")
	var holder := Node3D.new()
	Game.world.add_child(holder)
	var broken := []
	var flat := []
	var stuck := []
	for id in _ids():
		var rec := FxCatalog.recipe("passive:" + id)
		var st := VoyagerMoments.style(id)
		var r := VoyagerMoments.Rite.new()
		holder.add_child(r)
		r.build(st.chan, rec, 1.0)
		r.set_running(true)
		r.draw(0.1, 1.0, 0.016)
		var l0 := r.level
		await _frames(1)
		r.draw(0.95, 1.0, 0.016)
		var l1 := r.level
		if not r.visible or r.get_child_count() == 0:
			broken.append(id)
		if l1 <= l0:
			flat.append(id)
		r.set_running(false)
		r.draw(0.95, 0.0, 0.016)
		if r.visible or r.get_child_count() > 0:
			stuck.append(id)
		r.queue_free()
	holder.queue_free()
	_check(broken.is_empty(), "every Voyager's own channel builds and shows (broken %s)" % [broken])
	_check(flat.is_empty(), "each grows as the recall charges (flat %s)" % [flat])
	_check(stuck.is_empty(), "each hides and is taken apart when the channel stops (stuck %s)" % [stuck])
	# A stopped pulse channel sends no new sonar rings while it fades out.
	var pr := VoyagerMoments.Rite.new()
	holder = Node3D.new()
	Game.world.add_child(holder)
	holder.add_child(pr)
	pr.build("pulse", FxCatalog.recipe("passive:keel"), 1.0)
	pr.set_running(true)
	pr.draw(0.5, 1.0, 0.2)
	var waves := func() -> int: return pr.get_children().filter(func(n): return String(n.name).contains("Wave")).size()
	var rings: int = waves.call()
	pr.set_running(false)
	for i in 30:
		pr.draw(0.5, 0.5, 0.05)
	_check(rings >= 1 and waves.call() <= rings, "a stopped pulse channel sends no new rings while it fades (%d -> %d)" % [rings, waves.call()])
	holder.queue_free()
	# In a match: the player's RecallFx uses its Voyager's channel.
	var p: Champion = Game.player
	var rfx: RecallFx = p.get_node("RecallFx")
	_check(rfx.style == VoyagerMoments.of(p), "the player's recall uses its Voyager's style (%s)" % rfx.style.chan)


func _rec_for(form_kind: String, form: String) -> String:
	for id in VoyagerMoments.STYLES:
		if VoyagerMoments.STYLES[id][{"chan": 0, "out": 1, "death": 2}[form_kind]] == form:
			return id
	return ""


## Effects drawn under `root` (not counting a Jitter, which frees itself as the
## second beat lands).
func _content(root: Node) -> int:
	var n := 0
	for c in root.find_children("*", "GeometryInstance3D", true, false):
		if not _in_jitter(c, root):
			n += 1
	return n


## True if something under `root` reaches above knee height.
func _stands(root: Node3D) -> bool:
	for c: GeometryInstance3D in root.find_children("*", "GeometryInstance3D", true, false):
		# Headless, a multimesh only knows the box it was given.
		var box: AABB = c.custom_aabb if c.custom_aabb.has_volume() else c.get_aabb()
		if (c.global_transform * box).end.y > 0.8:
			return true
	return false


func _in_jitter(n: Node, root: Node) -> bool:
	var p := n.get_parent()
	while p != null and p != root:
		if p is VoyagerMoments.Jitter:
			return true
		p = p.get_parent()
	return false


func _test_departs() -> void:
	print("\n== Departures")
	var empty := []
	var flat := []
	var roots := []
	for f in VoyagerMoments.DEPARTS:
		var id := _rec_for("out", f)
		var rec := FxCatalog.recipe("passive:" + id)
		var root := AbilityFx.spawn_root(Vector3(randf_range(-4, 4), 0, randf_range(-4, 4)), 1.6)
		VoyagerMoments.depart(root, f, rec, 1.0)
		await _frames(2)
		if _content(root) < 2:
			empty.append(f)
		if not _stands(root):
			flat.append(f)
		roots.append(root)
	_check(empty.is_empty(), "every departure draws (empty %s)" % [empty])
	_check(flat.is_empty(), "and stands up off the floor (flat %s)" % [flat])
	await _wait(1.8)
	_check(roots.all(func(r): return not is_instance_valid(r)), "and cleans itself up")


func _test_deaths() -> void:
	print("\n== Deaths")
	var thin := []
	var no_beat := []
	var flat := []
	var roots := []
	var after := {}
	for f in VoyagerMoments.DEATHS:
		var id := _rec_for("death", f)
		var rec := FxCatalog.recipe("passive:" + id)
		var root := AbilityFx.spawn_root(Vector3(randf_range(-4, 4), 0, randf_range(-4, 4)), VoyagerMoments.BODY_GONE + 1.6)
		VoyagerMoments.death_beats(root, f, rec, 1.0, rec.color)
		roots.append(root)
		if not _stands(root):
			flat.append(f)
	# The second beat adds to the root as the body vanishes (eclipse's disc
	# comes a moment before).
	await _wait(VoyagerMoments.BODY_GONE - 0.4)
	for f in VoyagerMoments.DEATHS.size():
		after[VoyagerMoments.DEATHS[f]] = [roots[f], _content(roots[f])]
	await _wait(0.55)
	for f in after:
		var root: Node = after[f][0]
		if not is_instance_valid(root):
			thin.append(f)
			continue
		if _content(root) <= int(after[f][1]):
			no_beat.append(f)
		if _content(root) < 2:
			thin.append(f)
	_check(thin.is_empty(), "every death draws (thin %s)" % [thin])
	_check(flat.is_empty(), "and stands up off the floor (flat %s)" % [flat])
	_check(no_beat.is_empty(), "every death's second beat lands as the body vanishes (missing %s)" % [no_beat])
	await _wait(1.8)
	_check(roots.all(func(r): return not is_instance_valid(r)), "and cleans itself up")
	# A real death in a match plays the Voyager's own form.
	var p: Champion = Game.player
	p.take_damage(99999.0, null)
	await _frames(3)
	var seen := Game.world.get_children().filter(func(n): return String(n.name).begins_with("VoyagerDeath"))
	_check(not p.alive and seen.size() == 1 and seen[0].get_meta("death") == VoyagerMoments.of(p).death,
		"the player's Voyager dies its own way (%s)" % VoyagerMoments.of(p).death)


func _test_online() -> void:
	print("\n== Online")
	# A puppet is a Champion with the same data file, so it picks the same style.
	var p: Champion = Game.player
	var twin := Champion.new()
	twin.data = p.data
	_check(VoyagerMoments.of(twin) == VoyagerMoments.of(p), "a puppet of the same Voyager picks the same style")
	twin.free()
