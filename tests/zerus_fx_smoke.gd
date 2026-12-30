extends Node
## Headless test for Zerus's effects (visuals/zerus_fx.gd). Run from the
## project folder:
##   godot --headless --path . res://tests/zerus_fx_smoke.tscn
## Works before his kit lands: it plays his fx events on any Voyager.
## 1. Every Zerus key (Q/W/E, CQ/CW/CE, R) and passive effect (residue,
##    crystallize, execute, form_shroud, form_condensed) has a recipe on the
##    "shroud" motif, and Condensed casts pick the C recipes from zerus_form.
## 2. Residue shows one mote per stack (capped at 6), glows from 2, holds 4 s
##    and then fades one stack a second.
## 3. Crystallize closes a shell that shatters after 0.5 s; execute, Wick,
##    Seep, Inversion and both Phase Change bursts build their effects.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

const OpenDeck := preload("res://tests/open_deck.gd")

var _failures := 0
var _made := 0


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


func _on_node_added(n: Node) -> void:
	if n.is_in_group("ability_fx"):
		_made += 1


func _run() -> void:
	print("\n== Zerus recipes")
	for k in ["zerus:Q", "zerus:W", "zerus:E", "zerus:CQ", "zerus:CW", "zerus:CE", "zerus:R", "passive:zerus",
			"passive:zerus/residue", "passive:zerus/residue_full", "passive:zerus/crystallize", "passive:zerus/execute",
			"passive:zerus/form_shroud", "passive:zerus/form_condensed"]:
		_check(FxCatalog.RECIPES.has(k) and FxCatalog.RECIPES[k][2] == "shroud", "%s has a shroud recipe" % k)
	for pe in ["residue", "residue_full", "crystallize", "execute", "form_shroud", "form_condensed"]:
		_check(FxCatalog.passive_key("passive:zerus", pe) == "passive:zerus/" + pe, "passive effect %s gets its own look" % pe)
	var form_holder := GDScript.new()
	form_holder.source_code = "extends RefCounted\nvar zerus_form := \"shroud\"\n"
	form_holder.reload()
	var z = form_holder.new()
	_check(FxCatalog.form_key(z, "zerus", "Q") == "zerus:Q", "Shroud Form Q casts zerus:Q")
	z.zerus_form = "condensed"
	_check(FxCatalog.form_key(z, "zerus", "Q") == "zerus:CQ" and FxCatalog.form_key(z, "zerus", "E") == "zerus:CE",
		"Condensed Form Q/E cast zerus:CQ / zerus:CE")
	_check(FxCatalog.form_key(z, "zerus", "R") == "zerus:R" and FxCatalog.form_key(z, "zerus", "CW") == "zerus:CW",
		"R and form-named slots pass through")
	_check(FxCatalog.form_key(z, "wane", "Q") == "wane:Q", "other Voyagers are unchanged")

	AbilityFx.force = true
	get_tree().node_added.connect(_on_node_added)
	Game.picked_champion = load("res://data/zerus.tres")
	Game.picked_team_size = 2
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	OpenDeck.clear()
	for n in get_tree().current_scene.get_children():
		if n is BotAI:
			n.process_mode = Node.PROCESS_MODE_DISABLED
	var p = Game.player
	var enemy = null
	for u in Game.units:
		if u.is_champion and u.team != p.team:
			enemy = u
			break
	_place(p, Vector3(-6, 0, 0))
	_place(enemy, Vector3(-2, 0, 0))
	await _frames(2)

	print("\n== Residue")
	for n in [1, 2, 3]:
		_passive(p, "residue", enemy, {"n": n})
	await _frames(2)
	var motes = enemy.get_node_or_null("ZerusResidue")
	_check(motes != null and _residue_on(enemy) == 3 and _shown(motes) == 3, "3 Residue shows 3 motes (%d)" % _residue_on(enemy))
	_check(motes != null and (motes.get_child(0).material_override as StandardMaterial3D).albedo_color.a > 0.9, "motes glow at 2+")
	var before_full := _made
	_passive(p, "residue_full", enemy, {})
	await _frames(1)
	_check(_residue_on(enemy) == 6 and _made > before_full, "residue_full lights all 6 motes with a flash")
	_passive(p, "residue", enemy, {"n": 8})
	await _frames(1)
	_check(_residue_on(enemy) == 8 and _shown(motes) == 8, "Saturated displays eight motes (%d)" % _residue_on(enemy))
	await _wait(3.5)
	_check(_residue_on(enemy) == 8, "Residue holds for 4 s (%d at 3.5 s)" % _residue_on(enemy))
	await _wait(1.6)
	var later := _residue_on(enemy)
	_check(later >= 6 and later <= 7, "then fades one stack a second (%d at 5.1 s)" % later)
	ZerusFx.set_residue(enemy, 0)
	ZerusFx.set_residue(enemy, 1)
	_check(enemy.get_node("ZerusResidue") != motes, "same-frame reapply replaces the cleared motes")
	await _frames(2)
	_check(_residue_on(enemy) == 1, "the replacement survives deferred deletion")
	enemy.get_node("ZerusResidue").queue_free()
	ZerusFx.set_residue(enemy, 1)
	await _frames(1)
	_check(_residue_on(enemy) == 1 and (enemy.get_node("ZerusResidue").get_child(0).material_override as StandardMaterial3D).albedo_color.a < 0.9,
		"1 Residue is a dim mote")
	ZerusFx.show_lethal(enemy, true)
	_check(enemy.get_node_or_null("ZerusLethal") != null, "the cracked-glass kill icon shows")
	ZerusFx.show_lethal(enemy, false)
	await _frames(1)
	_check(enemy.get_node_or_null("ZerusLethal") == null, "and hides")

	print("\n== Crystallize and execute")
	_passive(p, "residue", enemy, {"n": 6})
	var before := _made
	_passive(p, "crystallize", enemy, {"n": 6})
	await _frames(2)
	var shell = enemy.find_child("CrystalShell", true, false)
	_check(shell != null, "Crystallize closes a crystal shell on the enemy")
	_check(_residue_on(enemy) == 0, "the shell uses up the Residue motes")
	await _wait(0.65)
	_check(not is_instance_valid(shell) or enemy.find_child("CrystalShell", true, false) == null, "the shell shatters after 0.5 s")
	_check(_made > before, "the shatter builds effects (%d)" % (_made - before))
	before = _made
	_passive(p, "execute", enemy, {})
	await _frames(2)
	_check(_made > before, "execute builds its flash (%d)" % (_made - before))

	# An execute is queued while the target is alive. Gone clears the puppet's
	# visibility before that tick's effects reach the client.
	var server := DedicatedServer.new()
	var client := ClientWorld.new()
	var at: Vector3 = enemy.global_position
	var id := 201
	enemy.set_meta("net_id", id)
	client._units[id] = enemy
	server._new_fx_events.append(FxDirector.describe("passive", p, at, {"effect": "execute", "target": enemy}))
	enemy.alive = false
	var packets := server._effects_for(1, p.team, server._collect_effects())
	client._on_gone(PackedInt32Array([id]))
	before = _made
	client._on_effects(packets)
	var impact = Game.world.get_child(-1)
	_check(_made > before and impact.is_in_group("ability_fx") and impact.global_position.is_equal_approx(Vector3(at.x, 0.0, at.z)), "the online execute flash survives gone-before-effects at the kill position")
	enemy.alive = true
	enemy.set_meta("net_seen", true)
	client.free()
	server.free()

	print("\n== Casts")
	for k in ["zerus:CQ", "zerus:CW", "zerus:E", "zerus:R"]:
		before = _made
		var ev := {"e": "cast", "unit": p, "st": k, "ak": "", "x": p.global_position.x, "z": p.global_position.z,
			"px": enemy.global_position.x, "pz": enemy.global_position.z, "rng": 6.0, "dur": 2.0}
		FxDirector.play(ev)
		await _frames(2)
		_check(_made > before, "%s draws its effect (%d)" % [k, _made - before])
	Game.vision = null
	ZerusFx.set_residue(enemy, 0)
	p.zerus.marks[enemy] = {"n": 1, "fade": INF}
	_passive(p, "residue", enemy, {"n": 2})
	p.zerus.present(p)
	_check(_residue_on(enemy) == 2, "a new stack's event isn't undone by the snapshot before it (%d)" % _residue_on(enemy))
	await _wait(0.4)
	p.zerus.present(p)
	_check(_residue_on(enemy) == 1, "after a moment the snapshot's count wins (%d)" % _residue_on(enemy))
	_passive(p, "crystallize", enemy, {"n": 1})
	p.zerus.present(p)
	_check(_residue_on(enemy) == 0, "Crystallize takes the motes at once (%d)" % _residue_on(enemy))
	p.zerus.marks.clear()
	p.zerus.cast(p, p.base_abilities.Q.form_variant, enemy.position)
	p.zerus.present(p)
	var thread := _find_class(get_tree().root, "WickThread")
	_check(thread != null, "Wick lays a thread")
	_place(enemy, Vector3(4, 0, 0))
	await _frames(3)
	_check(thread == null or not is_instance_valid(thread), "Wick's thread snaps past 7 m")
	for pe in ["form_condensed", "form_shroud"]:
		before = _made
		_passive(p, pe, null, {})
		await _frames(2)
		_check(_made > before, "Phase Change %s bursts (%d)" % [pe, _made - before])
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _passive(u, pe: String, t, extra: Dictionary) -> void:
	var ev := {"e": "passive", "unit": u, "st": "passive:zerus", "pe": pe, "tgt": t, "ak": "",
		"x": u.global_position.x, "z": u.global_position.z}
	ev.merge(extra)
	FxDirector.play(ev)


func _shown(m: Node) -> int:
	var n := 0
	for c in m.get_children():
		if c is MeshInstance3D and c.visible:
			n += 1
	return n


## The Residue motes show on `t` right now (0 with none).
func _residue_on(t: Node) -> int:
	var m := t.get_node_or_null("ZerusResidue")
	return m.count if m != null else 0


func _find_class(n: Node, what: String) -> Node:
	for c in n.get_children():
		if what == "WickThread" and c is ZerusFx.WickThread:
			return c
		var f := _find_class(c, what)
		if f != null:
			return f
	return null


func _place(u, at: Vector3) -> void:
	if not u.alive and u.has_method("revive_now"):
		u.revive_now()
	u.global_position = Vector3(at.x, u.global_position.y, at.z)
	if "_last_pos" in u:
		u._last_pos = u.global_position
	u.move_target = null
	u.attack_target = null
