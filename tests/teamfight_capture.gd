extends Node
## Records short clips of real bot teamfights, so fights can be reviewed
## without playing. All champions are bots (yours too). The match runs
## fast with drawing off until champions of two teams bunch up, then it
## draws at normal speed, keeps the last few seconds, and saves a clip when
## a real fight breaks out (a takedown or heavy damage). Needs a window (it
## doesn't run with --headless). Use --fixed-fps so every frame is the same
## game step however slow the machine draws. From the project folder:
##   godot --path . --fixed-fps 30 res://tests/teamfight_capture.tscn -- out=/tmp/fights map=prime clips=4
## Options: out= (folder), map=prime|delta (The Delta plays 3v3v3),
##   clips=N (default 4), from=MIN (game minute to start looking, default 8),
##   until=MIN (give up at this game minute, default 30), zoom=F (camera
##   zoom, default 1.35), hud=1 (keep the HUD; hidden by default),
##   min=N (champions in a group before it counts as a fight, default 5),
##   cine=1 (title screen look: a lower, closer camera that drifts slowly
##   around the fight and keeps it off the middle, where the menu sits, with
##   health bars and name plates hidden), blue=a,b,c / red=... / green=...
##   (pick the Voyagers on a team by file name in data/, e.g. blue=lagrange,sable;
##   the default rosters come from data/match_setup.tres), seed=N (fixed
##   random seed), dmg=N (damage that saves a fight with no takedown,
##   default 1800).
## Writes <out>/fight_NN/frame_NNNNN.png plus fight_NN/info.txt, then quits.
## Turn the frames into video with ffmpeg (see info.txt).

const PRE_SECONDS := 3.0
const TAIL_SECONDS := 1.5
const MAX_SECONDS := 14.0
const MIN_SECONDS := 4.0
const GATHER_RADIUS := 22.0
const FIGHT_RADIUS := 12.0
const GAP_AFTER_CLIP := 25.0
const FF_SCALE := 2.0

var _out := "user://teamfights"
var _map := MatchSetup.MAP_PRIME
var _clips := 4
var _from := 8.0 * 60.0
var _until := 30.0 * 60.0
var _zoom := 1.35
var _keep_hud := false
var _min_champs := 5
var _cine := false
## Team picks from blue=/red=/green= (file names in data/), by team index.
var _picks := {}
## Damage that makes a fight with no takedown worth saving (dmg=).
var _big_damage := 1800.0
## Cinematic camera (cine=1): offset from the fight's center, and field of view.
const CINE_OFFSET := Vector3(0, 11.5, 14.0)
const CINE_FOV := 40.0
const CINE_SWING := 0.35   ## Radians the camera drifts around the fight per clip.
var _cine_cam: Camera3D
var _cine_angle := 0.0
## Ground units the camera aims beside the fight, and which side (-1 or 1).
const CINE_SIDE_SHIFT := 4.0
var _cine_side := 1.0
## Smoothed point the cinematic camera looks at, and how fast it is moving.
const CINE_DEAD_ZONE := 1.0   ## Ground units the fight can shift before the camera follows.
const CINE_MAX_SPEED := 5.0   ## Fastest the camera glides, in ground units a second.
var _cine_look := Vector3.INF
var _cine_vel := Vector3.ZERO

