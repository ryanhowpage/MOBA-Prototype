extends Node
## Headless test for the packed snapshot rows and private-state updates
## (net/dedicated_server.gd), no network. Run from the project folder:
##   godot --headless --path . res://tests/snapshot_pack_smoke.tscn
## Checks a whole row survives packing (positions to 1/32 m, facing to
## 1/10000 rad, hp, flags, level and mana share exactly), rows that carry only changed
## fields are filled in from the last whole row, a partial row for an unknown
## unit is skipped, several rows share one message, and private updates
## with only changed keys merge into the last whole state.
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


func _q(id: int, x: float, z: float, facing: float, hp: float, max_hp: float, flags: int, shield: float, level: int, mana := 0) -> Array:
	var D := DedicatedServer
	return [id, roundi(x * D.POS_SCALE), roundi(z * D.POS_SCALE), roundi(wrapf(facing, -PI, PI) * D.ANGLE_SCALE),
		hp, max_hp, flags, shield, level, mana]


func _run() -> void:
	var D := DedicatedServer
	var cache := {}
	var a := _q(70001, -83.4567, 41.25, 2.5, 612.5, 1180.0, (1 << 20) | 1 | 64, 35.0, 18, 200)
	var bytes := D._pack_row(a, D.ROW_ALL)
	_check(bytes.size() == 30, "a whole row packs into %d bytes (28 before the mana share)" % bytes.size())
	var rows := D.unpack_rows(bytes, cache)
	_check(rows.size() == 1, "one row comes back")
	var r: Array = rows[0]
	_check(r[0] == 70001 and absf(r[1] + 83.4567) < 0.02 and absf(r[2] - 41.25) < 0.02, "id and position survive (%.3f, %.3f)" % [r[1], r[2]])
	_check(absf(r[3] - 2.5) < 0.001, "facing survives (%.4f)" % r[3])
	_check(r[4] == 612.5 and r[5] == 1180.0 and r[6] == ((1 << 20) | 1 | 64) and r[7] == 35.0 and r[8] == 18 and r[9] == 200, "hp, max hp, flags (bit 20 too), shield, level and mana share are exact")

	# Only x and hp change: the row is small and the rest comes from the cache.
	var b := a.duplicate()
	b[1] += 13
	b[4] = 590.0
	var mask := D._changed_mask(b, a)
	_check(mask == (1 | 8), "the change mask names just x and hp (%d)" % mask)
	var small := D._pack_row(b, mask)
	_check(small.size() == 6 + 2 + 4, "a moved-and-hit row is %d bytes" % small.size())
	var r2: Array = D.unpack_rows(small, cache)[0]
	_check(absf(r2[1] - b[1] / D.POS_SCALE) < 0.001 and r2[4] == 590.0 and r2[2] == r[2] and r2[8] == 18 and r2[9] == 200, "a partial row is filled in from the last whole one")
	_check(D._changed_mask(a, a) == 0, "an unchanged row has an empty mask (not sent)")
	# Only mana changes: the ninth mask bit, one byte.
	var m := a.duplicate()
	m[9] = 37
	_check(D._changed_mask(m, a) == 256, "a mana change sets the ninth mask bit")
	var r3: Array = D.unpack_rows(D._pack_row(m, 256), cache)[0]
	_check(D._pack_row(m, 256).size() == 7 and r3[9] == 37 and r3[8] == 18, "a mana-only row is 7 bytes and keeps the rest")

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
