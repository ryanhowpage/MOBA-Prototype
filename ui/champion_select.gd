class_name ChampionSelect
extends CanvasLayer
## Voyager select for a match against bots: pick your Voyager, the team size and
## map, what each bot plays and where, your spells, Reactor page and relics, then
## start. Lists every ChampionData resource in res://data/, so a new Voyager shows
## up here as soon as its .tres file exists.
##
## The look and the layout are ui/voyager_select_stage.gd, shared with the online
## draft. Click a Voyager in the grid (or use the arrow keys) to pick it; click a
## bot's card to choose that bot's Voyager from the same grid, and the lane under
## its card to send it somewhere. Bots you leave alone play the rosters in
## data/match_setup.tres. Each Voyager plays once per match, so a bot gives up one
## that you pick. Enter or Start Match begins; 5v5 on Relay Prime places the
## Jammer first, and The Spire deals its own pools (net/spire_draft.gd).
##
## Read-only: it only reports the choice through `confirmed`, `bot_champions` and
## `bot_lanes`; core/main.gd starts the match.

signal confirmed(pick: ChampionData, team_size: int)
## A new player wants every option, with `voyager` (its id) picked.
signal all_options_pressed(voyager: String)

const FACTION_COLORS := {"Halcyon": DarkRelay.UI_LINE, "Kestrel": Color(1.0, 0.66, 0.3), "Drifter": Color(0.62, 0.5, 0.85), "Home": Color(1.0, 0.9, 0.62)}
const DATA_DIR := "res://data/"
## The layout the menus that are not on the stage yet are drawn for.
const DESIGN_SIZE := Vector2(1600, 900)
## Mode dropdown metadata for The Delta (3v3v3); team sizes are 1 and up.
const MODE_DELTA := -3
## Mode dropdown metadata for 5v5 on The Spire (5v5 is Relay Prime otherwise).
const MODE_SPIRE_FIVE := -4
const BOT_SETUP_CONFIG := "user://bot_setup.cfg"
const YOU := Vector2i(-1, -1)
const SpireDraft = preload("res://net/spire_draft.gd")

## Set by main.gd before the screen is added.
var setup: MatchSetup = null
## The two-team map picked (MatchSetup.two_team_map; "" for the size default).
## Main copies it to Game.picked_map on confirm.
var picked_map := ""
## 1v1 practice option: enemy cooldowns over their heads. Off by default; the
## check box only shows for 1v1.
var show_enemy_cooldowns := false
## DEV client: bots alone on a lane play it with the trained lane bot.
var trained_laners := true
var random_bots := false
## Bot picks, per team and team slot: a ChampionData (null = the roster's usual
## one) and a MatchSetup lane choice. core/main.gd copies them to Game when the
## match starts.
var bot_champions: Array = [[], [], []]
var bot_lanes: Array = [[], [], []]
## Jammer spots chosen for this match (index into the spots of
## data/jammer_rules.tres, -1 = none), blue then red. Set when the offline
## 5v5 Relay Prime Jammer pick ends, before `confirmed`; the match setup reads it.
var jammer_spots: Array = [-1, -1]
## 5v5 relic loadout: the 3 relic ids picked (main.gd reads it on confirm).
var relic_ids: Array = []
## Your two utility spell ids, D then F (main.gd reads it on confirm).
var spell_ids: Array = []
## Your Reactor page (core/reactor_page.gd) for the picked Voyager, always
## legal; main.gd copies it to Game.picked_reactor_page on confirm. Follows
## the page that Voyager last used (PlayerProfile), else Recommended.
var reactor_page := {}
## Its saved page slot (-1 = Recommended).
var reactor_slot := -1
## Off in tests: the Reactor reads and writes no saved pages.
var reactor_saves := true
## Voyager id picked when the screen opens ("" for the match setup's).
var marked := ""

var _champions: Array = []
var _selected := 0
var _team_size := 2
## The bot being given a Voyager as (team, slot), or YOU.
var _choosing := YOU
## True once the player has changed the relics or spells; until then they follow
## the picked Voyager's class.
var _relics_custom := false
var _spells_custom := false
## Matches 2 and 3 of a new player's plan (core/first_matches.gd): what the
## game sets for them stays off this screen. The link on the bottom bar ends
## the plan and brings every option back.
var _guided := false