var _fps := 30.0
var _saved := 0
var _ended := false
# Champion takedowns near the fight being watched (lambdas capture locals by value).
var _deaths := 0
var _focus := Vector3.ZERO


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var v := a.get_slice("=", 1)
		if a.begins_with("out="):
			_out = v
		elif a.begins_with("map="):
			_map = v
		elif a.begins_with("clips="):
			_clips = v.to_int()
		elif a.begins_with("from="):
			_from = v.to_float() * 60.0
		elif a.begins_with("until="):
			_until = v.to_float() * 60.0
		elif a.begins_with("zoom="):
			_zoom = v.to_float()
		elif a.begins_with("hud="):
			_keep_hud = v == "1"
		elif a.begins_with("min="):
			_min_champs = v.to_int()
		elif a.begins_with("cine="):
			_cine = v == "1"
		elif a.begins_with("dmg="):
			_big_damage = v.to_float()
		elif a.begins_with("seed="):
			seed(v.to_int())
		elif a.begins_with("blue=") or a.begins_with("red=") or a.begins_with("green="):
			var team := ["blue", "red", "green"].find(a.get_slice("=", 0))
			var list := []
			for id in v.split(",", false):
				var path := "res://data/%s.tres" % id.strip_edges()
				var c = load(path) if ResourceLoader.exists(path) else null
				if c is ChampionData:
					list.append(c)
				else:
					print("CAPTURE WARN: no Voyager at %s" % path)
			_picks[team] = list
	DirAccess.make_dir_recursive_absolute(_out)
	_start.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _start() -> void:
	reparent(get_tree().root)
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var setup: MatchSetup = load("res://data/match_setup.tres")
	if _map == MatchSetup.MAP_DELTA:
		setup.mode = MatchSetup.Mode.THREE_TEAMS
		Game.picked_team_size = MatchSetup.THREE_TEAM_SIZE
	else:
		setup.mode = MatchSetup.Mode.CLASSIC
		Game.picked_team_size = 5
	for team in _picks:
		match team:
			0: setup.blue_team = _picks[team]
			1: setup.red_team = _picks[team]
			2: setup.green_team = _picks[team]
	Game.picked_champion = setup.blue_team[0]
	get_tree().change_scene_to_file("res://main.tscn")
	# The match builds over several frames behind the loading screen.
	for i in 900:
		await get_tree().process_frame
		if Game.player != null and get_tree().root.find_children("*", "MatchLoading", true, false).is_empty():
			break
	if Game.player == null or Game.world == null:
		print("CAPTURE FAIL: the match did not start")
		get_tree().quit(1)
		return
	var world = Game.world
	world.add_child(world._new_bot(Game.player, 0))
	Game.match_ended.connect(func(_t): _ended = true)
	_reveal_map()
	print("teamfight_capture: %s, %d teams, saving to %s" % [Game.map_name(), Game.teams().size(), _out])
	await _hunt()
	print("teamfight_capture: saved %d clips" % _saved)
	get_tree().quit(0)


## No fog: the clips should show both sides.
func _reveal_map() -> void:
	for t in 3:
		Game.vision.reveal_all_until[t] = 1.0e9
	for n in get_tree().root.find_children("*", "FogOverlay", true, false):
		n.visible = false
		n.process_mode = Node.PROCESS_MODE_DISABLED
		for m in n.get("tinted"):
			if is_instance_valid(m):
				m.set_shader_parameter("fog_alpha", 0.0)
	if not _keep_hud:
		for n in get_tree().root.find_children("*", "Hud", true, false):
			n.visible = false
	var cam: CameraRig = Game.camera
	cam.follow = null
	cam.locked = false
	cam.zoom = _zoom
	if _cine:
		_cine_cam = Camera3D.new()
		_cine_cam.fov = CINE_FOV
		Game.world.add_child(_cine_cam)
		_cine_cam.make_current()


## Places the cinematic camera on `focus`, drifting a little each frame.
func _aim_cine(focus: Vector3, dt: float) -> void:
	_cine_angle += CINE_SWING / MAX_SECONDS * dt
	# Glide after the fight instead of snapping to it: small shifts of the
	# fight's center are ignored, and the camera eases toward bigger ones at
	# a capped speed, speeding up and slowing down gently.
	if dt <= 0.0 or _cine_look == Vector3.INF:
		_cine_look = focus
		_cine_vel = Vector3.ZERO
	else:
		var gap := focus - _cine_look
		gap.y = 0.0
		var want := Vector3.ZERO
		if gap.length() > CINE_DEAD_ZONE:
			want = gap.normalized() * minf((gap.length() - CINE_DEAD_ZONE) * 0.9, CINE_MAX_SPEED)
		_cine_vel = _cine_vel.lerp(want, minf(1.0, dt * 2.5))
		_cine_look += _cine_vel * dt
	focus = _cine_look
	var off := CINE_OFFSET.rotated(Vector3.UP, _cine_angle)
	# The menu column covers the middle of the title screen, so the fight sits
	# in the left or right third (alternating clip to clip).
	var right := Vector3(off.z, 0, -off.x).normalized()
	var aim := focus + right * CINE_SIDE_SHIFT * _cine_side
	_cine_cam.look_at_from_position(aim + off, aim + Vector3(0, 1.0, 0), Vector3.UP)


