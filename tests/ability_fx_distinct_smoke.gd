extends Node
## Headless test: no two Voyager abilities look alike, and no effect color
## sits near a team color. Run from the project folder:
##   godot --headless --path . res://tests/ability_fx_distinct_smoke.tscn
## Every pair of Q/W/E/R abilities gets a look-alike score from what is
## actually drawn (visuals/fx_catalog.gd recipe + ability kind): main color
## 0.30, accent 0.10, particle motif 0.15, cast form 0.10, same kind 0.15,
## plus 0.20 for the part that kind shows most (ground pattern for zones,
## projectile shape for shots, shape 0.12 + ground 0.08 for dashes, the kind
## itself for the rest). A pair at LIMIT or above fails: give one of them a
## different shape, ground, form or accent (a kit keeps its motif and hue).
## The form "kit" only counts as shared within one Voyager.
## Saturated effect colors must also stay TEAM_GAP_DEG of hue away from
## every team color, so an enemy's ability never reads as an ally's; status
## effect colors (visuals/status_fx.gd) too.
## Prints PASS/FAIL lines; exits 1 on any failure.

const LIMIT := 0.7
const TEAM_GAP_DEG := 29.5
const SHOT := ["skillshot", "hook", "grapple", "target_shot", "pin_shot", "delayed_shot"]
const DASH := ["dash", "engage_dash", "ally_dash", "ram", "slip", "mark_step", "rail_slide", "slide_step"]
const ZONE := ["area", "field"]

var _failures := 0


func _ready() -> void:
	var team_hues: Array = []
	for t in 3:
		team_hues.append(Game.team_color(t).h * 360.0)
	var keys: Array = []
	var kinds := {}
	for d in ChampionSelect.find_champions():
		var id: String = d.resource_path.get_file().get_basename()
		var order := ["Q", "W", "E", "R"]
		for i in mini(d.abilities.size(), 4):
			var key := "%s:%s" % [id, order[i]]
			if FxCatalog.RECIPES.has(key) and d.abilities[i] != null:
				keys.append(key)
				kinds[key] = d.abilities[i].kind
	_check(keys.size() > 100, "found %d Voyager abilities with recipes" % keys.size())
	var near := 0
	for key in FxCatalog.RECIPES:
		var r: Array = FxCatalog.RECIPES[key]
		for i in 2:
			var c := Color(r[i])
			if c.s >= 0.35:
				for th in team_hues:
					if _hue_gap(c.h * 360.0, th) < TEAM_GAP_DEG:
						near += 1
						_check(false, "%s color %s keeps clear of team hue %.0f" % [key, r[i], th])
	_check(near == 0, "no effect color sits near a team color")
	var near_status := 0
	for st in StatusFx.COLORS:
		var c: Color = StatusFx.COLORS[st]
		if c.s >= 0.35:
			for th in team_hues:
				if _hue_gap(c.h * 360.0, th) < TEAM_GAP_DEG:
					near_status += 1
					_check(false, "status %s color %s keeps clear of team hue %.0f" % [st, c.to_html(false), th])
	_check(near_status == 0, "no status effect color sits near a team color")
	var alike := 0
	for i in keys.size():
		for j in range(i + 1, keys.size()):
			var s := _score(keys[i], keys[j], kinds)
			if s >= LIMIT:
				alike += 1
				_check(false, "%s and %s look different (look-alike score %.2f)" % [keys[i], keys[j], s])
	_check(alike == 0, "%d abilities, no look-alike pairs" % keys.size())
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _score(a: String, b: String, kinds: Dictionary) -> float:
	var p: Array = FxCatalog.RECIPES[a]
	var q: Array = FxCatalog.RECIPES[b]
	var ka: String = kinds[a]
	var kb: String = kinds[b]
	var s := 0.0
	s += 0.30 if _close(Color(p[0]), Color(q[0])) else 0.0
	s += 0.10 if _close(Color(p[1]), Color(q[1])) else 0.0
	s += 0.15 if p[2] == q[2] else 0.0
	# "kit" is each Voyager's own drawing (visuals/fx_kits/), not a shared form.
	var own: bool = p[4] == "kit" and a.get_slice(":", 0) != b.get_slice(":", 0)
	s += 0.10 if p[4] == q[4] and not own else 0.0
	# Kind "kit" says nothing about the look: only the same colors, motif, form
	# and named ground together read alike.
	if ka == "kit" and kb == "kit":
		s += 0.10 if p[3] != "" and p[3] == q[3] else 0.0
		return snappedf(s, 0.01)
	s += 0.15 if ka == kb else 0.0
	if ka in ZONE and kb in ZONE:
		s += 0.20 if (p[3] if p[3] != "" else "rings") == (q[3] if q[3] != "" else "rings") else 0.0
	elif ka in SHOT and kb in SHOT:
		s += 0.20 if p[5] == q[5] else 0.0
	elif ka in DASH and kb in DASH:
		s += (0.12 if p[5] == q[5] else 0.0) + (0.08 if p[3] == q[3] else 0.0)
	else:
		s += 0.20 if ka == kb else 0.0
	return snappedf(s, 0.01)


## Two colors read alike: both pale and of similar brightness, or both
## colorful with hues under 18 degrees apart.
func _close(x: Color, y: Color) -> bool:
	if x.s < 0.2 and y.s < 0.2:
		return absf(x.v - y.v) < 0.2
	if x.s < 0.2 or y.s < 0.2:
		return false
	return _hue_gap(x.h * 360.0, y.h * 360.0) < 18.0


func _hue_gap(a: float, b: float) -> float:
	var d := fmod(absf(a - b), 360.0)
	return minf(d, 360.0 - d)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAIL  " + what)