var _stage := VoyagerSelectStage.new()
## Mode dropdown, the plate at the top: one item per team size (metadata = the
## team size), then The Delta (metadata MODE_DELTA).
var _mode_pick := _stage.plate
var _voyagers := VoyagerGrid.new()
var _filter := _voyagers.filter
var _spire_panel := SpirePool.new()
## The offline Jammer pick (you are your team's captain; red's bots pick at random).
var _jammer := JammerPickPanel.new()
var _jammer_on := false
var _jammer_left := 0.0
var _loadout := LoadoutStrip.new(_stage)
var _spell_picker := _loadout.spells
var _reactor_tile := _loadout.reactor
var _relic_row := _loadout.relics
var _relic_picks := _loadout.relic_picks
var _random_box: CheckBox
var _enemy_cd_box: CheckBox
var _trained_box: CheckBox
var _start := Button.new()
## Gives a bot back to the game's own pick, while you choose for it.
var _auto := Button.new()
var _back := Button.new()
var _all_options: LinkButton
## Covers the screen while your Voyager makes its entrance; a click skips it.
var _skip: Control
var _reactor_panel: ReactorPanel = null
var _spire: SpireDraft
## [team][slot] -> {"card": ArtCard, "lane": LanePick or null} (null for you).
var _bot_controls: Array = [[], [], []]


func _ready() -> void:
	layer = 10
	_champions = find_champions()
	if setup != null:
		_team_size = clampi(setup.team_size, 1, setup.max_team_size())
		if setup.blue_team.size() > 0:
			_selected = maxi(0, _index_of(setup.blue_team[0]))
	for i in _champions.size():
		if marked != "" and _champions[i].resource_path.get_file().get_basename() == marked:
			_selected = i
	_guided = FirstMatches.hides("bots")
	if _guided:
		reactor_saves = false
	if Game.picked_team_size > 0 and setup != null:
		_team_size = clampi(Game.picked_team_size, 1, setup.max_team_size())
	picked_map = Game.picked_map
	# 3v3v3 is always three per team.
	if _three():
		_team_size = MatchSetup.THREE_TEAM_SIZE
	if not Game.picked_spells.is_empty():
		spell_ids = Spells.checked_ids(Game.picked_spells)
		_spells_custom = true
	show_enemy_cooldowns = Game.picked_enemy_cooldowns
	bot_champions = Game.picked_bot_champions.duplicate(true)
	bot_lanes = Game.picked_bot_lanes.duplicate(true)
	for t in 3:
		if bot_champions.size() <= t:
			bot_champions.append([])
		if bot_lanes.size() <= t:
			bot_lanes.append([])
		bot_champions[t].resize(5)
		bot_lanes[t].resize(5)
		for i in 5:
			if bot_lanes[t][i] == null:
				bot_lanes[t][i] = MatchSetup.LANE_AUTO
	_build()
	_layout()
	_refresh()
	get_viewport().size_changed.connect(_layout)
	add_to_group("voyager_select")
	RankedClient.instance(get_tree()).overlay.bar_changed.connect(_layout)


func _exit_tree() -> void:
	CardArt.forget()


## Every ChampionData resource in res://data/, sorted by name.
static func find_champions() -> Array:
	var out := []
	var dir := DirAccess.open(DATA_DIR)
	if dir == null:
		return out
	for f in dir.get_files():
		# Exported builds list "x.tres.remap"; load() still takes "x.tres".
		var file := f.trim_suffix(".remap")
		if not file.ends_with(".tres"):
			continue
		var res = load(DATA_DIR + file)
		if res is ChampionData:
			out.append(res)
	out.sort_custom(func(a, b) -> bool: return a.display_name < b.display_name)
	return out


func _index_of(d) -> int:
	for i in _champions.size():
		if _champions[i] == d or (d != null and _champions[i].resource_path == d.resource_path):
			return i
	return -1


func _build() -> void:
	add_child(_stage)
	_stage.fitted.connect(_fit_panel)
	_stage.look_changed.connect(_refresh_looks)
	_stage.look_worn.connect(func(why: String) -> void:
		if why != "":
			_stage.note.text = why)
	_voyagers.setup(_champions)
	_voyagers.clicked.connect(_on_voyager_clicked)
	_stage.body.add_child(_voyagers)
	_spire_panel.hide()
	_stage.body.add_child(_spire_panel)
	_spire_panel.looked_at.connect(func(_path: String) -> void: _display_spire())
	_spire_panel.chosen.connect(func(path: String) -> void:
		var pick := DedicatedServer.load_champion(path)
		if pick != null and _spire != null:
			_spire.lock(0, 0, pick))
	_jammer.hide()
	_stage.body.add_child(_jammer)
	_jammer.setup(JammerPickPanel.Role.CAPTAIN, 0)
	_jammer.spot_chosen.connect(func(i: int) -> void:
		jammer_spots[0] = i
		_jammer.set_team_state(0, i, -1)
		_draw_jammer_bar())
	_jammer.confirm_requested.connect(_confirm)
	_build_modes()
	_build_boxes()
	# Bottom bar: the loadout, the bonds or the guide's words, then the buttons.
	var bar := _stage.bar
	bar.add_child(_loadout)
	_spell_picker.ids = spell_ids.duplicate()
	_spell_picker.changed.connect(_on_spells_changed)
	_loadout.relic_picked.connect(_on_relic_pick)
	_loadout.reactor_pressed.connect(open_reactor)
	bar.add_child(_stage.note)
	if _guided:
		_add_guide()
	for b: Button in [_auto, _start, _back]:
		bar.add_child(b)
		_stage.bar_button(b, b == _start)
	_start.pressed.connect(_confirm)
	_auto.text = "Auto"
	_auto.tooltip_text = "Let the game pick this bot's Voyager"
	_auto.hide()
	_auto.pressed.connect(func() -> void: _give_bot(null))
	_back.text = "Back"
	_back.tooltip_text = "Back to the main menu (Esc)"
	_back.pressed.connect(_back_pressed)
	_build_bots()


