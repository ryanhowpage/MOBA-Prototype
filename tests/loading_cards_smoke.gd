extends Node
## Exercise the real match overlay. A rendered run can save a representative frame.
const PICKS = ["astronaut","capcom","payload","rivet","rover","coupler","geyser","hawser","glass","rime"]
var failures := 0

func _ready() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1

func lineup(teams: int, count: int) -> Array:
	var rows := []
	for t in teams:
		var row := []
		for i in count:
			row.append(load("res://data/%s.tres" % PICKS[t*count+i]))
		rows.append(row)
	return rows

func run() -> void:
	var overlay := MatchLoading.new()
	add_child(overlay)
	for mode in [[2,5,MatchSetup.MAP_PRIME],[3,3,MatchSetup.MAP_DELTA],[2,1,MatchSetup.MAP_SPIRE]]:
		var rows := lineup(mode[0],mode[1])
		var started := Time.get_ticks_usec()
		overlay.lineups(rows,mode[2])
		print("LOADING_CARDS_BUILD_MS ",(Time.get_ticks_usec()-started)/1000.0)
		await overlay.step(68,"Building Map")
		var cards := overlay.cards
		check(cards.seats.size() == mode[0] and cards.overall == 68 and cards.caption == "Building Map", "row count, caption and slowest player match")
		cards.set_anchors_preset(Control.PRESET_TOP_LEFT)
		for viewport_size in [Vector2(1280,720),Vector2(3840,2160)]:
			cards.size = viewport_size
			var bounds := Rect2(Vector2.ZERO,viewport_size)
			var count := 0
			var valid := true
			for t in cards.seats.size():
				for i in cards.seats[t].size():
					var card: LoadingCards.Seat = cards.seats[t][i]
					count += 1
					valid = valid and card.tooltip_text == rows[t][i].display_name and card.picture.image != null
					valid = valid and card.percent == 68 and bounds.encloses(card.get_rect()) and card.spells.size() == 2
					valid = valid and (card.mine if t == 0 and i == 0 else card.who == "Bot")
			check(valid and count == mode[0]*mode[1], "%d named cards fit %s" % [count,viewport_size])
	var net := DedicatedServer.new()
	var rows := lineup(2,5)
	net.lobby = {"team_size":5,"seat":0,"team":0,"seats":[[{"name":"Pilot","peer":2}],[{"name":"Nova","peer":3}]]}
	net.seat_load_progress = PackedByteArray([83,100,100,100,100,57,100,100,100,100])
	var picks := []
	for row in rows:
		var team := []
		for d in row:
			team.append({"spells":Spells.default_ids(d.champion_class),"relics":Relics.default_loadout(d.champion_class).map(func(r): return r.id)})
		picks.append(team)
	net.draft_state = {"teams":picks}
	overlay.connection = net
	overlay.lineups(rows,MatchSetup.MAP_PRIME)
	overlay.cards.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await overlay.step(83,"Building Map")
	check(overlay.cards.overall == 57 and overlay.cards.seats[0][1].percent == 100, "online bots are ready and the slowest human controls overall progress")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture=") and DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			check(get_viewport().get_texture().get_image().save_png(arg.trim_prefix("--capture=")) == OK, "saved rendered match loading screen")
	net.replaying = true
	overlay.lineups(rows,MatchSetup.MAP_PRIME)
	await overlay.step(49,"Building Map")
	check(overlay.cards.overall == 49 and overlay.cards.seats[1][0].percent == 49, "replay uses local loading progress")
	overlay.free()
	net.free()
	get_tree().quit(int(failures != 0))
