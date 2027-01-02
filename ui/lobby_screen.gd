class_name LobbyScreen
extends Control
## The online lobby and Voyager draft (net/lobby.tscn), shown between joining a
## server and the match, and again after every match. The look and the layout
## are ui/voyager_select_stage.gd, shared with play against bots.
##
## Lobby: both teams' seats as cards along the top (players and bots) and the
## match's settings in the middle (ui/lobby_panel.gd). Click a bot's seat to
## move there, press Ready; the lobby leader can Start without waiting, and
## picks the next match's map and team size (M steps to the next map).
##
## Draft: your team is on the left, whose turn it is, the clock and the bans in
## the middle. Click a Voyager in the grid to show your team what you want, then
## Lock In (or double-click, or Enter) on your turn. Your spells and Reactor page
## are in the bottom bar. On Relay Prime at 5v5 the captain then places the
## Jammer, and until the match loads the right panel has your skins and loadout.
##
## Spectators (joined with Spectate, or moved there with the Spectate button)
## see the seats and the draft but can't ready, start, hover or lock; the draft
## shows as no team sees it, so bans stay hidden until the ban turn ends.
## Clicking a free seat, or Play, takes a seat again (lobby only). With no
## player seated, a spectator gets Watch Bots in place of Start Now: every seat
## is a bot, the full draft runs, and the spectators watch it.
##
## Read-only: every choice goes to the server through DedicatedServer, and the
## screen redraws from the `_lobby` and `_draft` messages it sends back.

const MENU_SCENE := "res://menu.tscn"
const ONLINE_SCENE := "res://net/client.tscn"
const YOUR_BAN := Color("FF8D85")
const YOUR_TURN := Color("BFEBFF")

var net: DedicatedServer
var _champions: Array = []
var _by_path := {}
## The Voyager clicked in the grid. Spectators only look at it.
var _selected := ""
## Draft phase of the last state, so a ban choice is dropped when picks start.
var _last_draft_phase := ""
var _time_left := 0.0
## How long the time after the last pick is, for its bar.
var _final_time := 1.0
## What _locked_path() was at the last news of the draft, null before the first.
var _last_lock = null
## The newest pick, which spectators see large.
var _last_pick := ""
var _seen_picks := {}

var _stage := VoyagerSelectStage.new()
var _voyagers := VoyagerGrid.new()
var _filter := _voyagers.filter
var _spire_panel := SpirePool.new()
var _lobby_panel := LobbyPanel.new()
var _locked_panel := LockedInPanel.new()
var _loadout := LoadoutStrip.new(_stage)
var _spell_picker := _loadout.spells
var _reactor_tile := _loadout.reactor
## Free text in the bottom bar: server notices, what to do, team bonds.
var _status := _stage.note
## "Spectating: ..." under the turn line.
var _watchers := DarkRelay.label("", 15, DarkRelay.TEXT_2)
## What can still be changed once the draft is over, and the time left for it.
var _final_row := HBoxContainer.new()
var _final_words := DarkRelay.label("", 16, VoyagerSelectStage.SOFT)
var _final_bar := TimeBar.new()
## The last server notice (kept up in the lobby).
var _notice_text := ""
var _notice_left := 0.0
## The Jammer spot pick (5v5 Relay Prime), in the grid's place during the final phase.
var _jammer := JammerPickPanel.new()
## Our captain has pressed Place Jammer (the spot stays changeable on the server until time runs out).
var _jammer_placed := false
## Last teammate ping shown, so each ping flashes once.
var _jammer_ping_id := -1
## The captain's chosen spot before Place Jammer (-1 = none).
var _jammer_choice := -1
## Seconds left on the Jammer pick (draft_state.jammer.time_left, counted down here).
var _jammer_left := 0.0
var _ready_btn := Button.new()
var _start_btn := Button.new()
var _lock_btn := Button.new()
## Opens the chosen Voyager with a Voyager Key (locked Voyagers only).
var _key_btn := Button.new()
## The Voyager the Key button asks about again before it spends the Key.
var _key_asked := ""
var _key_busy := false
var _resume_draft := Button.new()
## Spectate (from a seat) or Play (back to a seat), lobby only.
var _spectate_btn := Button.new()
var _friends_btn := Button.new()
var _leave_btn := Button.new()
## Two-team tournaments: the First Selection window before the draft.
var _first_sel := FirstSelectionPanel.new()
## Each team's pick reserve, counted down here between draft messages.
var _reserve_left: Array = []
var _has_reserve := false
## The open Reactor page editor, or null. The server keeps each seat's page (net/draft.gd).
var _reactor_panel: ReactorPanel = null
## Voyager whose remembered page we last sent (so a new pick sends its own).
var _reactor_sent_for := ""
## Spells we chose ourselves this draft.
var _spells_sent: Array = []
## The match server hasn't heard which look we wear.
var _look_untold := false
## The broadcast draft board laid over the lobby for spectators during a
## draft (ui/broadcast_draft.gd). The spectate_broadcast key (B) switches it
## off and on; it starts on, except for referees, who need the lobby buttons.
var _broadcast: BroadcastDraft
var _broadcast_on := true
var _broadcast_set := false


## The time left as a bar that runs out.
class TimeBar extends Control:
	var part := 1.0:
		set(value):
			part = value
			queue_redraw()

	func _init() -> void:
		custom_minimum_size = Vector2(120, 16)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		ShipBox.draw_part(get_canvas_item(), &"bar", Rect2(Vector2.ZERO, size))
		var wide := (size.x - 6.0) * clampf(part, 0.0, 1.0)
		if wide > 1.0:
			ShipBox.draw_part(get_canvas_item(), &"fill", Rect2(3, 3, wide, size.y - 6.0), DarkRelay.UI_LINE)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_champions = ChampionSelect.find_champions()
	for c in _champions:
		_by_path[c.resource_path] = c
	_build()
	_fit_window()
	get_viewport().size_changed.connect(_fit_window)
	_boot.call_deferred()


func _exit_tree() -> void:
	CardArt.forget()


func _boot() -> void:
	net = DedicatedServer.instance(get_tree())
	var delay := PauseBanner.make_delay_control(net)
	_lobby_panel.comp_row.add_sibling(delay)
	if not net.is_client():
		_back_to_menu("Not Connected To A Server.")
		return
	net.lobby_received.connect(func(_i: Dictionary) -> void: _refresh())
	net.draft_received.connect(_on_draft)
	net.welcomed.connect(func(_c: int, _t: int) -> void: _open_match())
	net.notice_received.connect(_on_notice)
	net.rejected.connect(func(reason: String) -> void: _back_to_menu("The Server Said: " + reason))
	net.disconnected.connect(func() -> void: _back_to_menu("Lost Connection To The Server."))
	net.ranked_over.connect(func(why: String) -> void: _back_to_menu(why))
	if net.my_champ_id != 0 or net.watch_ready:
		_open_match()
		return
	_on_draft(net.draft_state)
	if AccountSession.signed_in() and await AccountProgress.refresh(self) and is_inside_tree():
		_refresh()


## Fits the screen to the window, on start and whenever it is resized.
func _fit_window() -> void:
	var area := get_viewport().get_visible_rect().size
	_stage.fit(area)
	for over: Control in [_first_sel, _reactor_panel, _broadcast]:
		if over != null:
			VoyagerSelectStage.cover(over, area)


func _fit_panel() -> void:
	var small := _stage.small
	_voyagers.fit(_stage.sizes, small)
	_spire_panel.fit(_stage.sizes, small)
	_jammer.fit(_stage.sizes, small)
	_lobby_panel.fit(_stage.sizes, small)
	_locked_panel.fit(_stage.sizes, small)
	_loadout.fit(small)
	_final_words.add_theme_font_size_override("font_size", _stage.sizes.body)
	_voyagers.reveal.call_deferred(_selected)