func _build_modes() -> void:
	_mode_pick.opens = not _guided
	_mode_pick.tooltip_text = "Team size and map" if not _guided else ""
	var max_size := setup.max_team_size() if setup != null else 1
	for n in range(1, max_size + 1):
		_mode_pick.add_item("%dv%d · %s" % [n, n, MatchSetup.map_name(n)])
		_mode_pick.set_item_metadata(_mode_pick.item_count - 1, n)
	# The single lane at 5v5 too.
	if max_size >= MatchSetup.THREE_LANE_SIZE:
		var five := MatchSetup.THREE_LANE_SIZE
		_mode_pick.add_item("%dv%d · %s" % [five, five, MatchSetup.map_title(MatchSetup.MAP_SPIRE)])
		_mode_pick.set_item_metadata(_mode_pick.item_count - 1, MODE_SPIRE_FIVE)
	# Three teams of three on the triangle map.
	_mode_pick.add_item("3v3v3 · %s" % MatchSetup.map_title(MatchSetup.MAP_DELTA))
	_mode_pick.set_item_metadata(_mode_pick.item_count - 1, MODE_DELTA)
	_mode_pick.item_selected.connect(_on_mode_pick)


func _build_boxes() -> void:
	_enemy_cd_box = VoyagerSelectStage.check_chip("Enemy Cooldowns", "1v1 practice: an enemy's ability and spell cooldowns show over its head once you have seen them used.")
	_enemy_cd_box.button_pressed = show_enemy_cooldowns
	_enemy_cd_box.toggled.connect(func(on: bool) -> void: show_enemy_cooldowns = on)
	_stage.under.add_child(_enemy_cd_box)
	var settings := ConfigFile.new()
	random_bots = Game.picked_random_bots
	if DisplayServer.get_name() != "headless":
		# Not the last match's flag: The Delta always sets that one.
		settings.load(BOT_SETUP_CONFIG)
		random_bots = settings.get_value("bots", "random_voyagers", false) == true
	_random_box = VoyagerSelectStage.check_chip("Random Bot Voyagers", "Bots play random Voyagers each match.")
	_random_box.button_pressed = random_bots
	_random_box.toggled.connect(func(on: bool) -> void:
		random_bots = on
		_choosing = YOU
		if DisplayServer.get_name() != "headless":
			settings.set_value("bots", "random_voyagers", on)
			settings.save(BOT_SETUP_CONFIG)
		_refresh())
	_stage.under.add_child(_random_box)
	trained_laners = Game.picked_trained_laners
	if DisplayServer.get_name() != "headless":
		trained_laners = settings.get_value("bots", "trained_laners", true) != false
	_trained_box = VoyagerSelectStage.check_chip("Trained Bots", "A bot alone on its lane plays the first ten minutes there the way it learned in practice lanes. Off: normal bots on every lane.")
	_trained_box.button_pressed = trained_laners
	_trained_box.toggled.connect(func(on: bool) -> void:
		trained_laners = on
		if DisplayServer.get_name() != "headless":
			settings.set_value("bots", "trained_laners", on)
			settings.save(BOT_SETUP_CONFIG))
	_stage.under.add_child(_trained_box)


## What the game sets for a new player, and the link to every option, before
## the Start button.
func _add_guide() -> void:
	_stage.note.text = "[color=#%s]✓ Set For You[/color]   %s" % [DarkRelay.GOOD.to_html(false), FirstMatches.set_for_you()]
	_all_options = LinkButton.new()
	_all_options.name = "AllOptions"
	_all_options.text = "Show All Options"
	_all_options.tooltip_text = "Ends the first matches plan and opens the normal Voyager select. Settings can bring it back."
	_all_options.underline = LinkButton.UNDERLINE_MODE_ON_HOVER
	_all_options.focus_mode = Control.FOCUS_NONE
	_all_options.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_all_options.add_theme_font_size_override("font_size", 16)
	_all_options.add_theme_color_override("font_color", DarkRelay.UI_LINE)
	_all_options.pressed.connect(func() -> void:
		all_options_pressed.emit(_champions[_selected].resource_path.get_file().get_basename()))
	_stage.bar.add_child(_all_options)


