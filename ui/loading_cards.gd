class_name LoadingCards
extends Control
## The match roster in team and seat order. Only portraits use the loading shader.

const Palette = preload("res://ui/voyager_select_layout.gd")
const LOADING_PORTRAIT := preload("res://ui/loading_portrait.gdshader")
var seats: Array = []
var map_name := ""
var mode_name := ""
var matchup := ""
var caption := ""
var tip_text := ""
var overall := 0
var local_percent := 0
var net: DedicatedServer
var muted := ShaderMaterial.new()


class Portrait extends Control:
	var image: Texture2D

	func _draw() -> void:
		if image == null or size.x <= 0 or size.y <= 0:
			return
		var source := image.get_size()
		var crop := size / maxf(size.x / source.x, size.y / source.y)
		var start := Vector2((source.x - crop.x) * 0.5, (source.y - crop.y) * 0.22)
		draw_texture_rect_region(image, Rect2(Vector2.ZERO, size), Rect2(start, crop))


class Seat extends Control:
	var data: ChampionData
	var who := ""
	var mine := false
	var team := 0
	var slot := -1
	var spells: PackedStringArray
	var relics: Array[Texture2D] = []
	## Reactor Module icon (null if none).
	var module: Texture2D = null
	## [badge, note, level, title, banner, mastery] (DedicatedServer._card_of), or []
	## without an account.
	var account: Array = []
	## Room for the line with player titles, when anyone wears one.
	var title_h := 0.0
	## Ranked matches only: the player's rank and step (RankIcon), -1 in placements.
	var ranked := false
	var rank := -1
	var step := 0
	var percent := -1
	var unit_scale := 1.0
	var picture := Portrait.new()
	var muted_material: ShaderMaterial
	## Moves the picture (null: it stays still).
	var motion: SplashMotion

	func _ready() -> void:
		picture.show_behind_parent = true
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(picture)
		clip_contents = true

	func set_progress(value: int) -> void:
		if percent == value:
			return
		percent = value
		var look: Material = null if value == 100 else muted_material
		if motion != null:
			motion.mute(value < 100, look)
		else:
			picture.material = look
		queue_redraw()

	func fit(rect: Rect2, factor: float) -> void:
		position = rect.position
		size = rect.size
		unit_scale = factor
		picture.position = Vector2.ONE
		picture.size = Vector2(size.x - 2, maxf(1, size.y - (88 + title_h) * factor))
		picture.queue_redraw()
		queue_redraw()

	func _label_size(px: int) -> int:
		return maxi(9, roundi(px * unit_scale))

	func _chip_text_width(text: String) -> float:
		return get_theme_default_font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, _label_size(11)).x

	func label(at: Vector2, text: String, px: int, color: Color, width := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
		draw_string(get_theme_default_font(), at, text, align, width, _label_size(px), color)

	func _draw() -> void:
		var s := unit_scale
		var w := size.x
		var h := size.y
		var bottom := picture.size.y + 1.0
		var inset := 9 * s
		draw_rect(Rect2(0, bottom, w, h - bottom), Palette.CARD)
		if account.size() > 4:
			Cosmetics.draw_banner(self, account[4], Rect2(0, bottom, w, (53 + title_h) * s), 0.6)
		draw_rect(Rect2(0, 0, w, 3 * s), Palette.team_color(team))
		if data != null:
			var tag := data.champion_class
			var tag_w := _chip_text_width(tag) + 9 * s
			draw_rect(Rect2(inset, 8*s, tag_w, 17*s), Color(Palette.BG, 0.86))
			label(Vector2(inset + 4*s, 21*s), tag, 11, Palette.SOFT)
			label(Vector2(inset, bottom + 18*s), data.display_name, 17, Palette.TEXT, w - 2*inset)
			# A ranked match shows the rank here instead of mastery.
			var mastery := "Mastery %d" % account[5] if account.size() > 5 and account[5] > 0 and not ranked else ""
			label(Vector2(inset, bottom + 33*s), data.title, 12, Palette.DIM, w - 2*inset - (72*s if ranked or mastery != "" else 0.0))
			if mastery != "":
				label(Vector2(inset, bottom + 33*s), mastery, 12, Palette.GOLD, w - 2*inset, HORIZONTAL_ALIGNMENT_RIGHT)
		if module != null:
			var mbox := Rect2(inset, 29*s, 22*s, 22*s)
			draw_rect(mbox, Palette.SEAT)
			draw_texture_rect(module, mbox.grow(-s), false)
		for i in relics.size():
			var box := Rect2(w - inset - 18*s, (8 + i*20)*s, 18*s, 18*s)
			draw_rect(box, Palette.SEAT)
			draw_texture_rect(relics[i], box.grow(-s), false)
		if ranked:
			# The emblem sits on the art's lower edge, its name above the Voyager's.
			var side_px := 46*s
			RankIcon.draw_on(self, rank, Rect2(w - inset - side_px, bottom - side_px*0.62, side_px, side_px))
			label(Vector2(inset, bottom + 33*s), RankIcon.title(rank, step), 12, RankIcon.color(rank), w - 2*inset, HORIZONTAL_ALIGNMENT_RIGHT)
		var pct_color := Palette.GOLD if percent == 100 else Palette.TEXT
		var baseline := Vector2(0, bottom - 8*s)
		label(baseline + Vector2(s, 2*s), "%d%%" % percent, 26, Color.BLACK, w, HORIZONTAL_ALIGNMENT_CENTER)
		label(baseline, "%d%%" % percent, 26, pct_color, w, HORIZONTAL_ALIGNMENT_CENTER)
		var who_x := inset
		if account.size() >= 3 and BadgeIcon.known(account[0]):
			BadgeIcon.draw_on(self, account[0], Rect2(inset - 2*s, bottom + 36*s, 18*s, 18*s))
			who_x += 18*s
		var side := "You" if mine else ("Lv %d" % account[2] if account.size() >= 3 and account[2] > 0 else "")
		label(Vector2(who_x, bottom + 50*s), who, 13, Palette.SOFT, w - who_x - (48*s if side != "" else inset))
		if side != "":
			label(Vector2(inset, bottom + 50*s), side, 12, Palette.GOLD if mine else Palette.DIM, w - 2*inset, HORIZONTAL_ALIGNMENT_RIGHT)
		if account.size() > 3 and title_h > 0.0:
			label(Vector2(inset, bottom + 64*s), Cosmetics.item_name("title", account[3]), 12, Palette.GOLD, w - 2*inset)
		var x := inset
		for spell in spells:
			var sw := minf(_chip_text_width(spell) + 10*s, (w - 2*inset - 4*s) / 2)
			var chip := Rect2(x, bottom + (55 + title_h)*s, sw, 16*s)
			draw_rect(chip, Palette.SEAT)
			draw_rect(chip, Palette.BORDER, false, s)
			label(Vector2(x + 4*s, bottom + (67 + title_h)*s), spell, 11, Palette.TEXT, sw - 7*s)
			x += sw + 4*s
		var track := Rect2(inset, h - 10*s, w - 2*inset, 4*s)
		draw_rect(track, Palette.BAR)
		track.size.x *= percent / 100.0
		draw_rect(track, Palette.GOLD if percent == 100 else Palette.TITLE)
		draw_rect(Rect2(Vector2.ONE*s, size - Vector2.ONE*2*s), Palette.GOLD if mine else Palette.BORDER, false, (2 if mine else 1)*s)


func _ready() -> void:
	muted.shader = LOADING_PORTRAIT
	resized.connect(_layout)
	mouse_filter = MOUSE_FILTER_STOP


func populate(rows: Array, map_id: String, connection: DedicatedServer = null) -> void:
	net = connection
	var live_net := net != null and not net.replaying
	for row in seats:
		for card in row:
			card.free()
	seats.clear()
	var roster := {}
	if net:
		for entry in net.last_roster:
			var roster_team: Dictionary = roster.get_or_add(int(entry[1]), {})
			roster_team[str(entry[2])] = entry
	var names := PackedStringArray()
	for team in rows.size():
		var team_name := Game.team_name(team)
		# Offline lineups always carry a row for Green, empty in a two-team match.
		if team < 2 or not rows[team].is_empty():
			names.append(team_name + " Team" if team_name == Game.side_name(team) else team_name)
		var group := []
		for index in rows[team].size():
			var d: ChampionData = rows[team][index]
			var card := Seat.new()
			add_child(card)
			card.data = d
			card.team = team
			card.muted_material = muted
			card.tooltip_text = d.display_name if d else ""
			var entry: Array = roster.get(team, {}).get(d.resource_path, []) if d else []
			card.slot = index
			if live_net and net.draft_state.get("teams", []).is_empty() and rows[team].size() < int(net.lobby.get("team_size", 0)):
				# A partial scoreboard has no physical slot. Human seats can be
				# resolved by their public player name, even without a draft.
				card.slot = -1
				var lobby_seats: Array = net.lobby.get("seats", [])
				if entry.size() > 14 and not str(entry[14]).is_empty() and team < lobby_seats.size():
					for i in lobby_seats[team].size():
						if lobby_seats[team][i].get("name", "") == entry[14] and lobby_seats[team][i].get("peer", 0) != 0:
							card.slot = i
							break
			var human: Dictionary = _entry(net.lobby.get("seats", []), team, card.slot) if net else {}
			var draft: Dictionary = _entry(net.draft_state.get("teams", []), team, card.slot) if net else {}
			card.mine = team == 0 and index == 0 if net == null else live_net and not net.spectating and card.slot >= 0 and team == int(net.lobby.get("team", -1)) and card.slot == int(net.lobby.get("seat", -1))
			card.who = str(human.get("name", "")) if human.get("peer", 0) != 0 else ""
			if card.who.is_empty() and draft.get("human", false):
				card.who = str(draft.get("name", ""))
			var ids: Array = draft.get("spells", [])
			var relic_ids: Array = draft.get("relics", [])
			var reactor = draft.get("reactor_page", {})
			if entry.size() > 14 and not str(entry[14]).is_empty():
				card.who = str(entry[14])
			if entry.size() > 17 and entry[17] is Array:
				card.account = entry[17]
			var skin := str(entry[18]) if entry.size() > 18 else ""
			if net == null and card.mine:
				skin = AccountProgress.worn_skin(d)
			card.picture.image = AbilityIcons.splash(d, skin)
			card.motion = SplashMotion.on(card.picture, d, skin)
			card.ranked = human.has("rank")
			card.rank = int(human.get("rank", -1))
			card.step = int(human.get("step", 0))
			if card.account.is_empty() and human.get("peer", 0) != 0:
				card.account = human.get("card", [])
			if entry.size() > 10:
				ids = entry[10]
			if entry.size() > 16 and entry[16] is Dictionary and not entry[16].is_empty():
				reactor = entry[16]
			if card.mine:
				if card.who.is_empty():
					card.who = PlayerProfile.player_name()
				if net == null and not Game.picked_spells.is_empty():
					ids = Game.picked_spells
				if net == null and not Game.picked_relics.is_empty():
					relic_ids = Game.picked_relics
				if net == null and not Game.picked_reactor_page.is_empty():
					reactor = Game.picked_reactor_page
			if card.who.is_empty():
				card.who = "Bot"
			if net == null and d:
				if ids.is_empty():
					ids = Spells.default_ids(d.champion_class)
				if relic_ids.is_empty():
					relic_ids = Relics.default_loadout(d.champion_class).map(func(r): return r.id)
				if not (reactor is Dictionary) or reactor.is_empty():
					reactor = ReactorPage.recommended(d.champion_class)
			if reactor is Dictionary:
				var m := ReactorPage.rules().find(String(reactor.get("module", "")))
				if m != null and m.is_module():
					card.module = AbilityIcons.reactor(m)
			for id in ids:
				var spell := Spells.by_id(str(id))
				if spell:
					card.spells.append(spell.display_name)
			for id in relic_ids.slice(0, 3):
				var relic := Relics.by_id(str(id))
				if relic:
					card.relics.append(AbilityIcons.relic(relic))
			group.append(card)
		seats.append(group)
	var count := _first_row().size()
	if net:
		count = int(net.lobby.get("team_size", count))
	map_name = MatchSetup.map_title(map_id, count)
	mode_name = MatchSetup.size_label(count, map_id) + (" · Replay" if net and net.replaying else " · " + net.queue_mode().capitalize() if net and net.queue_mode() != "" else " · Draft")
	matchup = " vs ".join(names)
	_layout()
	refresh_progress(local_percent)


func _first_row() -> Array:
	for row in seats:
		if not row.is_empty():
			return row
	return []


static func _entry(rows: Array, team: int, slot: int) -> Dictionary:
	return rows[team][slot] if team >= 0 and team < rows.size() and slot >= 0 and slot < rows[team].size() else {}


func refresh_progress(value: int) -> void:
	local_percent = value
	overall = value
	var physical_size := int(net.lobby.get("team_size", _first_row().size())) if net else 0
	for team in seats.size():
		for i in seats[team].size():
			var card: Seat = seats[team][i]
			var pct := value
			if net and not net.replaying and not card.mine:
				var index: int = team * physical_size + card.slot
				if card.slot >= 0 and physical_size > 0 and index < net.seat_load_progress.size():
					pct = net.seat_load_progress[index]
				else:
					pct = 100 if _entry(net.lobby.get("seats", []), team, card.slot).get("peer", 0) == 0 else 0
			card.set_progress(pct)
			overall = mini(overall, pct)
	queue_redraw()


func _scale_factor() -> float:
	return maxf(0.6, minf(size.x / 1280.0, size.y / 720.0))


func _layout() -> void:
	if seats.is_empty():
		return
	var s := _scale_factor()
	var margin := 32*s
	var gap := 13*s
	var visible_rows := seats.filter(func(row): return not row.is_empty())
	if visible_rows.is_empty():
		return
	var titled := visible_rows.any(func(row: Array) -> bool: return row.any(func(card: Seat) -> bool: return card.account.size() > 3 and Cosmetics.item_name("title", card.account[3]) != ""))
	var row_h := (size.y - 2*margin - 42*s - 46*s - gap*(visible_rows.size()-1)) / visible_rows.size()
	var y := margin
	for t in visible_rows.size():
		var row: Array = visible_rows[t]
		var n := row.size()
		var width := minf((size.x - 2*margin - gap*(n-1))/n, 340*s)
		var x := (size.x - n*width - (n-1)*gap) * 0.5
		for card in row:
			card.title_h = 14.0 if titled else 0.0
			card.fit(Rect2(x,y,width,row_h),s)
			x += width + gap
		y += row_h + gap + (46*s if t == 0 else 0)
	queue_redraw()


func _draw() -> void:
	var s := _scale_factor()
	var margin := 32*s
	var w := size.x - 2*margin
	draw_rect(Rect2(Vector2.ZERO, size), Palette.BG)
	var x := -size.y
	while x < size.x:
		draw_line(Vector2(x, size.y), Vector2(x + size.y*0.48, 0), Color(Palette.BORDER,0.28), s)
		x += 65*s
	var first := _first_row()
	if first.is_empty():
		return
	var band_y: float = first[0].position.y + first[0].size.y
	var font := get_theme_default_font()
	draw_string(font, Vector2(margin, band_y + 25*s), map_name, HORIZONTAL_ALIGNMENT_LEFT, w/2, roundi(23*s), Palette.TEXT)
	draw_string(font, Vector2(margin, band_y + 44*s), mode_name, HORIZONTAL_ALIGNMENT_LEFT, w/2, roundi(13*s), Palette.DIM)
	draw_string(font, Vector2(margin+w/2, band_y+31*s), matchup, HORIZONTAL_ALIGNMENT_RIGHT, w/2, roundi(16*s), Palette.SOFT)
	var y := size.y - margin - 30*s
	draw_string(font, Vector2(margin,y), caption, HORIZONTAL_ALIGNMENT_LEFT, w*0.8, roundi(13*s), Palette.SOFT)
	draw_string(font, Vector2(margin,y), "%d%%" % overall, HORIZONTAL_ALIGNMENT_RIGHT, w, roundi(13*s), Palette.TEXT)
	draw_rect(Rect2(margin,y+7*s,w,5*s), Palette.BAR)
	draw_rect(Rect2(margin,y+7*s,w*overall/100.0,5*s), Palette.TITLE)
	draw_string(font, Vector2(margin,y+31*s), tip_text, HORIZONTAL_ALIGNMENT_CENTER, w, roundi(13*s), Palette.DIM)
