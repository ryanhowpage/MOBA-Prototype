extends Node
## Headless test: the team color sets (core/team_colors.gd). Each set keeps the
## teams and the monsters apart for the players it is for, the pick is saved
## and waits for the next match, names and server lines follow it, and models
## built after a switch take the new colors. Run from the project folder:
##   godot --headless --path . res://tests/team_colors_smoke.tscn
## Prints PASS/FAIL lines; exits 1 on any failure.

const SCRATCH := "user://team_colors_smoke.cfg"
## Machado et al. (2009), full-strength colorblindness, linear RGB rows.
const VISION := {
	"typical": [Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1)],
	"red-blind": [Vector3(0.152286, 1.052583, -0.204868), Vector3(0.114503, 0.786281, 0.099216), Vector3(-0.003882, -0.048116, 1.051998)],
	"green-blind": [Vector3(0.367322, 0.860646, -0.227968), Vector3(0.280085, 0.672501, 0.047413), Vector3(-0.01182, 0.04294, 0.968881)],
	"blue-blind": [Vector3(1.255528, -0.076749, -0.178779), Vector3(-0.078411, 0.930809, 0.147602), Vector3(0.004733, 0.691367, 0.3039)],
}
## Who each set is for.
const MADE_FOR := {
	"classic": ["typical"], "red_green": ["typical", "red-blind", "green-blind"],
	"blue_yellow": ["typical", "blue-blind"], "high_contrast": ["typical", "red-blind", "green-blind", "blue-blind"],
}
## Smallest color difference (CIEDE2000) between two teams, and between a team
## and the monsters. Classic's red and green score 13 for green-blind players.
const TEAM_GAP := 28.0
const NEUTRAL_GAP := 17.0

var failures := 0


func _check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		failures += 1


func _ready() -> void:
	var old_path: String = Display.settings_path
	Display.settings_path = SCRATCH
	DirAccess.remove_absolute(SCRATCH)
	Display.load_settings()
	_test_gaps()
	_test_setting()
	_test_names()
	_test_models()
	_test_panel()
	DirAccess.remove_absolute(SCRATCH)
	Display.settings_path = old_path
	Display.load_settings()
	Display.apply_team_colors()
	print("%d failures" % failures)
	get_tree().quit(1 if failures > 0 else 0)


func _test_gaps() -> void:
	for id in TeamColors.IDS:
		var row: Dictionary = TeamColors.SETS[id]
		for who in MADE_FOR[id]:
			var team_gap := INF
			var neutral_gap := INF
			for a in 3:
				neutral_gap = minf(neutral_gap, _gap(row.teams[a], row.neutral, who))
				for b in range(a + 1, 3):
					team_gap = minf(team_gap, _gap(row.teams[a], row.teams[b], who))
			_check(team_gap >= TEAM_GAP, "%s, %s: teams %.0f apart" % [row.label, who, team_gap])
			_check(neutral_gap >= NEUTRAL_GAP, "%s, %s: monsters %.0f from the nearest team" % [row.label, who, neutral_gap])


func _test_setting() -> void:
	_check(Display.team_colors == TeamColors.CLASSIC and Game.team_color(0) == Color(0.3, 0.55, 1.0), "Classic is the default")
	Display.set_team_colors("red_green")
	_check(Game.team_color(2) == TeamColors.SETS.red_green.teams[2] and not Display.team_colors_waiting(), "outside a match a pick applies at once")
	Display.team_colors = TeamColors.CLASSIC
	Display.load_settings()
	_check(Display.team_colors == "red_green", "the pick is saved")
	var unit := Node3D.new()
	Game.units.append(unit)
	Display.set_team_colors("high_contrast")
	_check(TeamColors.current == "red_green" and Display.team_colors_waiting(), "a pick made in a match waits")
	Game.units.erase(unit)
	unit.free()
	Game.reset()
	_check(TeamColors.current == "high_contrast" and not Display.team_colors_waiting(), "the next match uses it")
	Display.set_team_colors("nonsense")
	_check(Display.team_colors == "high_contrast", "an unknown set is ignored")
	TeamColors.locked = true
	TeamColors.use("red_green")
	_check(TeamColors.current == TeamColors.CLASSIC, "a server stays on Classic")
	TeamColors.locked = false
	_check(SettingsSync.FILES.display[1].has("team_colors"), "the pick follows the account")