## Fits the screen to the window, on start and whenever it is resized.
func _layout() -> void:
	offset.y = RankedClient.instance(get_tree()).overlay.menu_room()
	var area: Vector2 = get_viewport().get_visible_rect().size - offset
	_stage.fit(area)
	if _reactor_panel != null:
		VoyagerSelectStage.cover(_reactor_panel, area)


func _fit_panel() -> void:
	var small := _stage.small
	_voyagers.fit(_stage.sizes, small)
	_spire_panel.fit(_stage.sizes, small)
	_jammer.fit(_stage.sizes, small)
	_loadout.fit(small)
	for control in _bot_controls[0] + _bot_controls[1] + _bot_controls[2]:
		if control != null and control.lane != null:
			control.lane.px = 13 if small else 14
	_voyagers.reveal.call_deferred(_champions[_selected].resource_path if not _champions.is_empty() else "")


func _on_voyager_clicked(d: ChampionData, twice: bool) -> void:
	if _choosing != YOU:
		if _index_of(d) != _selected:
			_give_bot(d)
			if twice:
				_choose_for(YOU)
		return
	_select(_index_of(d))
	if twice:
		_confirm()


func _unhandled_input(event: InputEvent) -> void:
	if _reactor_panel != null:
		return
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	var k: Key = event.physical_keycode
	if _skip != null:
		if k in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			_stage.hero.end_entrance()
		get_viewport().set_input_as_handled()
		return
	if k == KEY_ESCAPE:
		_back_pressed()
	elif k == KEY_ENTER or k == KEY_KP_ENTER:
		_confirm()
	elif VoyagerGrid.arrow(k) != 0 and _voyagers.visible and _choosing == YOU:
		var next := _voyagers.stepped(_champions[_selected].resource_path, VoyagerGrid.arrow(k))
		if next != null:
			_select(_index_of(next))
	else:
		return
	get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if _skip != null:
		return
	if _jammer_on:
		_jammer_left = maxf(0.0, _jammer_left - delta)
		_stage.show_time(_jammer_left, true)
		if _jammer_left <= 0.0:
			if jammer_spots[0] < 0:
				jammer_spots[0] = randi() % _jammer.spot_names.size()
			_finish_jammer()
	elif _spire != null:
		_stage.show_time(_spire.time_left, true)
		if not get_tree().has_group("match_loading"):
			_spire_panel.watch_clock(_spire.time_left)
			_spire.tick(delta)


## Puts the relic at `index` in loadout slot `slot`; if another slot had it,
## the two swap.
func _on_relic_pick(index: int, slot: int) -> void:
	_relics_custom = true
	var id: String = _relic_picks[slot].get_item_metadata(index)
	var at := relic_ids.find(id)
	while relic_ids.size() < 3:
		relic_ids.append("")
	if at >= 0 and at != slot:
		relic_ids[at] = relic_ids[slot]
	relic_ids[slot] = id
	_loadout.show_relics(relic_ids)


func _on_spells_changed(ids: Array) -> void:
	_spells_custom = true
	spell_ids = ids.duplicate()


func _select(i: int) -> void:
	_selected = i
	_voyagers.reveal(_champions[i].resource_path)
	_refresh()


func _set_team_size(n: int) -> void:
	if setup != null:
		setup.mode = MatchSetup.Mode.CLASSIC
	_team_size = n
	_rebuild_mode()


func _rebuild_mode() -> void:
	if _spire != null:
		_close_spire()
	_build_bots()
	_fit_panel()
	_refresh()


func _on_mode_pick(i: int) -> void:
	if _jammer_on:
		return
	var n := int(_mode_pick.get_item_metadata(i))
	picked_map = MatchSetup.MAP_SPIRE if n == MODE_SPIRE_FIVE else ""
	if n == MODE_DELTA:
		_set_three_teams()
	elif n == MODE_SPIRE_FIVE:
		_set_team_size(MatchSetup.THREE_LANE_SIZE)
	else:
		_set_team_size(n)


## The map this match plays: The Delta in 3v3v3, otherwise the two-team map
## for the team size and the picked map (MatchSetup.two_team_map).
func _map_id() -> String:
	return MatchSetup.MAP_DELTA if _three() else MatchSetup.two_team_map(_team_size, picked_map)


## Picks 3v3v3 for the match (kept for restarts, like the team size).
func _set_three_teams() -> void:
	if setup == null:
		return
	setup.mode = MatchSetup.Mode.THREE_TEAMS
	_team_size = MatchSetup.THREE_TEAM_SIZE
	_rebuild_mode()


