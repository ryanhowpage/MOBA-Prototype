extends Node3D
## Pictures of the effects many units share, on a bare deck lit like a match:
##   xvfb-run -a godot --path . --audio-driver Dummy --rendering-driver vulkan \
##     --fixed-fps 60 res://tests/shared_fx_stage.tscn -- sets=motes,shots out=/tmp/fx
## Sets: motes (a burst of every particle family in AbilityFx.MOTIFS), npc
## (hits, muzzle flashes and deaths), shots (minion, tower and plain ability
## shots in flight), swings (melee attacks), puffs (clouds) and teams (the same
## skillshots from an ally, left, and an enemy, right). Writes
## <set>.png, a row per moment. tests/voyager_fx_stage.tscn shows one Voyager's
## own effects.

const MOMENTS := {"motes": [3, 9, 20], "npc": [3, 10, 26], "shots": [14, 22], "swings": [2, 5, 9], "puffs": [5, 14, 28], "teams": [16, 24, 32]}
const SIZE := Vector2i(1500, 620)

var _out := "user://fx_stage"
var _sets: PackedStringArray = ["motes", "npc", "shots", "swings", "puffs"]
var _only := ""
var _main: Node
var _stage: Node3D
var _cam: Camera3D


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
		elif a.begins_with("sets="):
			_sets = a.substr(5).split(",")
	DirAccess.make_dir_recursive_absolute(_out)
	get_window().size = SIZE
	Game.reset()
	Game.world = self
	_main = preload("res://core/main.gd").new()
	_main._build_environment()
	for n in _main.get_children():
		_main.remove_child(n)
		add_child(n)
	var deck := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(80, 80)
	deck.mesh = plane
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.34, 0.35, 0.41)
	mat.roughness = 0.9
	deck.material_override = mat
	add_child(deck)
	_cam = Camera3D.new()
	_cam.fov = 40.0
	add_child(_cam)
	_cam.make_current()
	Game.camera = _cam
	for s in _sets:
		await _film(s)
	_main.free()
	get_tree().quit()


func _look(wide: float) -> void:
	_cam.global_position = Vector3(0, wide * 0.92, wide * 0.66)
	_cam.look_at(Vector3(0, 0.5, 0))


func _film(what: String) -> void:
	_stage = Node3D.new()
	add_child(_stage)
	call("_" + what)
	var rows: Array[Image] = []
	var at := 0
	for want: int in MOMENTS[what]:
		while at < want:
			RenderingServer.render_loop_enabled = at + 1 == want
			await get_tree().process_frame
			at += 1
		await RenderingServer.frame_post_draw
		rows.append(get_viewport().get_texture().get_image())
	RenderingServer.render_loop_enabled = true
	var sheet := Image.create(rows[0].get_width(), rows[0].get_height() * rows.size(), false, rows[0].get_format())
	for i in rows.size():
		sheet.blit_rect(rows[i], Rect2i(Vector2i.ZERO, rows[i].get_size()), Vector2i(0, i * rows[0].get_height()))
	sheet.save_png("%s/%s.png" % [_out, what])
	print("wrote %s/%s.png" % [_out, what])
	for c in get_children():
		if c != _cam and (c == _stage or c.is_in_group("ability_fx") or c is Projectile or c is Unit):
			c.queue_free()
	await get_tree().process_frame


func _spot(i: int, across: int, gap: Vector2, y := 0.0) -> Vector3:
	return Vector3((i % across - (across - 1) * 0.5) * gap.x, y, (i / across) * gap.y)


## A burst of each family, in the colors of the first recipe that uses it.
func _motes() -> void:
	_look(13.5)
	var i := 0
	for m: String in AbilityFx.MOTIFS:
		var rec := {"color": Color("7FB8FF"), "accent": Color("FFE0A0"), "motif": m}
		for key: String in FxCatalog.RECIPES:
			if FxCatalog.RECIPES[key][2] == m:
				rec = FxCatalog.recipe(key)
				break
		var root := Node3D.new()
		_stage.add_child(root)
		root.position = _spot(i, 13, Vector2(1.45, 2.1), 0.9) - Vector3(0, 0, 4.6)
		AbilityFx.burst(root, Vector3.ZERO, rec, 0.7)
		AbilityFx.flash(root, Vector3.ZERO, rec.color, 0.8, 0.25)
		i += 1


func _npc() -> void:
	_look(9.5)
	var tc := Game.team_color(Game.TEAM_BLUE)
	var i := 0
	for id: String in ["melee", "cannon", "minor_a", "minor_b", "minor_c", "major", "sentinel", "raider", "scrap_scout", "salvage_last"]:
		NpcFx.death(_stage, _spot(i, 5, Vector2(2.6, 2.7)) - Vector3(0, 0, 3.4), id, tc if i < 2 else DarkRelay.NEBULA, 0.55)
		i += 1
	for id: String in ["melee", "sentinel", "raider", "scrap_scout"]:
		NpcFx.hit(_stage, _spot(i, 5, Vector2(2.6, 2.7)) - Vector3(0, 0, 3.4), tc, 0.5, id)
		i += 1
	NpcFx.muzzle(_stage, _spot(i, 5, Vector2(2.6, 2.7), 0.8) - Vector3(0, 0, 3.4), tc, 0.5, true)


