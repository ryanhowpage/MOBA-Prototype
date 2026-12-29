extends Node3D

const Held := preload("res://tests/held.gd")
## Run headless with res://tests/check27_effects_smoke.tscn.
var failures := 0


class Rider extends Node3D:
	var radius := 0.55
	var team := 0
	var hp := 80.0
	var max_hp := 100.0
	var alive := true
	var dashing := false
	var shield := 0.0


func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1


func _ready() -> void:
	run.call_deferred()


func run() -> void:
	Game.world = self
	var u := Rider.new()
	add_child(u)
	await turret(u)
	fog(u)
	dashes(u)
	aims(u)
	shields(u)
	beacon()
	teeth()
	designator()
	halo()
	fall()
	reach_rings()
	palettes()
	recipes(u)
	Game.world = null
	print("Effects failures: ", failures)
	get_tree().quit(int(failures != 0))


func fog(u: Rider) -> void:
	var enemy := Rider.new()
	add_child(enemy)
	enemy.position.x = 4.0
	enemy.hide()
	var anim := MonsterAnim.new()
	anim._rig = Node3D.new()
	anim._last_hp = 60.0
	var before := get_child_count()
	anim._glint(enemy)
	anim._beats(enemy, 0.1)
	check(get_child_count() == before, "D117 hidden windup and healing leave no world pieces")
	anim._rig.free()
	anim.free()
	var trail := AbilityFx.speed_trail(enemy)
	trail._process(0.1)
	check(not trail.visible and not trail.parts[0].emitting, "D118 no speed particles in fog")
	before = get_child_count()
	AbilityFx.buff({"unit": u, "src": enemy, "e": "buffed", "st": "oort:R"})
	AbilityFx.impact({"unit": u, "src": enemy, "e": "spell_hit"})
	var beams := 0
	for i in range(before, get_child_count()):
		if is_equal_approx(get_child(i).position.x, 2.0):
			beams += 1
	check(beams == 0, "D123 no beam midpoint between visible and hidden units")
	enemy.show()
	trail._process(0.1)
	check(trail.visible and trail.parts[0].emitting, "D118 speed particles resume in sight")


func dashes(u: Rider) -> void:
	var floor_wake := AbilityFx.DashWake.new()
	floor_wake.target = u
	floor_wake.rec = FxCatalog.recipe("salvor:Q")
	add_child(floor_wake)
	floor_wake._process(0.2)
	check(not floor_wake.is_queued_for_deletion(), "E34 delayed floor wake")
	var wake := WakeFx.behind(u, 1.0, func(_r, _v, _n): pass)
	PathFx.dash(u, 1.0, func(_r, _v, _n): pass)
	var path = get_child(-1)
	var comet := BlazeFx.comet(u, ["FF0000", "FF8800", "FFFFFF"], 0.2)
	for fx in [wake, path, comet]:
		fx._process(0.2)
	check(not wake.is_queued_for_deletion() and not path.is_queued_for_deletion(), "D95 trails await a late dash")
	check(not comet.is_queued_for_deletion(), "D120 fire survives a delayed start")
	u.dashing = true
	wake._process(0.01)
	u.position.x += 1.0
	floor_wake._process(0.01)
	check(floor_wake._last.x == u.position.x, "E34 stamp along pull")
	u.position.x -= 1.0
	u.dashing = false
	floor_wake._process(0.01)
	check(floor_wake.is_queued_for_deletion(), "E34 stop at dash end")
	wake._process(0.01)
	check(wake.is_queued_for_deletion(), "D95 stop promptly after a seen dash")