## The cards along the top: your team on the left, the others on the right. Each
## bot's card is a button, with a lane list under it on the 5v5 map. "Auto" keeps
## the roster's Voyager (a random one on The Delta) and the map's usual lane.
func _build_bots() -> void:
	_choosing = YOU
	_bot_controls = [[], [], []]
	for row in _stage.teams:
		row.clear_lanes()
	if _is_spire_mode():
		return  # The pool deals its own teams.
	var lanes := _map_id() == MatchSetup.MAP_PRIME and not _guided
	var order := [Game.TEAM_BLUE] if _guided else _teams()
	for team: int in order:
		var row := _stage.teams[team]
		var cards := row.seats(1 if _guided else _team_size)
		for slot in cards.size():
			_clear_card(cards[slot])
			if team == Game.TEAM_BLUE and slot == 0:
				cards[slot].pressed.connect(_choose_for.bind(YOU))
				_bot_controls[team].append(null)
				continue
			cards[slot].pressed.connect(_choose_for.bind(Vector2i(team, slot)))
			cards[slot].mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			var lane: LanePick = null
			if lanes:
				lane = LanePick.new()
				lane.px = 13 if _stage.small else 14
				lane.tooltip_text = "Where this bot plays"
				var choices := _lane_choices(team)
				for key in choices:
					lane.add_item("Auto Lane" if key == MatchSetup.LANE_AUTO else choices[key])
					lane.set_item_metadata(lane.item_count - 1, key)
					if key == bot_lanes[team][slot]:
						lane.select(lane.item_count - 1)
				lane.item_selected.connect(_on_bot_lane.bind(lane, team, slot))
				row.set_lane(slot, lane)
			_bot_controls[team].append({"card": cards[slot], "lane": lane})
		row.set_caption("" if lanes else "%s Team" % Game.team_name(team))
	_stage.show_teams(order)


static func _clear_card(card: ArtCard) -> void:
	for c in card.pressed.get_connections():
		card.pressed.disconnect(c.callable)
	card.disabled = false
	card.lit = false
	card.tag = ""
	card.tooltip_text = ""
	card.mouse_default_cursor_shape = Control.CURSOR_ARROW


## The grid now chooses for the bot at `who` (team, slot), or for YOU again.
func _choose_for(who: Vector2i) -> void:
	if _jammer_on or _spire != null or (who != YOU and _all_random()):
		return
	_choosing = YOU if who == _choosing else who
	_refresh()


## Gives the bot being chosen for `d`, or back to Auto with null.
func _give_bot(d: ChampionData) -> void:
	if _choosing == YOU:
		return
	_set_bot(_choosing.x, _choosing.y, d)


func _set_bot(team: int, slot: int, d: ChampionData) -> void:
	# Each Voyager once per match: another bot (any team) that had it goes back to Auto.
	if d != null:
		for t in bot_champions.size():
			for i in bot_champions[t].size():
				if bot_champions[t][i] == d:
					bot_champions[t][i] = null
	bot_champions[team][slot] = d
	_refresh()


func _on_bot_lane(index: int, button: LanePick, team: int, slot: int) -> void:
	bot_lanes[team][slot] = button.get_item_metadata(index)


## True when the match setup plays 3v3v3.
func _three() -> bool:
	return setup != null and setup.mode == MatchSetup.Mode.THREE_TEAMS


## True when "Random Bot Voyagers" fills every bot seat. The Delta has no such
## box: each seat there is random until you pick its Voyager.
func _all_random() -> bool:
	return random_bots and not _three()


## Teams in the match this screen sets up.
func _teams() -> Array:
	return Game.TEAMS.slice(0, 3 if _three() else 2)


## Lane picks for `team`'s bots: the 5v5 lanes, or in 3v3v3 the two triangle
## lanes that team plays (by name), plus Auto and Jungle.
func _lane_choices(team: int) -> Dictionary:
	if not _three():
		return MatchSetup.LANE_CHOICES
	var tri: TriangleLayout = load("res://data/map/triangle.tres")
	var out := {MatchSetup.LANE_AUTO: "Auto"}
	for i in 3:
		if TriangleLayout.lane_teams(i).has(team):
			out[i] = tri.lane_names[i]
	out[MatchSetup.LANE_JUNGLE] = "Jungle"
	return out


## Whether this match has relics to choose.
func _uses_relics() -> bool:
	return _map_id() == MatchSetup.MAP_PRIME


func _is_spire_mode() -> bool:
	return _map_id() == MatchSetup.MAP_SPIRE


func _confirm() -> void:
	if _choosing != YOU:
		_choose_for(YOU)
		return
	if _spire != null:
		_spire_panel.lock()
		return
	if _jammer_on:
		if jammer_spots[0] >= 0:
			_finish_jammer()
		return
	if _champions.is_empty() or _is_spire_mode():
		return
	if _jammer_applies():
		_open_jammer()
		return
	Game.picked_spire_lineup = []
	_go(_champions[_selected])


