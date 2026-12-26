class_name WaitingPage
extends RefCounted
## The Waiting scene in OBS: a page of its own rather than the app's window, as
## the caster is busy picking the next match there. It shows a big Voyager,
## Starting Soon, who plays next and a countdown to the planned start.
## core/obs_link.gd writes it to the app's folder and puts it in OBS as a browser
## source; the page looks at state.js there every few seconds, so it needs no
## server and stays up while the app is closed.

const DIR := "user://obs_waiting"
## Raise it when the page or its pictures change.
const VERSION := "1"
const FONTS := ["ChakraPetch-Bold", "Inter-Variable"]
## They take turns.
const VOYAGERS := ["null", "keel", "coil", "corvid", "vesper", "rime"]

static var _written := ""


static func file() -> String:
	return ProjectSettings.globalize_path(DIR.path_join("index.html"))


## Writes the page and its pictures, once for each version of them.
static func make() -> void:
	var stamp := DIR.path_join("version.txt")
	if FileAccess.file_exists(stamp) and FileAccess.get_file_as_string(stamp) == VERSION:
		return
	DirAccess.make_dir_recursive_absolute(DIR)
	for font: String in FONTS:
		_save(font + ".ttf", (load("res://art/fonts/%s.ttf" % font) as FontFile).data)
	_save("logo.png", RelayLogo.logo_texture(300.0).get_image().save_png_to_buffer())
	var names := {}
	for id: String in VOYAGERS:
		var data: ChampionData = load("res://data/%s.tres" % id)
		var art := AbilityIcons.splash(data).get_image()
		if art.is_compressed():
			art.decompress()
		art.convert(Image.FORMAT_RGB8)
		_save(id + ".jpg", art.save_jpg_to_buffer(0.92))
		names[id] = data.display_name
	_save("index.html", HTML.replace("/*VOYAGERS*/{}", JSON.stringify(names)).to_utf8_buffer())
	_save("version.txt", VERSION.to_utf8_buffer())
	_written = ""


## Tells the page what is next.
static func update(net: DedicatedServer, page: Dictionary) -> void:
	var text := "show(%s);" % JSON.stringify(state(net, page))
	if text != _written and DirAccess.dir_exists_absolute(DIR):
		_written = text
		_save("state.js", text.to_utf8_buffer())


static func _save(to: String, what: PackedByteArray) -> void:
	var f := FileAccess.open(DIR.path_join(to), FileAccess.WRITE)
	if f != null:
		f.store_buffer(what)


## {teams: [[name, color]], line, at}: `at` is the planned start in Unix time, or
## 0. From the lobby the caster is in, else the tournament's next match.
static func state(net: DedicatedServer, page: Dictionary) -> Dictionary:
	var out := {"teams": [], "line": "", "at": 0}
	var event := str(page.get("name", ""))
	var open := CupPage.matches(page).filter(func(m: Dictionary) -> bool: return m.status != "done")
	var comp: Dictionary = net.lobby.get("comp", {}) if net != null and not net.replaying else {}
	var names: Array = comp.get("team_names", []).map(func(n: Variant) -> String: return str(n))
	var sides := range(names.size()).filter(func(t: int) -> bool: return names[t] != "")
	var here := names.filter(func(n: String) -> bool: return n != "")
	here.sort()
	var is_here := func(m: Dictionary) -> bool:
		var teams: Array = m.teams.duplicate()
		teams.sort()
		return teams == here
	if sides.size() > 1 and comp.get("series_over", false):
		# The tournament's page can take a while to say this one is done.
		open = open.filter(func(m: Dictionary) -> bool: return m.status != "live" or not is_here.call(m))
	elif sides.size() > 1:
		out.teams = sides.map(func(t: int) -> Array: return [names[t], Game.team_color(t).lightened(0.35).to_html(false)])
		var parts := PackedStringArray()
		if net.match_name != "":
			parts.append(net.match_name)
		if int(comp.get("series", 1)) > 1:
			parts.append("Game %d" % mini(int(comp.get("games", 0)) + 1, int(comp.series)))
			parts.append("Best Of %d" % int(comp.series))
		out.line = " · ".join(parts)
		for m in open:
			if is_here.call(m):
				out.at = _unix(m.get("time"))
		return out
	if open.is_empty():
		return out
	# The match the referee marked for the stream, else the one round to come.
	var on_stream := open.filter(func(m: Dictionary) -> bool: return m.get("live", false))
	var next: Dictionary = on_stream[0] if not on_stream.is_empty() else open[0]
	var together := open.filter(func(m: Dictionary) -> bool: return str(m.id).left(4) == str(next.id).left(4) and str(m.id).begins_with("S1R"))
	var what := CupPage.match_title(str(next.id))
	if on_stream.is_empty() and together.size() > 1:
		what = "Stage 1, Round %s" % str(next.id)[3]
	else:
		out.teams = CupPage.teams(page, next).map(func(n: String) -> Array: return [n, ""])
	var parts := PackedStringArray([event, what])
	if int(next.series) > 1:
		parts.append("Best Of %d" % int(next.series))
	out.line = " · ".join(parts)
	if next.status != "live":
		out.at = _unix(next.get("time"))
	return out


