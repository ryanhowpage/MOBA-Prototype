class_name NewContent
## "NEW" badges on tooltips for recently added Voyagers, items and features.
##
## What counts as new is data, not code: data/new_content.json lists each
## entry with the date it was added, and an entry stays new for "days" days
## after that date (by the player's clock). To mark something new, add a line;
## to retire it early, delete the line. Names match case-insensitively
## against a Voyager's or item's display name (or an item's id); features use
## the keys the UI passes to tag() (see the "feature" entries in the file).
##
## How the badge shows: tag() puts an invisible marker and an empty first line
## in front of a tooltip's text. Engine tooltips (plain tooltip_text) get the
## badge drawn on that line by the scene-tree hook install() sets up; custom
## tooltips call badge()/wrap() themselves. If the hook ever misses, the
## player only sees a blank first line, never the marker.
##
## Pure presentation: nothing here touches the simulation.

const DATA_FILE := "res://data/new_content.json"
## Word joiner + zero-width space: renders as nothing in any font.
const MARK := "⁠​"
const DEFAULT_DAYS := 14
const COL_BADGE := Color("FFC23D")
const COL_BADGE_TEXT := Color("1A1205")

static var _loaded := false
static var _days := DEFAULT_DAYS
## kind -> {lowercase name: added unix time}
static var _entries := {}
## Overrides the clock in tests (unix seconds); 0 uses the real clock.
static var now_override := 0.0


static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	_entries = {"voyager": {}, "item": {}, "feature": {}}
	if not FileAccess.file_exists(DATA_FILE):
		return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(DATA_FILE))
	if typeof(parsed) != TYPE_DICTIONARY:
		push_warning("NEW tags: can't read %s" % DATA_FILE)
		return
	_days = int(parsed.get("days", DEFAULT_DAYS))
	for e in parsed.get("entries", []):
		if typeof(e) != TYPE_DICTIONARY:
			continue
		var kind := str(e.get("kind", "")).to_lower()
		if not _entries.has(kind):
			continue
		var t := Time.get_unix_time_from_datetime_string(str(e.get("added", "")) + "T00:00:00")
		_entries[kind][str(e.get("name", "")).to_lower()] = t


## Reloads the data file (tests).
static func reload() -> void:
	_loaded = false
	_load()


static func _now() -> float:
	return now_override if now_override > 0.0 else Time.get_unix_time_from_system()


## True while the named Voyager, item or feature is inside its NEW window.
static func is_new(kind: String, name: String) -> bool:
	_load()
	var table: Dictionary = _entries.get(kind, {})
	var key := name.to_lower()
	if not table.has(key):
		return false
	var age := _now() - float(table[key])
	return age >= -86400.0 and age < float(_days) * 86400.0


static func is_new_voyager(data) -> bool:
	return data != null and is_new("voyager", str(data.display_name))


static func is_new_item(it) -> bool:
	return it != null and (is_new("item", str(it.display_name)) or is_new("item", str(it.id)))


## Every name of one kind that is new right now (patch notes, tests).
static func new_names(kind: String) -> Array:
	_load()
	var out := []
	for n in _entries.get(kind, {}):
		if is_new(kind, n):
			out.append(n)
	return out


## The tooltip text with the NEW marker in front when is_new is true.
static func tag(text: String, is_new_now: bool) -> String:
	if not is_new_now or text.begins_with(MARK):
		return text
	return MARK + "\n" + text


static func tag_item(text: String, it) -> String:
	return tag(text, is_new_item(it))


static func tag_voyager(text: String, data) -> String:
	return tag(text, is_new_voyager(data))


static func tag_feature(text: String, key: String) -> String:
	return tag(text, is_new("feature", key))


static func has_tag(text: String) -> bool:
	return text.begins_with(MARK)


## The text without the marker line.
static func strip(text: String) -> String:
	if not text.begins_with(MARK):
		return text
	return text.substr(MARK.length() + 1)


## The NEW pill: a small gold label.
static func badge(font_size: int = 12) -> Control:
	var p := PanelContainer.new()
	p.name = "NewBadge"
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = COL_BADGE
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	sb.content_margin_top = 0
	sb.content_margin_bottom = 0
	p.add_theme_stylebox_override("panel", sb)
	var l := Label.new()
	l.text = "NEW"
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", COL_BADGE_TEXT)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(l)
	return p


## A custom tooltip control with the badge above it.
static func wrap(content: Control) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	var row := HBoxContainer.new()
	row.add_child(badge())
	box.add_child(row)
	box.add_child(content)
	return box


## Watches the scene tree for engine tooltip labels that carry the marker.
## Display calls it once at startup (not on a headless server).
static func install(tree: SceneTree) -> void:
	if tree == null or tree.node_added.is_connected(_on_node_added):
		return
	tree.node_added.connect(_on_node_added)


static func _on_node_added(node: Node) -> void:
	if node is Label and has_tag((node as Label).text):
		decorate_label.call_deferred(node)


## Draws the badge on a tagged label's empty first line.
static func decorate_label(l: Label) -> void:
	if not is_instance_valid(l) or not has_tag(l.text) or l.get_node_or_null("NewBadge") != null:
		return
	var font_size := l.get_theme_font_size("font_size")
	var b := badge(clampi(font_size - 3, 10, 14))
	l.add_child(b)
	b.size = b.get_combined_minimum_size()
	# Centered on the empty first line.
	b.position = Vector2(0, maxf(0.0, floorf((l.get_line_height() - b.size.y) * 0.5)))