## Starts the match, once your Voyager has made its entrance.
func _go(pick: ChampionData) -> void:
	if _skip != null:
		return
	if _stage.hero.voyager() == pick and _stage.hero.enter():
		_skip = Control.new()
		_skip.set_anchors_preset(Control.PRESET_FULL_RECT)
		_skip.gui_input.connect(func(event: InputEvent) -> void:
			if event is InputEventMouseButton and event.pressed:
				_stage.hero.end_entrance())
		add_child(_skip)
		await _stage.hero.entered
		if not is_inside_tree():
			return
	confirmed.emit(pick, _team_size)


## The Jammer pick runs before an offline 5v5 match on Relay Prime.
func _jammer_applies() -> bool:
	return not FirstMatches.hides("jammer") and _team_size == 5 and _map_id() == MatchSetup.MAP_PRIME


func _lock_jammer_setup(locked: bool) -> void:
	_mode_pick.disabled = locked
	_mode_pick.queue_redraw()
	_random_box.visible = not locked and not _three() and not _guided
	if locked:
		_trained_box.hide()
	for team in _bot_controls:
		for bot in team:
			if bot != null:
				bot.card.disabled = locked or _all_random()
				if bot.lane != null:
					bot.lane.disabled = locked
					bot.lane.queue_redraw()


func _open_jammer() -> void:
	_jammer_on = true
	_lock_jammer_setup(true)
	_jammer_left = _jammer.pick_seconds
	jammer_spots = [-1, randi() % _jammer.spot_names.size()]
	_jammer.set_placed(false)
	_jammer.set_team_state(0, -1, -1)
	_voyagers.hide()
	_jammer.show()
	_draw_jammer_bar()


func _close_jammer() -> void:
	_jammer_on = false
	_jammer.hide()
	_voyagers.show()
	_lock_jammer_setup(false)
	_stage.show_time(0.0, false)
	_refresh()


func _finish_jammer() -> void:
	_jammer_on = false
	_jammer.set_placed(true)
	_stage.show_time(0.0, false)
	Game.picked_spire_lineup = []
	_go(_champions[_selected])


func _draw_jammer_bar() -> void:
	_stage.show_turn("Place Your Jammer")
	_start.disabled = jammer_spots[0] < 0
	_start.text = "Place Jammer"
	_start.tooltip_text = "Pick a spot on your half first (1 to 5)" if _start.disabled else "Enter"


func _back_pressed() -> void:
	if _choosing != YOU:
		_choose_for(YOU)
	elif _jammer_on:
		_close_jammer()
	else:
		LeavePrompt.go_to_menu(get_tree())


func _open_spire() -> void:
	_spire = SpireDraft.new()
	var solo_rules: DraftRules = preload("res://data/draft_rules.tres").duplicate()
	solo_rules.final_time = 0.0
	_spire.setup(solo_rules, 2, _team_size, _champions)
	_spire.set_human(0, 0, true)
	_voyagers.hide()
	_random_box.hide()
	_spire_panel.show()
	_stage.note.text = ""
	_spire.changed.connect(_display_spire)
	_spire.finished.connect(func() -> void:
		var picks := _spire.picks()
		Game.picked_spire_lineup = picks.duplicate(true)
		var chosen: ChampionData = picks[0][0]
		_sync_spells(chosen)
		_sync_reactor(chosen)
		_go(chosen))
	_spire.start()
	_stage.show_time(_spire.time_left, true)


func _display_spire() -> void:
	if _spire == null:
		return
	var state := _spire.state_for_seat(0, 0)
	_spire_panel.display(state, 0, 0)
	var shown := DedicatedServer.load_champion(_spire_panel.choice)
	if shown != null:
		_sync_reactor(shown)
		_sync_spells(shown)
	_stage.show_voyager(shown)
	_stage.show_turn("Choose From The Team Pool" if state.shared else "Choose From Your Three")
	_start.disabled = not _spire_panel.can_lock()
	_start.text = "Lock In %s" % shown.display_name if shown != null and not _start.disabled else "Locked In"
	_start.tooltip_text = "Enter"
	for t: int in state.teams.size():
		var row := _stage.teams[t]
		var cards := row.seats(state.teams[t].size())
		row.set_caption("%s Team" % Game.team_name(t))
		for i in cards.size():
			_clear_card(cards[i])
			var mine: bool = t == 0 and i == 0
			var path := str(state.teams[t][i].get("pick", ""))
			var d := shown if mine else DedicatedServer.load_champion(path) if path != "" else null
			cards[i].show_voyager(d, _stage.look(d) if mine else "")
			cards[i].lit = mine
			cards[i].tag = ("Locked In" if _start.disabled else "Picking") if mine else ""
			var who := "You" if mine else "Bot %d" % (i + 1)
			cards[i].title.text = d.display_name if d != null else who
			cards[i].line.text = who if d != null else "Waiting"
	_stage.show_teams([0, 1])


