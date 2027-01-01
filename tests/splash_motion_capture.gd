extends Node
## Films moving splash art (ui/splash_motion.gd) as numbered pictures. Needs a
## display:
##   godot --path . --fixed-fps 24 res://tests/splash_motion_capture.tscn -- out=/tmp/film show=zerus,corona seconds=3
## show=    Voyager or skin ids, drawn side by side (up to four), or
##          "loading" for the 5v5 loading screen, "select" for Voyager
##          select.
## still    leaves the motion off, to compare.
## start=   seconds to skip first.
## Make a film of it: ffmpeg -framerate 24 -i /tmp/film/%03d.jpg film.mp4

const LINEUP := [["zerus", "corona", "equinox", "vesper", "lumen"], ["cinder", "corvid", "geyser", "wane", "ion"]]
const PICKS := ["zerus", "crucible", "corona"]


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := "/tmp/film"
	var show := "zerus"
	var seconds := 2.0
	var start := 1.0
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			out = arg.substr(4)
		elif arg.begins_with("show="):
			show = arg.substr(5)
		elif arg.begins_with("seconds="):
			seconds = float(arg.substr(8))
		elif arg.begins_with("start="):
			start = float(arg.substr(6))
		elif arg == "still":
			Display.splash_motion = false
	DirAccess.make_dir_recursive_absolute(out)
	var layer := CanvasLayer.new()
	add_child(layer)
	var each := Callable()
	if show == "loading":
		var cards := LoadingCards.new()
		layer.add_child(cards)
		cards.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		cards.caption = "Preparing Voyager Models"
		cards.populate(LINEUP.map(func(row: Array) -> Array: return row.map(_data)), MatchSetup.MAP_PRIME)
		each = func(t: float) -> void: cards.refresh_progress(clampi(int((t - start) / seconds * 130.0), 0, 100))
	elif show == "select":
		# The real Voyager select screen, on its way through a few picks.
		get_tree().current_scene = null
		Game.picked_champion = null
		get_tree().change_scene_to_file("res://main.tscn")
		for f in 10:
			await get_tree().process_frame
		var select: ChampionSelect = get_tree().root.find_children("*", "ChampionSelect", true, false)[0]
		for i in select._mode_pick.item_count:
			if int(select._mode_pick.get_item_metadata(i)) == 5:
				select._mode_pick.select(i)
				select._mode_pick.item_selected.emit(i)
		var ids: Array = select._champions.map(func(d: ChampionData) -> String: return d.resource_path.get_file().get_basename())
		each = func(t: float) -> void:
			var pick: int = ids.find(PICKS[clampi(int((t - start) / seconds * PICKS.size()), 0, PICKS.size() - 1)])
			if select._selected != pick:
				select._select(pick)
	else:
		var row := HBoxContainer.new()
		layer.add_child(row)
		row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		for id in show.split(","):
			var art := TextureRect.new()
			art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			art.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var skin: String = id if VoyagerSkins.catalog().has(id) else ""
			var d := _data(VoyagerSkins.catalog()[id]["voyager"] if skin != "" else id)
			art.texture = AbilityIcons.splash(d, skin)
			row.add_child(art)
			SplashMotion.on(art, d, skin)
	var t := 0.0
	var n := 0
	while t < start + seconds:
		if each.is_valid():
			each.call(t)
		await RenderingServer.frame_post_draw
		if t >= start:
			get_viewport().get_texture().get_image().save_jpg("%s/%03d.jpg" % [out, n], 0.92)
			n += 1
		t += get_process_delta_time()
	print("%d pictures in %s" % [n, out])
	get_tree().quit()


func _data(id: String) -> ChampionData:
	return load("res://data/%s.tres" % id)
