extends Node
## Pictures of captain drafts from a made-up draft, no service needed: the
## tab, the waiting room, First Selection, the board, what comes after a draft
## and a lost connection. Needs a display, not --headless:
##   godot --path . --resolution 1600x900 res://tests/captain_draft_screenshot.tscn -- /tmp/shots
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

const Service := preload("res://tests/fixtures/accounts/draft_service.gd")
const Account := preload("res://tests/voyager_unlock_screenshot.gd")

var _dir := "user://"
var _failures := 0
var _service := Service.new()
var _page: CaptainDraft


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_dir = args[0]
	DirAccess.make_dir_recursive_absolute(_dir)
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	_failures += int(not ok)


func _look() -> void:
	while _page.drafts._busy:
		await get_tree().process_frame
	await _page.drafts.look()


## Takes a picture and checks that everything is inside the window.
func _shot(file: String) -> void:
	for f in 6:
		await get_tree().process_frame
	await get_tree().create_timer(0.2).timeout
	await RenderingServer.frame_post_draw
	var view := get_viewport().get_visible_rect()
	get_viewport().get_texture().get_image().save_png(_dir.path_join("%s_%dx%d.png" % [file, view.size.x, view.size.y]))
	var out: Array[String] = []
	for b: Button in get_tree().root.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and not b.get_parent() is HFlowContainer and not view.grow(1).encloses(b.get_global_rect()):
			var scrolls := false
			var up := b.get_parent()
			while up != null:
				scrolls = scrolls or up is ScrollContainer
				up = up.get_parent()
			if not scrolls:
				out.append(b.text)
	_check(out.is_empty(), "%s: every button is inside the window %s" % [file, out])


func _pick(ids: Array) -> void:
	for id in ids:
		_service.lock(id)


func _run() -> void:
	Account.sign_in()
	OS.set_environment("RELAY_ACCOUNTS_URL", "http://127.0.0.1:1")
	var menu: MainMenu = load("res://menu.tscn").instantiate()
	add_child(menu)
	menu.open_collection(CollectionScreen.DRAFT)
	var tool: DraftTool = menu._collection.page(CollectionScreen.DRAFT)
	_page = tool.captain
	_page.drafts.stand_in = _service.answer
	var now := Time.get_unix_time_from_system()
	_service.rows = [
		{"code": "K7RQ4M", "opponent": "Driftwood", "format": "t5", "best": 5.0, "fearless": true, "phase": "draft", "game": 2.0, "wins": [1.0, 0.0], "your_turn": true, "done": false, "at": now},
		{"code": "ABCDEF", "opponent": "Kestrel77", "format": "t5", "best": 1.0, "fearless": false, "phase": "done", "game": 1.0, "wins": [1.0, 0.0], "your_turn": false, "done": true, "at": now - 100000.0}]
	tool.show_tab(3)
	_page._code.text = "K7R"
	_page._show_code()
	await _shot("1_tab")

	_service.open()
	await _page.join("K7RQ4M")
	await _shot("2_room_alone")
	_service.foe_joins()
	_service.state.watching = ["NovaPilot"]
	_service.state.captains[0].ready = true
	await _look()
	await _shot("2_room")
	_service.begin(0)
	await _look()
	await _shot("3_selection")
	_service.choose("blue")
	_service.choose("second")
	var g1 := ["beepis", "ion", "kite", "epoch", "corvid", "coil", "vesper", "summit", "null", "chorus", "monolith", "lumen", "vigil", "rime", "glass", "quasar", "payload", "keel", "spall", "lagrange"]
	_pick(g1)
	_service.win(0)
	_service.begin(1)
	_service.choose("first")
	_service.choose("blue")
	_pick(["beepis", "kite", "corvid", "vigil", "accretor", "epoch", "tachyon", "coil", "kessler", "salvor", "flashpoint"])
	_service.state.captains[0].reserve = 48.0
	_service.state.left = 41.0
	await _look()
	_page.screen.hover("oort")
	await _shot("4_board")
	_page.screen.store.save_plan("Blue Side Dive", "t5", ["rime", "sable", "beepis", "ion", "rivet", "quasar", "coil", "vesper", "kessler", "oort", "hush", "glass", "ferrite", "keel"], "Ban the engage first.", {"team": 1, "series": 1})
	_page.screen._fill_plans()
	_page.screen.open_plan("Blue Side Dive")
	await _shot("4_board_plan")
	_page.screen.open_plan("")
	_page.screen.store.delete_plan("Blue Side Dive")
	_pick(["oort", "zerus"])
	_service.state.captains[1].here = false
	_service.state.captains[1].pause = 96.0
	_service.state.running = false
	_service.state.left = 19.0
	await _look()
	await _shot("5_lost")
	_service.state.captains[1].here = true
	_pick(["hawser", "sable", "ansible", "rivet", "hush", "bulkhead", "cadence"])
	await _look()
	await _shot("6_after")
	_page.screen._saying = true
	_page.screen._refresh()
	await _shot("6_after_say")
	_service.state["match"] = {"by": 1.0, "bots": false, "playing": false}
	await _look()
	await _shot("6_after_opened")
	_service.state["match"] = {"by": 0.0, "bots": true, "playing": true}
	_service.state.you = -1.0
	await _look()
	await _shot("6_after_watcher")
	_service.state.you = 0.0
	_service.state["match"] = null
	_service.state.claim = {"by": 1.0, "winner": 1.0}
	await _look()
	await _shot("6_after_claim")
	_service.win(1)
	await _look()
	await _shot("6_next")
	_service.state.phase = "done"
	_service.state.captains[0].wins = 3.0
	await _look()
	await _shot("7_done")
	print("\nALL PASSED: 0 failure(s)" if _failures == 0 else "\n%d FAILURE(S)" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)