func _close_spire() -> void:
	_spire = null
	_spire_panel.hide()
	_voyagers.show()
	_stage.show_time(0.0, false)


## Your own pictures, after another look was clicked.
func _refresh_looks() -> void:
	if _spire != null:
		_display_spire()
	elif not _champions.is_empty():
		var pick: ChampionData = _champions[_selected]
		_stage.show_voyager(pick)
		_stage.teams[0].cards[0].show_voyager(pick, _stage.look(pick))


func _refresh() -> void:
	# Refreshing a loadout must never redeal the pool or replace the draft pick.
	if _spire != null:
		return
	var map_id := _map_id()
	_draw_mode(map_id)
	_enemy_cd_box.visible = Game.enemy_cooldowns_allowed(_team_size, false) and not _three()
	_random_box.visible = not _three() and not _guided and not _is_spire_mode() and not _jammer_on
	_trained_box.visible = BuildChannel.is_dev() and BotTuning.get_rules().trained_laners and not _three() and not _guided and not _jammer_on
	if setup == null or _champions.is_empty():
		return
	var pick: ChampionData = _champions[_selected]
	if not _relics_custom:
		relic_ids = Relics.default_loadout(pick.champion_class).map(func(r): return r.id)
	_sync_spells(pick)
	_loadout.show_groups(not FirstMatches.hides("spells"), not _guided,
		_uses_relics() and not FirstMatches.hides("relics"))
	_loadout.show_relics(relic_ids)
	_sync_reactor(pick)
	if _is_spire_mode():
		_open_spire()
		return
	_stage.show_voyager(pick)
	if _jammer_on:
		_draw_jammer_bar()
		return
	_forget_doubles(pick)
	var lineups := _lineups(pick)
	_draw_cards(lineups)
	_draw_grid(lineups)
	_draw_bar(pick)
	if not _guided:
		_draw_bonds(lineups)
	_stage.arrange()


func _draw_mode(map_id: String) -> void:
	_mode_pick.show_mode(MatchSetup.size_label(_team_size, map_id), MatchSetup.map_title(map_id))
	if _guided:
		_mode_pick.show_mode("Match %d Of %d" % [FirstMatches.current, FirstMatches.LAST], MatchSetup.map_title(map_id))
	var want := MODE_DELTA if _three() else _team_size
	if not _three() and _team_size == MatchSetup.THREE_LANE_SIZE and map_id == MatchSetup.MAP_SPIRE:
		want = MODE_SPIRE_FIVE
	for i in _mode_pick.item_count:
		if int(_mode_pick.get_item_metadata(i)) == want:
			_mode_pick.select(i)


## Your Voyager can't also be a bot's (on any team): such a bot goes back to Auto.
func _forget_doubles(pick: ChampionData) -> void:
	for row in bot_champions:
		for i in row.size():
			if row[i] != null and (row[i] == pick or row[i].resource_path == pick.resource_path):
				row[i] = null


## Who plays, by team and slot: the same resolution main.gd spawns. On The Delta
## and with random bots only your own picks are known; null seats are random.
func _lineups(pick: ChampionData) -> Array:
	if _three() or _all_random():
		var known := bot_champions.map(func(row): return row.slice(0, _team_size))
		if _all_random():
			for row in known:
				row.fill(null)
		known[Game.TEAM_BLUE][0] = pick
		return known
	return setup.match_lineups(_teams(), pick, _team_size, bot_champions, _champions)


func _draw_cards(lineups: Array) -> void:
	for team in _bot_controls.size():
		for slot in _bot_controls[team].size():
			var card := _stage.teams[team].cards[slot]
			var d: ChampionData = lineups[team][slot]
			var mine: bool = _bot_controls[team][slot] == null
			card.show_voyager(d, _stage.look(d) if mine else "")
			card.title.text = d.display_name if d != null else "Random"
			card.line.text = "You" if mine else "Bot %d" % (slot + 1)
			card.lit = _choosing == (YOU if mine else Vector2i(team, slot))
			if mine:
				continue
			card.disabled = _all_random()
			card.mouse_default_cursor_shape = Control.CURSOR_ARROW if card.disabled else Control.CURSOR_POINTING_HAND
			card.tooltip_text = "Random Bot Voyagers is on." if card.disabled else "Click to choose this bot's Voyager.\n%s" % (
				"You chose this one." if bot_champions[team][slot] != null else "The game chose this one (Auto).")