## Hides health bars, name plates, range rings and the labels over objectives
## and decoys (such as "Reactor contested") for title screen clips.
func _hide_overheads() -> void:
	for u in Game.units:
		if not is_instance_valid(u):
			continue
		for k in ["_bar_root", "_name_label", "_cd_label", "_mana_root", "_range_ring"]:
			var n = u.get(k)
			if n is Node3D and is_instance_valid(n):
				n.visible = false
	for l in get_tree().root.find_children("*", "Label3D", true, false):
		var owner_node = l.get_parent()
		if owner_node is CaptureReactor or owner_node is Decoy or owner_node is RelayCell:
			l.visible = false


func _champs() -> Array:
	var out := []
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion and u.alive and not Game.in_arena(u.global_position):
			out.append(u)
	return out


## The biggest group of champions around one champion within `radius`, if
## it holds at least two teams: {center, units, teams, count}. Else {}.
func _cluster(radius: float) -> Dictionary:
	var champs := _champs()
	var best := {}
	for c in champs:
		var group := []
		var teams := {}
		var center := Vector3.ZERO
		for o in champs:
			if Game.flat_dist(c.global_position, o.global_position) <= radius:
				group.append(o)
				teams[o.team] = teams.get(o.team, 0) + 1
				center += o.global_position
		if teams.size() < 2:
			continue
		if best.is_empty() or group.size() > best.count:
			best = {"center": center / group.size(), "units": group, "teams": teams, "count": group.size()}
	return best


## A group big enough to be worth watching: a fight (see _fighting).
func _gathering(c: Dictionary) -> bool:
	return _fighting(c)


## A real teamfight: min= or more champions (5 by default), at least two on
## each of two teams.
func _fighting(c: Dictionary) -> bool:
	if c.is_empty() or c.count < _min_champs:
		return false
	var sides := 0
	for t in c.teams:
		if c.teams[t] >= 2:
			sides += 1
	return sides >= 2