static func _unix(time: Variant) -> int:
	return int(Time.get_unix_time_from_datetime_string(str(time).trim_suffix("Z"))) if time is String and time != "" else 0


## The page. Everything it loads is next to it.
const HTML := """<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<title>Waiting</title>
<style>
@font-face { font-family: "Chakra Petch"; src: url("ChakraPetch-Bold.ttf"); }
@font-face { font-family: Inter; src: url("Inter-Variable.ttf"); font-weight: 100 900; }
* { margin: 0; box-sizing: border-box; }
html { background: #0B0F1A; }
body { width: 1920px; height: 1080px; position: relative; overflow: hidden; transform-origin: 0 0; color: #F4F6FB; font: 500 28px Inter, sans-serif; }
.art { position: absolute; left: 330px; top: 0; width: 1920px; height: 1080px; opacity: 0; transition: opacity 1.5s; }
.art.on { opacity: 1; }
.shade { position: absolute; inset: 0; background:
	linear-gradient(90deg, #0B0F1A 0, #0B0F1A 330px, rgba(11,15,26,.9) 620px, rgba(11,15,26,.3) 1000px, rgba(11,15,26,0) 1200px),
	linear-gradient(0deg, rgba(11,15,26,.9), rgba(11,15,26,0) 300px); }
.logo { position: absolute; left: 112px; top: 76px; height: 150px; }
.words { position: absolute; left: 112px; top: 318px; width: 1000px; }
.big, #clock, #teams, #who { font-family: "Chakra Petch", sans-serif; }
.big { font-size: 124px; line-height: 1.1; }
#clock { font-size: 150px; line-height: 1.1; margin-top: 20px; color: #FFD54F; font-variant-numeric: tabular-nums; }
#teams { font-size: 52px; line-height: 1.25; margin-top: 44px; }
#teams i { font-style: normal; font-size: 34px; color: #A9B4CC; margin: 0 24px; }
#line { margin-top: 14px; }
.site { position: absolute; left: 112px; top: 980px; font-size: 24px; font-weight: 600; }
#who { position: absolute; right: 112px; top: 936px; font-size: 46px; }
</style>
</head>
<body>
<div id="arts"></div>
<div class="shade"></div>
<img class="logo" src="logo.png" alt="The Relay">
<div class="words">
<div class="big">Starting Soon</div>
<div id="clock"></div>
<div id="teams"></div>
<div id="line"></div>
</div>
<div class="site">relaymoba.com</div>
<div id="who"></div>
<script>
const voyagers = Object.entries(/*VOYAGERS*/{});
const $ = id => document.getElementById(id);
let at = 0, turn = 0;
for (const [id] of voyagers) {
	const img = document.createElement("img");
	img.className = "art";
	img.src = id + ".jpg";
	$("arts").append(img);
}
function next() {
	[...$("arts").children].forEach((img, i) => img.classList.toggle("on", i === turn));
	$("who").textContent = voyagers.length ? voyagers[turn][1] : "";
	turn = (turn + 1) % voyagers.length;
}
function tick() {
	const s = Math.ceil(at - Date.now() / 1000);
	const two = n => String(n).padStart(2, "0");
	// A start that has passed, or is a day away, has no countdown.
	$("clock").textContent = at <= 0 || s <= 0 || s > 86400 ? ""
		: s >= 3600 ? `${Math.floor(s / 3600)}:${two(Math.floor(s / 60) % 60)}:${two(s % 60)}` : `${Math.floor(s / 60)}:${two(s % 60)}`;
}
// Called by state.js, which the Spectator app writes.
function show(state) {
	at = state.at;
	$("line").textContent = state.line;
	$("teams").replaceChildren(...state.teams.flatMap(([name, color], i) => {
		const team = document.createElement("span");
		team.textContent = name;
		if (color) team.style.color = "#" + color;
		if (!i) return [team];
		const vs = document.createElement("i");
		vs.textContent = "vs";
		return [vs, team];
	}));
	tick();
}
function look() {
	const s = document.createElement("script");
	s.src = "state.js?" + Date.now();
	s.onload = s.onerror = () => s.remove();
	document.body.append(s);
}
function fit() { document.body.style.transform = `scale(${Math.min(innerWidth / 1920, innerHeight / 1080)})`; }
fit(); next(); look();
addEventListener("resize", fit);
setInterval(tick, 250);
setInterval(look, 3000);
if (voyagers.length > 1) setInterval(next, 20000);
</script>
</body>
</html>
"""