func _on_notice(text: String, color: Color) -> void:
	_notice_text = TeamColors.local_text(text, color)
	_notice_left = 3.0 if _phase() == DedicatedServer.PHASE_DRAFT else 0.0
	_draw_status()


func _process(delta: float) -> void:
	if _notice_left > 0.0:
		_notice_left = maxf(0.0, _notice_left - delta)
		if _notice_left == 0.0:
			_draw_status()
	if net == null:
		return
	_jammer_left = maxf(0.0, _jammer_left - delta)
	if _time_left > 0.0:
		_time_left = maxf(0.0, _time_left - delta)
	elif _reserve_team() >= 0:
		# The turn clock ran out: the picking team's reserve drains instead.
		var t := _reserve_team()
		_reserve_left[t] = maxf(0.0, float(_reserve_left[t]) - delta)
		_draw_captions()
	var cd: float = net.lobby.get("countdown", -1.0)
	if cd >= 0.0 and _phase() == DedicatedServer.PHASE_LOBBY:
		net.lobby.countdown = maxf(0.0, cd - delta)
	if _spire_panel.visible and not net.spectating:
		_spire_panel.watch_clock(_time_left)
	_draw_turn()


func _unhandled_input(event: InputEvent) -> void:
	if _reactor_panel != null or net == null:
		return
	if net.spectating and _phase() == DedicatedServer.PHASE_DRAFT \
			and not (get_viewport().gui_get_focus_owner() is LineEdit) \
			and Keybinds.pressed(event, "spectate_broadcast") and BroadcastDraft.can_show(net.draft_state):
		get_viewport().set_input_as_handled()
		_broadcast_on = not _broadcast_on
		_broadcast_set = true
		_refresh()
		return
	if event.is_action_pressed("main_menu"):
		get_viewport().set_input_as_handled()
		_leave()
		return
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	var k: Key = event.physical_keycode
	var drafting := _phase() == DedicatedServer.PHASE_DRAFT
	if k == KEY_ENTER or k == KEY_KP_ENTER:
		if drafting:
			_lock()
		elif _phase() == DedicatedServer.PHASE_LOBBY:
			_toggle_ready()
	elif k == KEY_M:
		_cycle_map()
	elif drafting and _voyagers.visible and VoyagerGrid.arrow(k) != 0:
		_step_to(VoyagerGrid.arrow(k))
	else:
		return
	get_viewport().set_input_as_handled()


# ------------------------------------------------------------ building

func _build() -> void:
	add_child(_stage)
	_stage.fitted.connect(_fit_panel)
	_stage.look_changed.connect(func() -> void:
		if net != null:
			_refresh())
	_stage.look_worn.connect(_on_look_worn)
	_stage.skins.picked.connect(_retell_look)
	_locked_panel.skins.picked.connect(func(skin: String) -> void:
		_retell_look(skin)
		_stage.try_look(skin))
	_voyagers.setup(_champions)
	_voyagers.clicked.connect(_on_voyager_clicked)
	for page: Control in [_lobby_panel, _voyagers, _spire_panel, _jammer, _locked_panel]:
		page.hide()
		_stage.body.add_child(page)
	_lobby_panel.show()
	_lobby_panel.settings_asked.connect(_send_settings)
	_lobby_panel.next_map_asked.connect(_cycle_map)
	_lobby_panel.rules_asked.connect(func(rules: Dictionary) -> void:
		if _is_leader():
			net.send_lobby_rules(rules))
	_lobby_panel.series_reset_asked.connect(func() -> void: net.send_series_reset())
	_lobby_panel.draft_remove_asked.connect(func() -> void: net.send_draft_remove())
	_spire_panel.chosen.connect(func(path: String) -> void: net.send_lock(path))
	_spire_panel.looked_at.connect(func(_path: String) -> void: _refresh.call_deferred())
	# The captain's choice goes to the server as the team's hover (teammates
	# see it live); Place Jammer sends it as the final spot.
	_jammer.spot_chosen.connect(func(i: int) -> void:
		_jammer_choice = i
		net.send_jammer_hover(i)
		_refresh())
	_jammer.spot_pinged.connect(func(i: int) -> void: net.send_jammer_ping(i))
	_jammer.confirm_requested.connect(_place_jammer)
	_jammer.fog_changed.connect(_refresh)
	_watchers.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_watchers.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_watchers.custom_minimum_size.x = 430
	_watchers.hide()
	_stage.under.add_child(_watchers)
	_build_bar()
	_first_sel.hide()
	_first_sel.chosen.connect(func(choice: String) -> void: net.send_first_selection(choice))
	add_child(_first_sel)


func _build_bar() -> void:
	var bar := _stage.bar
	_loadout.relics_fixed = true
	_loadout.hide()
	bar.add_child(_loadout)
	_spell_picker.changed.connect(func(ids: Array) -> void:
		_spells_sent = ids.duplicate()
		net.send_spells(ids))
	_loadout.reactor_pressed.connect(_open_reactor)
	bar.add_child(_status)
	_final_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_final_row.add_theme_constant_override("separation", 42)
	_final_row.hide()
	_final_words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_final_row.add_child(_final_words)
	_final_row.add_child(_final_bar)
	bar.add_child(_final_row)
	_add_button(_resume_draft, "Resume Draft", func() -> void: net.send_pause(false))
	_add_button(_start_btn, "Start Now", func() -> void: net.send_start())
	_add_button(_spectate_btn, "Spectate", func() -> void: net.send_spectate(not net.spectating))
	_spectate_btn.tooltip_text = "Watch the next match instead of playing (a bot takes your seat)"
	_add_button(_friends_btn, "Invite Friends", Social.open_panel)
	_friends_btn.tooltip_text = "See which friends are online and invite them to this lobby"
	_add_button(_ready_btn, "Ready", _toggle_ready, true)
	_add_button(_lock_btn, "Lock In", _lock, true)
	_add_button(_key_btn, "", _open_with_key, true)
	_key_btn.name = "KeyButton"
	_add_button(_leave_btn, "Leave", _leave)
	for b: Button in [_ready_btn, _lock_btn]:
		b.tooltip_text = "Enter"
	_leave_btn.tooltip_text = "Esc"
	for b: Button in [_resume_draft, _start_btn, _friends_btn, _lock_btn, _key_btn]:
		b.hide()


func _add_button(b: Button, words: String, press: Callable, primary := false) -> void:
	b.text = words
	b.pressed.connect(press)
	_stage.bar.add_child(b)
	_stage.bar_button(b, primary)


# ------------------------------------------------------------ actions

func _series_locked(path: String) -> bool:
	var team: int = net.lobby.get("team", -1)
	var locks: Array = net.draft_state.get("team_locks", [])
	return net.draft_state.get("phase") != Draft.PHASE_BAN and team >= 0 and team < locks.size() and path in locks[team]


## New Voyagers join ranked a week after their release.
func _ranked_held(path: String) -> bool:
	return path in net.draft_state.get("held", [])


## True while our account still has to unlock this Voyager on this server.
func _needs_key(path: String) -> bool:
	return net != null and not net.spectating and net.voyager_locks.has(path)


## Teammates see what we want to pick; a Voyager we can't pick stays private.
func _send_hover(path: String) -> void:
	if not _needs_key(path) or net.draft_state.get("phase") == Draft.PHASE_BAN:
		net.send_hover(path)
	else:
		net.send_hover("") # A private selection replaces any public hover.


func _on_voyager_clicked(d: ChampionData, twice: bool) -> void:
	_choose(d.resource_path)
	if twice:
		_lock()


