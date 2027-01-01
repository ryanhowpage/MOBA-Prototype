extends Node3D
## Marks and status effects on a bare deck, seen from the match camera at the
## size they have on a 1080p screen. Quick on a machine without a graphics card:
##   xvfb-run -a godot --path . --audio-driver Dummy --rendering-driver vulkan \
##     --fixed-fps 30 res://tests/status_stage.tscn -- ids=stun,slow out=/tmp/status
## ids=all shows every status of StatusFx.IDS. Writes page_0.png, page_1.png...
## with cols x ROWS Voyagers a page. frames=60 also saves that many frames of
## each page as page_0_000.jpg, to make a video. zoom=2 looks closer.
## cols=4 puts fewer on a page, gap=3.5 closer together. film=135 instead films ids for that many frames as they come and go: marks
## fill up one by one, hold, stutter and run out; the rest switch on and off.
## who=rime,keel picks the Voyagers and skins=a,b their skins, in order.
## body=0 leaves out the ice and soot on the body itself (StatusBody).
## Every Voyager here is a puppet, so this is what an online client draws.

const ROWS := 2
const WHO := ["rivet", "bloom", "keel", "vesper", "rime", "coil"]

var _out := "/tmp/status"
var _ids: Array = []
var _frames_wanted := 0
var _zoom := 1.0
var _film := 0
var _cols := 5
var _gap := Vector2(4.2, 5.0)
var _who: Array = WHO
## Skin ids worn by them in order ("" for none).
var _skins: Array = []
var _main: Node


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
		elif a.begins_with("ids="):
			_ids = Array(a.substr(4).split(","))
		elif a.begins_with("frames="):
			_frames_wanted = a.substr(7).to_int()
		elif a == "body=0":
			StatusBody.on = false
		elif a.begins_with("who="):
			_who = Array(a.substr(4).split(","))
		elif a.begins_with("skins="):
			_skins = Array(a.substr(6).split(","))
		elif a.begins_with("cols="):
			_cols = a.substr(5).to_int()
		elif a.begins_with("gap="):
			_gap.x = a.substr(4).to_float()
		elif a.begins_with("film="):
			_film = a.substr(5).to_int()
		elif a.begins_with("zoom="):
			_zoom = a.substr(5).to_float()
	if _ids == ["all"]:
		_ids = StatusFx.IDS.duplicate()
	DirAccess.make_dir_recursive_absolute(_out)
	get_window().size = Vector2i(1280, 720)
	Game.reset()
	Game.world = self
	_build_deck()
	var per := _cols * ROWS
	for page in ceili(float(_ids.size()) / per):
		await _shoot(page, _ids.slice(page * per, (page + 1) * per))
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
	# The match camera (CameraRig, 50 degrees on 1080 lines), cropped to 720.
	cam.fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(25.0)) * 720.0 / 1080.0 / _zoom))
	add_child(cam)
	cam.global_position = CameraRig.BASE_OFFSET
	cam.look_at(Vector3.ZERO)
	cam.make_current()
	Game.camera = cam


func _shoot(page: int, ids: Array) -> void:
	var all := []
	for i in ids.size():
		var c := Champion.new()
		if not _skins.is_empty() and _skins[i % _skins.size()] != "":
			c.set_meta("skin", _skins[i % _skins.size()])
		c.apply_data(load("res://data/%s.tres" % _who[i % _who.size()]), Game.TEAM_RED if i % 2 else Game.TEAM_BLUE)
		add_child(c)
		c.puppet = true
		c.global_position = Vector3((i % _cols - (_cols - 1) * 0.5) * _gap.x, 0, (i / _cols - ((ids.size() - 1) / _cols) * 0.5) * _gap.y)
		c.rotation.y = 0.5
		# The plate shows statuses in words too: keep the test name off it.
		c.unit_name = ids[i].get_slice("@", 1).replace("_", " ") if "@" in ids[i] else ids[i]
		if _film == 0:
			StatusStage.put(c, ids[i])
		FxDirector.dress_unit(c, true)
		all.append(c)
	if _film > 0:
		await _roll(ids, all)
	for i in 24 if _film == 0 else 0:
		await get_tree().process_frame
	for i in maxi(_frames_wanted, 1):
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		if i == 0:
			img.save_png("%s/page_%d.png" % [_out, page])
		if _frames_wanted > 0:
			img.save_jpg("%s/page_%d_%03d.jpg" % [_out, page, i], 0.92)
		await get_tree().process_frame
	print("page %d: %s" % [page, ", ".join(ids)])
	for c in all:
		c.queue_free()
	await get_tree().process_frame


