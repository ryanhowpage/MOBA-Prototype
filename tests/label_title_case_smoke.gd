extends Node
## Headless test: headings, captions and other labels that aren't buttons are in
## Title Case too ("Damage To Voyagers", "3 Of 10 Ready"). Buttons have their own
## test (button_title_case_smoke) and announcements theirs
## (announcement_title_case_smoke):
##   godot --headless --path . res://tests/label_title_case_smoke.tscn
## Two passes:
##  1. Code scan. Reads the text written straight into a label call (LABEL_CALLS)
##     under ui/. Text that ends or breaks like a sentence is skipped, and so are
##     the sentences without a period in SENTENCES.
##  2. Data. Item stat lines, Voyager titles and story roles, and camp names.

const TitleCase := preload("res://tests/button_title_case_smoke.gd")
const LABEL_CALLS := "label|title_label|_label|_caption|_section|heading|head|small|_text|draw_string|show_state"
## Lowercase on purpose: units and "vs".
const SMALL := ["s", "m", "g", "vs", "e.g."]
## Full sentences that carry no period on screen.
const SENTENCES := [
	"Viewers see the match as it happens", "This match is shown X s late", "X start 1 to 0 up",
	"Look for these marks next to player names", "The graph starts in a few seconds",
	"The numbers come up after the first game", "These fill the window until you close them",
	"Matches recorded on the server and on this computer",
	"The app can switch your scenes by itself: draft, match, replay, results and standings",
]

var _failures := 0


func _ready() -> void:
	print("\n== Code scan")
	var call_re := RegEx.create_from_string("\\b(?:%s)\\(" % LABEL_CALLS)
	var text_re := RegEx.create_from_string("\"((?:[^\"\\\\]|\\\\.)*)\"")
	var format_re := RegEx.create_from_string("%[-+ 0#]*[0-9]*(?:\\.[0-9]+)?[sdfxXcv]")
	var checked := 0
	for file in DirAccess.get_files_at("res://ui"):
		if not file.ends_with(".gd"):
			continue
		var lines := FileAccess.get_file_as_string("res://ui/" + file).split("\n")
		for i in lines.size():
			var line: String = lines[i].strip_edges()
			if line.begins_with("#") or line.contains("func "):
				continue
			var at := call_re.search(line)
			if at == null:
				continue
			for m in text_re.search_all(line, at.get_end()):
				var text := format_re.sub(m.get_string(1), "X", true).replace("\\n", "\n")
				if _is_id(text) or _is_sentence(text):
					continue
				checked += 1
				var bad := lowercase_words(text)
				if not bad.is_empty():
					_check(false, "%s:%d \"%s\" (%s)" % [file, i + 1, m.get_string(1), ", ".join(bad)])
	_check(checked > 200, "the scan found labels in code (%d)" % checked)

	print("\n== Data")
	for file in DirAccess.get_files_at("res://data/items"):
		var it := load("res://data/items/" + file.trim_suffix(".remap")) as ItemData
		if it != null:
			_cased(it.stat_text(), it.display_name + "'s stats")
	for file in DirAccess.get_files_at("res://data"):
		if file.trim_suffix(".remap").ends_with(".tres"):
			var d := load("res://data/" + file.trim_suffix(".remap")) as ChampionData
			if d != null:
				_cased(d.title, d.display_name + "'s title")
				_cased(d.story_role, d.display_name + "'s story role")
	for file in DirAccess.get_files_at("res://data/map"):
		if file.trim_suffix(".remap").ends_with(".tres"):
			var camp := load("res://data/map/" + file.trim_suffix(".remap")) as CampData
			if camp != null:
				_cased(camp.display_name, "camp " + file)

	print("\nRESULT: %s (%d failures)" % ["OK" if _failures == 0 else "FAILED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


static func lowercase_words(text: String) -> PackedStringArray:
	var out := PackedStringArray()
	for w in TitleCase.lowercase_words(text, true):
		# "x3" counts and "{key:" placeholders aren't words.
		if w != "xX" and not w.begins_with("{") and not w.lstrip("(").rstrip("),:") in SMALL:
			out.append(w)
	return out


## Keys and ids passed along with a label: "gold", "spectate_free_camera".
static func _is_id(text: String) -> bool:
	return RegEx.create_from_string("^[a-z0-9_:/.]*$").search(text) != null


static func _is_sentence(text: String) -> bool:
	return text in SENTENCES or RegEx.create_from_string("[.!?…]\\)?\\s*$|[.!?] ").search(text) != null


func _cased(text: String, what: String) -> void:
	# "Queen of the Hive": titles may keep short joining words lowercase.
	var bad := Array(lowercase_words(text)).filter(func(w: String) -> bool: return not w in ["of", "the", "from", "and"])
	if not bad.is_empty():
		_check(false, "%s: \"%s\" (%s)" % [what, text, ", ".join(bad)])


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1
