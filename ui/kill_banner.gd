class_name KillBanner
extends Control
## The animated banner for a multikill ("Triple Kill") or a team wipe: a slim
## strip under the score bar with the killer's splash art, their name and the
## faces of who fell. The HUD places it above the announcements, inside their
## own room, so it never reaches down into the fight; where a window has no
## room for it, the same words go in the feed instead. Listens to
## Game.unit_died and never changes game state. Settings can turn it off.

## A new banner opened, or the one on screen changed or closed.
signal changed
## There is no room for a banner now: say this in the feed.
signal unplaced(text: String, team: int)

const HEIGHT := 62.0
const MAX_WIDTH := 520.0
const MIN_WIDTH := 320.0
## Seconds on screen for 2, 3, 4 and 5 kills in a row; a wipe counts as 4.
const SHOW := [2.4, 2.8, 3.2, 3.8]
const OPEN_TIME := 0.22
const CLOSE_TIME := 0.25
## A banner stays at least this long before someone else's takes its place.
const MIN_SHOW := 1.3
## A banner that had to wait longer than this is old news.
const MAX_WAIT := 4.0
## How far the strip's ends lean, in pixels.
const LEAN := 16.0
const FACE := 24.0
## The part of the splash art the strip shows, head and shoulders: where it
## starts and how wide it is, as shares of the art. Its height follows.
const ART_AT := Vector2(0.15, 0.17)
const ART_WIDE := 0.82
## Deaths that came while the match loaded arrive in one burst at the start.
const SETTLE := 1.0

var _age := 0.0
## Killer -> {at, victims}: their kills in a row, by the scoreboard's rule.
var _chains := {}
## What is on screen: {killer, title, name, sub, team, rank, art, faces, tint}.
var _shown := {}
var _time := 0.0
## Seconds since the title last changed (it lands with a punch).
var _punch := 0.0
var _next := {}
var _next_age := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	hide()
	Game.unit_died.connect(_on_unit_died)


func _process(delta: float) -> void:
	_age += delta
	if not _next.is_empty():
		_next_age += delta
		if _next_age > MAX_WAIT:
			_next = {}
		elif _shown.is_empty() or _time >= MIN_SHOW:
			var waiting := _next
			_next = {}
			_open(waiting)
	if _shown.is_empty():
		return
	_time += delta
	_punch += delta
	if _time >= _length():
		clear()
	else:
		queue_redraw()


## Takes the banner off the screen and forgets the one waiting.
func clear() -> void:
	_next = {}
	if _shown.is_empty():
		return
	_shown = {}
	hide()
	changed.emit()


func showing() -> bool:
	return not _shown.is_empty()


func _length() -> float:
	return SHOW[clampi(int(_shown.rank) - 2, 0, SHOW.size() - 1)]


## The Voyager a kill counts for: a pet's owner, a decoy's maker.
static func killer_of(killer):
	if killer == null or not is_instance_valid(killer):
		return null
	if killer.is_pet:
		killer = killer.owner_champ
	elif killer is Decoy:
		killer = killer.maker
	return killer if killer != null and is_instance_valid(killer) and killer.is_champion else null


## Whether nobody of team `t` is left standing. A team of one is never wiped.
static func wiped(t: int) -> bool:
	var size := 0
	for u in Game.voyagers:
		if is_instance_valid(u) and u.team == t:
			size += 1
			if u.alive:
				return false
	return size > 1


func _on_unit_died(victim, by) -> void:
	if not is_instance_valid(victim) or not victim.is_champion:
		return
	var killer = killer_of(by)
	if killer == null or killer.team == victim.team:
		return
	var chain: Dictionary = _chains.get(killer, {})
	if chain.is_empty() or Game.match_time - chain.at > MatchStats.MULTI_KILL_WINDOW or Game.match_time < chain.at:
		chain = {"victims": []}
		_chains[killer] = chain
	chain.at = Game.match_time
	chain.victims.append(victim)
	if _age < SETTLE or not Display.kill_banners or Game.game_over:
		return
	var kills: int = chain.victims.size()
	var wipe := wiped(victim.team)
	if kills < 2 and not wipe:
		return
	_offer(_entry(killer, chain.victims, victim.team if wipe else -1))