func aims(u: Rider) -> void:
	for id in ["payload", "vela", "torque", "cinder", "oort", "geyser", "gyre", "parsec", "summit",
			"truss", "mirage", "photon", "quasar", "drogue", "zerus", "lagrange", "lodestar",
			"accretor", "albedo", "corvid", "goobler", "orrery", "redshift", "solstice", "tachyon", "wane"]:
		if Held.out(id):
			continue
		var data: ChampionData = load("res://data/" + id + ".tres")
		for a: AbilityData in data.abilities:
			var instant := a.kind in ["overwatch", "unfurl", "clutch", "flashover", "belt_grow",
				"fortify", "mirror_plate", "scatter", "pet_frenzy", "pet_heel", "co_orbit", "planet_spin",
				"grand_orrery", "image_swap", "dual_stance", "replay", "global_sight_cap"]
			var line := a.kind in ["beam", "channel_beam", "crackline", "laser"]
			var targeted := a.kind in ["storm", "drop"]
			var area := a.kind in ["cryovolcano", "long_jump", "delayed_shot",
				"dust_bank", "veil_ring", "lock_point", "beacon", "keystone", "paint", "dome"]
			if a.kind == "dome" and a.cast_range == 0.0:
				continue # Albedo centers White Out on herself.
			if not (instant or line or area or targeted):
				continue
			var pv := AbilityRangePreview.new()
			pv.setup(u, a)
			add_child(pv)
			if instant:
				var count := 1 if a.kind == "belt_grow" else 0
				check(not CastAim.aims(a, a.cast_range) and pv.get_child_count() == count, "D119 " + a.kind)
			elif targeted:
				check(pv._area_disc == null and pv.get_child_count() == 2 and pv._shape.get_child_count() == 0, "E32 range only " + a.kind)
			elif line:
				check(pv._shape.get_child_count() == 1 and is_equal_approx(pv._shape.get_child(0).mesh.size.x, a.width), "D121 strip " + a.kind)
			else:
				check(pv._area_disc != null and is_equal_approx(pv._area_disc.material_override.get_shader_parameter("size").x, a.radius), "D121 disc " + a.kind)
			pv.free()


func shields(u: Rider) -> void:
	for key in ["kessler:E", "lagrange:W", "roche:W", "passive:summit"]:
		u.shield = 20.0
		var first := u.get_child_count()
		var rec := FxCatalog.recipe(key)
		if key == "passive:summit":
			AbilityFx.summit_second_wind(u, rec)
		else:
			FxKit.for_rec(rec).help(self, rec, 1.0, u, null)
		u.shield = 0.0
		var removed := false
		for i in range(first, u.get_child_count()):
			var part = u.get_child(i)
			if part is OrbitFx.Worn:
				part._process(0.1)
				removed = part.is_queued_for_deletion()
		check(removed, ("D122 " if key == "passive:summit" else "D129 ") + key)
	var waiting := OrbitFx.wear(u, "WaitForNetwork", 2.0, true)
	waiting._process(0.2)
	check(not waiting.is_queued_for_deletion(), "D129 wait for the first shield snapshot")


func beacon() -> void:
	var r := CaptureReactor.new()
	r.rules = load("res://data/spire_beacon.tres")
	r.state = "reforming"
	r.last_captor = 0
	add_child(r)
	Game.map_info["reactor"] = r
	var server := DedicatedServer.new()
	for sight in [Vision.new(), ClientVision.new()]:
		Game.vision = sight
		var edge := Vector2(r.rules.reveal_radius, 0)
		var zone := {"team": 1, "x": edge.x, "z": 0.0, "fx": {"k": "zone"}}
		check(sight.point_seen(0, edge) and server._effects_for(7, 0, [zone]).size() == 1, "E30 Beacon shows enemy zone")
		check(not sight.point_seen(1, edge) and not sight.point_seen(0, edge + Vector2.RIGHT), "E30 team and radius")
		r.state = "ready"
		check(not sight.point_seen(0, edge), "E30 expired")
		r.state = "reforming"
		Game.vision = null
		sight.free()
	server.free()
	Game.map_info.erase("reactor")
	r.free()


func teeth() -> void:
	var vertices = ArtDirection._ring_mesh(1, 1.0).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var tips := []
	for i in range(4, vertices.size(), 6):
		if vertices[i].length() > 1.2:
			tips.append(vertices[i])
	var even := tips.size() == 6
	for i in tips.size():
		even = even and is_equal_approx(tips[i].angle_to(tips[i - 1]), TAU / 6.0)
	check(even, "E31 six evenly spaced red teeth")