## Shows Voyager `path` large, and to our team as what we want.
func _choose(path: String) -> void:
	if _phase() != DedicatedServer.PHASE_DRAFT or _gone(path) != "":
		return
	if _selected != path:
		_selected = path
		if not net.spectating:
			_send_hover(path)
	_refresh()


## The arrow keys step through the Voyagers that can be chosen.
func _step_to(step: int) -> void:
	var at := _selected
	for i in _voyagers.tiles.size():
		var next := _voyagers.stepped(at, step)
		if next == null:
			return
		at = next.resource_path
		if _gone(at) == "":
			_voyagers.reveal(at)
			_choose(at)
			return


## Spends a Voyager Key on the chosen Voyager. The first press asks, the
## second one spends.
func _open_with_key() -> void:
	if _key_busy or not _needs_key(_selected):
		return
	# A Key that is already spent needs no question, only the server told.
	if _key_asked != _selected and not _opened(_selected):
		_key_asked = _selected
		_refresh()
		return
	_key_busy = true
	_key_asked = ""
	var path := _selected
	_refresh()
	var why := await AccountProgress.unlock(self, AccountProgress.voyager_id(_by_path[path]))
	if not is_inside_tree():
		return
	if why == "":
		var told: bool = await net.refresh_ticket()
		if not is_inside_tree():
			return
		if told:
			_on_notice("%s is yours to play." % _name_of(path), DarkRelay.GOOD)
			# It couldn't be shown to the team while it was locked. The ticket
			# goes first on the same channel, so the server knows by now.
			if _selected == path:
				net.send_hover(path)
		else:
			_on_notice("%s is yours, but the match server hasn't heard yet. Press the button again." % _name_of(path), DarkRelay.WARN)
	else:
		_on_notice(why, DarkRelay.WARN)
	_key_busy = false
	_refresh()


func _opened(path: String) -> bool:
	return AccountProgress.voyager_id(_by_path[path]) in AccountProgress.current().get("owned", [])


func _lock() -> void:
	if net.draft_state.get("spire", false):
		if not net.spectating:
			_spire_panel.lock()
			_refresh()
		return
	if _jammer_on():
		_place_jammer()
		return
	var act = _my_action()
	if _selected != "" and act != null and (act[2] >= 0 or not _needs_key(_selected)):
		net.send_lock(_selected)


func _toggle_ready() -> void:
	var me := _my_seat()
	if not me.is_empty() and not _from_queue():
		net.send_ready(not me.get("ready", false))


## A seat in the lobby: an open one is taken, a player's opens their profile.
func _on_seat_pressed(team: int, slot: int) -> void:
	var seats: Array = net.lobby.get("seats", [])
	if _phase() != DedicatedServer.PHASE_LOBBY or team >= seats.size() or slot >= seats[team].size():
		return
	var seat: Dictionary = seats[team][slot]
	if _can_move_to(seat):
		net.send_seat(team, slot)
	elif _has_profile(seat, team, slot):
		Social.open_profile({"name": seat.name})


func _can_move_to(seat: Dictionary) -> bool:
	return seat.peer == 0 and not _from_queue() and _phase() == DedicatedServer.PHASE_LOBBY


## Only signed-in players have a card, and a profile.
func _has_profile(seat: Dictionary, team: int, slot: int) -> bool:
	return seat.get("card", []).size() >= 3 and seat.peer != 0 and not _is_you(team, slot) and Social.is_on() and _phase() == DedicatedServer.PHASE_LOBBY


func _close_reactor() -> void:
	if is_instance_valid(_reactor_panel):
		_reactor_panel.hide()
		_reactor_panel.queue_free()
	_reactor_panel = null


func _on_draft(state: Dictionary) -> void:
	_time_left = state.get("time_left", 0.0)
	# The Jammer pick has its own clock (it can outlast the final phase's).
	_jammer_left = float(state.get("jammer", {}).get("time_left", 0.0))
	_reserve_left = state.get("reserve", []).duplicate()
	# Ranked has no pick reserve at all: every team's starts at zero.
	_has_reserve = not _reserve_left.is_empty() and not _is_ranked()
	var draft_phase := str(state.get("phase", ""))
	if draft_phase != _last_draft_phase:
		_close_reactor()
		# Never carry a choice between bans and picks in either direction.
		if _last_draft_phase == "ban" or draft_phase == "ban":
			_selected = ""
		if draft_phase == Draft.PHASE_FINAL:
			_final_time = maxf(1.0, _time_left)
			_filter.clear()
		_last_draft_phase = draft_phase
	var picks := {}
	for row in state.get("teams", []):
		for seat in row:
			if seat.pick != "":
				picks[seat.pick] = true
				if not _seen_picks.has(seat.pick):
					_last_pick = seat.pick
	_seen_picks = picks
	# Our pick is locked or taken by someone else: drop the selection.
	if _selected != "" and (_taken().has(_selected) or _series_locked(_selected)):
		_selected = ""
	# Back after a lost connection: the server still knows what we wanted.
	if _selected == "" and draft_phase == Draft.PHASE_PICK and not net.spectating:
		var mine := _my_draft_seat()
		var wanted := str(mine.get("hover", ""))
		# It also still says so once somebody else has taken that Voyager.
		if mine.get("pick", "") == "" and _by_path.has(wanted) and _gone(wanted) == "":
			_selected = wanted
	_refresh()
	_watch_lock()


## Your Voyager makes its entrance once the server has locked it in, and for
## spectators every Voyager does as it is picked.
func _watch_lock() -> void:
	var now := _locked_path()
	var was = _last_lock
	_last_lock = now
	# Not for what was already locked when we came in.
	if was == null or now == "" or now == was:
		return
	var d := _stage.hero.voyager()
	if d != null and d.resource_path == now:
		_stage.hero.enter()


func _locked_path() -> String:
	if net.spectating:
		return _last_pick
	if net.draft_state.get("spire", false) and net.draft_state.get("confirmed", false):
		return _spire_panel.choice
	return str(_my_draft_seat().get("pick", ""))


func _open_match() -> void:
	MatchLoading.change(self, ONLINE_SCENE, "Joining Match", _back_to_menu)


## Leaving the draft of a match from a queue has a price, so it asks first.
func _leave() -> void:
	if net == null or not _from_queue() or net.spectating or net.replaying:
		_back_to_menu("")
		return
	if get_node_or_null("LeavePrompt") != null:
		return
	var prompt := LeavePrompt.new()
	prompt.name = "LeavePrompt"
	prompt.message = "Leave the unranked match?\nA bot drafts for you. You can rejoin from the main menu, but if you\ndon't, you wait before you can queue again."
	if _is_ranked():
		var deadline := "If you aren't back in 45 seconds"
		if net.lobby.get("phase") == DedicatedServer.PHASE_LOBBY:
			deadline = "If you don't return in time"
		prompt.message = "Leave the ranked match?\n%s, the match is called off for\neveryone, you lose points and you wait before you can queue again." % deadline
	prompt.confirmed.connect(_back_to_menu.bind(""))
	prompt.quit_action = net.leave
	add_child(prompt)


func _from_queue() -> bool:
	return net.queue_mode() != ""


func _is_ranked() -> bool:
	return net.queue_mode() == RankedMatch.RANKED


func _back_to_menu(notice: String) -> void:
	MatchLoading.cancel(self)
	if net != null:
		if _from_queue() and not net.spectating and not net.replaying:
			RankedClient.instance(get_tree()).open_screen = net.queue_mode()
		net.leave()
		net.stop_local_server()
	MainMenu.notice = notice
	get_tree().change_scene_to_file.call_deferred(MENU_SCENE)


