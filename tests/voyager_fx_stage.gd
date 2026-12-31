extends Node3D
## Film strips of one Voyager's effects on a bare deck, lit like a match.
## It loads no map, so it is quick even on a cloud machine without a
## graphics card:
##   xvfb-run -a godot --path . --audio-driver Dummy --rendering-driver vulkan \
##     --fixed-fps 30 res://tests/voyager_fx_stage.tscn -- names=flashpoint out=/tmp/fx
## Writes <id>.png: a row per ability (passive, Q, W, E, R) and a column per
## moment, from the cast to the effect's end. keys=Q,R limits the rows,
## frames=on also saves every frame as <id>_<key>_000.jpg, to make a video.
## keys=A is a basic attack.
## keys=R2 is R in Thrum's second brood; his minions stand by him.
## CQ, CW and CE are Zerus's Condensed abilities; Sharkbite's (and CR) are on Jarvis,
## and Hoo-Ahn's (and CA, an attack) are in Cannon form.
## view=enemy shows what the other team sees, cols= changes the moments and
## last= films that many seconds of each (for things that stand a while) and
## again= presses the key a second time after that many seconds.
## walk=0.6,4,-2 has the enemy walk that far (x and z) after that many seconds.
## size= is the size of one picture, 560x380 unless given.
## gap= how far off the target stands (4.4 m), for abilities with a short reach.
## cam=match looks from as far away as a match does.
## chord=1 puts Chorus on Dissonance before each cast.
## aid= names the keys that are meant for an ally (kit abilities can't be told apart).
## ally= picks who stands with them (a bond's own effect can cover theirs).
## names= also takes a higher tier skin's id; level= sets the level, for its forms.
## A key can carry a stance (Solstice): Q/night, W/night, Q/dual, P/night.
## (tests/ability_fx_capture.tscn shows the effects in a real match.)

const TARGET := Vector3(2.2, 0, 0)

## The size of one picture (size=960x540 for a clip).
var _view := Vector2i(560, 380)
var _out := "user://fx_stage"
var _names: PackedStringArray = []
var _keys: PackedStringArray = ["P", "Q", "W", "E", "R"]
var _ally := "rivet"
var _aid: PackedStringArray = []
var _chord := false
var _gap := 4.4
var _cols := 6
var _last := 0.0
var _again := 0.0
var _walk: PackedFloat64Array = []
var _level := 0
var _enemy_view := false
var _match_cam := false
var _frames_too := false
var _main: Node


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
		elif a.begins_with("names="):
			_names = a.substr(6).split(",")
		elif a.begins_with("keys="):
			_keys = a.substr(5).split(",")
		elif a.begins_with("cols="):
			_cols = maxi(a.substr(5).to_int(), 2)
		elif a.begins_with("last="):
			_last = a.substr(5).to_float()
		elif a.begins_with("again="):
			_again = a.substr(6).to_float()
		elif a.begins_with("walk="):
			_walk = a.substr(5).split_floats(",")
		elif a.begins_with("level="):
			_level = a.substr(6).to_int()
		elif a == "chord=1":
			_chord = true
		elif a.begins_with("aid="):
			_aid = a.substr(4).split(",")
		elif a.begins_with("ally="):
			_ally = a.substr(5)
		elif a.begins_with("gap="):
			_gap = a.substr(4).to_float()
		elif a.begins_with("size="):
			_view = Vector2i(a.substr(5).get_slice("x", 0).to_int(), a.substr(5).get_slice("x", 1).to_int())
		elif a == "view=enemy":
			_enemy_view = true
		elif a == "cam=match":
			_match_cam = true
		elif a == "frames=on":
			_frames_too = true
	DirAccess.make_dir_recursive_absolute(_out)
	get_window().size = _view
	Game.reset()
	Game.world = self
	_build_deck()
	FxDirector.attach(self)
	for id in _names:
		await _film(id)
	get_tree().quit()


