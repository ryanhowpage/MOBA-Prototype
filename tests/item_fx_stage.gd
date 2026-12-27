extends "res://tests/voyager_fx_stage.gd"
## Film strips of item and relic effects on the same bare deck as
## tests/voyager_fx_stage.gd, one picture per effect:
##   xvfb-run -a godot --path . --audio-driver Dummy --rendering-driver vulkan \
##     --fixed-fps 30 res://tests/item_fx_stage.tscn -- names=actives,relics out=/tmp/fx
## names= takes item ids (razorwire_plating), relic cues (relic_pull), the
## groups actives, procs, relics and moments, or part=1/4 of what they add up
## to (to film with several at once). view=, cols=, last= and frames= work as
## they do there.

## What item passives draw on their holder. The rest draw on an enemy, and
## Anchor Bond on an ally.
const ON_SELF := ["dielectric_scope", "lifeline_tracer", "bailout_harness", "reactive_ablative", "unyielding_core",
	"ghost_vane", "reaper_coil", "slipguard_blade", "arcguard_blade", "scorch_mantle", "leech_furnace"]
const PROCS := ["razorwire_plating", "frostbound_hull", "igniter_cell", "thermite_codex", "pyre_matrix", "primer_gauntlet",
	"static_primer", "inertia_plating", "spin_up_barrel", "ricochet_coilgun", "cutthroat_edge", "nightfall_shard",
	"hairtrigger_carbine", "gravlock_bulwark", "starlight_censer", "censer_heal", "anchor_bond"]
## Relic cue -> [relic, cue, radius, seconds].
const RELICS := {
	"relic_won": ["railcharge", "won", 0.0, 0.0], "relic_upgraded": ["phase_drive", "upgraded", 0.0, 0.0],
	"relic_pierce": ["railcharge", "pierce", 0.0, 0.0], "relic_slow": ["singularity_lens", "slow", 0.0, 0.0],
	"relic_opener": ["phase_drive", "opener", 0.0, 0.0], "relic_reset": ["phase_drive", "reset", 0.0, 0.0],
	"relic_pull": ["gravity_anchor", "pull", 6.0, 0.0], "relic_field": ["bastion_field", "field", 6.0, 3.0],
	"relic_surge": ["momentum_core", "surge", 0.0, 3.0], "relic_plating": ["hull_plating", "plating", 0.0, 0.0],
	"relic_prism": ["resonance_prism", "prism", 0.0, 0.0]}
const MOMENTS := ["purchase", "sale", "nanogel_injector", "plasma_ampoule"]

var _part := Vector2i(1, 1)
var _done := false


func _film(_asked: String) -> void:
	# The last name films everything asked for, so part= can split it.
	if _done:
		return
	_done = true
	var all := []
	for n in _names:
		all.append_array(_group(n))
	for a in OS.get_cmdline_user_args():
		if a.begins_with("part="):
			var p := a.substr(5).split("/")
			_part = Vector2i(p[0].to_int(), p[1].to_int())
	for i in all.size():
		if i % _part.y == _part.x - 1:
			await _film_one(all[i])


func _group(n: String) -> Array:
	match n:
		"actives":
			return Shop.all_items().filter(func(it: ItemData) -> bool: return it.active != null).map(func(it: ItemData) -> String: return it.id)
		"procs":
			return PROCS + ON_SELF
		"relics":
			return RELICS.keys()
		"moments":
			return MOMENTS
	return [n]


## Close on whoever wears a small effect, further back for a wide one.
func _look(id: String, it: ItemData, p: Champion, enemy: Champion) -> void:
	var at := Vector3.ZERO
	var zoom := 1.0
	if id in ON_SELF or id in MOMENTS or id in ["hardlight_cocoon", "burst_capacitor"] or id in ["relic_won", "relic_upgraded", "relic_reset", "relic_surge", "relic_plating"]:
		at = p.global_position
		zoom = 0.62
	elif id in PROCS and not id in ["ricochet_coilgun", "censer_heal", "anchor_bond"] or id in ["relic_slow", "relic_opener"]:
		at = enemy.global_position
		zoom = 0.62
	elif id in ["censer_heal", "anchor_bond", "relic_prism"]:
		at = Vector3(-2.8, 0, -1.4)
		zoom = 0.75
	elif id in ["relic_pull", "relic_field"]:
		at = p.global_position
		zoom = 1.5
	elif it != null and it.active != null and it.active.radius >= 4.0:
		zoom = 1.45
	Game.camera.global_position = at + Vector3(0, 6.6, 6.2) * zoom