## The account wears another look: the match server needs a new ticket.
func _on_look_worn(why: String) -> void:
	if why != "":
		_on_notice(why, DarkRelay.WARN)
		return
	_look_untold = not await net.refresh_ticket()
	if _look_untold and is_inside_tree():
		_on_notice("You wear it now, but the match server hasn't heard yet. Pick it again.", DarkRelay.WARN)


func _retell_look(skin: String) -> void:
	if _look_untold and skin == AccountProgress.worn_skin(_by_path.get(_shown_path())):
		_on_look_worn("")


# ------------------------------------------------------------ lobby settings

## True if we may change the lobby settings and start: the server says so
## ("admin": a referee, or the lobby leader while no referee is online).
func _is_leader() -> bool:
	return net != null and bool(net.lobby.get("admin", net.lobby.get("leader", 0) == net.lobby.get("you", -1)))


func _lobby_map() -> String:
	return str(net.lobby.get("map", MatchSetup.default_map(_lobby_size())))


func _lobby_size() -> int:
	return int(net.lobby.get("team_size", 1))


## Asks the server for a new map and team size (lobby leader only; the
## pickers snap back to the server's choice when it says no).
func _send_settings(map: String, size: int) -> void:
	if _is_leader() and _phase() == DedicatedServer.PHASE_LOBBY:
		# The Delta takes at most three a team: a bigger size comes down to fit.
		net.send_lobby_settings(map, mini(size, MatchSetup.max_size_on(map)))
	_refresh.call_deferred()


## Keep the team size when possible, making room for all seated players.
func _cycle_map() -> void:
	if _is_leader() and _phase() == DedicatedServer.PHASE_LOBBY:
		var humans := LobbyPanel.seated(net.lobby).x
		var candidate := MatchSetup.next_map(_lobby_map())
		for i in MatchSetup.MAPS.size() - 1:
			var needed := ceili(float(humans) / MatchSetup.teams_on(candidate))
			if needed <= MatchSetup.max_size_on(candidate):
				_send_settings(candidate, maxi(_lobby_size(), needed))
				return
			candidate = MatchSetup.next_map(candidate)


# ------------------------------------------------------------ Jammer pick

## True while the draft's final phase carries a Jammer pick (5v5 Relay Prime).
func _jammer_on() -> bool:
	var st := net.draft_state if net != null else {}
	return _phase() == DedicatedServer.PHASE_DRAFT and st.get("phase", "") == Draft.PHASE_FINAL \
		and (st.has("jammer") or st.has("jammer_teams")) and not st.get("spire", false)


func _jammer_captain() -> bool:
	if net.spectating:
		return false
	var j: Dictionary = net.draft_state.get("jammer", {})
	return int(j.get("captain_seat", -2)) == int(net.lobby.get("seat", -1))


func _place_jammer() -> void:
	if not _jammer_on() or not _jammer_captain() or _jammer_placed or _jammer_choice < 0:
		return
	net.send_jammer_spot(_jammer_choice)
	_jammer_placed = true
	_refresh()


func _captain_name(t: int, seat: int) -> String:
	var teams: Array = net.draft_state.get("teams", [])
	if t < teams.size() and seat >= 0 and seat < teams[t].size():
		return str(teams[t][seat].get("name", ""))
	return ""


## Feeds the panel from the draft state (players: own team only; spectators: both).
func _draw_jammer() -> void:
	var st := net.draft_state
	var team := int(net.lobby.get("team", 0))
	if net.spectating:
		if _jammer.role != JammerPickPanel.Role.SPECTATOR:
			_jammer.setup(JammerPickPanel.Role.SPECTATOR, 0)
		var both: Array = st.get("jammer_teams", [])
		for t in 2:
			var e: Dictionary = both[t] if t < both.size() else {}
			var cap := _captain_name(t, int(e.get("captain_seat", -1)))
			if _jammer.captain_names[t] != cap:
				_jammer.captain_names[t] = cap
				_jammer.setup(JammerPickPanel.Role.SPECTATOR, 0)
			_jammer.set_team_state(t, int(e.get("spot", -1)), int(e.get("hover", -1)))
		_jammer.set_placed(false)
		return
	var role := JammerPickPanel.Role.CAPTAIN if _jammer_captain() else JammerPickPanel.Role.TEAMMATE
	if _jammer.role != role or _jammer.local_team != team:
		_jammer.setup(role, clampi(team, 0, 1))
	var j: Dictionary = st.get("jammer", {})
	var spot := int(j.get("spot", -1))
	# The server keeps the spot once placed (or picked at random when time ran out).
	if spot >= 0:
		_jammer_placed = true
		_jammer_choice = spot
	var hov := int(j.get("hover", -1))
	if role == JammerPickPanel.Role.CAPTAIN:
		# Our own choice shows at once; the server's hover echo follows.
		_jammer.set_team_state(_jammer.local_team, _jammer_choice, -1)
	else:
		# Teammates: the captain's choice (the server's hover) until it's placed.
		_jammer.set_team_state(_jammer.local_team, spot, hov if spot < 0 else -1)
	var ping: Dictionary = j.get("ping", {})
	if not ping.is_empty() and int(ping.get("id", -1)) != _jammer_ping_id:
		_jammer_ping_id = int(ping.get("id", -1))
		_jammer.ping(_jammer.local_team, int(ping.get("spot", -1)))
	_jammer.set_placed(_jammer_placed)


## A team's Jammer, beside its name under the cards.
func _jammer_line(t: int) -> String:
	if t > 1:
		return ""
	if not net.spectating and t != int(net.lobby.get("team", 0)):
		return "Jammer Hidden Until 8:30"
	if not _jammer.map.shown_teams.has(t):
		return "Jammer Hidden In %s View" % Game.side_name(1 - t)
	var spot: int = _jammer.picks[t]
	if spot >= 0:
		return "Jammer: %s%s" % [_jammer.spot_name(spot, t), "" if _jammer_placed or net.spectating else " (Not Final)"]
	return "Captain Is Choosing…" if net.spectating or not _jammer_captain() else "Jammer Not Placed"


# ------------------------------------------------------------ state helpers

## "Blue Team", the team's tournament name, or the captain's team.
func _team_title(t: int) -> String:
	if t < _loaded().get("names", []).size():
		return "%s's Team" % _loaded().names[t]
	var n := Game.team_name(t)
	return n + " Team" if n == Game.side_name(t) else n


## The captain draft loaded into this lobby, or {}.
func _loaded() -> Dictionary:
	return net.lobby.get("loaded", {}) if _phase() == DedicatedServer.PHASE_LOBBY else {}


func _phase() -> String:
	return net.lobby.get("phase", "") if net != null else ""


## True until the match opens: the server calls it a match a moment before the
## loading screen comes, and the lobby mustn't show in between.
func _drafting() -> bool:
	return _phase() in [DedicatedServer.PHASE_DRAFT, DedicatedServer.PHASE_MATCH] and not net.draft_state.is_empty()


func _is_you(team: int, slot: int) -> bool:
	return team == net.lobby.get("team", -1) and slot == net.lobby.get("seat", -1)


func _my_seat() -> Dictionary:
	var l := net.lobby
	var t: int = l.get("team", -1)
	var s: int = l.get("seat", -1)
	if t < 0 or s < 0 or t >= l.get("seats", []).size():
		return {}
	return l.seats[t][s]


## Our seat in the draft, or {}.
func _my_draft_seat() -> Dictionary:
	var teams: Array = net.draft_state.get("teams", [])
	var t: int = net.lobby.get("team", -1)
	var s: int = net.lobby.get("seat", -1)
	if t < 0 or s < 0 or t >= teams.size() or s >= teams[t].size():
		return {}
	return teams[t][s]


