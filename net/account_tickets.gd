class_name AccountTickets
extends RefCounted

var keys := {}
var banned := {}
var valid_after := {}
var used := {}
var audiences: PackedStringArray
var port: int
var require_dev := false
## "main" or "dev": whose progress counts on this server.
var channel := "main"


func add_keys(document: Dictionary) -> void:
	if not document.get("keys") is Array:
		return
	for row in document["keys"]:
		if not row is Dictionary or row.get("alg") != "RS256" or not row.get("kid") is String or not row.get("pem") is String:
			continue
		if keys.has(row.kid):
			continue
		var key := CryptoKey.new()
		if key.load_from_string(row.pem, true) == OK:
			keys[row.kid] = key


func update_revocations(document: Dictionary) -> bool:
	if not document.get("banned") is Array or not document.get("valid_after") is Dictionary:
		return false
	var next_banned := {}
	for account in document.banned:
		if not account is String:
			return false
		next_banned[account] = true
	for timestamp in document.valid_after.values():
		if not _integer(timestamp):
			return false
	banned = next_banned
	valid_after = document.valid_after.duplicate()
	return true


static func _integer(value: Variant) -> bool:
	return value is int or (value is float and is_finite(value) and value == floor(value))


func revoked(account: String, issued: int) -> bool:
	return banned.has(account) or issued < int(valid_after.get(account, 0))


func verify(ticket: String, now: int) -> Dictionary:
	var invalid := {"error": "invalid"}
	if ticket.is_empty() or ticket.length() > 16384:
		return invalid
	var parts := ticket.split(".")
	if parts.size() != 3:
		return invalid
	var header := AccountSession.json_segment(parts[0])
	if header.get("alg") != "RS256" or not header.get("kid") is String or not keys.has(header.kid):
		return invalid
	var hash := HashingContext.new()
	hash.start(HashingContext.HASH_SHA256)
	hash.update((parts[0] + "." + parts[1]).to_ascii_buffer())
	if not Crypto.new().verify(HashingContext.HASH_SHA256, hash.finish(), AccountSession.decode_segment(parts[2]), keys[header.kid]):
		return invalid
	var claims := AccountSession.json_segment(parts[1])
	if claims.get("iss") != "relay-accounts" or claims.get("typ") != "join" or not _integer(claims.get("ver")) or claims.ver != 1:
		return invalid
	for field in ["sub", "name", "aud", "jti"]:
		if not claims.get(field) is String or claims[field].is_empty():
			return invalid
	if PlayerProfile.problem(claims.name) != "" or not _integer(claims.get("iat")) or not _integer(claims.get("exp")):
		return invalid
	var issued := int(claims.iat)
	var expires := int(claims.exp)
	if issued > now + 60 or expires <= issued or expires - issued > 120:
		return invalid
	if expires <= now - 60:
		return {"error": "expired"}
	var address: String = claims.aud
	var suffix := ":%d" % port
	if not address.ends_with(suffix) or not audiences.has(address.trim_suffix(suffix)):
		return invalid
	if banned.has(claims.sub):
		return {"error": "banned"}
	if issued < int(valid_after.get(claims.sub, 0)):
		return {"error": "revoked"}
	if require_dev and (not claims.get("dev") is bool or not claims.dev):
		return {"error": "dev_required"}
	for id in used.keys():
		if used[id] <= now:
			used.erase(id)
	if used.has(claims.jti):
		return invalid
	used[claims.jti] = expires + 60
	return {"account": claims.sub, "name": claims.name, "issued": issued, "progress": _progress(claims),
		"caster": is_same(claims.get("caster"), true)}


## The player's level, unlocked Voyagers and badge (tools/accounts/progression.go).
## Empty when the ticket carries none, or was made for the other channel.
func _progress(claims: Dictionary) -> Dictionary:
	if not claims.get("ch") is String or claims.ch != channel:
		return {}
	var owned := {}
	if claims.get("voy") is Array:
		for id in claims.voy:
			if id is String:
				owned[id] = true
	# Voyager id -> the skin id the player wears on it. Any other look is the
	# default one.
	var skins := {}
	if claims.get("skins") is Dictionary:
		for id in claims.skins:
			var skin = claims.skins[id]
			if skin is String and skin.length() <= 48 and skin.begins_with(str(id) + "_"):
				skins[id] = skin
	# Voyager id -> mastery rank, for the loading screen.
	var mastery := {}
	if claims.get("mastery") is Dictionary:
		for id in claims.mastery:
			if _integer(claims.mastery[id]) and claims.mastery[id] > 0 and claims.mastery[id] < 100:
				mastery[id] = int(claims.mastery[id])
	var note = claims.get("badge_note", "")
	# Level 0: this account shows none.
	return {"level": int(claims.lvl) if _integer(claims.get("lvl")) else 0,
		"everything": is_same(claims.get("all"), true), "owned": owned,
		"badge": claims.badge if claims.get("badge") is String else "",
		"note": note.left(20) if note is String else "", "skins": skins, "mastery": mastery,
		"title": _style(claims, "title"), "banner": _style(claims, "banner"), "ward": _style(claims, "ward")}


static func _style(claims: Dictionary, kind: String) -> String:
	var id = claims.get(kind)
	return id if id is String and id.length() <= 32 else ""
