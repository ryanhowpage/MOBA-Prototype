class_name KillFeed
extends VBoxContainer
## Short announcements in the upper third of the screen when a champion dies
## or a tower falls ("Beepis Killed Flashpoint", "Red Tower Destroyed"), in
## Title Case (see title_case; player names stay as typed). Each line fades
## after a few seconds. Ending a kill streak reads "Beepis Shut Down Kite (+325
## Bounty)" (Champion.last_shutdown, see BountyRules). Listens to
## Game.unit_died; never changes game state. Also says when overtime starts
## (Game.in_overtime, The Spire).
## Stays on screen whatever the window size: it never grows past the box the
## HUD gives it (a long line wraps onto a second one and only then ends in "…",
## names are cut to NAME_MAX letters), and
## the oldest lines drop out when the box is too short for all of them.

const SHOW_TIME := 6.0
const FADE_TIME := 1.0
const MAX_LINES := 5
## Longest name a line spells out in full (the IGN limit); longer ones end in "…".
const NAME_MAX := 16
const FONT_SIZE := 18
const SEPARATION := 4
## Rows one announcement may wrap onto before it ends in "…".
const MAX_ROWS := 2
## Short words Title Case keeps lowercase unless they start the line or follow
## a colon (articles, short conjunctions and prepositions, the "s" of seconds).
const SMALL_WORDS := ["a", "an", "the", "and", "but", "or", "nor", "for", "so", "yet",
		"as", "at", "by", "in", "of", "off", "on", "per", "to", "up", "via", "vs", "s"]

## The tallest the feed may get, set by the HUD from the room it has on screen
## (0: no limit beyond MAX_LINES). A container grows to fit its lines, so the
## feed drops lines to stay inside this rather than its current size.
var centered := true
var max_height := 0.0:
	set(v):
		max_height = v
		_fit_lines()

## One entry per line: {label, age}.
var _lines: Array = []
## True once this match's overtime line has shown (Game.in_overtime).
var _overtime_shown := false


func _ready() -> void:
	Game.bond_feed.connect(func(label, team): add_line(title_case(label), _team_col(team), true))
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	alignment = BoxContainer.ALIGNMENT_CENTER if centered else BoxContainer.ALIGNMENT_BEGIN
	add_theme_constant_override("separation", SEPARATION)
	# Grow toward the screen, never past the right edge, and draw nothing
	# outside the box the HUD places it in.
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	clip_contents = true
	Game.unit_died.connect(_on_unit_died)
	Game.team_eliminated.connect(_on_team_eliminated)


func _process(delta: float) -> void:
	if not _overtime_shown and Game.in_overtime():
		_overtime_shown = true
		add_line(title_case("Overtime: super minions, structures take more damage"), DarkRelay.CRIT_ATTACK, true)
	for i in range(_lines.size() - 1, -1, -1):
		var e: Dictionary = _lines[i]
		e["age"] += delta
		var l: Label = e["label"]
		l.modulate.a = clampf((SHOW_TIME + FADE_TIME - e["age"]) / FADE_TIME, 0.0, 1.0)
		if e["age"] >= SHOW_TIME + FADE_TIME:
			l.queue_free()
			_lines.remove_at(i)


## A line takes the (lightened) color of the team that got the kill.
func _team_col(t: int) -> Color:
	return Game.team_color(t).lightened(0.2)


## `text` in Title Case: every word starts with a capital except SMALL_WORDS
## in the middle of a line. Format codes (%s, %d), numbers and words with
## capitals already in them are left as they are, so run it on a line's
## template before player names go in ("%s killed %s" -> "%s Killed %s").
static func title_case(text: String) -> String:
	if text.contains("\n"):
		var out := PackedStringArray()
		for line in text.split("\n"):
			out.append(title_case(line))
		return "\n".join(out)
	var words := text.split(" ")
	var start := true
	for i in words.size():
		var w: String = words[i]
		if w == "":
			continue
		var core := w.lstrip("(\"'+")
		var lead := w.substr(0, w.length() - core.length())
		# Paths, file names and links ("user://notes/a.png") keep their case.
		var path_like := core.contains("/") or core.contains("\\") or core.contains("_")
		if core != "" and not path_like and not core.begins_with("%") and core[0] == core[0].to_lower() and core[0] != core[0].to_upper():
			var bare := core.rstrip(",.:;!?)\"'").to_lower()
			if start or not SMALL_WORDS.has(bare):
				core = core[0].to_upper() + core.substr(1)
		words[i] = lead + core
		start = w.ends_with(":") or w.ends_with(".") or w.ends_with("?") or w.ends_with("!")
	return " ".join(words)