## The draft step we must act on now, as [team, seat, ban], or null.
func _my_action() -> Variant:
	for a in net.draft_state.get("active", []):
		if _is_you(a[0], a[1]):
			return a
	return null


func _banned(path: String) -> bool:
	for row in net.draft_state.get("bans", []):
		if row.has(path):
			return true
	return false


## Champion paths picked or banned (as far as we can see).
func _taken() -> Dictionary:
	var out := {}
	var st := net.draft_state
	for row in st.get("teams", []):
		for s in row:
			if s.pick != "":
				out[s.pick] = true
	for row in st.get("bans", []):
		for b in row:
			if b != "" and b != "?":
				out[b] = true
	return out


## Why Voyager `path` can't be chosen now, or "".
func _gone(path: String) -> String:
	if _ranked_held(path):
		return "Too New"
	if _series_locked(path):
		return "Played"
	if _banned(path):
		return VoyagerTile.BANNED
	return "Taken" if _taken().has(path) else ""


func _name_of(path: String) -> String:
	var d = _by_path.get(path)
	return d.display_name if d != null else path.get_file().get_basename().capitalize()


## Teams whose ban we can see is under way: the tournament's banning team,
## else every team with an open ban slot we're shown (our own in standard
## drafts, where other teams' bans stay hidden).
func _banning_teams(st: Dictionary) -> Array:
	if st.get("phase", "") != Draft.PHASE_BAN:
		return []
	var bt: int = st.get("banning_team", -1)
	if bt >= 0:
		return [bt]
	var teams := []
	for a in st.get("active", []):
		if a[2] >= 0 and not teams.has(a[0]):
			teams.append(a[0])
	return teams


## The team whose tournament pick reserve is draining now (its turn clock ran
## out), or -1.
func _reserve_team() -> int:
	if net == null or _time_left > 0.0 or _phase() != DedicatedServer.PHASE_DRAFT:
		return -1
	var st := net.draft_state
	if not st.get("tournament", false) or st.get("phase", "") != Draft.PHASE_PICK or st.get("pick_paused", false):
		return -1
	var t: int = st.get("picking_team", -1)
	return t if t >= 0 and t < _reserve_left.size() and float(_reserve_left[t]) > 0.0 else -1


## The seats that pick right after the ones picking now, as "team:seat".
func _picks_next() -> Dictionary:
	var st := net.draft_state
	var order: Array = st.get("order", [])
	var turn := int(st.get("turn", -1))
	if st.get("phase", "") != Draft.PHASE_PICK or turn < 0:
		return {}
	for i in range(turn + 1, order.size()):
		if order[i][0] != Draft.PHASE_PICK:
			return {}
		var out := {}
		for t: int in order[i][1]:
			for s in st.teams[t].size():
				var key := "%d:%d" % [t, s]
				if st.teams[t][s].pick == "" and not out.has(key) and not st.active.any(func(a: Array) -> bool: return a[0] == t and a[1] == s):
					out[key] = true
					break
		return out
	return {}


## Which step of Voyager select the screen shows.
func _step() -> VoyagerSelectStage.Step:
	if not _drafting():
		return VoyagerSelectStage.Step.LOBBY
	var phase: String = net.draft_state.get("phase", "")
	if phase == Draft.PHASE_BAN:
		return VoyagerSelectStage.Step.BAN
	if phase in [Draft.PHASE_FINAL, Draft.PHASE_DONE] and not net.spectating and (not _jammer_on() or _jammer_placed):
		return VoyagerSelectStage.Step.READY
	return VoyagerSelectStage.Step.PICK


## The Voyager shown large, or "".
func _shown_path() -> String:
	var mine := _my_draft_seat()
	var pick: String = mine.get("pick", "")
	if _step() == VoyagerSelectStage.Step.READY:
		return pick
	if net.draft_state.get("spire", false):
		return _spire_panel.choice
	if _selected != "":
		return _selected
	if net.spectating:
		return _last_pick
	return pick if pick != "" else str(mine.get("hover", ""))


# ------------------------------------------------------------ drawing

func _refresh() -> void:
	if net == null:
		return
	var l := net.lobby
	var st := net.draft_state
	var drafting := _drafting()
	if not drafting:
		_reactor_sent_for = ""
		_last_draft_phase = ""
		_last_pick = ""
		_last_lock = null
		_spells_sent = []
		_close_reactor()
	var spire: bool = drafting and bool(st.get("spire", false))
	if spire:
		_spire_panel.display(st, l.get("team", -1), l.get("seat", -1))
	var jam := _jammer_on()
	if jam:
		_draw_jammer()
	else:
		_jammer_placed = false
		_jammer_choice = -1
	var step := _step()
	var locked := step == VoyagerSelectStage.Step.READY
	_lobby_panel.visible = not drafting
	_spire_panel.visible = spire and not locked
	_jammer.visible = jam and not locked
	_voyagers.visible = drafting and not spire and not jam and not locked
	_locked_panel.visible = locked
	if locked:
		_loadout.move_out(_locked_panel.spell_home, _locked_panel.reactor_home, _locked_panel.relic_home)
	else:
		_loadout.move_back()
	_loadout.visible = drafting and not net.spectating and not locked
	if locked:
		_stage.keep_worn_look()
	_stage.set_step(step)
	_draw_plate(spire)
	if not drafting:
		_lobby_panel.display(l, _is_leader(), net.spectating, net.queue_mode(), net.match_name if net.match_name != "Match" else "")
	var d: ChampionData = _by_path.get(_shown_path()) if drafting else null
	_stage.looks_shown = not net.spectating
	_stage.show_voyager(d)
	if locked and d != null:
		_locked_panel.show_looks(d, _stage.look(d))
	_draw_teams(drafting)
	_draw_bans(drafting and not spire)
	_draw_spectators()
	if drafting:
		_draw_grid()
		_draw_loadout(d)
	_draw_buttons(drafting, spire, jam, locked)
	_draw_broadcast(drafting and not spire and net.spectating and not jam)
	_draw_status()
	_draw_turn()
	_stage.arrange()


## What is played, on the plate at the top.
func _draw_plate(spire: bool) -> void:
	var size := _lobby_size()
	var map := _lobby_map()
	var c: Dictionary = net.lobby.get("comp", {})
	var left := MatchSetup.size_label(size, map)
	var right := MatchSetup.map_name(size, map)
	if _from_queue():
		left = "%s %s" % [net.queue_mode().capitalize(), left]
	elif c.get("draft") == Competition.FORMAT_TOURNAMENT and not spire:
		left = "Tournament " + left
		if int(c.get("series", 1)) > 1:
			right = "Game %d Of %d" % [int(c.get("games", 0)) + 1, int(c.series)]
	_stage.plate.show_mode(left, right)