func _entry(killer, victims: Array, wiped_team: int) -> Dictionary:
	var kills := mini(victims.size(), TopPlays.NAMES.size() - 1)
	var multi: String = TopPlays.NAMES[kills]
	var wipe := wiped_team >= 0
	# Three or more kills outrank the wipe they finished.
	var title := "Team Wipe" if wipe and kills < 3 else multi
	var sub := ""
	if wipe:
		sub = "Team Wipe" if kills >= 3 else (multi if kills == 2 else "")
	# Somebody who fell may have left the match since.
	var fallen: Array = victims.filter(func(u) -> bool: return is_instance_valid(u)).slice(-5)
	if wipe and kills < 3:
		fallen = Game.voyagers.filter(func(u) -> bool: return is_instance_valid(u) and u.team == wiped_team)
	var c: Color = killer.data.color_tint
	return {"killer": killer, "title": title, "name": KillFeed.short_name(killer.unit_name), "sub": sub,
		"team": killer.team, "rank": maxi(kills, 4 if wipe else 2), "tint": Color.from_hsv(c.h, minf(c.s, 0.65), 1.0),
		"art": AbilityIcons.splash(killer.data, VoyagerSkins.worn(killer)),
		"faces": fallen.slice(0, 5).map(func(u) -> Texture2D: return AbilityIcons.face(u.data))}


## Shows `e` now, or after the one on screen had its moment. The same
## Voyager's next kill changes their banner in place.
func _offer(e: Dictionary) -> void:
	if _shown.is_empty() or _shown.killer == e.killer or _time >= MIN_SHOW:
		_open(e)
	elif _next.is_empty() or _next.killer == e.killer or e.rank >= _next.rank:
		_next = e
		_next_age = 0.0


func _open(e: Dictionary) -> void:
	var same: bool = not _shown.is_empty() and is_same(_shown.killer, e.killer)
	_shown = e
	# Already open: stay open and only land the new title.
	_time = OPEN_TIME if same else 0.0
	_punch = 0.0
	show()
	changed.emit()
	queue_redraw()


## Called by the HUD with the room for the banner (no width: none). Returns
## the height it takes.
func place(center_x: float, top: float, width: float) -> float:
	if _shown.is_empty():
		return 0.0
	if width < MIN_WIDTH:
		var words: String = "%s: %s" % [_shown.name, _shown.title]
		var team: int = _shown.team
		_shown = {}
		hide()
		unplaced.emit.call_deferred(words, team)
		return 0.0
	var w := minf(width, MAX_WIDTH)
	position = Vector2(center_x - w * 0.5, top).round()
	size = Vector2(w, HEIGHT)
	return HEIGHT


## A four-cornered piece of the leaning strip from `x0` to `x1` (at the
## bottom edge), its left and right ends colored `c0` and `c1`.
func _slab(x0: float, x1: float, y0: float, y1: float, c0: Color, c1: Color, tex: Texture2D = null, part := Rect2()) -> void:
	if x1 <= x0:
		return
	var a := LEAN * (1.0 - y0 / HEIGHT)
	var b := LEAN * (1.0 - y1 / HEIGHT)
	var points := PackedVector2Array([Vector2(x0 + a, y0), Vector2(x1 + a, y0), Vector2(x1 + b, y1), Vector2(x0 + b, y1)])
	var uvs := PackedVector2Array()
	if tex != null:
		for p in points:
			uvs.append(part.position + part.size * Vector2(p.x / size.x, p.y / HEIGHT))
	draw_primitive(points, PackedColorArray([c0, c1, c1, c0]), uvs, tex)