## Each flies past from left to right, one lane apiece.
func _shots() -> void:
	_look(9.0)
	AbilityFx.viewer_team = Game.TEAM_BLUE
	for i in 6:
		for side in 2:
			var team := Game.TEAM_BLUE if side == 0 else Game.TEAM_RED
			var from: Unit
			if i < 2:
				var m := Minion.new()
				m.configure(["caster", "cannon"][i], team)
				from = m
			else:
				from = Tower.new()
				from.team = team
			from.set_process(false)
			from.visible = false
			_stage.add_child(from)
			var z := -3.6 + 1.0 * i
			from.global_position = Vector3(-30, 0, z)
			var to := Champion.new()
			to.apply_data(load("res://data/bloom.tres"), 1 - team)
			to.set_process(false)
			to.visible = false
			_stage.add_child(to)
			to.global_position = Vector3(2.5 + 7.0 * side, 0, z)
			var shot := Projectile.new()
			shot.visual_only = true
			shot.setup(from, to, 0.0, 13.0, Game.team_color(team))
			if i > 2:
				shot.ramp_stage = i - 3
			add_child(shot)
			shot.global_position = Vector3(-6.3 + 6.5 * side, 1.0, z)
	# The plain heads of AbilityFx, standing still.
	var k := 0
	for shape: String in ["orb", "lance", "bolt", "knife", "spear", "wave", "disc", "star"]:
		var head := Node3D.new()
		_stage.add_child(head)
		head.rotation.y = PI / 2.0
		head.position = _spot(k, 8, Vector2(1.7, 1), 1.0) + Vector3(0, 0, 3.1)
		AbilityFx._shape(head, {"key": "", "shape": shape, "color": Color("7FB8FF"), "accent": Color("FFE0A0"), "motif": "rails"}, 0.6)
		k += 1


func _swings() -> void:
	_look(8.0)
	var i := 0
	for id: String in ["glass", "equinox", "shear", "salvor", "summit", "torque", "breach", "coil", "hush", "albedo", "comet", "lagrange"]:
		var rec := FxCatalog.recipe("passive:" + id)
		var c: ChampionData = load("res://data/%s.tres" % id)
		rec["nrg"] = c.champion_class in AttackFx.NRG_CLASSES
		rec["style"] = AttackFx.STYLES.get(id, "slash")
		rec["hand"] = false
		var pivot := Node3D.new()
		_stage.add_child(pivot)
		pivot.position = _spot(i, 6, Vector2(2.1, 2.6), 1.0) - Vector3(0.6, 0, 1.6)
		pivot.rotation.y = PI / 2.0
		match rec.style:
			"thrust":
				AttackFx._thrust(pivot, rec, 1.7)
			"bash":
				AttackFx._bash(pivot, rec, 1.7)
			_:
				AttackFx._sweep(pivot, rec, 1.7)
		i += 1


func _puffs() -> void:
	_look(9.0)
	var i := 0
	for c: Array in [["8A7F6E", "E6DCC8"], ["8FA9BD", "FFFFFF"], ["6A4F8E", "D9B8FF"], ["33343A", "8C8C94"]]:
		for look: Dictionary in [{}, {"dense": 0.9}]:
			var root := Node3D.new()
			_stage.add_child(root)
			root.position = _spot(i, 4, Vector2(3.2, 3.4)) - Vector3(0, 0, 1.6)
			PuffFx.burst(root, Color(c[0]), Color(c[1]), PuffFx.ring(9, 0.5, 0.9, 1.6, 0.8), 0.8, 0.7, look)
			i += 1


## The same skillshots from both teams, to tell whose is whose at a glance.
func _teams() -> void:
	_look(13.0)
	AbilityFx.viewer_team = Game.TEAM_BLUE
	var i := 0
	for key: String in ["vela:Q", "beepis:Q", "flashpoint:W", "sharkbite:Q", "photon:Q", "comet:Q", "lodestar:Q"]:
		for side in 2:
			var shot := Skillshot.new()
			shot.visual_only = true
			shot.fx_style = key
			var who := Champion.new()
			var id := key.get_slice(":", 0)
			who.apply_data(load("res://data/%s.tres" % id), Game.TEAM_BLUE if side == 0 else Game.TEAM_RED)
			who.set_process(false)
			who.visible = false
			_stage.add_child(who)
			var a: AbilityData = who.abilities[key.get_slice(":", 1)]
			shot.setup(who, Vector3(1 - 2 * side, 0, 0), 0.0, 9.0, 30.0, a.width, a)
			_stage.add_child(shot)
			shot.global_position = Vector3(-9.0 + 18.0 * side, 1.0, -5.0 + 1.75 * i)
		i += 1