func _draw_buttons(drafting: bool, spire: bool, jam: bool, locked: bool) -> void:
	var l := net.lobby
	var lobby := _phase() == DedicatedServer.PHASE_LOBBY
	var watching := net.spectating
	_ready_btn.visible = lobby and not watching and not _from_queue()
	_ready_btn.text = "Not Ready" if _my_seat().get("ready", false) else "Ready"
	# Watch Bots: a spectator in a lobby with no player seated starts a match
	# of bots only (the server's rpc_lobby_start), to watch the draft and match.
	var watch_bots: bool = watching and bool(l.get("can_watch_bots", false))
	_start_btn.visible = lobby and ((l.get("admin", false) and not l.get("referees", []).is_empty() if l.get("comp", {}).get("draft") == "tournament" else _is_leader()) or watch_bots)
	_start_btn.text = "Watch Bots" if watch_bots else "Start Now"
	_start_btn.disabled = watch_bots and bool(l.get("watch_bots", false))
	_start_btn.tooltip_text = "Start the match now" if not _loaded().is_empty() \
		else ("Start a match where every seat is a bot, with the full draft, and watch it" if watch_bots
		else "Start the draft without waiting for everyone to be ready (lobby leader only)")
	_leave_btn.text = "Back To The Draft" if MainMenu.draft_code != "" else "Leave"
	_resume_draft.visible = drafting and net.draft_state.get("pick_paused", false) and _is_leader()
	_spectate_btn.visible = lobby and not _from_queue()
	_spectate_btn.text = "Play (Take A Seat)" if watching else "Spectate"
	_friends_btn.visible = lobby and Social.is_on() and not _from_queue()
	var sel: Dictionary = l.get("selection", {})
	_first_sel.visible = _phase() == DedicatedServer.PHASE_SELECTION and not sel.is_empty()
	if _first_sel.visible:
		_first_sel.display(sel, bool(l.get("referee", false)) or (not watching and int(l.get("team", -1)) == int(sel.get("chooser", -2))))
	_final_row.visible = locked
	_status.visible = not locked
	_draw_lock_button(drafting and not watching and not locked and (not jam or _jammer_captain()), spire, jam)


func _draw_lock_button(shown: bool, spire: bool, jam: bool) -> void:
	_lock_btn.visible = shown
	var act = _my_action()
	var ban: bool = act != null and act[2] >= 0
	var need_key: bool = _needs_key(_selected) and not ban
	var picked: bool = _my_draft_seat().get("pick", "") != ""
	_lock_btn.disabled = act == null or _selected == "" or need_key
	_lock_btn.text = ("Ban" if ban else "Locked In" if act == null and picked else "Lock In") + (" " + _name_of(_selected) if act != null and _selected != "" else "")
	if spire:
		_lock_btn.disabled = not _spire_panel.can_lock()
		_lock_btn.text = "Locked In" if _lock_btn.disabled else "Lock In %s" % _name_of(_spire_panel.choice)
	elif jam:
		_lock_btn.disabled = _jammer_choice < 0
		_lock_btn.text = "Place Jammer"
	VoyagerSelectStage.set_red(_lock_btn, ban and not _lock_btn.disabled)
	_draw_key_button(shown and not spire and not jam and need_key and net.draft_state.get("phase") == Draft.PHASE_PICK)


func _draw_key_button(shown: bool) -> void:
	var locked := shown and _needs_key(_selected)
	_key_btn.visible = locked
	_lock_btn.visible = _lock_btn.visible and not locked
	if not locked:
		_key_asked = ""
		return
	var progress := AccountProgress.current()
	var keys := int(progress.get("keys", 0))
	# Opened already, but the match server missed it: pressing tells it again.
	var opened := _opened(_selected)
	_key_btn.disabled = _key_busy or keys < 1 and not opened
	if _key_busy:
		_key_btn.text = "Opening…"
	elif progress.is_empty():
		_key_btn.text = "Locked"
	elif opened:
		_key_btn.text = "Use %s" % _name_of(_selected)
	elif keys < 1:
		_key_btn.text = "Locked: No Voyager Keys"
	elif _key_asked == _selected:
		_key_btn.text = "Spend 1 Key On %s?" % _name_of(_selected)
	else:
		_key_btn.text = "Open With 1 Key (%d Left)" % keys
	_key_btn.tooltip_text = "Every account level gives one Voyager Key. A Key opens one Voyager for good." if not progress.is_empty() \
		else "Sign in with Discord in the launcher to earn Voyager Keys."


## The broadcast board over the lobby while a spectator watches a draft.
func _draw_broadcast(show: bool) -> void:
	if not _broadcast_set:
		_broadcast_on = not net.lobby.get("referee", false)
	var on := show and _broadcast_on and BroadcastDraft.can_show(net.draft_state)
	if not on:
		if _broadcast != null:
			_broadcast.visible = false
		return
	if _broadcast == null:
		_broadcast = BroadcastDraft.new()
		_broadcast.name = "BroadcastDraft"
		_broadcast.by_path = _by_path
		add_child(_broadcast)
		VoyagerSelectStage.cover(_broadcast, get_viewport().get_visible_rect().size)
	var was_hidden := not _broadcast.visible
	_broadcast.visible = true
	_broadcast.comp = net.lobby.get("comp", {})
	_broadcast.subtitle = _broadcast_subtitle()
	if _broadcast.state != net.draft_state:
		_broadcast.set_state(net.draft_state)
	if was_hidden:
		_broadcast.show_hint("%s: lobby view (Voyager list, spectators)" % Keybinds.short_label("spectate_broadcast"))


## "RELAY PRIME · TOURNAMENT DRAFT · BO3" for the board's header.
func _broadcast_subtitle() -> String:
	var l := net.lobby
	var parts: Array = [MatchSetup.map_name(l.get("team_size", 0), str(l.get("map", "")))]
	var c: Dictionary = l.get("comp", {})
	parts.append("Tournament Draft" if c.get("draft", "") == "tournament" else "Draft")
	var series: int = int(c.get("series", 1))
	if series > 1:
		parts.append("Game %d · Bo%d" % [int(c.get("games", 0)) + 1, series])
	return "  ·  ".join(parts).to_upper()


## Who is spectating, under the turn line.
func _draw_spectators() -> void:
	var names: Array = net.lobby.get("spectators", [])
	var text := "Spectating: " + ", ".join(names) if not names.is_empty() else ""
	if net.spectating:
		text = "You Are Spectating" + (" (With %s)" % ", ".join(names.filter(
			func(n): return n != _my_spectator_name(names))) if names.size() > 1 else "")
	_watchers.text = text
	_watchers.tooltip_text = text
	_watchers.visible = text != ""


## Our own name among the spectators: the server names us in "you" by peer
## id only, so take the profile name it would have cleaned up.
func _my_spectator_name(names: Array) -> String:
	var mine := PlayerProfile.sanitize(PlayerProfile.player_name())
	return mine if names.has(mine) else ""


## Both teams' cards, yours on the left.
func _draw_teams(drafting: bool) -> void:
	var seats: Array = net.lobby.get("seats", [])
	var order := [clampi(int(net.lobby.get("team", 0)), 0, maxi(0, seats.size() - 1))]
	for t in seats.size():
		if t != order[0]:
			order.append(t)
	var active := {}
	for a in net.draft_state.get("active", []) if drafting else []:
		active["%d:%d" % [a[0], a[1]]] = a[2] >= 0
	var next := _picks_next() if drafting else {}
	for t in seats.size():
		var cards := _stage.teams[t].seats(seats[t].size())
		for s in cards.size():
			if not cards[s].has_meta("wired"):
				cards[s].set_meta("wired", true)
				cards[s].pressed.connect(_on_seat_pressed.bind(t, s))
			if drafting and t < net.draft_state.get("teams", []).size():
				_draw_draft_card(cards[s], t, s, active, next)
			else:
				_draw_lobby_card(cards[s], t, s)
	_draw_captions()
	_stage.show_teams(order if not seats.is_empty() else [])


## A card's lines, its badge, and the tooltip with more about the player.
func _dress_card(card: ArtCard, seat: Dictionary, title: String, lines: PackedStringArray, color := DarkRelay.TEXT_2) -> void:
	card.title.text = title
	var last := lines.size() - 1
	var shown := PackedStringArray()
	for i in lines.size():
		var words := lines[i].replace("[", "[lb]")
		shown.append("[color=#%s]%s[/color]" % [color.to_html(false), words] if i == last and color != DarkRelay.TEXT_2 else words)
	card.line.text = "\n".join(shown)
	var account: Array = seat.get("card", []) if seat.peer != 0 else []
	card.badge.visible = account.size() >= 3 and BadgeIcon.known(account[0])
	var tip := PackedStringArray([title, " · ".join(lines)])
	if account.size() >= 3:
		card.badge.badge = account[0]
		if account[2] > 0:
			tip.append("Account level %d" % account[2])
		if BadgeIcon.title(account[0], account[1]) != "":
			tip.append(BadgeIcon.title(account[0], account[1]))
		if account.size() > 3 and Cosmetics.item_name("title", account[3]) != "":
			tip.append(Cosmetics.item_name("title", account[3]))
	card.tooltip_text = "\n".join(tip)