func _draw_grid(lineups: Array) -> void:
	var bot := _choosing != YOU
	_filter.search.placeholder_text = "Choose For Bot %d" % (_choosing.y + 1) if bot else "Search Voyagers"
	var held := {}
	for team in _teams():
		if _guided:
			break
		for slot in lineups[team].size():
			if lineups[team][slot] != null:
				held[lineups[team][slot].resource_path] = YOU if team == Game.TEAM_BLUE and slot == 0 else Vector2i(team, slot)
	var mine: String = _champions[_selected].resource_path
	for tile in _voyagers.tiles:
		var path := tile.voyager.resource_path
		var who = held.get(path, _choosing)
		tile.on = path == mine if not bot else who == _choosing and held.has(path)
		tile.gone = "Taken" if who != _choosing else ""
		tile.open = tile.gone != "" and who != YOU
		tile.why = ("You play this one." if who == YOU else "A bot has this one. Pick it and that bot plays another.") if tile.gone != "" else ""
		if _guided and marked != "" and path.get_file().get_basename() == marked:
			tile.note = "Last Played"


func _draw_bar(pick: ChampionData) -> void:
	var bot := _choosing != YOU
	_auto.visible = bot
	_auto.disabled = bot and bot_champions[_choosing.x][_choosing.y] == null
	_start.disabled = false
	_start.text = "Done" if bot else "Start Match"
	_start.tooltip_text = "Enter"
	var words := "Choose For Bot %d" % (_choosing.y + 1) if bot else "Pick Your Voyager"
	if _guided:
		words = "%s Is Marked From Last Time" % pick.display_name if marked != "" and pick.resource_path.get_file().get_basename() == marked else "Pick Any Voyager"
	_stage.show_turn(words)


## The bonds your team would have, in the bottom bar.
func _draw_bonds(lineups: Array) -> void:
	var note := _stage.note
	note.text = ""
	note.tooltip_text = ""
	if _all_random():
		return
	var opponents := []
	for team in _teams().slice(1):
		opponents.append_array(lineups[team].filter(func(d): return d != null))
	var bonds := PackedStringArray()
	var names := PackedStringArray()
	for syn in Synergies.bonds_for(lineups[Game.TEAM_BLUE].filter(func(d): return d != null), opponents):
		names.append(syn.display_name)
		var members: String = syn.faction if syn.trigger == "squad" else "%s + %s" % [syn.champion_a.display_name, syn.champion_b.display_name]
		bonds.append("%s (%s)" % [syn.display_name, members])
	if not bonds.is_empty():
		note.text = "[center][color=#%s]Bonded: %s[/color][/center]" % [DarkRelay.GOLD.to_html(false), ", ".join(names)]
		note.tooltip_text = "Bonded: " + ", ".join(bonds)


func _sync_spells(pick: ChampionData) -> void:
	if not _spells_custom:
		spell_ids = Spells.default_ids(pick.champion_class)
	_spell_picker.set_class(pick.champion_class)
	_spell_picker.show_ids(spell_ids)


## Loads the Reactor page `pick` last used (Recommended if none or if it no
## longer fits the rules) and shows it on the Reactor tile.
func _sync_reactor(pick: ChampionData) -> void:
	if pick == null:
		return
	reactor_slot = -1
	reactor_page = ReactorPage.recommended(pick.champion_class)
	var name := "Recommended"
	if reactor_saves:
		var pages := PlayerProfile.reactor_pages()
		var s := PlayerProfile.reactor_page_for(ReactorPanel.voyager_id(pick))
		if s >= 0 and s < pages.size() and ReactorPage.problem(pages[s].get("page", {}), pick) == "":
			reactor_slot = s
			reactor_page = ReactorPage.normalized(pages[s].get("page", {}))
			name = String(pages[s].get("name", "Page %d" % (s + 1)))
	_loadout.show_reactor(reactor_page, name)


## Opens the Reactor panel for the picked Voyager.
func open_reactor() -> void:
	if _reactor_panel != null or _champions.is_empty():
		return
	var panel := ReactorPanel.new()
	panel.name = "ReactorPanel"
	panel.voyager = DedicatedServer.load_champion(_spire_panel.choice) if _spire != null else _champions[_selected]
	panel.save_enabled = reactor_saves
	if not reactor_saves:
		panel.slot = -1
	panel.changed.connect(_on_reactor_changed)
	panel.done.connect(func(_p: Dictionary, _s: int) -> void:
		_reactor_panel = null)
	_reactor_panel = panel
	add_child(panel)
	_layout()


func _on_reactor_changed(page: Dictionary, slot: int) -> void:
	reactor_page = page.duplicate(true)
	reactor_slot = slot
	var name := "Recommended"
	if _reactor_panel != null and slot >= 0 and slot < _reactor_panel.pages.size():
		name = String(_reactor_panel.pages[slot].get("name", "Page %d" % (slot + 1)))
	_loadout.show_reactor(reactor_page, name)
