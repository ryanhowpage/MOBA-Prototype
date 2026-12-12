extends RefCounted
## Each smoke generates a new signer. Only a short-lived test ticket crosses processes.
var key := Crypto.new().generate_rsa(2048)
var kid := key.save_to_string(true).sha256_text().left(16)


func public_keys() -> Dictionary:
	return {"keys": [{"kid": kid, "alg": "RS256", "pem": key.save_to_string(true)}]}


static func ticket_path(port: int) -> String:
	return "user://account-smoke-%d.ticket" % port


static func encode(bytes: PackedByteArray) -> String:
	return Marshalls.raw_to_base64(bytes).replace("+", "-").replace("/", "_").trim_suffix("=").trim_suffix("=")


func make_ticket(port: int, fields := {}, headers := {}, nonce := "") -> String:
	var now := int(Time.get_unix_time_from_system())
	var header := {"alg": "RS256", "kid": kid}
	header.merge(headers, true)
	var claims := {"iss": "relay-accounts", "typ": "join", "sub": "a_testaccount", "name": "Test Voyager",
		"ver": 1, "aud": "127.0.0.1:%d" % port, "iat": now, "exp": now + 120,
		"jti": nonce if nonce != "" else Crypto.new().generate_random_bytes(16).hex_encode()}
	claims.merge(fields, true)
	var signed := encode(JSON.stringify(header).to_utf8_buffer()) + "." + encode(JSON.stringify(claims).to_utf8_buffer())
	var hash := HashingContext.new()
	hash.start(HashingContext.HASH_SHA256)
	hash.update(signed.to_ascii_buffer())
	return signed + "." + encode(Crypto.new().sign(HashingContext.HASH_SHA256, hash.finish(), key))