## `s` cut to NAME_MAX letters, ending in "…" when it was longer.
static func short_name(s) -> String:
	var t := str(s).strip_edges()
	return t if t.length() <= NAME_MAX else t.left(NAME_MAX - 1).strip_edges() + "…"


func _on_unit_died(u, killer) -> void:
	if not is_instance_valid(u):
		return
	if u.is_champion:
		var victim := short_name(u.unit_name)
		var text := title_case("%s was executed") % victim
		if killer != null and is_instance_valid(killer):
			var who: String = short_name(killer.unit_name) if killer.is_champion or killer is Monster else title_case("a " + short_name(killer.unit_name).to_lower())
			text = title_case("%s killed %s") % [who, victim]
		# Ending a kill streak: "Beepis Shut Down Kite (+325 Bounty)".
		var shutdown: int = u.get("last_shutdown") if u.get("last_shutdown") != null else 0
		if shutdown > 0:
			if killer != null and is_instance_valid(killer) and killer.is_champion:
				text = title_case("%s shut down %s") % [short_name(killer.unit_name), victim]
			text += title_case("  (+%d bounty)") % shutdown
		add_line(text, _team_col(Game.destroyer_team(u, killer)), true)
	elif u is Tower:
		var by := Game.destroyer_team(u, killer)
		var text := title_case("%s tower destroyed") % Game.team_name(u.team)
		if Game.team_count > 2 and Game.is_team(by):
			text += " by %s" % Game.team_name(by)
		add_line(text, _team_col(by), true)


## Last team standing: a core fell and its team is out.
func _on_team_eliminated(t: int, by_team: int) -> void:
	# First, so the knockout itself stays when the feed has room for one line.
	if Game.side_lane() != null and Game.eliminated.size() == 1:
		add_line(title_case("The side lane runs through %s's base") % Game.team_name(t), _team_col(-1), true)
	var text := title_case("%s team is out") % Game.team_name(t)
	if Game.is_team(by_team):
		text += title_case(", core destroyed by %s") % Game.team_name(by_team)
	add_line(text, _team_col(by_team), true)


## Empties the feed (a replay jumped to another moment).
func clear_lines() -> void:
	for e in _lines:
		e["label"].queue_free()
	_lines.clear()


## Every line is an in-game announcement, so it is shown in Title Case
## (writing-style rule). Pass `cased` when `text` was already cased from its
## template, so player names put into it keep the case they were typed in.
func add_line(text: String, col: Color, cased := false) -> void:
	var l := Label.new()
	l.text = text if cased else title_case(text)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if centered else HORIZONTAL_ALIGNMENT_RIGHT
	# Never wider than the feed: a line too long for it ends in "…" instead
	# of pushing the feed off the right edge of the screen.
	# A long line (the Relay Leviathan's) wraps onto a second row first.
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.max_lines_visible = MAX_ROWS
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.size_flags_horizontal = Control.SIZE_FILL
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", FONT_SIZE)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	l.add_theme_constant_override("outline_size", 6)
	add_child(l)
	_lines.append({"label": l, "age": 0.0})
	_fit_lines()


## How many of the newest lines fit in `max_height` (at least one, at most
## MAX_LINES). A line that wraps takes the room of two.
func lines_that_fit() -> int:
	if max_height <= 0.0:
		return MAX_LINES
	if _lines.is_empty():
		return clampi(int((max_height + SEPARATION) / (FONT_SIZE * 1.4 + SEPARATION)), 1, MAX_LINES)
	var used := -float(SEPARATION)
	var n := 0
	for i in range(_lines.size() - 1, -1, -1):
		used += line_height(_lines[i]["label"]) + SEPARATION
		if n > 0 and used > max_height:
			break
		n += 1
	return clampi(n, 1, MAX_LINES)


## Height `l` takes in the feed: one row, or MAX_ROWS when its text is wider
## than the feed.
func line_height(l: Label) -> float:
	var row := maxf(FONT_SIZE * 1.4, l.get_line_height())
	var width := offset_right - offset_left if anchor_left == anchor_right else size.x
	if width <= 0.0:
		width = size.x
	var font := l.get_theme_font("font")
	var text_w := font.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x if font != null else 0.0
	return row * (MAX_ROWS if width > 0.0 and text_w > width - 2.0 else 1)


## Drops the oldest lines past MAX_LINES, or past what the box has room for.
func _fit_lines() -> void:
	var keep := lines_that_fit()
	while _lines.size() > keep:
		var l: Label = _lines[0]["label"]
		remove_child(l)
		l.queue_free()
		_lines.remove_at(0)
