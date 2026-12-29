extends Node
## Headless test for the packed snapshot rows and private-state updates
## (net/dedicated_server.gd), no network. Run from the project folder:
##   godot --headless --path . res://tests/snapshot_pack_smoke.tscn
## Checks a whole row survives packing (positions to 1/32 m, facing to
## 1/10000 rad, health and shield to whole points, flags, level and mana
## share exactly, ids past 16 bits too), rows that carry only changed
## fields are filled in from the last whole row, a partial row for an unknown
## unit is skipped, several rows share one message, and private updates
## with only changed keys merge into the last whole state, whole ones go
## reliably and a stale whole one is ignored.
## Prints PASS/FAIL lines; exits 1 on any failure.

var _failures := 0


func _ready() -> void:
	_run()
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _q(id: int, x: float, z: float, facing: float, hp: float, max_hp: float, flags: int, shield: float, level: int, mana := 0, flags2 := 0) -> Array:
	var D := DedicatedServer
	return [id, roundi(x * D.POS_SCALE), roundi(z * D.POS_SCALE), roundi(wrapf(facing, -PI, PI) * D.ANGLE_SCALE),
		D._points(hp), maxi(1, roundi(max_hp)), flags, D._points(shield), level, mana, flags2, 0]


func _run() -> void:
	var D := DedicatedServer
	var cache := {}
	var a := _q(70001, -83.4567, 41.25, 2.5, 612.5, 1180.0, (1 << 20) | 1 | 64, 35.0, 18, 200, (1 << 31) | 5)
	var bytes := D._pack_row(a, D.ROW_ALL)
	_check(bytes.size() == 29, "a whole row with a big id packs into %d bytes including appearance" % bytes.size())
	_check(D._pack_row(_q(12, 1, 1, 0, 100, 100, 1, 0, 0), D.ROW_ALL).size() == 27, "a small id saves two more bytes")
	for cut in bytes.size():
		if not D.unpack_rows(bytes.slice(0, cut), cache).is_empty() or not cache.is_empty():
			_check(false, "short whole row at %d" % cut)
	var rows := D.unpack_rows(bytes, cache)
	var changed_row := a.duplicate()
	changed_row[1] += 32
	var delta := D._pack_row(changed_row, 1 | 32 | 1024)
	var saved := cache.duplicate(true)
	for cut in delta.size():
		if not D.unpack_rows(delta.slice(0, cut), cache).is_empty() or cache != saved:
			_check(false, "short delta at %d" % cut)
	_check(rows.size() == 1, "one row comes back")
	var r: Array = rows[0]
	_check(r[0] == 70001 and absf(r[1] + 83.4567) < 0.02 and absf(r[2] - 41.25) < 0.02, "id and position survive (%.3f, %.3f)" % [r[1], r[2]])
	_check(absf(r[3] - 2.5) < 0.001, "facing survives (%.4f)" % r[3])
	_check(r[4] == 613.0 and r[5] == 1180.0 and r[6] == ((1 << 20) | 1 | 64) and r[7] == 35.0 and r[8] == 18 and r[9] == 200 and r[10] == ((1 << 31) | 5), "hp (rounded up to whole points), max hp, flags (bit 20 too), shield, level and mana share and flags2 (bit 31 too) come back")
	_check(D._points(0.2) == 1 and D._points(0.0) == 0 and D._points(612.0) == 612 and D._points(1.0e6) == 65535, "a living unit never shows 0 health, and big values clamp")
	var regen_a := _q(5, 1, 1, 0, 612.1, 1180, 1, 0, 3)
	var regen_b := _q(5, 1, 1, 0, 612.9, 1180, 1, 0, 3)
	_check(D._changed_mask(regen_b, regen_a) == 0, "health regeneration within one point is not resent")

	# Only x and hp change: the row is small and the rest comes from the cache.
	var b := a.duplicate()
	b[1] += 13
	b[4] = 590
	var mask := D._changed_mask(b, a)
	_check(mask == (1 | 8), "the change mask names just x and hp (%d)" % mask)
	var small := D._pack_row(b, mask)
	_check(small.size() == 6 + 2 + 2, "a moved-and-hit row is %d bytes" % small.size())
	var r2: Array = D.unpack_rows(small, cache)[0]
	_check(absf(r2[1] - b[1] / D.POS_SCALE) < 0.001 and r2[4] == 590.0 and r2[2] == r[2] and r2[8] == 18 and r2[9] == 200, "a partial row is filled in from the last whole one")
	_check(D._changed_mask(a, a) == 0, "an unchanged row has an empty mask (not sent)")
	# Only mana changes: the ninth mask bit, one byte.
	var m := a.duplicate()
	m[9] = 37
	_check(D._changed_mask(m, a) == 256, "a mana change sets the ninth mask bit")
	var combined := D._changed_mask(a, b, m)
	var separate := D._changed_mask(a, b) | D._changed_mask(a, m)
	_check(combined == (1 | 8 | 256) and D._pack_row(a, combined) == D._pack_row(a, separate),
		"one pass preserves the exact row bytes for changes against either baseline")
	var r3: Array = D.unpack_rows(D._pack_row(m, 256), cache)[0]
	_check(D._pack_row(m, 256).size() == 7 and r3[9] == 37 and r3[8] == 18, "a mana-only row is 7 bytes and keeps the rest")

	# Only the second status word changes: mask bit 512, four bytes.
	var f2 := a.duplicate()
	f2[10] = 1 << 28
	_check(D._changed_mask(f2, a) == 512, "a flags2 change sets the tenth mask bit")
	var r4: Array = D.unpack_rows(D._pack_row(f2, 512), cache)[0]
	_check(D._pack_row(f2, 512).size() == 10 and r4[10] == (1 << 28) and r4[6] == a[6], "a flags2-only row is 10 bytes and keeps the first flags")

	var appearance := f2.duplicate()
	appearance[11] = 150
	var appearance_mask := D._changed_mask(appearance, f2)
	_check(appearance_mask == 1024 and D.unpack_rows(D._pack_row(appearance, appearance_mask), cache)[0][11] == 150, "appearance-only delta carries the full Tidal Mass bank")

	# A partial row for a unit we have no whole row for is skipped.
	var c := _q(9, 1, 1, 0, 100, 100, 1, 0, 0)
	_check(D.unpack_rows(D._pack_row(c, 1), cache).is_empty(), "a partial row for an unknown unit is skipped until a whole one")

	# Several rows in one message.
	var many := PackedByteArray()
	for i in 30:
		many.append_array(D._pack_row(_q(100 + i, i * 3.0, -i, 0.1 * i, 500, 500, 1, 0, 0), D.ROW_ALL))
	var got := D.unpack_rows(many, {})
	_check(got.size() == 30 and got[29][0] == 129 and absf(got[29][1] - 87.0) < 0.02, "30 rows read back from one message (%d bytes)" % many.size())

	# Private updates: whole, then only changed keys, merged.
	var net := DedicatedServer.new()
	add_child(net)
	var seen := []
	net.snapshot_received.connect(func(_t, _rows, me): seen.append(me))
	net._private({"gold": 10, "items": ["a"]})
	_check(seen.is_empty(), "a partial private update before any whole one is ignored")
	net._private({"_whole": true, "gold": 500, "items": ["iron_edge"], "mana": 80.0})
	net._private({"gold": 520})
	_check(seen.size() == 2 and seen[1].gold == 520 and seen[1].items == ["iron_edge"] and seen[1].mana == 80.0 and not seen[1].has("_whole"),
		"a changed-keys update merges into the last whole state")

	# Whole private states are reliable (2-3 KB is over ENet's ~1.4 KB MTU) and
	# carry a send number, so a whole one landing after a newer update is dropped.
	var cfg: Dictionary = net.get_script().get_rpc_config()
	var large := {"_seq": 22, "text": "x".repeat(DedicatedServer.PRIVATE_MTU)}
	_check(net._private_needs_reliable(large) and not large.has("_whole"), "large deltas use reliable transport without becoming whole")
	_check(not net._private_needs_reliable({"gold": 1}) and net._private_needs_reliable({"_whole": true}), "small deltas stay unreliable and whole states stay reliable")
	var full_cfg: Dictionary = cfg.get(&"_private_full", cfg.get("_private_full", {}))
	_check(not full_cfg.is_empty() and int(full_cfg.get("transfer_mode", -1)) == MultiplayerPeer.TRANSFER_MODE_RELIABLE,
		"whole private states go over a reliable RPC (no unreliable packets above the MTU)")
	seen.clear()
	net._private_full({"_whole": true, "_seq": 10, "gold": 600, "items": ["iron_edge"]})
	net._private({"_seq": 12, "gold": 650})
	# Late whole state 11: its gold is older than update 12's, but its items
	# changed only in it (update 12 diffed against 11), so they must land.
	net._private_full({"_whole": true, "_seq": 11, "gold": 630, "items": ["iron_edge", "pulse_core"]})
	_check(seen.size() == 3 and seen[2].gold == 650 and not seen[2].has("_seq"),
		"a late whole private state doesn't undo a newer update's keys")
	_check(seen.size() == 3 and seen[2].items == ["iron_edge", "pulse_core"],
		"a late whole private state still fills keys that only changed in it")
	net._private_full({"_whole": true, "_seq": 20, "gold": 900, "items": []})
	_check(seen.size() == 4 and seen[3].gold == 900 and seen[3].items == [], "a newer whole private state replaces the old one")
	net._private({"_seq": 19, "gold": 880})
	_check(seen.size() == 4 and seen[-1].gold == 900, "a changed-keys update older than an applied whole state is ignored")
	net._private({"_seq": 21, "gold": 910})
	_check(seen.size() == 5 and seen[4].gold == 910 and seen[4].items == [], "a newer changed-keys update still merges")
	net._private_full(large)
	_check(seen.size() == 6 and seen[-1].gold == 910 and seen[-1].text == large.text, "a reliable delta preserves unrelated keys")