## Films every id coming and going, with its name under it.
func _roll(ids: Array, all: Array) -> void:
	for i in ids.size():
		var label := Label3D.new()
		label.text = str(ids[i]).get_slice("@", 1).replace("_", " ") if "@" in ids[i] else ids[i]
		label.font_size = 52
		label.outline_size = 16
		label.pixel_size = 0.008
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.no_depth_test = true
		add_child(label)
		label.global_position = all[i].global_position + Vector3(0, 0, 2.0)
	for f in _film:
		var now := f / 30.0
		for i in ids.size():
			var u = all[i]
			u._name_label.text = ""
			var id: String = ids[i].get_slice("@", 0)
			if ":" in id:
				# One more every 0.7 s, then the full set until it runs out.
				var full := int(id.get_slice(":", 2))
				var n := clampi(int((now - 0.2) / 0.7) + 1, 0, full) if now > 0.2 else 0
				var left := 0.2 + 0.7 * full + 2.6 - now
				u.set_meta(MarkFx.META, [[id.get_slice(":", 0), n, full, Game.match_time + left, null]] if n > 0 and left > 0.0 else [])
			else:
				var on := fposmod(now - 0.4, 2.6) < 1.9 and now > 0.4
				if on != u.get_meta("stage_on", false):
					u.set_meta("stage_on", on)
					StatusStage.put(u, id, 1.0e6 if on else 0.0)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/film_%03d.jpg" % [_out, f], 0.93)
		await get_tree().process_frame


## Puts one status on a puppet the way the server's messages do.
class StatusStage:
	static func put(u, id: String, far := 1.0e6) -> void:
		# Several at once, for example stun+bite:2:3.
		if id.contains("+"):
			var rows := []
			for part in id.split("+"):
				put(u, part, far)
				if part.contains(":"):
					rows.append_array(u.get_meta(MarkFx.META))
			if not rows.is_empty():
				u.set_meta(MarkFx.META, rows)
			return
		# A mark: kind:count:full count:seconds left, for example bite:2:3:8.
		if id.contains(":"):
			var part := id.split(":")
			u.set_meta(MarkFx.META, [[part[0], int(part[1]), int(part[2]), Game.match_time + float(part[3]) if part.size() > 3 else -1.0, null]])
			return
		match id:
			"stun": u.stun_time = far
			"slow":
				u.slow_time = far
				u.slow_pct = 0.3
			# Ice: a slow or stun from Rime, Comet or Oort (StatusBody).
			"chilled":
				put(u, "slow", far)
				u.set_meta("sx", StatusFx.SX_CHILLED if far > 0.0 else 0)
			"frozen":
				put(u, "stun", far)
				u.set_meta("sx", StatusFx.SX_FROZEN if far > 0.0 else 0)
			"silence": u.silence_time = far
			"stasis": u.stasis_time = far
			"shield":
				u.shield = 200.0
				u.shield_time = far
			"burn": u.burn_time = far
			"wounds": u.wounded_time = far
			"jammed": u.jam_time = far
			"haste": u.haste_time = far
			"revealed": u.revealed_until = far
			"empowered": u.empower_time = far
			"amplified": u.amplify_time = far
			"guarded": u.guard_time = far
			"immune": u.cc_immune_time = far
			"regen": u.hot_time = far
			"blinded": u.blind_time = far
			"leashed": u.leash_time = far
			"sight_capped": u.sight_cap_time = far
			"grounded": u.grounded_time = far
			"marked": u.mark_time = far
			"hunted": u.hunted_time = far
			"branded": u.brand_time = far
			"scattered": u.scatter_time = far
			"dissonant": u.passive_alternate = true
			"rooted": u.root_until = far
			"airborne": u.airborne_until = far
			"spellblade": u.set_meta("spellblade_until", far)
			"rhythm": u.set_meta("rhythm_until", far)
			"charged": u.charged_until = far
			"fortified": u.set_meta("sx", StatusFx.SX_FORTIFIED)
			"reinforced": u.set_meta("sx", StatusFx.SX_REINFORCED)
			"surging": u.set_meta("sx", StatusFx.SX_SURGING)
			"brood_prey": u.set_meta("druid_focus_end", far)
			_:
				if StatusFx.FLAGS2.has(id):
					u.set(StatusFx.FLAGS2[id][1], far)
