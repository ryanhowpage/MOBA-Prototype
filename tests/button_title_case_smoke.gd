extends Node
## Checks every button label in the client is in Title Case: every word
## starts with a capital letter ("Quit To Desktop", "Open The Replays Folder"):
##   godot --headless --path . res://tests/button_title_case_smoke.tscn
## Two passes:
##  1. Code scan. Reads every script under ui/ and core/, finds the variables
##     that hold buttons (Button, CheckBox, CheckButton, OptionButton,
##     MenuButton, LinkButton, or a `_button(...)` / `_kind_button(...)`
##     helper), and checks the string literals given to `_button("...")`,
##     `add_item("...")`, `set_item_text(i, "...")` and `<button>.text = "..."`
##     (both sides of a ternary).
##  2. Live check. Opens the main menu and its pages (multiplayer, replays,
##     single player maps, settings, key bindings, feedback, patch notes,
##     Voyagers, items and builds), then plays an offline match (Voyager
##     select, HUD, shop, Esc menu), and reads the text of every button on
##     screen, including dropdown entries, so labels built from data (map,
##     item, Voyager names) are covered too.
## A word is anything between spaces; leading brackets and quotes are
## skipped, and words starting with a digit or symbol ("3v3", "(Esc)",
## "Ctrl+1", "↺") pass. Card-style buttons with a name on the first line and
## a description below are checked on their first line only.
## ALLOWED lists exact labels that are allowed to break the rule (keep it short).
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

## Exact labels allowed to break the rule.
## "v" is the move-down arrow next to "^" in the build editor.
const ALLOWED: Array[String] = ["v"]
const SCAN_DIRS := ["res://ui", "res://core"]
## Calls whose string arguments are button labels.
const LABEL_CALLS := ["_button", "_kind_button", "add_item", "add_icon_item", "set_item_text"]
const BUTTON_TYPES := ["Button", "CheckBox", "CheckButton", "OptionButton", "MenuButton", "LinkButton"]

var _failures := 0
var _seen: Dictionary = {}   # live labels already reported, so each shows once
var _buttons: Array = []     # every button that entered the tree


func _ready() -> void:
	_begin.call_deferred()


func _begin() -> void:
	var tree := get_tree()
	get_parent().remove_child(self)
	tree.root.add_child(self)
	tree.current_scene = null
	get_tree().root.size = Vector2i(1600, 900)
	get_tree().create_timer(150.0).timeout.connect(func() -> void:
		_check(false, "finished in time")
		_finish())
	get_tree().node_added.connect(func(n: Node) -> void:
		if n is BaseButton:
			_buttons.append(n))
	_check_code()
	await _check_live()
	_finish()


# ------------------------------------------------------------------ rule

## The words of `text` that start with a lowercase letter.
static func lowercase_words(text: String, every_line := false) -> PackedStringArray:
	var bad := PackedStringArray()
	if text in ALLOWED:
		return bad
	var lines := text if every_line else text.split("\n")[0]
	for w in lines.replace("\n", " ").split(" ", false):
		var s := w.lstrip("([{\"'«“‘<")
		# Words with a digit are versions, sizes or hashes ("v0.1.0", "3v3").
		if s == "" or RegEx.create_from_string("[0-9]").search(s) != null:
			continue
		var c := s.substr(0, 1)
		if c != c.to_upper() and c == c.to_lower():
			bad.append(w)
	return bad


# ------------------------------------------------------------- code scan