func _exit_tree() -> void:
	if _main != null:
		_main.free()


## The match's own sun, tone mapping, glow and outline over a flat deck.
func _build_deck() -> void:
	_main = preload("res://core/main.gd").new()
	_main._build_environment()
	for n in _main.get_children():
		_main.remove_child(n)
		add_child(n)
	var deck := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(60, 60)
	deck.mesh = plane
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.34, 0.35, 0.41)
	mat.roughness = 0.9
	deck.material_override = mat
	add_child(deck)
	var cam := Camera3D.new()
	cam.fov = 50.0
	add_child(cam)
	cam.global_position = CameraRig.BASE_OFFSET if _match_cam else Vector3(0, 6.6, 6.2)
	cam.look_at(Vector3(0, 0.6, 0))
	cam.make_current()
	Game.camera = cam


func _voyager(id: String, team: int, at: Vector3) -> Champion:
	var c := Champion.new()
	if VoyagerSkins.catalog().has(id):
		c.set_meta("skin", id)
		id = VoyagerSkins.catalog()[id].voyager
	c.apply_data(load("res://data/%s.tres" % id), team)
	add_child(c)
	c.global_position = at
	return c


func _brood_minions() -> Array:
	var out := []
	for i in DroneDruidKit.KINDS.size():
		var m := Minion.new()
		m.configure(DroneDruidKit.KINDS[i], Game.TEAM_BLUE)
		add_child(m)
		m.global_position = [Vector3(-1.2, 0, 2.4), Vector3(-0.8, 0, -2.2), Vector3(-3.6, 0, -2.0)][i]
		out.append(m)
	return out


## Lets `n` frames pass without drawing them, which is what takes the time.
func _frames(n: int) -> void:
	RenderingServer.render_loop_enabled = _frames_too
	for i in n:
		await get_tree().process_frame
	RenderingServer.render_loop_enabled = true


## What an ability needs before it can be cast: Rail Slide and Slam a magnetized
## enemy, Gather some debris.
func _set_up(p: Champion, key: String, enemy: Champion) -> void:
	var effect: String = p.data.passive.effect if p.data.passive != null else ""
	if effect == "ferrous_skin" and key in ["E", "R"]:
		Magnetize.apply(p, enemy, 5.0)
	elif effect == "accrete" and key == "Q":
		for x in [2.6, 4.0]:
			p._debris_ready_at = 0.0
			p.drop_debris(Vector3(x, 0, 1.0 - x * 0.4))
	elif effect == "gravity_assist" and key in ["E", "R"]:
		# Room to flip back 4 m, and to be kicked 6 m.
		p.global_position.x = 0.8 if key == "E" else -4.2
		enemy.global_position.x = 3.4 if key == "E" else -1.8
		p.get_tree().call_group("ability_fx", "queue_free")


## Passives that go off with their own event rather than through _fire_passive.
func _own_passive(p: Champion, enemy: Champion) -> void:
	if p.kit is CoronaKit:
		# Two of her abilities light them, and a third sets it off.
		enemy.max_hp = 20000.0
		enemy.hp = enemy.max_hp
		AbilityRunner.hit(p, enemy, 1.0, p.abilities.Q)
		AbilityRunner.hit(p, enemy, 1.0, p.abilities.E)
		get_tree().create_timer(1.6).timeout.connect(func() -> void: AbilityRunner.hit(p, enemy, 1.0, p.abilities.Q))
		return
	match p.data.passive.effect:
		"ferrous_skin":
			Magnetize.apply(p, enemy, 5.0)
		"accrete":
			p._debris_ready_at = 0.0
			p.drop_debris(p.global_position + Vector3(1.5, 0, 0.5))
			Game.emit_fx("passive", p, null, {"effect": "accrete"})
		"breaching_hammer":
			# Prime the hammer, strike, then stick a charge.
			p.sapper.arm(p)
			get_tree().create_timer(0.7).timeout.connect(func() -> void:
				p.sapper.attack(p, enemy)
				p.sapper.attack_count = 9
				p.sapper.attack(p, enemy))
		"gravity_assist":
			# The pass, then the kick that spends it.
			p.flyby.prime_assist(p, enemy)
			get_tree().create_timer(0.75).timeout.connect(func() -> void:
				p.flyby.attack(p, enemy))
		"kit":
			if p.kit is IonKit:
				# Three charges and a spark, the fourth, then the stun.
				p.kit.charge(enemy, 3)
				p.kit.give_spark(enemy, p.abilities["W"])
				get_tree().create_timer(0.5).timeout.connect(func() -> void: p.kit.charge(enemy, 1))
				get_tree().create_timer(1.0).timeout.connect(func() -> void: AbilityRunner.hit(p, enemy, 1.0, p.abilities["Q"]))
			elif p.kit is RimeKit:
				for i in 3:
					get_tree().create_timer(0.02 + 0.4 * i).timeout.connect(func() -> void: p.kit.chill(enemy, 1))


