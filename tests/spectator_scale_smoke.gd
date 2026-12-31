extends Node
## Exercise the spectator panels without opening a network or caster window.
var failures := 0
var cases := 0


class ResultsProbe extends PostGameScreen:
	var footer := ""

	func _text(_font: Font, _at: Vector2, text: String, _fs: int, _col: Color, _align := HORIZONTAL_ALIGNMENT_LEFT, _width := -1.0) -> void:
		if "Items And Spells" in text:
			footer = text


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var net := DedicatedServer.instance(get_tree())
	var target := Champion.new()
	target.player_name = "WWWWWWWWWWWWWWWW"
	target.unit_name = "Salvage"
	var vp := SubViewport.new()
	add_child(vp)
	for map in [MatchSetup.MAP_PRIME, MatchSetup.MAP_SPIRE, MatchSetup.MAP_DELTA]:
		Game.map_id = map
		Game.team_count = 3 if map == MatchSetup.MAP_DELTA else 2
		Game.lanes.resize(1 if map == MatchSetup.MAP_SPIRE else 3)
		for mode in ["live", "replay", "caster"]:
			net.replaying = mode == "replay"
			var hud := SpectatorHud.new()
			vp.add_child(hud)
			hud._app = mode == "caster"
			hud.following = target
			hud.toggle_graph()
			hud._objectives.rows = [["Salvage Drones", 0], ["Salvage Hauler", 0], ["Relay Leviathan", 0]]
			hud._objectives._process(0)
			for resolution in [Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(3440, 1440)]:
				for percent in [90, 100, 150, 200]:
					vp.size = Vector2(resolution) * (100.0 / percent)
					for stream in [false, true]:
						hud._stream_set = true
						hud._stream_on = stream
						hud._process(0)
						for team in Game.teams():
							for i in (3 if Game.team_count == 3 else 5):
								hud._order.append({"team": team})
						hud._place_board()
						cases += 1
						if not _fits(hud, vp.size, mode, stream):
							failures += 1
							print("FAIL ", map, " ", mode, " ", resolution, " ", percent, "% stream=", stream)
			hud.hide()
			hud._stream.hide()
			hud.queue_free()
	target.free()
	print("Spectator layouts: ", cases, " cases, ", failures, " failures")
	Game.lanes.clear()
	for recorded in [false, true]:
		net.replaying = recorded
		for seconds in [5.0, 0.0]:
			net.results_time = seconds
			var screen := ResultsProbe.new()
			screen.online = true
			screen.my_team = -1
			screen.follow_results(net)
			add_child(screen)
			await get_tree().process_frame
			await get_tree().process_frame
			var hint := screen.footer
			var expected := "Next Draft In" if seconds > 0 else "Back To The Lobby"
			var valid := expected in hint
			if recorded:
				valid = "Draft" not in hint and "Lobby" not in hint
			if "Esc Opens The Menu" not in hint or not valid:
				failures += 1
				print("FAIL replay=", recorded, " results_time=", seconds, " footer=", hint)
			screen.free()
	print("Spectator smoke failures: ", failures)
	get_tree().quit(int(failures > 0))


func _fits(h: SpectatorHud, vp: Vector2, mode: String, stream: bool) -> bool:
	if stream:
		var sz := BroadcastBar.size_for(Game.team_count) if mode == "caster" else StreamBar.bar_size(Game.team_count)
		var width := sz.x * minf(1.0, vp.x / 1920.0)
		if not is_equal_approx(h._stream.get_global_rect().size.x, width) or not is_equal_approx(h._stream.get_global_rect().get_center().x, vp.x / 2):
			return false
	if mode == "caster":
		return h._follow_panel.get_global_rect().size.is_equal_approx(FollowPanel.SIZE)
	var bottom := vp.y - (ReplayPlayer.STRIP_HEIGHT if mode == "replay" else 0.0)
	var panels := [h._follow_panel, h._top, h._status, h._objectives, h._feed, h._graph, h._board, h._minimap, h._help]
	var used: Array[Rect2] = []
	if stream:
		used.append(h._stream.get_global_rect())
	for panel: Control in panels:
		var rect := panel.get_global_rect()
		if not Rect2(0, 0, vp.x, bottom).grow(0.1).encloses(rect):
			return false
		for other in used:
			if other.intersects(rect):
				return false
		used.append(rect)
	return vp != Vector2(1920, 1080) or h._follow_panel.get_global_rect().size.is_equal_approx(FollowPanel.SIZE)