func _check_code() -> void:
	print("\n== Code scan")
	var files: Array[String] = []
	for d in SCAN_DIRS:
		_collect(d, files)
	var re_var := RegEx.create_from_string("(?:var\\s+)?([A-Za-z_][A-Za-z0-9_]*)\\s*:?=\\s*(?:(?:%s)\\.new\\(\\)|_(?:kind_)?button\\()" % "|".join(BUTTON_TYPES))
	var re_str := RegEx.create_from_string("\"((?:[^\"\\\\]|\\\\.)*)\"")
	var re_call := RegEx.create_from_string("([A-Za-z_][A-Za-z0-9_]*)\\($")
	var re_fmt := RegEx.create_from_string("%[-+ 0#]*[0-9]*(?:\\.[0-9]+)?[sdfxXcv]")
	var bad: Array[String] = []
	var checked := 0
	for path in files:
		var src := FileAccess.get_file_as_string(path)
		var lines := src.split("\n")
		var names := {}
		for line in lines:
			var m := re_var.search(line)
			if m != null:
				names[m.get_string(1)] = true
		for i in lines.size():
			var line: String = lines[i].strip_edges()
			if line.begins_with("#"):
				continue
			var body := ""
			if line.find("_button(\"") >= 0:
				body = line.substr(line.find("_button(\""))
			elif line.find("add_item(\"") >= 0:
				body = line.substr(line.find("add_item(\""))
			elif line.find("set_item_text(") >= 0:
				body = line.substr(line.find("set_item_text("))
			else:
				var eq := line.find(".text = ")
				if eq < 0:
					eq = line.find(".text += ")
				if eq > 0:
					var lhs := line.substr(0, eq).lstrip("(")
					lhs = lhs.get_slice(".", lhs.get_slice_count(".") - 1) if lhs.contains(".") else lhs
					lhs = lhs.trim_suffix(")").get_slice(" ", lhs.get_slice_count(" ") - 1)
					if names.has(lhs):
						body = line.substr(eq)
			if body == "":
				continue
			for m in re_str.search_all(body):
				# Skip literals passed to other calls: .get("name"), labels("key").
				var before := body.substr(0, m.get_start()).strip_edges()
				if before.ends_with("("):
					var call := re_call.search(before)
					if call == null or not call.get_string(1) in LABEL_CALLS:
						continue
				var s := re_fmt.sub(m.get_string(1), "X", true).replace("\\n", "\n")
				if s.strip_edges() == "":
					continue
				checked += 1
				var words := lowercase_words(s)
				if not words.is_empty():
					bad.append("%s:%d \"%s\" (%s)" % [path.trim_prefix("res://"), i + 1, m.get_string(1), ", ".join(words)])
	for b in bad:
		print("      " + b)
	_check(checked > 50, "the scan found button labels in code (%d)" % checked)
	_check(bad.is_empty(), "every button label in code is Title Case (%d not)" % bad.size())


func _collect(dir: String, out: Array[String]) -> void:
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		_collect(dir.path_join(d), out)


# ------------------------------------------------------------- live check

func _check_live() -> void:
	print("\n== Live check")
	get_tree().change_scene_to_file("res://menu.tscn")
	var menu: MainMenu = null
	var t0 := Time.get_ticks_msec()
	while menu == null and Time.get_ticks_msec() - t0 < 5000:
		await _frames(1)
		menu = get_tree().current_scene as MainMenu
	_check(menu != null, "the menu opens")
	if menu == null:
		return
	await _frames(3)
	_scan("main menu")
	_scan_text(menu, "main menu")
	menu._show_join()
	await _frames(2)
	_scan("multiplayer")
	_scan_text(menu, "multiplayer")
	menu._show_replays()
	await _frames(2)
	_scan("replays")
	_scan_text(menu, "replays")
	menu._show_join()
	menu._leave_join()
	menu._show_single_maps()
	await _frames(2)
	_scan("single player maps")
	_scan_text(menu, "single player maps")
	# Status lines and name errors shown on the menu.
	for msg in [PlayerProfile.problem("a"), PlayerProfile.problem("x".repeat(99)), PlayerProfile.problem("!!!!")]:
		_check(lowercase_words(msg, true).is_empty(), "main menu: name hint \"%s\" is Title Case" % msg)
	# Settings lives on the Audio autoload, which is off without a sound
	# card, so open its own copy.
	var settings := AudioSettings.new()
	get_tree().root.add_child(settings)
	await _frames(2)
	settings.set_open(true)
	await _frames(2)
	_scan("settings")
	_check(_find_text(settings, "Edit Key Bindings") != null, "settings has an Edit Key Bindings button")
	settings.queue_free()
	var keys := KeybindMenu.new()
	get_tree().root.add_child(keys)
	await _frames(2)
	_scan("key bindings")
	keys.queue_free()
	menu._open_feedback()
	await _frames(2)
	_scan("feedback")
	for c in get_tree().root.find_children("*", "FeedbackForm", true, false):
		c.queue_free()
	menu.open_patch_notes()
	await _frames(2)
	_scan("patch notes")
	for i in CollectionScreen.TABS.size():
		menu.open_collection(i)
		await _frames(3)
		_scan("Collection, " + CollectionScreen.TABS[i])
	menu.close_collection()
	for i in ShopScreen.TABS.size():
		menu.open_shop(i)
		await get_tree().process_frame
		_scan("Shop, " + ShopScreen.TABS[i][0])
	menu._shop.close()
	menu.open_profile()
	await _frames(3)
	_scan("Profile")
	for c in menu.get_children():
		if c is ProfileScreen:
			c.close()

	# An offline match: Voyager select, then the HUD, shop and Esc menu.
	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = 5
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(20)
	_scan("match")
	var world := get_tree().current_scene
	for n in world.find_children("*", "ShopPanel", true, false):
		if n.has_method("toggle"):
			n.toggle()
		else:
			(n as CanvasItem).visible = true
	await _frames(3)
	_scan("shop")
	var leave := LeavePrompt.new()
	world.add_child(leave)
	await _frames(3)
	_scan("Esc menu")
	_check(_find_text(leave, "Quit To Desktop") != null and _find_text(leave, "Leave Match") != null, "the Esc menu has Leave Match and Quit To Desktop")


