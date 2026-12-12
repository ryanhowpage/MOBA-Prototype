extends RefCounted
## Referee-only evidence from server receipt timestamps; requests may have
## been rejected or batched in transit. Findings never change the result.
const WINDOW_MS := 1000
const BURST_ORDERS := 20
const FAST_TARGET_MS := 100
const EXAMPLES_PER_KIND := 12


static func _record(seat: Dictionary, kind: String, row: Dictionary, details: Dictionary) -> void:
	if not seat.findings.has(kind):
		seat.findings[kind] = {"count": 0, "examples": []}
	var finding: Dictionary = seat.findings[kind]
	finding.count += 1
	if finding.examples.size() < EXAMPLES_PER_KIND:
		var example := {"seq": row.seq, "t_ms": row.t_ms, "match_s": row.get("match_s"), "order": row.order}
		example.merge(details)
		finding.examples.append(example)


static func _observe(seat: Dictionary, row: Dictionary) -> void:
	seat.orders += 1
	var now := int(row.t_ms)
	var recent: Array = seat.recent
	while not recent.is_empty() and now - int(recent.front()) >= WINDOW_MS:
		recent.pop_front()
	if recent.size() < BURST_ORDERS - 1:
		seat.in_burst = false
	recent.append(now)
	if recent.size() >= BURST_ORDERS:
		if not seat.in_burst:
			_record(seat, "apm_burst", row, {"orders": BURST_ORDERS, "window_ms": WINDOW_MS})
			seat.in_burst = true
		recent.pop_front()
	if row.order != "attack" or typeof(row.get("args")) != TYPE_DICTIONARY:
		return
	var target = row.args.get("target_id")
	if target == null or typeof(row.get("target_visible")) != TYPE_BOOL:
		return
	if not row.target_visible:
		_record(seat, "fogged_target", row, {"target_id": target})
	else:
		var age = row.get("target_visible_ms")
		if (age is int or age is float) and age >= 0 and age < FAST_TARGET_MS:
			_record(seat, "fast_target", row, {"target_id": target, "visible_ms": age})


static func summarize(file: FileAccess) -> Dictionary:
	var header = JSON.parse_string(file.get_line())
	if not header is Dictionary or header.get("type") != "header" or header.get("version") != 1:
		return {}
	var report := {"version": 1, "replay": header.get("replay"), "event_match": header.get("event_match"),
		"note": "Server receipt evidence for referee review. A request does not establish execution or misconduct.",
		"skipped_rows": 0, "seats": []}
	var seats := {}
	while file.get_position() < file.get_length():
		var row = JSON.parse_string(file.get_line())
		if not row is Dictionary or row.get("type") != "order" or not row.has_all(["team", "seat", "seq", "order", "t_ms"]):
			report.skipped_rows += 1
			continue
		var id := "%s/%s" % [row.team, row.seat]
		if not seats.has(id):
			seats[id] = {"team": row.team, "seat": row.seat, "orders": 0, "findings": {}, "recent": [], "in_burst": false}
		_observe(seats[id], row)
	for seat in seats.values():
		seat.erase("recent")
		seat.erase("in_burst")
		report.seats.append(seat)
	return report


static func write_report(order_log_path: String, result_path := "", seats: Array = []) -> void:
	if not order_log_path.ends_with(".orders.jsonl"):
		return
	var file := FileAccess.open(order_log_path, FileAccess.READ)
	if file == null:
		push_warning("Tournament order log could not be opened for review.")
		return
	var report := summarize(file)
	file.close()
	if report.is_empty():
		push_warning("Tournament order log header is missing or unsupported.")
		return
	var destination := order_log_path.trim_suffix(".orders.jsonl") + ".integrity.json"
	_save(report, destination)
	if result_path == "":
		return
	# Only the private event copy needs display names. Keep it outside the
	# replay directory and the bracket scanner's match_*.json pattern.
	for row in report.seats:
		var team := int(row.team)
		var seat := int(row.seat)
		if team >= 0 and team < seats.size() and seat >= 0 and seat < seats[team].size():
			row.player = seats[team][seat].get("name", "")
	_save(report, result_path.get_base_dir().path_join("integrity_" + result_path.get_file()))


static func _save(report: Dictionary, destination: String) -> void:
	var tmp := destination + ".tmp"
	var output := FileAccess.open(tmp, FileAccess.WRITE)
	if output != null:
		output.store_string(JSON.stringify(report, "  ") + "\n")
		output.flush()
		var error := output.get_error()
		output.close()
		if error == OK and DirAccess.rename_absolute(tmp, destination) == OK:
			return
	push_warning("Tournament integrity report could not be saved.")
