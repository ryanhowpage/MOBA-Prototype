extends Node
## Headless test: every in-game announcement is shown in Title Case
## (writing-style rule: kill feed, kill streak shutdowns, objective and
## structure callouts, center-screen notices, smart pings, bond banners,
## chat system lines, respawn, pause and surrender banners):
##   godot --headless --path . res://tests/announcement_title_case_smoke.tscn
## 1. Sinks: lines given lowercase to the feed (KillFeed.add_line, which the
##    HUD's notice() and the spectator HUD use) and the chat's system lines
##    come out in Title Case, with paths and "s" of seconds left alone.
## 2. Real announcement makers (reactor, team systems, smart pings) pass the
##    rule after the feed shows them.
## 3. Code scan: any call that skips the casing (`add_line(..., true)` or
##    `add_system(..., true)`) must case its text with title_case itself, so
##    a new announcement can't slip past the rule.
## A word may stay lowercase only mid-line and only if it is one of
## KillFeed.SMALL_WORDS; words with digits, symbols or a path pass.
## Prints PASS/FAIL lines and exits 1 on any failure.

const SCAN_DIRS := ["res://ui", "res://core", "res://net", "res://entities", "res://visuals"]

var _failures := 0


func _ready() -> void:
	_run.call_deferred()


## Words of `text` that break the rule.
static func bad_words(text: String) -> PackedStringArray:
	var bad := PackedStringArray()
	for line in text.split("\n"):
		var start := true
		for w in line.split(" ", false):
			var s: String = w.lstrip("([{\"'«“‘<+")
			var bare := s.rstrip(",.:;!?)\"'").to_lower()
			var skip := s == "" or s.contains("/") or s.contains("_") or s.begins_with("%") \
					or RegEx.create_from_string("[0-9]").search(s) != null
			if not skip:
				var c := s.substr(0, 1)
				if c != c.to_upper() and c == c.to_lower() and (start or not KillFeed.SMALL_WORDS.has(bare)):
					bad.append(w)
			start = w.ends_with(":") or w.ends_with(".") or w.ends_with("?") or w.ends_with("!")
	return bad


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _cased(text: String, where: String) -> void:
	var bad := bad_words(text)
	_check(bad.is_empty(), "%s: \"%s\"%s" % [where, text, "" if bad.is_empty() else "  lowercase: " + ", ".join(bad)])


func _run() -> void:
	print("== Feed and chat sinks")
	var feed := KillFeed.new()
	add_child(feed)
	var raw := ["your team is out", "Blue took the salvage (2 / 3)", "Jammers come online in 30 s",
			"The Salvage Hauler docks in the river in 30 s: group up",
			"The Relay Gate creature forms in 30 s: group up", "Your team stored a Power Cell (1 / 2)",
			"Teleport: left-click a lit destination (map or minimap)", "Auto director off",
			"Spectator delay is on: the match appears in 5 s.", "Playtest note saved in /home/user/notes",
			SmartPings.feed_text("Kite", "Dragon spawns in 1:20"),
			CaptureReactor.open_notice(), TeamSystems.drone_wave_notice(2), TeamSystems.gate_ready_notice(),
			TeamSystems.gate_timeout_notice(), TeamSystems.soon_notice("drones", 30.0),
			TeamSystems.soon_notice("hauler", 30.0), TeamSystems.soon_notice("gate", 30.0),
			TeamSystems.soon_notice("jammers", 30.0)]
	for t in raw:
		feed.add_line(t, Color.WHITE)
		var l: Label = feed.get_child(feed.get_child_count() - 1)
		_cased(l.text, "feed line")
	var l2: Label = feed.get_child(feed.get_child_count() - 1)
	_check(KillFeed.title_case("Saved in /home/user/a_b.png in 5 s") == "Saved in /home/user/a_b.png in 5 s",
			"paths and seconds keep their case")
	_check(KillFeed.title_case("hello\nthe world") == "Hello\nThe World", "each line of a multi-line text is cased on its own")
	_check(Chat.command("/mute bob").contains("bob") and Chat.command("/unmute bob").contains("bob"), "chat commands keep the typed player name")
	feed.add_line("mixedCase bob", Color.WHITE, true)
	l2 = feed.get_child(feed.get_child_count() - 1)
	_check(l2.text == "mixedCase bob", "already-cased lines are left as given (player names)")

	var chat := ChatBox.new()
	add_child(chat)
	chat.add_system("not connected: your message wasn't sent.")
	_cased(chat.log_text().strip_edges(), "chat system line")

	print("\n== Code scan: lines that skip the casing case themselves")
	var call_re := RegEx.create_from_string("(add_line|add_system)\\((.*),\\s*true\\)\\s*$")
	for dir in SCAN_DIRS:
		for path in _scripts(dir):
			var lines := FileAccess.get_file_as_string(path).split("\n")
			for i in lines.size():
				var m := call_re.search(lines[i].strip_edges())
				if m == null or lines[i].contains("func "):
					continue
				var arg := m.get_string(2).get_slice(",", 0).strip_edges()
				var ok := _text_cased(lines, i, arg) if arg.is_valid_identifier() else _calls_title_case(arg)
				_check(ok, "%s:%d cases its text" % [path.get_file(), i + 1])

	print("\n%s (%d failure%s)" % ["ALL PASSED" if _failures == 0 else "FAILED", _failures, "" if _failures == 1 else "s"])
	get_tree().quit(1 if _failures > 0 else 0)


static func _calls_title_case(expr: String) -> bool:
	return expr.begins_with("title_case(") or expr.begins_with("KillFeed.title_case(")


## Find the latest assignment to this argument, ignoring unrelated cased lines.
func _text_cased(lines: PackedStringArray, at: int, arg: String) -> bool:
	var assignment := RegEx.create_from_string("^(?:var\\s+)?" + arg + "\\s*(?::\\s*String\\s*)?:?=\\s*(.*)$")
	for j in range(at - 1, -1, -1):
		if lines[j].begins_with("func ") or lines[j].begins_with("static func "):
			break
		var match_line := assignment.search(lines[j].strip_edges())
		if match_line != null:
			return _calls_title_case(match_line.get_string(1))
	return false


func _scripts(dir: String) -> PackedStringArray:
	var out := PackedStringArray()
	var d := DirAccess.open(dir)
	if d == null:
		return out
	for f in d.get_files():
		if f.ends_with(".gd"):
			out.append(dir.path_join(f))
	for sub in d.get_directories():
		out.append_array(_scripts(dir.path_join(sub)))
	return out
