extends ServerMain

const Signer := preload("res://tests/fixtures/accounts/test_signer.gd")

func smoke_public_keys(port: int) -> Dictionary:
	var signer := Signer.new()
	var file := FileAccess.open(Signer.ticket_path(port), FileAccess.WRITE)
	if file == null:
		return {}
	var fields := {"dev": true} if OS.get_cmdline_user_args().has("--test-dev-ticket") else {}
	file.store_string(signer.make_ticket(port, fields))
	file.close()
	return signer.public_keys()
