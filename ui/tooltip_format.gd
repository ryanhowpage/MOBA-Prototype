class_name TooltipFormat
extends RefCounted
## Turns plain tooltip text into easy-to-read rich text (BBCode) for
## DarkRelay.tooltip. The text stays plain everywhere else (data, tests, the
## engine's default tooltip), and this only adds looks:
##   - The first line is the title: bigger and bold. A leading "[Q]" or
##     "[Passive]" becomes a key badge; a trailing "(...)" is dimmed.
##   - In ranked numbers ("80 / [110] / 140") the current rank is gold.
##   - Numbers are bold. KIN / kinetic is orange, NRG / energy is purple,
##     true damage white, healing green, shields pale blue, crowd control
##     yellow and gold amounts gold, the same colors as combat text.
##   - Lines for costs and cooldowns ("Mana", "Cooldown", "Cost") are dimmed,
##     labels like "Right now:", "Talent X:", "Active (...):" stand out,
##     "• " lines are stat bullets and "~ " lines are dim italic flavor.
## Presentation only.

const COL_TITLE := DarkRelay.TRUE_TEXT
const COL_BODY := Color("D9DEEA")
const COL_DIM := Color("8C95AB")
const COL_RANK := DarkRelay.GOLD
const COL_BADGE_BG := DarkRelay.HULL_EDGE
const COL_BADGE := DarkRelay.MANA
const COL_LABEL := DarkRelay.MANA
const COL_TALENT := Color("C9A8FF")
const COL_NOW := DarkRelay.GOOD
const COL_CC := Color("FFE066")

const TITLE_SIZE := 19
const SMALL_SIZE := 14

static var _words: RegEx
static var _rank: RegEx


## The whole tooltip as BBCode.
static func bbcode(text: String) -> String:
	var lines := text.split("\n")
	var out := PackedStringArray()
	for i in lines.size():
		out.append(_title(lines[i]) if i == 0 else _line(lines[i]))
	return "\n".join(out)


## Item tooltip text (plain, for TooltipFormat or the default tooltip): name,
## its one-line identity, each stat on its own line, what it does (the
## description without its opening flavor line), and its price. `owner`
## (optional) is shown after the name, e.g. an enemy's item on the scoreboard.
static func item_text(it: ItemData, owner := "") -> String:
	var lines := PackedStringArray()
	lines.append(it.display_name + ("  (%s)" % owner if owner != "" else ""))
	if it.identity != "":
		lines.append("~ " + it.identity)
	var stats := it.stat_text()
	if stats != "":
		for s in stats.split(", "):
			lines.append("• " + s)
	var paras := Array(it.description.strip_edges().split("\n\n", false))
	# The first paragraph is flavor when more follow; the rest says what it does.
	if paras.size() > 1:
		paras.pop_front()
	for p in paras:
		var line := str(p).strip_edges()
		if line != "" and not line.begins_with("Starter for") and not line.begins_with("Advanced item:"):
			lines.append(AbilityText.wrap_text(line))
	if it.cost > 0 and it.purchasable:
		lines.append("Cost %d gold" % it.cost)
	return "\n".join(lines)


static func _title(line: String) -> String:
	var badge := ""
	var rest := line
	if rest.begins_with("["):
		var close := rest.find("]")
		if close > 1 and close <= 12:
			badge = rest.substr(1, close - 1)
			rest = rest.substr(close + 1).strip_edges(true, false)
	var tail := ""
	var paren := rest.rfind("  (")
	if paren > 0 and rest.ends_with(")"):
		tail = rest.substr(paren + 2)
		rest = rest.substr(0, paren)
	var s := ""
	if badge != "":
		s += "[bgcolor=#%s][color=#%s][b] %s [/b][/color][/bgcolor] " % [COL_BADGE_BG.to_html(false), COL_BADGE.to_html(false), _esc(badge)]
	s += "[font_size=%d][b][color=#%s]%s[/color][/b][/font_size]" % [TITLE_SIZE, COL_TITLE.to_html(false), _esc(rest)]
	if tail != "":
		s += "  [color=#%s]%s[/color]" % [COL_DIM.to_html(false), _esc(tail)]
	return s


