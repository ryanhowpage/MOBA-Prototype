extends ServerMain

const Signer := preload("res://tests/fixtures/accounts/test_signer.gd")

func smoke_public_keys(port: int) -> Dictionary:
	var signer := Signer.new()
	var file := FileAccess.open(Signer.ticket_path(port), FileAccess.WRITE)
	if file == null:
		return {}
	file.store_string(signer.make_ticket(port))
	file.close()
	return signer.public_keys()