func _scan(where: String) -> void:
	var bad: Array[String] = []
	var all := get_tree().root.find_children("*", "BaseButton", true, false)
	for b in _buttons:
		if is_instance_valid(b) and not all.has(b):
			all.append(b)
	var count := 0
	for b in all:
		var labels: Array[String] = []
		if "text" in b and str(b.text) != "":
			labels.append(str(b.text))
		if b is OptionButton:
			for i in (b as OptionButton).item_count:
				labels.append((b as OptionButton).get_item_text(i))
		for l in labels:
			count += 1
			var words := lowercase_words(l)
			if not words.is_empty() and not _seen.has(l):
				_seen[l] = true
				bad.append("\"%s\" (%s)" % [l.replace("\n", "\\n"), ", ".join(words)])
	for x in bad:
		print("      " + x)
	_check(bad.is_empty(), "%s: every button is Title Case (%d labels, %d not)" % [where, count, bad.size()])


## The main menu follows the rule for everything on it, not just buttons:
## labels, captions, tooltips, text box hints and dropdown entries.
func _scan_text(menu: Node, where: String) -> void:
	var bad: Array[String] = []
	var count := 0
	for c in menu.find_children("*", "", true, false):
		if c.name in ["PatchNotes", "FeedbackForm"] or not (c is Control or c is PopupMenu):
			continue
		var texts: Array[String] = []
		if c is Label and c.is_visible_in_tree():
			texts.append((c as Label).text)
		if c is Control and (c as Control).tooltip_text != "":
			texts.append(NewContent.strip((c as Control).tooltip_text))
		if c is LineEdit:
			texts.append((c as LineEdit).placeholder_text)
		if c is PopupMenu:
			for i in (c as PopupMenu).item_count:
				texts.append((c as PopupMenu).get_item_text(i))
		for t in texts:
			if t.strip_edges() == "":
				continue
			count += 1
			var words := lowercase_words(t, true)
			if not words.is_empty() and not _seen.has(t):
				_seen[t] = true
				bad.append("\"%s\" (%s)" % [t.replace("\n", "\\n"), ", ".join(words)])
	for x in bad:
		print("      " + x)
	_check(bad.is_empty(), "%s: all menu text is Title Case (%d texts, %d not)" % [where, count, bad.size()])


func _find_text(n: Node, text: String) -> BaseButton:
	for b in n.find_children("*", "Button", true, false):
		if (b as Button).text == text:
			return b
	return null


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _key(k: Key) -> void:
	for pressed in [true, false]:
		var e := InputEventKey.new()
		e.keycode = k
		e.physical_keycode = k
		e.pressed = pressed
		Input.parse_input_event(e)
		Input.flush_buffered_events()
		await _frames(1)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _finish() -> void:
	print("RESULT: %s (%d failures)" % ["OK" if _failures == 0 else "FAILED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)