func _draw_lobby_card(card: ArtCard, t: int, s: int) -> void:
	var seat: Dictionary = net.lobby.seats[t][s]
	var you := _is_you(t, s)
	var human: bool = seat.peer != 0
	var who: String = seat.name if human or seat.get("held", false) else "Open" if net.lobby.get("comp", {}).get("draft") == "tournament" else "Bot"
	var can_move := _can_move_to(seat)
	var lines := PackedStringArray()
	var level := int(seat.get("card", [])[2]) if seat.get("card", []).size() >= 3 else 0
	if seat.get("held", false):
		lines.append("Disconnected")
	elif human:
		if level > 0:
			lines.append("Level %d" % level)
		if not _from_queue():
			lines.append("Ready" if seat.get("ready", false) else "Not Ready")
	elif can_move:
		lines.append("Click To Sit")
	var drafted: Array = _loaded().get("voyagers", [])
	var d: ChampionData = _by_path.get(drafted[t][s]) if t < drafted.size() and s < drafted[t].size() else null
	var title := who + (" (You)" if you else "")
	if d != null:
		# The Voyager is what you choose here, so it comes first.
		lines.insert(0, title if human else "Open")
		title = d.display_name
	card.show_voyager(d)
	card.tag = ""
	card.lit = you
	_dress_card(card, seat, title, lines, DarkRelay.GOOD if human and seat.get("ready", false) else DarkRelay.TEXT_2)
	var profile := _has_profile(seat, t, s)
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if can_move or profile else Control.CURSOR_ARROW
	if can_move:
		card.tooltip_text = "Move to this seat" if d == null else "Play %s" % title
	elif profile:
		card.tooltip_text += "\nClick to view their profile"


func _draw_draft_card(card: ArtCard, t: int, s: int, active: Dictionary, next: Dictionary) -> void:
	var st := net.draft_state
	var seat: Dictionary = net.lobby.seats[t][s]
	var pick: Dictionary = st.teams[t][s]
	var key := "%d:%d" % [t, s]
	var you := _is_you(t, s)
	var over: bool = st.get("phase", "") in [Draft.PHASE_FINAL, Draft.PHASE_DONE]
	var banning: bool = st.get("phase", "") == Draft.PHASE_BAN
	var who: String = pick.name if str(pick.get("name", "")) != "" else "Bot"
	var hover: String = pick.hover
	if you and pick.pick == "" and not banning and st.get("spire", false):
		hover = _spire_panel.choice
	var d: ChampionData = _by_path.get(pick.pick if pick.pick != "" else "" if banning else hover)
	card.show_voyager(d, _stage.look(d) if you else "")
	card.mouse_default_cursor_shape = Control.CURSOR_ARROW
	card.lit = active.has(key) or you and (over or bool(st.get("spire", false)))
	var tag := ""
	if active.has(key):
		tag = "Banning" if active[key] else "Picking"
	elif you and pick.pick != "":
		tag = "Locked In"
	elif seat.get("held", false):
		tag = "Disconnected"
	elif d != null and pick.pick == "":
		tag = "Hovering"
	card.tag = tag
	var lines := PackedStringArray()
	if d != null:
		lines.append(who + (" (You)" if you else ""))
	elif active.has(key):
		lines.append(tag)
		if hover != "" and not you:
			lines.append(_name_of(hover))
	else:
		lines.append("Picks Next" if next.has(key) else "Waiting")
	_dress_card(card, seat, d.display_name if d != null else who + (" (You)" if you and not banning else ""), lines)
	var spells := PackedStringArray()
	for id in pick.get("spells", []):
		var spell := Spells.by_id(id)
		spells.append(spell.display_name if spell != null else str(id))
	if not spells.is_empty():
		card.tooltip_text += "\nSpells: " + ", ".join(spells)


## Under each team's cards: its name, and its pick reserve or its Jammer.
func _draw_captions() -> void:
	var st := net.draft_state
	var drafting := _drafting()
	var reserves: bool = drafting and st.get("tournament", false) and not st.get("spire", false) and _has_reserve and st.get("phase", "") in [Draft.PHASE_BAN, Draft.PHASE_PICK]
	for t in net.lobby.get("seats", []).size():
		var extra := ""
		if _jammer_on():
			extra = _jammer_line(t)
		elif reserves and t < _reserve_left.size():
			var secs := ceili(float(_reserve_left[t]))
			extra = "Reserve %d:%02d" % [secs / 60, secs % 60]
		_stage.teams[t].set_caption(_team_title(t), extra)


func _draw_bans(shown: bool) -> void:
	var rows := []
	var bans: Array = net.draft_state.get("bans", []) if shown else []
	var mine := clampi(int(net.lobby.get("team", 0)), 0, maxi(0, bans.size() - 1))
	var order := [mine]
	for t in bans.size():
		if t != mine:
			order.append(t)
	for t: int in order if not bans.is_empty() else []:
		rows.append({"team": t, "bans": bans[t].map(func(b: String): return "?" if b == "?" else _by_path.get(b))})
	_stage.bans.show_bans(rows)


func _draw_grid() -> void:
	for tile in _voyagers.tiles:
		var path := tile.voyager.resource_path
		var gone := _gone(path)
		var need_key := gone == "" and _needs_key(path)
		tile.on = path == _selected
		tile.gone = gone
		tile.note = "Locked" if need_key else "New" if NewContent.is_new_voyager(tile.voyager) else ""
		match gone:
			"Too New":
				tile.why = "New Voyagers join Ranked a week after their release"
			"Played":
				tile.why = "Played earlier in this series"
			_:
				tile.why = "Open it with a Voyager Key. You can still ban it." if need_key else ""


## Our spells and Reactor page as the server has them, suggested for Voyager
## `d`, and the relics its class gets.
func _draw_loadout(d: ChampionData) -> void:
	var seat := _my_draft_seat()
	if seat.is_empty():
		return
	var ids: Array = seat.get("spells", [])
	if d != null and seat.pick == "" and net.draft_state.get("spire", false):
		ids = _spells_sent if not _spells_sent.is_empty() else Spells.default_ids(d.champion_class)
	_spell_picker.set_class(d.champion_class if d != null else "")
	_spell_picker.show_ids(ids)
	var relics := d != null and _lobby_map() == MatchSetup.MAP_PRIME and _lobby_size() == 5
	_loadout.show_groups(true, true, relics)
	_locked_panel.show_relics(relics)
	if relics:
		_loadout.show_relics(Relics.default_loadout(d.champion_class).map(func(r): return r.id))
	_draw_reactor(seat, d)


## The Reactor tile shows our seat's page as the server has it. When our
## Voyager changes, send the page we last used on it (Recommended needs no
## message: the server's default).
func _draw_reactor(seat: Dictionary, d: ChampionData) -> void:
	var path: String = seat.pick if seat.pick != "" else (seat.hover if seat.hover != "" else _selected)
	var spire: bool = net.draft_state.get("spire", false) and seat.pick == ""
	var page = seat.get("reactor_page", {})
	var owner: ChampionData = _by_path.get(path)
	if owner != null and path != _reactor_sent_for and not spire:
		_reactor_sent_for = path
		net.send_reactor_page(_remembered_page(owner))
	if spire and d != null:
		page = _remembered_page(d)
	if not (page is Dictionary) or page.is_empty():
		page = ReactorPage.recommended(d.champion_class if d != null else "")
	_loadout.show_reactor(page)