func _film(id: String) -> void:
	var rows: Array = []
	var look := id
	id = VoyagerSkins.catalog().get(id, {}).get("voyager", id)
	for row_key in _keys:
		var key := row_key.left(1) if id == "drone_druid" else row_key.get_slice("/", 0)
		var stance := row_key.get_slice("/", 1) if "/" in row_key else ""
		var p := _voyager(look, Game.TEAM_BLUE, Vector3(-2.2, 0, 0))
		var extras := []
		if id == "drone_druid":
			extras = _brood_minions()
		var ally := _voyager(_ally if id != _ally else "keel", Game.TEAM_BLUE, Vector3(-3.9, 0, 1.4))
		var enemy := _voyager("bloom", Game.TEAM_RED, Vector3(_gap - 2.2, 0, 0))
		Game.player = p
		AbilityFx.viewer_team = enemy.team if _enemy_view else p.team
		while p.level < 18:
			p.gain_xp(p.xp_to_next())
		p.skill_points = 20
		for k in p.ability_order:
			while p.order_level_ability(k):
				pass
		p.level = _level if _level > 0 else p.level
		enemy.max_hp = 9000.0
		enemy.hp = enemy.max_hp
		ally.hp = ally.max_hp * 0.5
		# Off their own fountain, so abilities that fly to an ally can pick them.
		ally.spawn_point = Vector3(40, 0, 40)
		p.spawn_point = ally.spawn_point
		p.face_point(enemy.global_position)
		enemy.face_point(p.global_position)
		if key.length() == 2 and p.zerus != null:
			# Zerus's Condensed abilities, on a target that carries Residue.
			key = key.right(1)
			p.zerus.change_form(p, "condensed")
			p.zerus.add_mark(p, enemy, 6)
		elif key.length() == 2 and p.shark != null:
			# Sharkbite's abilities on Jarvis.
			key = key.right(1)
			p.shark.surface(p)
			await _frames(30)
		elif key.length() == 2 and p.kit is HooAhnKit:
			# Hoo-Ahn's abilities in Cannon form (CA and CP: its attack and reload).
			key = key.right(1)
			p.kit.set_form(true)
			await _frames(20)
		elif key == "E" and p.zerus != null:
			# Inversion needs a field to pull into.
			p.cast("Q", enemy.global_position)
			await _frames(40)
		elif id == "epoch" and key in ["P", "R"]:
			# Her clocks need setting before they can strike.
			for i in 3:
				AbilityRunner.hit(p, enemy, 1.0, p.abilities["Q"])
			await _frames(4)
			var clock := EpochClock.find(enemy, p)
			while key == "P" and is_instance_valid(clock) and clock.left > 0.1:
				await _frames(1)
		var helps: bool = not key in ["P", "A"] and (p.abilities[key].kind.begins_with("ally_") or p.abilities[key].kind in ["belt_lend", "quantum_pair"] or key in _aid)
		if helps:
			# An ally ability: stand the ally where there is room to see it.
			ally.global_position = Vector3(2.4, 0, 0.8)
			enemy.global_position = Vector3(1.4, 0, -4.0)
			p.face_point(ally.global_position)
		if not key in ["P", "A"] and p.abilities[key].kind == "cone":
			# A strike short enough to miss from here: bring the enemy into it.
			enemy.global_position = p.global_position + Vector3(p.abilities[key].cast_range * 0.7, 0, 0)
		var ride: Minion = null
		if not key in ["P", "A"] and p.abilities[key].kind in ["gut_hook", "jump_ship"]:
			# Stowaway's reach is an arm's length.
			enemy.global_position = p.global_position + Vector3(1.6, 0, 0)
		elif not key in ["P", "A"] and p.abilities[key].kind == "stow":
			# She dives into one of her side's minions.
			ride = Minion.new()
			ride.configure("melee", p.team)
			ride.acquire_range = 0.0
			p.get_parent().add_child(ride)
			ride.global_position = p.global_position + Vector3(1.8, 0, 0)
			ride.set_process(false)
		if id == "drone_druid" and row_key.length() > 1:
			DroneDruidKit.shift(p, row_key.right(1).to_int() - 1)
		if id == "drone_druid" and key == "R":
			# Hatch on open deck, not on top of someone.
			enemy.global_position = Vector3(4.2, 0, -2.6)
		_set_up(p, key, enemy)
		if stance == "night" and not key in ["P", "A"]:
			p.night_stance = 1.0
		elif stance == "dual":
			p.dual_time = 3.0
		if p.data.passive.effect == "planet_model" and key in ["W", "E"]:
			# Orrery's planets: some to send and some to spin.
			PlanetOrbiter.grant(p, p, 3, 8.0, p.abilities.R)
		if not key in ["P", "A"] and p.data.passive != null and p.data.passive.trigger == "stack_marks":
			# Some abilities only go off on a marked enemy.
			StackMarks.add(p, enemy, 3, 3, 6.0)
		await _frames(12)
		var life := 1.1
		if key == "A":
			# A basic attack; a melee one from arm's length.
			enemy.global_position = p.global_position + Vector3(minf(p.attack_range * 0.8, 4.4), 0, 0)
			p.face_point(enemy.global_position)
			await _frames(4)
			p._release_attack(enemy)
			life = 0.6
		elif key == "P" and p.belt != null:
			# Oort's passive: a shot breaks one of her shards.
			p.belt.break_one()
		elif key == "P" and p.geyser != null:
			# Geyser's passive: a crack opens and erupts under the enemy.
			p.geyser.crack(p, enemy.global_position)
			life = 2.2
		elif key == "P" and RightOfWay.owns(p):
			# Coupler's passive: the ram is ready, then he hits with it.
			enemy.global_position = p.global_position + Vector3(p.attack_range + 0.8, 0, 0)
			p.way_time = p.data.passive.ram_ready_time
			Game.emit_fx("passive", p, null, {"effect": "ram_ready"})
			get_tree().create_timer(0.4).timeout.connect(p._release_attack.bind(enemy))
		elif key == "P" and ScrapPlating.owns(p):
			# Salvor's passive: two plates already on, and a slow adds a third.
			p.passive_stacks = 2
			enemy.apply_slow(0.3, 1.5)
			enemy.mark_cc(p, 1.5, false)
		elif key == "P" and p.data.passive.effect == "focal_length":
			enemy.global_position = p.global_position + Vector3(p.data.passive.focal_far + p.radius + enemy.radius, 0, 0)
			p.face_point(enemy.global_position)
			p._release_attack(enemy)
		elif key == "P" and p.kit is WingmanKit:
			# Cover Fire answers whoever hurts his ally.
			ally.take_damage(20.0, enemy)
		elif key == "P":
			# An aura passive helps an ally, the rest go off on an enemy.
			if stance == "night":
				p.swap_stance()
			elif not id in ["epoch", "flyby"] and p.data.passive.effect != "kit":
				p._fire_passive(p.data.passive, ally if p.data.passive.trigger == "always" else enemy)
			_own_passive(p, enemy)
			if p.data.passive.effect == "spellblade":
				# The charge, then the attack that spends it.
				get_tree().create_timer(0.35).timeout.connect(func() -> void:
					Game.emit_fx("passive", p, null, {"target": enemy, "effect": "spellblade_hit"}))
		else:
			var a: AbilityData = p.abilities[key]
			p.cooldowns[key] = 0.0
			p.mana = p.max_mana
			if a.kind in ["mirror_step", "laser"]:
				# Photon needs a mirror to step to and to split her beam.
				Mirror.place(p, Vector3(1.0, 0, -1.7), 8.0, 2, id + ":Q")
				await _frames(10)
			if a.kind == "reform":
				# Corvid needs somebody her flock has marked.
				enemy.flock_by = p
				enemy.flock_stacks = 1
			var aim: Vector3 = ally.global_position if helps else enemy.global_position
			if id == "drone_druid" and key == "R":
				aim = Vector3(1.5, 0, 0.2)
			if ride != null:
				aim = ride.global_position
			p.passive_alternate = _chord
			if not p.cast(key, aim):
				print("%s %s did not cast" % [id, row_key])
			if p.is_charging():
				# A charged ability: hold it a moment, then let it go.
				await _frames(12)
				p.release_charge(aim)
			life = a.charge_time + a.delay + (a.flight_time if a.kind in ["transfer_orbit", "drop"] else 0.0) \
					+ (clampf(a.duration, 1.1, 3.0) if a.kind in ["field", "shield", "flare_aura", "orbit_lock"] else 1.1)
		if _last > 0.0:
			life = _last
		var row: Array = []
		var at := 2
		await _frames(2)
		for i in _cols:
			var want := roundi(lerpf(2.0, life * 30.0, pow(float(i) / (_cols - 1), 0.85)))
			while at < want:
				await _frames(1)
				at += 1
				if _again > 0.0 and at == roundi(_again * 30.0) and not key in ["P", "A"]:
					if key == "R" and p.sapper != null:
						# Controlled Demolition has no second press: hits burn its fuse.
						p.sapper.attack(p, enemy)
					else:
						p.cast(key, enemy.global_position)
				if _walk.size() == 3 and at == roundi(_walk[0] * 30.0):
					enemy.order_move(enemy.global_position + Vector3(_walk[1], 0, _walk[2]))
				if _frames_too:
					await RenderingServer.frame_post_draw
					get_viewport().get_texture().get_image().save_jpg("%s/%s_%s_%03d.jpg" % [_out, look, row_key, at], 0.92)
			await RenderingServer.frame_post_draw
			row.append(get_viewport().get_texture().get_image())
		rows.append(row)
		print("%s %s filmed" % [id, row_key])
		for n in get_tree().get_nodes_in_group("ability_fx"):
			n.queue_free()
		for n in get_children():
			if n is Construct or n is Mirror or n is LineHazard or n is VisionDome or n is KitZone:
				n.queue_free()
		for c in [p, ally, enemy] + extras:
			c.queue_free()
		if ride != null:
			ride.queue_free()
		await _frames(20)
	var sheet := Image.create(_view.x * _cols, _view.y * rows.size(), false, Image.FORMAT_RGB8)
	for y in rows.size():
		for x in _cols:
			var shot: Image = rows[y][x]
			shot.convert(Image.FORMAT_RGB8)
			sheet.blit_rect(shot, Rect2i(Vector2i.ZERO, _view), Vector2i(x, y) * _view)
	sheet.save_png("%s/%s.png" % [_out, look])
	print("wrote %s/%s.png" % [_out, id])
