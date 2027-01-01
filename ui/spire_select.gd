class_name SpirePool
extends VBoxContainer
## The right panel of Voyager select in The Spire: the three Voyagers you were
## dealt as tall cards, then everything your team was dealt. A click lights a
## card and shows that Voyager; `lock()` (the Lock In button, or a second click)
## chooses it. When the clock runs out the lit one is taken.

## The lit Voyager is the player's choice.
signal chosen(path: String)
## Another card was lit.
signal looked_at(path: String)

const LAST_MOMENT := 0.8
const TEAM_COLUMNS := 5

## The lit card ("" when there is nothing to choose).
var choice := ""
var _head := PanelHead.new()
var _choices := Control.new()
var _options := []
## Every Voyager shown, in a fixed order, with who picked it ("" for free).
var _shown := {}
var _mine := ""
var _locked := false
var _team_pool := false
var _sent := ""
var _sizes := VoyagerSelectStage.BIG
var _small := false


func _init() -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(_head)
	_choices.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_choices.resized.connect(_arrange)
	add_child(_choices)


func fit(sizes: Dictionary, small: bool) -> void:
	_sizes = sizes
	_small = small
	add_theme_constant_override("separation", sizes.gap + 5)
	_head.fit(sizes)
	_arrange()


## True while the Lock In button has something to do.
func can_lock() -> bool:
	return choice != "" and not _locked and choice != _sent


func lock() -> void:
	if can_lock():
		_sent = choice
		chosen.emit(choice)


## Takes the lit card just before the clock runs out.
func watch_clock(left: float) -> void:
	if left <= LAST_MOMENT and can_lock():
		lock()


func display(state: Dictionary, team: int, seat: int) -> void:
	var mine := ""
	if team >= 0 and team < state.teams.size() and seat >= 0 and seat < state.teams[team].size():
		mine = state.teams[team][seat].pick
		if DedicatedServer.load_champion(mine) == null:
			mine = ""
	var locked: bool = state.confirmed or state.phase != Draft.PHASE_PICK
	var title: String = "Your Team's Pool" if state.shared else "Your Personal Pool"
	var line: String = "Every Voyager your team was offered. Gray ones are picked." if state.shared else "The other Voyagers are hidden this match."
	if team < 0:
		title = "Team Pools" if state.shared else "Personal Pools"
		line = "You are spectating. The picks show when the draft ends."
	if state.phase in [Draft.PHASE_FINAL, Draft.PHASE_DONE]:
		title = "Draft Complete"
		line = ""
	_head.title.text = title
	_head.line.text = line
	var picked_by := {}
	if state.shared and team >= 0:
		for i in state.teams[team].size():
			var entry: Dictionary = state.teams[team][i]
			if i != seat and entry.get("pick", "") != "":
				var who := str(entry.get("name", ""))
				picked_by[entry.pick] = who if who != "" else "Bot %d" % (i + 1)
	if state.shared != _team_pool:
		_team_pool = state.shared
		_shown.clear()
		_sent = ""
	var options: Array = state.options.filter(func(path: String) -> bool: return DedicatedServer.load_champion(path) != null)
	var next := {}
	for path: String in _shown.keys() + picked_by.keys() + options:
		if path in picked_by or path in options or path == mine:
			next[path] = picked_by.get(path, "")
	var same: bool = next == _shown and _mine == mine and _locked == locked and _options == options
	if same and _choices.get_child_count() == next.size():
		return
	var changed := mine != _mine
	if changed and not state.shared:
		_sent = mine
	_options = options
	_shown = next
	_mine = mine
	_locked = locked
	# What you locked is lit; before that the first free card is.
	var was := choice
	if mine != "" and (locked or changed):
		choice = mine
	elif not choice in _options:
		choice = mine if mine in _options else (str(_options[0]) if not _options.is_empty() else mine)
	_build()
	if choice != was:
		looked_at.emit(choice)


func _build() -> void:
	for child in _choices.get_children():
		_choices.remove_child(child)
		child.queue_free()
	for path: String in _shown:
		var voyager := DedicatedServer.load_champion(path)
		if voyager == null:
			continue
		var who: String = _shown[path]
		var card := ArtCard.new()
		card.name = voyager.display_name.replace(".", "")
		card.show_voyager(voyager)
		card.title.text = voyager.display_name
		var color := VoyagerSelectLayout.class_color(voyager).to_html(false)
		if who != "":
			card.line.text = "Picked By " + who.replace("[", "[lb]")
			card.line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			card.title.add_theme_color_override("font_color", Color("A7B1C6"))
			card.art.look = CardArt.PICKED
		else:
			card.line.text = "[color=#%s]%s[/color]%s" % [color, voyager.champion_class, "" if _team_pool else " · " + voyager.attack_style()]
		if not _team_pool:
			card.words_gap(6)
			card.words.text = first_sentence(voyager.description)
			card.words.show()
		card.tooltip_text = "%s · %s · %s\n%s" % [voyager.display_name, voyager.champion_class, voyager.attack_style(), voyager.description]
		card.disabled = who != "" or _locked
		card.set_meta("path", path)
		card.mouse_default_cursor_shape = Control.CURSOR_ARROW if card.disabled else Control.CURSOR_POINTING_HAND
		card.pressed.connect(light.bind(path))
		card.gui_input.connect(func(event: InputEvent) -> void:
			if event is InputEventMouseButton and event.double_click and event.button_index == MOUSE_BUTTON_LEFT and not card.disabled:
				light(path)
				lock())
		_choices.add_child(card)
	_relight()
	_arrange()


## Lights the card of `path` and shows its Voyager.
func light(path: String) -> void:
	if _locked or not path in _options:
		return
	choice = path
	_relight()
	looked_at.emit(path)


func _relight() -> void:
	for card: ArtCard in _choices.get_children():
		card.lit = card.get_meta("path") == choice


static func first_sentence(text: String) -> String:
	for end in [". ", "! ", "? "]:
		var at := text.find(end)
		if at > 0:
			return text.left(at + 1)
	return text


func _arrange() -> void:
	var cards := _choices.get_children()
	if cards.is_empty() or _choices.size.y < 10.0:
		return
	var across := TEAM_COLUMNS if _team_pool else maxi(3, cards.size())
	var down := maxi(2, ceili(float(cards.size()) / across)) if _team_pool else 1
	var gap := 12.0 if _team_pool else 16.0
	var each := (_choices.size - Vector2(gap * (across - 1), gap * (down - 1))) / Vector2(across, down)
	for i in cards.size():
		var card: ArtCard = cards[i]
		if _team_pool:
			card.sizes(17 if _small else 19, 14 if _small else 15)
			card.fade_above = 32.0
			card.side = 11.0
			card.below = 9.0
		else:
			card.sizes(23 if _small else 28, 15 if _small else 16)
			card.fade_above = 66.0
			card.side = 14.0
			card.below = 12.0
		card.position = Vector2(i % across, i / across) * (each + Vector2(gap, gap))
		card.size = each