func _test_names() -> void:
	TeamColors.use("high_contrast")
	var classic: Array = TeamColors.SETS.classic.teams
	_check(Game.team_name(1) == "Orange" and Game.team_name(2) == "White" and Game.team_name(3) == "Neutral", "names follow the colors")
	_check(TeamColors.local_text("Green captured the Reactor (+90 gold)", classic[2]) == "White captured the Reactor (+90 gold)", "a server line names the local color")
	_check(TeamColors.local_text("Red paused the match", DarkRelay.UI_LINE) == "Red paused the match", "a player called Red keeps their name")
	_check(TeamColors.local_text("Ana is Blue, Bo is Red. Ana drafts first.", DarkRelay.UI_LINE) == "Ana is Blue, Bo is Orange. Ana drafts first.", "side lines are translated")
	_check(TeamColors.local_text("Red used Red Alert", classic[1]) == "Orange used Red Alert", "Red Alert keeps its name")
	_check(TeamColors.local_color(classic[1]) == Game.team_color(1) and TeamColors.local_color(DarkRelay.WARN) == DarkRelay.WARN, "server team colors are translated, others kept")
	_check(TeamColors.local_text("Blue is Blue, Red is Red. Red drafts first.", DarkRelay.UI_LINE) == "Blue is Blue, Orange is Orange. Orange drafts first.", "W35: unnamed side and first drafter agree")
	Game.team_labels = ["Red Giants", "", ""]
	_check(TeamColors.local_text("Red Giants is Blue, Red is Red. Red Giants drafts first.", DarkRelay.UI_LINE) == "Red Giants is Blue, Orange is Orange. Red Giants drafts first.", "W35: preserve a named side beside an unnamed one")
	_check(TeamColors.local_text("Red captured the Reactor", classic[1]) == "Orange captured the Reactor", "W35: partially named tournament")
	Game.team_labels = ["Sun", "Red Giants", ""]
	_check(TeamColors.local_text("Red Giants won", classic[1]) == "Red Giants won" and Game.team_name(1) == "Red Giants", "tournament names stay")
	_check(TeamColors.local_text("Red Giants Killed The Salvage Hauler", ThreeLaneMap.PIT_GLOW) == "Red Giants Killed The Salvage Hauler", "in objective lines too")
	_check(TeamColors.local_text("Sun is Blue, Red Giants is Red. Red Giants drafts first.", DarkRelay.UI_LINE) == "Sun is Blue, Red Giants is Orange. Red Giants drafts first.", "but their sides are translated")
	_check(TeamColors.local_text("First Selection: Red Giants takes Red side", classic[1]) == "First Selection: Red Giants takes Orange side", "and so is the side they take")
	Game.team_labels = ["", "", ""]
	for line in ["%s Killed The Salvage Hauler", "%s's Hauler Was Destroyed", "%s Captured A Jammer"]:
		_check(TeamColors.local_text(line % "Red", ThreeLaneMap.PIT_GLOW) == line % "Orange", "objective line: " + line % "Orange")
	_test_jammers()


## The Jammer pick in Voyager select, as a spectator sees it.
func _test_jammers() -> void:
	var panel := JammerPickPanel.new()
	add_child(panel)
	panel.setup(JammerPickPanel.Role.SPECTATOR, 0)
	var texts := []
	var tints := []
	for l in panel.find_children("*", "Label", true, false):
		texts.append(l.text)
		tints.append(l.get_theme_color("font_color"))
	_check("Orange" in texts and not "Red" in texts and Game.team_color(1) in tints, "the Jammer pick shows the team's name and color")
	panel.free()


## A model built in one set must not hand its cached colors to the next.
func _test_models() -> void:
	for make in [
			func() -> Node3D: return StructureModels.tower(Game.team_color(1)),
			func() -> Node3D: return NpcModels.lane_creep("melee", Game.team_color(1)),
			func() -> Node3D: return SharedGear.vision_ward(Game.team_color(1))]:
		var seen := []
		for id in [TeamColors.CLASSIC, "high_contrast", TeamColors.CLASSIC]:
			TeamColors.use(id)
			var n: Node3D = make.call()
			seen.append(_colors_of(n))
			n.free()
		_check(seen[0] != seen[1] and seen[0] == seen[2], "a model takes the colors of the set in use (%d colors)" % seen[0].size())