static func _line(line: String) -> String:
	if line.strip_edges() == "":
		return ""
	if line.begins_with("~ "):
		return "[i][color=#%s]%s[/color][/i]" % [COL_DIM.to_html(false), _esc(line.substr(2))]
	var indent := ""
	var body := line
	while body.begins_with(" "):
		indent += " "
		body = body.substr(1)
	if body.begins_with("• "):
		return indent + "[color=#%s]•[/color] %s" % [COL_LABEL.to_html(false), _colorize(body.substr(2))]
	for dim in ["Mana ", "Cooldown ", "Cost ", "Rank shared", "Drag to", "Not learned", "Sells", "Another "]:
		if body.begins_with(dim):
			return indent + "[font_size=%d][color=#%s]%s[/color][/font_size]" % [SMALL_SIZE, COL_DIM.to_html(false), _colorize(body, true)]
	# "Label: rest" with a short label gets the label lit up.
	var colon := body.find(": ")
	if colon > 0 and colon <= 40:
		var label := body.substr(0, colon)
		var col := COL_LABEL
		if label.begins_with("Talent") or label.begins_with("Lv "):
			col = COL_TALENT
		elif label == "Right now":
			col = COL_NOW
		if label.begins_with("Talent") or label.begins_with("Lv ") or label == "Right now" or label.begins_with("Active") or label.begins_with("Passive") or label.begins_with("Quest") or label.begins_with("On completion"):
			return indent + "[b][color=#%s]%s:[/color][/b] %s" % [col.to_html(false), _esc(label), _colorize(body.substr(colon + 2))]
	return indent + _colorize(body)


## Escapes BBCode, then colors numbers and keywords in one pass. `quiet`
## keeps numbers unbolded (dim lines).
static func _colorize(text: String, quiet := false) -> String:
	if _words == null:
		_rank = RegEx.create_from_string("\\[([0-9][^\\]\\[]*)\\]")
		_words = RegEx.create_from_string(
			"(?<rank>\u0001[^\u0002]*\u0002)" +
			"|(?<kin>(?:[+]?\\d+(?:\\.\\d+)?%?\\s)?(?:\\(\\+?\\d+%\\s)?(?:KIN\\)?|kinetic(?: damage| pen)?|Kinetic Pen)\\b)" +
			"|(?<nrg>(?:[+]?\\d+(?:\\.\\d+)?%?\\s)?(?:\\(\\+?\\d+%\\s)?(?:NRG\\)?|energy(?: damage| pen)?|Energy Pen)\\b)" +
			"|(?<tru>true damage)" +
			"|(?<gold>[+]?\\d+\\s(?:bonus\\s)?gold\\b)" +
			"|(?<heal>\\b(?:[Hh]eal(?:s|ed|ing)?|[Ll]ifesteal|[Hh]ealth/s)\\b)" +
			"|(?<shield>\\b[Ss]hield(?:s|ed|ing)?\\b)" +
			"|(?<cc>\\b(?:[Ss]tun(?:s|ned)?|[Rr]oot(?:s|ed)?|[Ss]low(?:s|ed)?|[Ss]ilence(?:s|d)?|knock(?:s|ed)? (?:back|up)|airborne|[Ff]ear(?:s|ed)?|[Tt]aunt(?:s|ed)?|[Cc]harm(?:s|ed)?|[Ss]uppress(?:es|ed)?)\\b)" +
			"|(?<num>[+-]?\\d+(?:\\.\\d+)?%?(?:\\ss\\b)?)")
	# Current-rank markers "[110]" -> sentinels, before "[" is escaped.
	var t := _rank.sub(text, "\u0001$1\u0002", true)
	var out := ""
	var at := 0
	for m in _words.search_all(t):
		out += _esc(t.substr(at, m.get_start() - at))
		var s := m.get_string()
		var piece := ""
		if m.get_string("rank") != "":
			piece = "[b][color=#%s]%s[/color][/b]" % [COL_RANK.to_html(false), _esc(s.substr(1, s.length() - 2))]
		elif m.get_string("kin") != "":
			piece = _paint(s, DarkRelay.KINETIC_TEXT)
		elif m.get_string("nrg") != "":
			piece = _paint(s, DarkRelay.ENERGY_TEXT)
		elif m.get_string("tru") != "":
			piece = "[b][color=#%s]%s[/color][/b]" % [DarkRelay.TRUE_TEXT.to_html(false), s]
		elif m.get_string("gold") != "":
			piece = _paint(s, DarkRelay.GOLD_TEXT)
		elif m.get_string("heal") != "":
			piece = _paint(s, DarkRelay.HEAL_TEXT)
		elif m.get_string("shield") != "":
			piece = _paint(s, DarkRelay.SHIELD_TEXT)
		elif m.get_string("cc") != "":
			piece = _paint(s, COL_CC)
		else:
			piece = _esc(s) if quiet else "[b][color=#%s]%s[/color][/b]" % [COL_TITLE.to_html(false), _esc(s)]
		out += piece
		at = m.get_end()
	out += _esc(t.substr(at))
	return out


static func _paint(s: String, col: Color) -> String:
	return "[color=#%s]%s[/color]" % [col.to_html(false), _esc(s)]


## BBCode-safe text: "[" becomes [lb]; sentinels left from rank markers go.
static func _esc(s: String) -> String:
	return s.replace("[", "[lb]").replace("\u0001", "").replace("\u0002", "")