func _draw() -> void:
	if _shown.is_empty():
		return
	var left := _length() - _time
	# The strip opens from the middle and closes the same way.
	var open := 1.0 - pow(1.0 - clampf(_time / OPEN_TIME, 0.0, 1.0), 3.0)
	open = minf(open, clampf(left / CLOSE_TIME, 0.0, 1.0))
	var fade := open
	var right := size.x - LEAN
	var x0 := right * 0.5 * (1.0 - open)
	var x1 := right - x0
	var art_end := right * 0.4
	var team := Game.team_color(_shown.team)
	var dark := Color(DarkRelay.VOID, 0.92)
	_slab(x0, x1, 0.0, HEIGHT, dark, Color(DarkRelay.VOID, 0.72))
	# The art drifts sideways behind the strip and melts into its dark side.
	var art: Texture2D = _shown.art
	if art != null and art_end > x0:
		var shown := art_end + LEAN
		var tall := ART_WIDE * HEIGHT / shown * art.get_width() / art.get_height()
		var part := Rect2(ART_AT, Vector2(ART_WIDE * size.x / shown, tall))
		part.position.x += 0.05 * (1.0 - 1.0 / (1.0 + _time * 1.5)) - 0.03
		var mid := maxf(x0, art_end * 0.68)
		_slab(x0, mid, 0.0, HEIGHT, Color.WHITE, Color.WHITE, art, part)
		_slab(mid, art_end, 0.0, HEIGHT, Color.WHITE, Color(1, 1, 1, 0), art, part)
	# Team color on the edges, and a light that runs along the strip once.
	_slab(x0, x1, 0.0, 2.0, team, Color(team, 0.25))
	_slab(x0, x1, HEIGHT - 2.0, HEIGHT, team, Color(team, 0.25))
	_slab(x0, minf(x0 + 4.0, x1), 0.0, HEIGHT, team, team)
	var run := (_punch - 0.05) / 0.5
	if run > 0.0 and run < 1.0:
		var at := lerpf(-50.0, right, run)
		var shine := Color(Color.WHITE, 0.4 * (1.0 - run))
		var off := Color(Color.WHITE, 0.0)
		_slab(clampf(at, x0, x1), clampf(at + 30.0, x0, x1), 0.0, HEIGHT, off, shine)
		_slab(clampf(at + 30.0, x0, x1), clampf(at + 50.0, x0, x1), 0.0, HEIGHT, shine, off)
	# The title lands: big and white, then its own size and color.
	var font := DarkRelay.display_font(true)
	var x := art_end + 10.0
	var room := right - x - 2.0
	var fs := 28
	while fs > 18 and font.get_string_size(_shown.title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > room:
		fs -= 1
	var land := clampf(_punch / 0.18, 0.0, 1.0)
	var grow := lerpf(1.35, 1.0, 1.0 - pow(1.0 - land, 2.0))
	var title_color := Color.WHITE.lerp(_shown.tint, clampf((_punch - 0.1) / 0.3, 0.0, 1.0))
	draw_set_transform(Vector2(x, 30.0), 0.0, Vector2.ONE * grow)
	_words(font, Vector2.ZERO, _shown.title, fs, Color(title_color, fade * clampf(land * 2.0, 0.0, 1.0)), -1.0)
	draw_set_transform(Vector2.ZERO)
	# The fallen, each face arriving a little after the one before.
	var faces: Array = _shown.faces
	var fx := right - 2.0 - faces.size() * (FACE + 3.0)
	for i in faces.size():
		var come := clampf((_time - OPEN_TIME * 0.5 - i * 0.05) / 0.15, 0.0, 1.0)
		if come <= 0.0 or faces[i] == null:
			continue
		var r := Rect2(fx + i * (FACE + 3.0), 35.0 - 6.0 * (1.0 - come), FACE, FACE)
		draw_rect(r, Color(DarkRelay.INSET, fade * come))
		draw_texture_rect(faces[i], r, false, Color(0.8, 0.8, 0.85, fade * come))
		DrawShapes.frame(self, r, Color(DarkRelay.BAD, 0.8 * fade * come), 1.0)
	var line: String = _shown.name if _shown.sub == "" else "%s  ·  %s" % [_shown.name, _shown.sub]
	var small := DarkRelay.ui_font(600)
	var wide := fx - x - 6.0
	if small.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, DarkRelay.FS_SMALL).x > wide:
		line = _shown.name
	_words(small, Vector2(x, 51.0), line, DarkRelay.FS_SMALL, Color(1, 1, 1, fade), maxf(wide, 40.0))


func _words(font: Font, at: Vector2, text: String, fs: int, c: Color, width: float) -> void:
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, width, fs, 5, Color(0, 0, 0, c.a))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, width, fs, c)