func designator() -> void:
	var u := Champion.new()
	u.puppet = true
	var model = ChampionModel.create(load("res://data/payload.tres"), Color.BLUE)
	u.model = model
	u.add_child(model)
	for shot in 6:
		model._paint = 0.0
		model.on_attack()
		if shot % 3 == 2:
			FxDirector.play({"e": "passive", "pe": "paint", "st": "passive:payload", "unit": u, "x": 0.0, "z": 0.0})
		check((model._paint > 0.0) == (shot % 3 == 2), "E35 remote shot " + str(shot + 1))
	u.free()


func halo() -> void:
	var u := Champion.new()
	u.puppet = true
	u.flare_time = 1.0
	var model = ChampionModel.create(load("res://data/perihelion.tres"), Color.BLUE)
	u.add_child(model)
	var turns := 0.0
	for frame in 180:
		var last: float = model._halo.rotation.z
		model.update_state(1.0 / 60.0, 0, 6, false, false)
		turns += angle_difference(last, model._halo.rotation.z)
	check(absf(turns - 1.2 - TAU * 3) < 0.01, "E36 three extra halo turns")
	u.free()


func fall() -> void:
	for speed in [0.0, 5.0]:
		var model = ChampionModel.create(load("res://data/vesper.tres"), Color.BLUE)
		add_child(model)
		for frame in 60:
			model.update_state(1.0 / 60.0, speed, 6, false, false)
		var last: float = model.leg_l.rotation.x
		model.on_death()
		var low := 1.0
		for frame in 42:
			model.update_state(1.0 / 60.0, 0, 6, false, false)
			if frame == 0:
				check(absf(last - model.leg_l.rotation.x) < 0.15, "E37 no thigh snap")
			for knee in [model._knee_l, model._knee_r]:
				low = minf(low, (knee.global_transform * Vector3(0, model.THIGH - model.LEG, 0)).y)
		check(low >= -0.01, "E37 ankle minimum " + str(low))
		model.free()


func reach_rings() -> void:
	for flare in [true, false]:
		var u := Champion.new()
		u.is_champion = true
		u.data = load("res://data/perihelion.tres" if flare else "res://data/cadence.tres")
		u.set_meta("net_id", 42)
		add_child(u)
		var look := StatusFx.for_unit(u)
		u.add_child(look)
		var id := "flaring" if flare else "broadcasting"
		var timer := "flare_time" if flare else "broadcast_time"
		for wide in [false, true]:
			var reach := (3.0 if wide else 2.5) if flare else (14.0 if wide else 10.0)
			if flare:
				u.flare_ability = AbilityData.new()
				u.flare_ability.radius = reach
			else:
				u.set_meta("broadcast_radius", reach)
			u.set(timer, 1.0)
			look._process(0.1)
			check(absf(look._fx[id].get_node("ReachRing").get_child(0).mesh.get_aabb().size.x * 0.5 - 0.13 - reach) < 0.01, "E38 offline " + id + str(reach))
			u.set(timer, 0.0)
			look._process(0.1)
		u.set(timer, 1.0)
		var server := DedicatedServer.new()
		var client := ClientWorld.new()
		client._units[42] = u
		var rows := server._status_buff_state(-1)
		u.puppet = true
		u.flare_ability = null
		u.remove_meta("broadcast_radius")
		client._apply_buffs(rows.status_buffs, rows.status_reach)
		look.free()
		look = StatusFx.for_unit(u)
		u.add_child(look)
		look._process(0.1)
		var radius: float = look._fx[id].get_node("ReachRing").get_child(0).mesh.get_aabb().size.x * 0.5 - 0.13
		check(absf(radius - (3.0 if flare else 14.0)) < 0.01, "E38 puppet " + id)
		client._apply_buffs({})
		check(not u.has_meta("status_reach"), "E38 reach clears when the ring leaves sight")
		client.free()
		server.free()
		u.free()


