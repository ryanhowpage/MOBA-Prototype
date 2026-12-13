extends Node

class MockService extends GameAccountService:
	var calls: Array[Dictionary] = []
	var retry_first := true

	func _request(path: String, body := "") -> Dictionary:
		calls.append({"path": path, "body": JSON.parse_string(body)})
		if retry_first:
			retry_first = false
			return {"code": 503}
		return {"code": 201}


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var service := MockService.new()
	service.pending_dir = "user://test_account_reports_%s" % Crypto.new().generate_random_bytes(8).hex_encode()
	service.mode = "required"
	service.instance_name = "beta"
	add_child(service)
	service.submit({"winner": 0, "teams": [{"players": [{"account": "a_testaccount"}]}]})
	var pending := DirAccess.open(service.pending_dir)
	var files := pending.get_files()
	var ok := files.size() == 1 and service.calls.size() == 1
	if ok:
		var saved = JSON.parse_string(FileAccess.get_file_as_string(service.pending_dir.path_join(files[0])))
		var id: String = saved.match_id
		ok = id.length() == 36 and id[14] == "4" and id[19] in ["8", "9", "a", "b"] and files[0] == id + ".json" and saved.instance == "beta"
	await get_tree().create_timer(5.5, true, false, true).timeout
	ok = ok and service.calls.size() == 2 and service.calls[0] == service.calls[1] and pending.get_files().is_empty()
	var path := service.pending_dir.path_join("previous.json")
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(service.calls[0].body))
	file.close()
	service._retry_pending()
	ok = ok and service.calls.size() == 3 and service.calls[2].path == "/v1/matches" and pending.get_files().is_empty()
	DirAccess.remove_absolute(service.pending_dir)
	print("PASS report retry and restart recovery" if ok else "FAIL match report persistence")
	get_tree().quit(0 if ok else 1)
