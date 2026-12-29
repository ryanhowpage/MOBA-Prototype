extends Node

const Signer := preload("res://tests/fixtures/accounts/test_signer.gd")
var failures := 0


class ReplacementServer extends DedicatedServer:
	func _disconnect_account(peer_id: int, _why: String) -> void:
		_on_peer_disconnected(peer_id)


func check(ok: bool, label: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + label)
	failures += int(not ok)


func _ready() -> void:
	var signer := Signer.new()
	var v := AccountTickets.new()
	v.port = 7787
	v.audiences = PackedStringArray(["Play.Example.", "2001:0db8:0:0:0:0:0:1"])
	check(v.accepts_address("play.example:7787") and v.accepts_address("[2001:db8::1]:7787"), "equivalent ticket hosts")
	check(not v.accepts_address("[2001:db8::2]:7787") and not v.accepts_address("play.example:7788"), "other hosts and ports stay separate")
	v.audiences = PackedStringArray(["127.0.0.1"])
	v.add_keys(signer.public_keys())
	var server := ReplacementServer.new()
	server.accounts = GameAccountService.new()
	server.add_child(server.accounts)
	server.accounts.mode = "required"
	server.accounts.tickets = v
	server.phase = DedicatedServer.PHASE_MATCH
	server.comp.draft_format = Competition.FORMAT_TOURNAMENT
	server._peers[7] = {"account": "a_testaccount", "name": "Test Voyager", "team": 0, "seat": 0, "champ": null}
	var verified := server._admit_account(8, signer.make_ticket(v.port))
	check(server._account_peer(server._peers, verified.account) == 7, "verifying a new connection preserves the active account until capacity is confirmed")
	server._replace_account(verified)
	check(server._peers.is_empty() and server._held_seats.has("@a_testaccount") and server.comp.paused, "a tournament account handover holds the seat and pauses the match")
	server.free()
	for format in ["standard", "tournament"]:
		var handover := ReplacementServer.new()
		handover.comp.draft_format = format
		handover.phase = DedicatedServer.PHASE_DRAFT
		handover.draft = Draft.new()
		var d := handover.draft
		d.setup(handover.draft_rules, 2, 1, ChampionSelect.find_champions(), 0, 123)
		d.set_human(0, 0, true, 7, "Pilot")
		var spells := ["jammer", "revive"]
		check(d.set_spells(0, 0, spells) == "", "draft accepts utility spells")
		handover._peers[7] = {"account": verified.account, "name": "Pilot", "team": 0, "seat": 0, "champ": null}
		handover._replace_account(verified)
		d.tick(0.01)
		var seat: Dictionary = d.seats[0][0]
		check(seat.human and seat.peer == 0 and seat.pick == null and seat.spells == spells, format + " replacement keeps the draft turn and spells")
		d.set_human(0, 0, true, 8, "Pilot")
		handover._peers[8] = {"account": verified.account, "name": "Pilot", "team": 0, "seat": 0, "champ": null}
		handover._replace_account(verified, false)
		check(not seat.human, "switching to spectator still frees the draft seat")
		handover.free()
	var now := int(Time.get_unix_time_from_system())
	v.require_dev = true
	for value in [false, "true", 1, null]:
		check(v.verify(signer.make_ticket(v.port, {"dev": value}), now).get("error") == "dev_required", "reject non-boolean or false DEV claim")
	v.require_dev = false
	var ticket := signer.make_ticket(v.port)
	check(v.verify(ticket, now).get("name") == "Test Voyager", "valid signed ticket")
	check(v.verify(ticket, now).has("error"), "single-use ticket")
	var parts := signer.make_ticket(v.port).split(".")
	parts[2] = ("A" if parts[2][0] != "A" else "B") + parts[2].substr(1)
	check(v.verify(".".join(parts), now).has("error"), "invalid signature")
	check(v.verify(signer.make_ticket(v.port, {}, {"kid": "unknown"}), now).has("error"), "unknown key")
	check(v.verify(signer.make_ticket(v.port, {"iat": now - 300, "exp": now - 180}), now).get("error") == "expired", "expired ticket")
	for fields in [{"iss": "wrong"}, {"typ": "session"}, {"aud": "localhost:7787"}, {"aud": "127.0.0.1:7788"}]:
		check(v.verify(signer.make_ticket(v.port, fields), now).has("error"), "reject " + JSON.stringify(fields))
	v.update_revocations({"banned": ["a_testaccount"], "valid_after": {}})
	check(v.verify(signer.make_ticket(v.port), now).get("error") == "banned", "account ban")
	v.update_revocations({"banned": [], "valid_after": {"a_testaccount": now + 10}})
	check(v.verify(signer.make_ticket(v.port), now).get("error") == "revoked", "invalidation cutoff")
	check(not v.update_revocations({}) and v.verify(signer.make_ticket(v.port), now).get("error") == "revoked", "invalid refresh preserves the cached invalidation cutoff")
	get_tree().quit(int(failures > 0))