func _colors_of(root: Node) -> Array:
	var out := []
	for m in root.find_children("*", "MeshInstance3D", true, false):
		var mats: Array = [m.material_override]
		if m.mesh != null:
			for s in m.mesh.get_surface_count():
				mats.append(m.get_active_material(s))
				var cols = m.mesh.surface_get_arrays(s)[Mesh.ARRAY_COLOR]
				if cols != null:
					out.append(hash(cols))
		for mat in mats:
			if mat is StandardMaterial3D:
				out.append([mat.albedo_color, mat.emission])
			elif mat is ShaderMaterial:
				for p in mat.shader.get_shader_uniform_list():
					var v = mat.get_shader_parameter(p.name)
					if v is Color:
						out.append(v)
	return out


func _test_panel() -> void:
	Display.set_team_colors("red_green")
	var panel := AudioSettings.new()
	add_child(panel)
	var texts := []
	for l in panel.find_children("*", "Label", true, false):
		texts.append(l.text)
	_check("Colorblind And Team Colors" in texts and "Yellow" in texts, "Settings shows the section and the picked set's swatches")
	Display.set_team_colors("high_contrast")
	texts.clear()
	for l in panel.find_children("*", "Label", true, false):
		texts.append(l.text)
	_check("Orange" in texts and not "Yellow" in texts, "the swatches follow the pick")
	panel.free()


func _gap(a: Color, b: Color, who: String) -> float:
	return _de2000(_lab(a, VISION[who]), _lab(b, VISION[who]))


func _lab(c: Color, rows: Array) -> Vector3:
	var l := c.srgb_to_linear()
	var v := Vector3(l.r, l.g, l.b)
	v = Vector3(rows[0].dot(v), rows[1].dot(v), rows[2].dot(v)).clamp(Vector3.ZERO, Vector3.ONE)
	var xyz := Vector3(Vector3(0.4124564, 0.3575761, 0.1804375).dot(v) / 0.95047,
		Vector3(0.2126729, 0.7151522, 0.072175).dot(v), Vector3(0.0193339, 0.119192, 0.9503041).dot(v) / 1.08883)
	for i in 3:
		xyz[i] = pow(xyz[i], 1.0 / 3.0) if xyz[i] > 0.008856 else 7.787 * xyz[i] + 16.0 / 116.0
	return Vector3(116.0 * xyz.y - 16.0, 500.0 * (xyz.x - xyz.y), 200.0 * (xyz.y - xyz.z))


## The CIEDE2000 color difference of two Lab colors.
func _de2000(p: Vector3, q: Vector3) -> float:
	var cm := pow((Vector2(p.y, p.z).length() + Vector2(q.y, q.z).length()) / 2.0, 7.0)
	var g := 1.5 - 0.5 * sqrt(cm / (cm + pow(25.0, 7.0)))
	var c1 := Vector2(p.y * g, p.z).length()
	var c2 := Vector2(q.y * g, q.z).length()
	var h1 := fposmod(rad_to_deg(atan2(p.z, p.y * g)), 360.0)
	var h2 := fposmod(rad_to_deg(atan2(q.z, q.y * g)), 360.0)
	var dh := 2.0 * sqrt(c1 * c2) * sin(deg_to_rad((fposmod(h2 - h1 + 180.0, 360.0) - 180.0) / 2.0))
	var l := (p.x + q.x) / 2.0 - 50.0
	var c := (c1 + c2) / 2.0
	var h := fposmod((h1 + h2) / 2.0 + (180.0 if absf(h1 - h2) > 180.0 else 0.0), 360.0)
	var t := 1.0 - 0.17 * cos(deg_to_rad(h - 30.0)) + 0.24 * cos(deg_to_rad(2.0 * h)) \
		+ 0.32 * cos(deg_to_rad(3.0 * h + 6.0)) - 0.2 * cos(deg_to_rad(4.0 * h - 63.0))
	var x := (q.x - p.x) / (1.0 + 0.015 * l * l / sqrt(20.0 + l * l))
	var y := (c2 - c1) / (1.0 + 0.045 * c)
	var z := dh / (1.0 + 0.015 * c * t)
	var rt := -2.0 * sqrt(pow(c, 7.0) / (pow(c, 7.0) + pow(25.0, 7.0))) * sin(deg_to_rad(60.0 * exp(-pow((h - 275.0) / 25.0, 2.0))))
	return sqrt(x * x + y * y + z * z + rt * y * z)
