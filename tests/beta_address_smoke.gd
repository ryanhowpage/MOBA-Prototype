extends Node
## Smoke test: the BETA client's Join screen starts filled in with the cloud
## BETA server, even over an address saved before that server existed, and
## keeps an address the player picks afterwards.
##   godot --headless --path . res://tests/beta_address_smoke.tscn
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
	var probe: Node = await _open_menu()
	if not probe._is_beta_client():
		print("SKIP  not the BETA client; its Join screen has no preset server")
		probe.queue_free()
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
