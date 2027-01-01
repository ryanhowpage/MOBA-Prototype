class_name VoyagerTeamRow
extends Control
## One team along the top of Voyager select: a card for each seat, and under
## them the team's name with its reserve clock or Jammer, or each bot's lane.

const GAP := 8.0

var team := 0
var cards: Array[ArtCard] = []
## Under the cards: the team's name, then `extra` in gold.
var caption := RichTextLabel.new()
var card_size := Vector2(134, 216)
## The lane list under each bot's card, by seat.
var lanes := {}
var _small := false
var _named := ""
var _extra := ""


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption.bbcode_enabled = true
	caption.scroll_active = false
	caption.fit_content = true
	caption.autowrap_mode = TextServer.AUTOWRAP_OFF
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption.add_theme_font_override("normal_font", DarkRelay.display_font())
	caption.add_theme_font_override("bold_font", DarkRelay.ui_font(600))
	add_child(caption)


## Keeps `count` cards, and returns them.
func seats(count: int) -> Array[ArtCard]:
	while cards.size() > count:
		var gone: ArtCard = cards.pop_back()
		remove_child(gone)
		gone.queue_free()
	while cards.size() < count:
		var card := ArtCard.new()
		card.name = "Seat%d" % cards.size()
		cards.append(card)
		add_child(card)
	arrange(card_size, _small)
	return cards


## Puts `pick` under seat `i`'s card.
func set_lane(i: int, pick: LanePick) -> void:
	lanes[i] = pick
	add_child(pick)
	arrange(card_size, _small)


func clear_lanes() -> void:
	for pick: LanePick in lanes.values():
		remove_child(pick)
		pick.queue_free()
	lanes.clear()


func set_caption(title: String, extra := "") -> void:
	if title == _named and extra == _extra and caption.has_meta("drawn") and caption.get_meta("drawn") == team:
		return
	_named = title
	_extra = extra
	caption.set_meta("drawn", team)
	var color := VoyagerSelectLayout.team_color(team).lerp(Color.WHITE, 0.38)
	var words := "[color=#%s]%s[/color]" % [color.to_html(false), title.replace("[", "[lb]")]
	if extra != "":
		words += "   [b][color=#%s]%s[/color][/b]" % [DarkRelay.GOLD.to_html(false), extra.replace("[", "[lb]")]
	caption.text = words
	_place_caption()


func wide() -> float:
	return maxf(0.0, cards.size() * (card_size.x + GAP) - GAP)


func arrange(each: Vector2, small: bool) -> void:
	card_size = each
	_small = small
	for i in cards.size():
		var card := cards[i]
		card.sizes(16 if small else 18, 14 if small else 15)
		card.fade_above = 24.0 if small else 34.0
		card.side = 8.0 if small else 9.0
		card.below = 9.0 if small else 11.0
		card.position = Vector2(i * (each.x + GAP), 0)
		card.size = each
		card.edge = VoyagerSelectLayout.team_color(team)
	for i: int in lanes:
		lanes[i].position = Vector2(i * (each.x + GAP), each.y + (2.0 if small else 5.0))
		lanes[i].size = Vector2(each.x, 22 if small else 30)
	custom_minimum_size = Vector2(wide(), each.y)
	size = custom_minimum_size
	caption.add_theme_font_size_override("normal_font_size", 15 if small else 16)
	caption.add_theme_font_size_override("bold_font_size", 14 if small else 15)
	_place_caption()


func _place_caption() -> void:
	var need := caption.get_combined_minimum_size()
	need.x = maxf(need.x, caption.get_content_width() + 2.0)
	caption.size = need
	var right := has_meta("right") and bool(get_meta("right"))
	caption.position = Vector2(size.x - 1.0 - need.x if right else 4.0, card_size.y + 4.0)