func _hunt() -> void:
	var cam: CameraRig = Game.camera
	var next_look := _from
	while _saved < _clips and Game.match_time < _until and not _ended:
		# Fast forward without drawing until a group forms.
		RenderingServer.render_loop_enabled = false
		get_tree().root.disable_3d = true
		Engine.time_scale = FF_SCALE
		var c := {}
		var wall := Time.get_ticks_msec()
		var minute := int(Game.match_time / 60.0)
		while Game.match_time < _until and not _ended:
			await get_tree().process_frame
			if int(Game.match_time / 60.0) != minute:
				minute = int(Game.match_time / 60.0)
				print("  game minute %d (%.1f s wall)" % [minute, (Time.get_ticks_msec() - wall) / 1000.0])
			if Game.match_time < next_look:
				continue
			c = _cluster(GATHER_RADIUS)
			if _gathering(c):
				break
		if _ended or Game.match_time >= _until:
			break
		# Watch at normal speed, keeping the last few seconds of frames.
		Engine.time_scale = 1.0
		RenderingServer.render_loop_enabled = true
		get_tree().root.disable_3d = false
		var focus: Vector3 = c.center
		cam.peek_at(focus)
		if _cine:
			_cine_angle = randf_range(-0.6, 0.6)
			_cine_side = 1.0 if _saved % 2 == 0 else -1.0
			_aim_cine(focus, 0.0)
			_hide_overheads()
		await _frames(2)
		var buffer: Array[Image] = []
		var keep := int(PRE_SECONDS * _fps)
		var recording := false
		var rec_frames := 0
		var calm := 0.0
		var damage := 0.0
		var t0 := Game.match_time
		var hp_before := {}
		var last_hit := {}
		_deaths = 0
		var on_death := func(u, _k):
			if is_instance_valid(u) and u.is_champion and Game.flat_dist(u.global_position, _focus) < FIGHT_RADIUS * 1.5:
				_deaths += 1
		Game.unit_died.connect(on_death)
		while not _ended:
			await get_tree().process_frame
			var dt := 1.0 / _fps
			c = _cluster(FIGHT_RADIUS if recording else GATHER_RADIUS)
			# Damage taken by champions near the fight this frame. The camera
			# follows the champions hit in the last second and a half.
			var hit_sum := Vector3.ZERO
			var hit_n := 0
			for u in _champs():
				if Game.flat_dist(u.global_position, focus) < FIGHT_RADIUS * 1.6:
					var prev: float = hp_before.get(u, u.hp)
					if u.hp < prev:
						damage += prev - u.hp
						last_hit[u] = Game.match_time
					hp_before[u] = u.hp
					if Game.match_time - last_hit.get(u, -99.0) < 1.5:
						hit_sum += u.global_position
						hit_n += 1
			var target: Vector3 = hit_sum / hit_n if hit_n >= 2 else (c.center if not c.is_empty() else focus)
			focus = focus.lerp(target, 0.05)
			cam.peek_at(focus)
			_focus = focus
			if _cine:
				_aim_cine(focus, dt)
				_hide_overheads()
			var img := get_viewport().get_texture().get_image()
			buffer.append(img)
			if not recording:
				if buffer.size() > keep:
					buffer.pop_front()
				if _deaths > 0 or damage > 900.0:
					recording = true
					rec_frames = buffer.size()
					t0 = Game.match_time
				elif not _gathering(c):
					calm += dt
					if calm > 4.0:
						break
				else:
					calm = 0.0
				continue
			rec_frames += 1
			var length := rec_frames / _fps
			if _fighting(c) or _deaths == 0 and _gathering(c):
				calm = 0.0
			else:
				calm += dt
			if length >= MAX_SECONDS or (calm >= TAIL_SECONDS and length >= MIN_SECONDS):
				break
		Game.unit_died.disconnect(on_death)
		cam.end_peek()
		if recording and ((_deaths > 0 and damage > 900.0) or damage > _big_damage):
			_save(buffer, t0, _deaths, damage, last_hit)
			next_look = Game.match_time + GAP_AFTER_CLIP
		else:
			print("  skipped a skirmish at %s (deaths %d, damage %.0f)" % [_clock(Game.match_time), _deaths, damage])
			next_look = Game.match_time + 5.0
		buffer.clear()
	Engine.time_scale = 1.0
	RenderingServer.render_loop_enabled = true


func _save(frames: Array[Image], t0: float, deaths: int, damage: float, fighters: Dictionary) -> void:
	_saved += 1
	var dir := "%s/fight_%02d" % [_out, _saved]
	DirAccess.make_dir_recursive_absolute(dir)
	for i in frames.size():
		frames[i].save_png("%s/frame_%05d.png" % [dir, i])
	# The champions in the fight, by team, for the menu caption.
	var sides := {}
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion and fighters.has(u):
			if not sides.has(u.team):
				sides[u.team] = []
			sides[u.team].append(u.data.display_name)
	var f := FileAccess.open(dir + "/info.txt", FileAccess.WRITE)
	f.store_line("%s, fight at %s game time, %d frames (%.1f s), takedowns %d, damage %.0f"
		% [Game.map_name(), _clock(t0), frames.size(), frames.size() / _fps, deaths, damage])
	for t in Game.teams():
		f.store_line("team %d: %s" % [t, ", ".join(sides.get(t, []))])
	f.store_line("ffmpeg -framerate 30 -i frame_%05d.png -c:v libx264 -pix_fmt yuv420p fight.mp4")
	f.close()
	print("  saved fight_%02d: %s at %s, %.1f s, takedowns %d, damage %.0f"
		% [_saved, Game.map_name(), _clock(t0), frames.size() / _fps, deaths, damage])


func _clock(t: float) -> String:
	return "%d:%02d" % [int(t) / 60, int(t) % 60]