func palettes() -> void:
	var skin := SkinKit.of("bloom_mushroom_witch")
	var pink := Color("B5307A")
	for active in [null, skin]:
		SkinKit.painting = active
		var pollen := Color("ffff99")
		var motes := AbilityFx.particles(null, {"col": pollen})
		check(motes.color_ramp.get_color(0).is_equal_approx(SkinKit.toned(pollen)), "E39 pollen with and without skin")
		motes.free()
		var petal := GrowFx.up(self, BoxMesh.new(), pink, Color.WHITE, [[Transform3D.IDENTITY, 0.0, 1.0]], 0.6)
		check(petal.mat.get_shader_parameter("low") == SkinKit.toned(pink), "D125 petal with and without skin")
		var stroke := StrokeFx.sweep(self, [pink, pink, Color.WHITE], 1.0, 0.2, [[Transform3D.IDENTITY, 0.0]], 0.5)
		check(stroke.mat.get_shader_parameter("mid") == SkinKit.toned(pink), "D96 stroke with and without skin")
	var beat := PilotFx.Beat.new()
	var drawn := []
	beat.play = func(_root, _n): drawn.append(SkinKit.painting)
	add_child(beat)
	SkinKit.painting = null
	beat._process(0.1)
	check(drawn == [skin] and SkinKit.painting == null, "D97 D126 delayed color and caller restored")
	var atlas := SkinKit.of("meridian_star_atlas")
	SkinKit.painting = atlas
	var root := Node3D.new()
	add_child(root)
	load("res://visuals/fx_kits/skins/meridian_star_atlas.gd").new()._hill(root, 1.0, 1.0, 0.65)
	check(root.get_child(-1).mat.get_shader_parameter("deep") == Color("24348C") and SkinKit.painting == atlas, "D130 night blue in a nested skin draw")
	SkinKit.painting = null


func recipes(u: Rider) -> void:
	# A headless renderer cannot sample the kill overlay. Check its boundary guard.
	var holes: Shader = load("res://visuals/skins/kills/six_holes.gdshader")
	check("if (t <= start)" in holes.code, "D140 zero-size holes are skipped at exact start times")
	var mail := SkinKit.of("beepis_night_express_mail")
	for slot in ["Q", "R"]:
		check(mail.colors[slot].size() == 5 and mail.colors[slot][4] == "letter", "D124 mail " + slot)
	var rec := FxCatalog.recipe("passive:bloom")
	rec.skin = "bloom_venus_trap"
	AbilityFx._passive_variant({}, u, "heal_near_target", rec, 1.0, self)
	var bloom = get_child(-1)
	check(bloom.get_child(0) is PropFx.Props, "D127 Pollinate starts with the Venus Trap bite")
	var kit = load("res://visuals/fx_kits/skins/flashpoint_core_breach.gd").new()
	for count in [6, 8, 10, 12, 14, 16, 18, 20]:
		kit._rods(self, count, 1.0, 1.0, 0.2, 2.0)
		var ring = get_child(-1)
		var spots := {}
		for i in count:
			var pose: Transform3D = ring.move.call(i, 0.4)
			spots[pose.origin.snapped(Vector3.ONE * 0.001)] = true
		check(spots.size() == count, "D128 distinct rod positions for " + str(count))


class BoltErrors extends Logger:
	var freed := 0

	func _log_error(_fn: String, _file: String, _line: int, code: String, rationale: String, _notify: bool, _kind: int, _trace: Array[ScriptBacktrace]) -> void:
		if "Lambda capture" in code + rationale:
			freed += 1


func turret(u: Rider) -> void:
	var target := Rider.new()
	target.position.x = 3.0
	add_child(target)
	var errors := BoltErrors.new()
	OS.add_logger(errors)
	var old := AbilityFx.force
	AbilityFx.force = true
	TrussFx.bolt(u, target, target.position)
	target.free()
	await get_tree().create_timer(0.4).timeout
	AbilityFx.force = old
	OS.remove_logger(errors)
	check(errors.freed == 0, "D98 a killing bolt never captures a freed target")
