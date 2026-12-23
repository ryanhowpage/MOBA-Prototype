extends Node
## Smoke test: the DEV client's Join screen starts filled in with the cloud
## DEV server, even over an address saved before that server existed, and
## keeps an address the player picks afterwards. The main client starts on
## the LIVE server instead.
##   godot --headless --path . res://tests/beta_address_smoke.tscn            (main)
##   godot --headless --path . res://tests/beta_address_smoke.tscn -- --channel=dev
## It rewrites user://client.cfg while it runs and puts the old one back.

const CONFIG := "user://client.cfg"

var _failures := 0


func _ready() -> void:
	var saved := FileAccess.get_file_as_string(CONFIG) if FileAccess.file_exists(CONFIG) else ""
	var had := FileAccess.file_exists(CONFIG)
	await _run()
	if had:
		var f := FileAccess.open(CONFIG, FileAccess.WRITE)
		f.store_string(saved)
		f.close()
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(CONFIG))
	print("ALL PASSED: 0 failure(s)" if _failures == 0 else "%d FAILURE(S)" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _open_menu() -> Node:
	var menu: Node = load("res://menu.tscn").instantiate()
	add_child(menu)
	await get_tree().process_frame
	await get_tree().process_frame
	return menu


func _run() -> void:
	_check(MainMenu.starts_on_live("") and not MainMenu.starts_on_live("10.0.0.9") and not MainMenu.starts_on_live(MainMenu.LIVE_SERVER),
		"main client: only an empty address starts on LIVE by itself")
	_check(MainMenu.OLD_LIVE_SERVERS.all(MainMenu.starts_on_live), "main client: a saved old LIVE address gives way to the new one")
	_check(([MainMenu.LIVE_SERVER, MainMenu.BETA_SERVER] + MainMenu.OLD_LIVE_SERVERS).all(func(ip): return Social.official(ip + ":7777"))
		and not Social.official("10.0.0.9:7777"), "friends can join a lobby on the new, the old and the DEV server without an invite")
	var probe: Node = await _open_menu()
	if not probe._is_beta_client():
		probe.queue_free()
		await get_tree().process_frame
		await _run_main()
		return
	probe.queue_free()
	await get_tree().process_frame

	# An address saved before the cloud BETA server existed.
	var cfg := ConfigFile.new()
	cfg.set_value("join", "address", "192.168.1.20")
	cfg.set_value("join", "port", 7777)
	cfg.save(CONFIG)
	var menu: Node = await _open_menu()
	_check(menu._address.text == menu.BETA_SERVER and int(menu._port.value) == menu.BETA_SERVER_PORT,
		"an old saved address gives way to the BETA server (%s:%d)" % [menu._address.text, int(menu._port.value)])
	_check(menu.BETA_SERVER.is_valid_ip_address(), "the BETA server address is an IP (%s)" % menu.BETA_SERVER)

	# The player then joins somewhere else: that choice is kept.
	menu._save_config("10.0.0.9", 7801)
	menu.queue_free()
	await get_tree().process_frame
	menu = await _open_menu()
	_check(menu._address.text == "10.0.0.9" and int(menu._port.value) == 7801,
		"an address picked after that is kept (%s:%d)" % [menu._address.text, int(menu._port.value)])
	menu.queue_free()
	await get_tree().process_frame

	# No saved settings at all: the BETA server again.
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CONFIG))
	menu = await _open_menu()
	_check(menu._address.text == menu.BETA_SERVER and int(menu._port.value) == menu.BETA_SERVER_PORT,
		"a first launch starts on the BETA server (%s:%d)" % [menu._address.text, int(menu._port.value)])
	menu.queue_free()


## The main client: a first launch starts on the LIVE server, and a saved
## address is kept.
func _run_main() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CONFIG))
	var menu: Node = await _open_menu()
	_check(menu._address.text == menu.LIVE_SERVER and int(menu._port.value) == menu.LIVE_SERVER_PORT,
		"main client: a first launch starts on the LIVE server (%s:%d)" % [menu._address.text, int(menu._port.value)])
	_check(menu._address.text != menu.BETA_SERVER, "main client: never the DEV server")
	_check(menu._fetch_button == null, "main client: no DEV server replay button")
	menu._save_config("10.0.0.9", 7801)
	menu.queue_free()
	await get_tree().process_frame
	menu = await _open_menu()
	_check(menu._address.text == "10.0.0.9" and int(menu._port.value) == 7801,
		"main client: a saved address is kept (%s:%d)" % [menu._address.text, int(menu._port.value)])
	menu.queue_free()
	await get_tree().process_frame
