class_name KillFeed
extends VBoxContainer
## Short announcements on the right of the screen when a champion dies or a
## tower falls ("Beepis killed Flashpoint", "Red tower destroyed"). Each line fades
## after a few seconds. Ending a kill streak reads "Dart shut down Kite (+325
## bounty)" (Champion.last_shutdown, see BountyRules). Listens to
## Game.unit_died; never changes game state.

const SHOW_TIME := 6.0
const FADE_TIME := 1.0
const MAX_LINES := 5

## One entry per line: {label, age}.
var _lines: Array = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	alignment = BoxContainer.ALIGNMENT_BEGIN
	add_theme_constant_override("separation", 4)
	Game.unit_died.connect(_on_unit_died)
	Game.team_eliminated.connect(_on_team_eliminated)


func _process(delta: float) -> void:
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


func _on_unit_died(u, killer) -> void:
	if not is_instance_valid(u):
		return
	if u.is_champion:
		var text := "%s was executed" % u.unit_name
		if killer != null and is_instance_valid(killer):
			var who: String = killer.unit_name if killer.is_champion else ("A " + str(killer.unit_name).to_lower())
			text = "%s killed %s" % [who, u.unit_name]
		# Ending a kill streak: "Dart shut down Kite (+325 bounty)".
		var shutdown: int = u.get("last_shutdown") if u.get("last_shutdown") != null else 0
		if shutdown > 0:
			if killer != null and is_instance_valid(killer) and killer.is_champion:
				text = "%s shut down %s" % [killer.unit_name, u.unit_name]
			text += "  (+%d bounty)" % shutdown
		add_line(text, _team_col(Game.destroyer_team(u, killer)))
	elif u is Tower:
		var by := Game.destroyer_team(u, killer)
		var text := "%s tower destroyed" % Game.team_name(u.team)
		if Game.team_count > 2 and Game.is_team(by):
			text += " by %s" % Game.team_name(by)
		add_line(text, _team_col(by))


## Last team standing: a core fell and its team is out.
func _on_team_eliminated(t: int, by_team: int) -> void:
	var text := "%s team is out" % Game.team_name(t)
	if Game.is_team(by_team):
		text += ", core destroyed by %s" % Game.team_name(by_team)
	add_line(text, _team_col(by_team))


func add_line(text: String, col: Color) -> void:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l.add_theme_font_size_override("font_size", 18)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	l.add_theme_constant_override("outline_size", 6)
	add_child(l)
	_lines.append({"label": l, "age": 0.0})
	while _lines.size() > MAX_LINES:
		(_lines[0]["label"] as Label).queue_free()
		_lines.remove_at(0)