## The page we last used on Voyager `d`, or {} for Recommended.
func _remembered_page(d: ChampionData) -> Dictionary:
	var pages := PlayerProfile.reactor_pages()
	var s := PlayerProfile.reactor_page_for(ReactorPanel.voyager_id(d))
	if s >= 0 and s < pages.size() and ReactorPage.problem(pages[s].get("page", {}), d) == "":
		return ReactorPage.normalized(pages[s].page)
	return {}


func _open_reactor() -> void:
	if _reactor_panel != null or _my_draft_seat().is_empty():
		return
	var panel := ReactorPanel.new()
	panel.name = "ReactorPanel"
	panel.voyager = _by_path.get(_shown_path())
	panel.changed.connect(func(page: Dictionary, slot: int) -> void: net.send_reactor_page({} if slot < 0 else page))
	panel.done.connect(func(_p: Dictionary, _s: int) -> void:
		_reactor_panel = null
		_refresh())
	_reactor_panel = panel
	add_child(panel)
	VoyagerSelectStage.cover(panel, get_viewport().get_visible_rect().size)


## The bonds our team's picks make, in gold.
func _bonds() -> String:
	var team: int = net.lobby.get("team", -1)
	var teams: Array = net.draft_state.get("teams", [])
	if net.spectating or team < 0 or team >= teams.size():
		return ""
	var sides := [[], []]
	for t in teams.size():
		for seat in teams[t]:
			var d: ChampionData = _by_path.get(seat.get("pick", ""))
			if d != null:
				sides[int(t != team)].append(d)
	var names := Synergies.bonds_for(sides[0], sides[1]).map(func(b): return b.display_name)
	return "[center][color=#%s]Bonded: %s[/color][/center]" % [DarkRelay.GOLD.to_html(false), ", ".join(names)] if not names.is_empty() else ""


## The free text in the bottom bar: a server notice first, then what to do.
func _draw_status() -> void:
	if net == null:
		return
	var words := ""
	match _phase():
		DedicatedServer.PHASE_LOBBY:
			words = _notice_text if _notice_text != "" else _lobby_hint()
		DedicatedServer.PHASE_DRAFT:
			var st := net.draft_state
			var act = _my_action()
			if _notice_left > 0.0:
				words = _notice_text
			elif st.get("pick_paused", false) and not st.get("active", []).is_empty():
				var pending: Array = st.active[0]
				words = "Draft paused: %s has nothing hovered" % st.teams[pending[0]][pending[1]].name
			elif act != null and _selected == "" and not st.get("spire", false):
				words = "Click a Voyager, then press %s." % ("Ban" if act[2] >= 0 else "Lock In")
			elif act == null and st.get("phase", "") == Draft.PHASE_BAN and int(st.get("banning_team", -1)) < 0:
				words = "Every team bans at the same time. Bans show when the turn ends."
			elif _jammer_on() and not net.spectating and not _jammer_captain() and not _jammer_placed:
				words = "Click a spot to ping it for your captain."
			elif _needs_key(_selected) and act == null:
				words = "%s is locked. Your team can't see that you want it." % _name_of(_selected)
			elif _selected != "" and act == null and _my_draft_seat().get("pick", "") == "" and not net.spectating:
				words = "Your team sees that you want %s." % _name_of(_selected)
			var bonds := _bonds()
			if bonds != "" and _notice_left <= 0.0 and act == null:
				_status.text = bonds
				_status.tooltip_text = _status.get_parsed_text()
				return
		DedicatedServer.PHASE_SELECTION:
			words = "First Selection: the draft starts when both teams have chosen."
		DedicatedServer.PHASE_RESULTS:
			words = "The last match is ending. The lobby opens in a few seconds."
	_status.text = words.replace("[", "[lb]")
	_status.tooltip_text = ""
	_final_words.text = _notice_text if _notice_left > 0.0 else "You can change your skin, spells and Reactor until the clock runs out."


func _lobby_hint() -> String:
	var l := net.lobby
	if not _loaded().is_empty():
		return "Click the Voyager you want to play. Bots play the rest." if not net.spectating \
			else "You're spectating. Click a free Voyager to play it." if not l.get("can_watch_bots", false) \
			else "Press Watch Bots when everyone is here to watch."
	if MainMenu.draft_code != "":
		return "The captain draft isn't loaded here any more. Back To The Draft takes you to your series."
	if _from_queue():
		return ""
	if net.spectating:
		return "You're spectating. The match opens when the players start."
	return "Every seat must be filled for a tournament match." if l.get("comp", {}).get("draft") == "tournament" \
		else "Press Ready when you're set. Bots fill every empty seat."


## The clock and whose turn it is, kept current between messages.
func _draw_turn() -> void:
	if net == null:
		return
	var st := net.draft_state
	match _phase():
		DedicatedServer.PHASE_LOBBY:
			var cd: float = net.lobby.get("countdown", -1.0)
			_stage.show_time(cd, cd >= 0.0)
			_stage.show_turn(("Draft Starting" if _loaded().is_empty() else "Match Starting") if cd >= 0.0 else "Captain Draft" if not _loaded().is_empty() else "Waiting For Players")
		DedicatedServer.PHASE_DRAFT:
			var phase: String = st.get("phase", "")
			if phase in [Draft.PHASE_BAN, Draft.PHASE_PICK]:
				var rt := _reserve_team()
				var left := float(_reserve_left[rt]) if rt >= 0 else _time_left
				_stage.show_time(left, left > 0.0)
				var said := _turn_words(st)
				_stage.show_turn(said[0] + ("  ·  On Reserve" if rt >= 0 else ""), said[1])
			elif _jammer_on() and not _jammer_placed:
				_stage.show_time(_jammer_left, true)
				_stage.show_turn("Place Your Jammer" if _jammer_captain() else "Jammer Placement" if net.spectating else "Captain Is Placing The Jammer")
			else:
				_stage.show_time(_time_left, true, false)
				_stage.show_turn("Match Starting")
				_final_bar.part = _time_left / _final_time
		DedicatedServer.PHASE_MATCH:
			_stage.show_time(0.0, false)
			_stage.show_turn("Loading %s" % MatchSetup.map_name(_lobby_size(), _lobby_map()))
		_:
			_stage.show_time(0.0, false)
			_stage.show_turn("First Selection" if _phase() == DedicatedServer.PHASE_SELECTION else "")


## [words, color] for whose ban or pick it is.
func _turn_words(st: Dictionary) -> Array:
	if st.get("pick_paused", false):
		return ["Draft Paused", DarkRelay.GOLD]
	var mine: int = net.lobby.get("team", -1)
	var act = _my_action()
	if st.get("spire", false):
		return ["Choose From The Team Pool" if st.get("shared", false) else "Choose From Your Three", YOUR_TURN]
	var ban: bool = st.phase == Draft.PHASE_BAN
	if act != null:
		return ["Your Turn To Ban" if ban else "Your Turn To Pick", YOUR_BAN if ban else YOUR_TURN]
	var team: int = st.get("banning_team" if ban else "picking_team", -1)
	if ban and team < 0:
		if not _banning_teams(st).has(mine):
			return ["All Teams Ban At Once", YOUR_TURN]
		team = mine
	if team < 0:
		return ["", YOUR_TURN]
	var doing := "Banning" if ban else "Picking"
	return ["%s Is %s" % ["Your Team" if team == mine else _team_title(team), doing], VoyagerSelectLayout.team_color(team).lerp(Color.WHITE, 0.38)]