func _film_one(id: String) -> void:
	var p := _voyager("vesper", Game.TEAM_BLUE, Vector3(-2.2, 0, 0))
	var ally := _voyager("rivet", Game.TEAM_BLUE, Vector3(-3.4, 0, -2.4))
	var enemy := _voyager("bloom", Game.TEAM_RED, TARGET)
	var second := _voyager("perihelion", Game.TEAM_RED, Vector3(4.2, 0, -1.6))
	var folk := [p, ally, enemy, second]
	Game.player = p
	AbilityFx.viewer_team = enemy.team if _enemy_view else p.team
	for c in folk:
		c.max_hp = 9000.0
		c.hp = 4500.0
		c.spawn_point = Vector3(40, 0, 40 * (1 if c.team == p.team else -1))
	p.face_point(enemy.global_position)
	enemy.face_point(p.global_position)
	second.face_point(p.global_position)
	var it: ItemData = null
	for i in Shop.all_items():
		if i.id == id:
			it = i
	var aim := enemy.global_position
	if it != null and it.active != null and it.active.kind in ["ally_stasis", "ally_dash", "ally_amplify", "ally_cleanse"]:
		ally.global_position = Vector3(2.0, 0, 0.8)
		enemy.global_position = Vector3(1.6, 0, -4.4)
		aim = ally.global_position
	elif it != null and it.active != null and it.active.kind == "field":
		p.global_position = Vector3(-1.0, 0, 0)
		aim = Vector3(1.0, 0, 0)
	elif it != null and it.active != null and it.active.kind == "blink":
		aim = Vector3(1.6, 0, 1.0)
	_look(id, it, p, enemy)
	await _frames(12)
	var life := 1.1
	if RELICS.has(id):
		var spec: Array = RELICS[id]
		var relic := Relics.by_id(spec[0])
		var on = p
		var info := {"relic": relic, "cue": spec[1], "r": spec[2], "d": spec[3]}
		if spec[1] in ["slow", "opener", "pierce"]:
			on = enemy
		if spec[1] == "pierce":
			on = second
			info["target"] = enemy
		if spec[1] == "prism":
			on = ally
		if spec[1] in ["field", "surge"]:
			life = 3.4
		Game.emit_fx("relic", on, null, info)
	elif id == "purchase":
		MomentFx.purchase(p)
	elif id == "sale":
		MomentFx.sale(p)
	elif id in MOMENTS:
		MomentFx.consumable(p, it)
	elif it != null and it.active != null:
		p.inventory.add(it)
		p.inventory.active_cooldowns = {}
		p.inventory.notify_changed()
		if not p.use_active(0, aim):
			print("%s did not fire" % id)
		var a := it.active
		life = a.delay + (clampf(a.duration, 1.1, 4.0) + 0.3 if a.kind in ["field", "reveal"] else 1.1)
	elif id == "censer_heal":
		Game.emit_fx("healed", ally, null, {"source": p, "fx_key": "item:censer_heal"})
	else:
		var on = p if id in ON_SELF else (ally if id == "anchor_bond" else (second if id == "ricochet_coilgun" else enemy))
		Game.emit_fx("ability_hit", on, null, {"source": p, "fx_key": "item:" + id})
	if _last > 0.0:
		life = _last
	await _frames(1)
	var sheet := Image.create(_view.x * _cols, _view.y, false, Image.FORMAT_RGB8)
	var at := 1
	for i in _cols:
		var want := roundi(lerpf(2.0, life * 30.0, pow(float(i) / (_cols - 1), 0.85)))
		while at < want:
			await _frames(1)
			at += 1
			if _frames_too:
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_jpg("%s/%s_%03d.jpg" % [_out, id, at], 0.92)
		await RenderingServer.frame_post_draw
		var shot := get_viewport().get_texture().get_image()
		shot.convert(Image.FORMAT_RGB8)
		sheet.blit_rect(shot, Rect2i(Vector2i.ZERO, _view), Vector2i(i * _view.x, 0))
	sheet.save_png("%s/%s.png" % [_out, id])
	print("wrote %s/%s.png" % [_out, id])
	for n in get_tree().get_nodes_in_group("ability_fx"):
		n.queue_free()
	for n in get_children():
		if n is ScanProbe:
			n.queue_free()
	for c in folk:
		c.queue_free()
	await _frames(20)
