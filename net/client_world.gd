class_name ClientWorld
extends "res://core/main.gd"
## The online match scene (net/client.tscn). It draws what the server sends and
## nothing more: the same lane, lighting and fog as an offline match, plus a
## puppet unit (Unit.puppet = true) for every unit the server says this team
## can see. Snapshots set each puppet's position, health and status; puppets
## never run the simulation. The player's champion is a NetChampion, so the
## usual PlayerController, HUD and shop work unchanged and their orders go to
## the server.
##
## Enemy champions stay as hidden puppets while out of sight, so the
## scoreboard and top bar always list everyone (from the roster message).
## Shots and zones arrive as effect messages and are drawn with the offline
## classes in visual-only mode. Deaths of champions and structures are replayed
## through Game.unit_died for the kill feed (Game pays no rewards for puppets).
##
## A spectator (the server welcomed us with no Voyager, net.watch_ready)
## gets the same scene with every unit and no NetChampion: a free or
## following camera and ui/spectator_hud.gd instead of the player HUD. Its fog
## of war is off, or shows one team's vision worked out here by core/vision.gd
## (V in the spectator HUD), since the server sends spectators everything.
##
## Esc asks before leaving. When the server starts the next match it welcomes
## us again and this scene reloads.

const MENU_SCENE := "res://menu.tscn"
const LOBBY_SCENE := "res://net/lobby.tscn"
## Puppets further than this from where the server says they are jump there
## (recall, blink, respawn) instead of sliding.
const SNAP_DISTANCE := 6.0
## How quickly puppets catch up with the newest snapshot (1/s), used only
## until a unit has snapshots to interpolate between.
const SMOOTHING := 18.0
## Other units are drawn at least this many seconds behind the newest
## snapshot and interpolated between snapshots, so uneven packet arrival
## doesn't show as stutter. A few ticks at 60/s; one and a half at 30/s.
const INTERP_DELAY := 0.06
## The same floor for spectators: nothing they do waits on it, so they get a
## deeper cushion and units keep gliding through ordinary Wi-Fi hiccups.
const SPECTATOR_INTERP_DELAY := 0.12
## The draw delay grows past the floor to cover snapshots that arrive late
## (the worst lateness seen lately, plus a tick), up to this many seconds:
## less for players, who aim at what they see.
const MAX_INTERP_DELAY := 0.15
const SPECTATOR_MAX_INTERP_DELAY := 0.25
## How quickly that remembered worst lateness fades (per second), so the
## delay shrinks back once the connection steadies.
const LATE_DECAY := 0.1
## How quickly a unit eases onto its interpolated position (1/s).
const SOFTEN := 30.0
## Corrections to our predicted champion smaller than this are ignored:
## they are measurement noise, and chasing them every snapshot reads as
## jitter (and the camera follows our champion, so the whole screen shook).
const CORRECTION_DEADBAND := 0.15
## How quickly our own champion eases out a difference between where we
## predicted it and where the server has it (1/s).
const CORRECTION := 12.0
## The same while we dash or are far off (1/s).
const CORRECTION_FAST := 28.0
## A snapshot matches the path we drew up to this many seconds before and
## after the moment it should show (path_offset).
const MATCH_EARLIER := 0.07
const MATCH_LATER := 0.05
## Seconds of our champion's drawn positions kept to compare with snapshots.
const HISTORY_TIME := 1.0

var net: DedicatedServer = null
var player: NetChampion = null
## net id -> puppet unit
var _units := {}
var _airlock_zones := {}
## Server strike id ("sid") -> its DelayedStrike visual, so a resent strike
## (Overwatch shortened it) moves the existing warning instead of adding one.
var _strikes := {}
## One channel at a time per caster. A team may see the far end first.
var _beams := {} # Effect ID, or caster ID for old recordings.
var _beam_by_caster := {}
var _standing_fx := {}
## Sight caps on our team's units (net id -> meters), from the private state.
var _sight_caps := {}
## net id -> Vector3 position from the newest snapshot
var _targets := {}
var _hud: Hud = null
var _calldown_warnings_seen := {}
## The spectator's HUD, when we watch instead of play.
var _spec_hud: SpectatorHud = null
## Spectators and replays: every Voyager's cooldowns by net id, and the neutral
## objectives (net/watch_feed.gd). Empty in recordings made before they were sent.
var watch_cooldowns := {}
var watch_objectives: Array = []
## The numbers for the broadcast's stats graphics (WatchFeed.stats).
var watch_stats := {}
## When the server first reported no attack target while we still had one
## (Time.get_ticks_usec), or 0 when we aren't waiting to drop it.
var _attack_cleared_at := 0
## How long the server must keep reporting no target before we drop ours,
## so a click has time to reach the server first.
const ATTACK_CLEAR_WAIT := 0.4
## Our champion's drawn positions: [usec, Vector3], oldest first.
var _history: Array = []
## Server position minus where we were drawn when the server was there,
## still to be eased out.
var _correction := Vector3.ZERO
## 5v5 props drawn from the server's props message.
var _ruins: Array = []
var _drop: SalvageDrop = null
## Relay cells the server says are on the map (_on_props), drawn only.
## Our team's field samples (visual copies), see _on_samples.
var _samples: Array = []
## net id -> [[server tick, Vector3], ...], oldest first, for interpolation.
var _samples_by_id := {}
## Our estimate of the newest server tick, advanced every frame at _rate.
var _clock := -1.0
## Server ticks per second, measured from the snapshots (60 or 30).
var _rate := 60.0
var _rate_from_tick := -1
var _synced_tick := -1
var _rate_from_usec := 0
## The worst recent lateness of a new snapshot behind _clock, in ticks
## (fading at LATE_DECAY), and the draw delay it sets, in ticks.
var _late_peak := 0.0
var _interp_ticks := -1.0
## Replays and Top Plays: server ticks per recorded second. The wall clock
## can't measure it, because playback speeds up, slows down and jumps. 0: a
## live match, so measure it.
var fixed_rate := 0.0
## What was in the world when the match opened (rewind_to keeps it).
var _stage := {}
## Plays the Top Plays behind the results, once they've been opened.
var _clips: ClipPlayer = null
## The FPS and ping line (ui/perf_counter.gd).
var _perf_counter: PerfCounter = null


func _ready() -> void:
	FirstMatches.leave()
	Game.reset()
	add_to_group(AudioSettings.LEAVE_GROUP)
	_boot.call_deferred()


var _build_screen: MatchLoading


func _boot() -> void:
	# A world replaced or freed before this deferred call (a quick leave or a
	# superseded load under load) has no tree to boot into.
	if not is_inside_tree():
		return
	net = DedicatedServer.instance(get_tree())
	var watching := net.watch_ready and net.my_champ_id == 0
	if not net.is_client() or (net.my_champ_id == 0 and not watching):
		# The server went back to the lobby while this scene was opening
		# (a reload or a match exit in progress): follow it there.
		if net.is_client() and net.lobby.get("phase", "") == DedicatedServer.PHASE_LOBBY:
			get_tree().change_scene_to_file.call_deferred(LOBBY_SCENE)
			return
		_back_to_menu("Not Connected To A Server.")
		return
	Game.world = self
	Game.spectating = watching
	var loading := _show_loading(MatchSetup.map_name(int(net.lobby.get("team_size", SETUP.team_size)), str(net.lobby.get("map", ""))))
	_build_screen = loading
	loading.bind_online(net)
	net.welcomed.connect(_on_welcomed)
	net.disconnected.connect(_on_disconnected)
	net.ranked_over.connect(_on_ranked_over)
	net.lobby_received.connect(_on_lobby)
	if not await loading.step(5, "Preparing Environment"):
		return
	LeavePrompt.preload_menu()
	FxDirector.attach(self, true)
	var combat_text := CombatText.attach(self, true)
	_build_environment()
	if not await loading.step(25, "Building Map"):
		return
	_build_map(int(net.lobby.get("team_size", SETUP.team_size)), false, str(net.lobby.get("map", "")))
	# The server owns towers, cores and gates (they arrive as puppets like any
	# unit) and spawns the jungle; our camps only draw their rings.
	for n in get_children():
		if n is Unit:
			n.free()
		elif n is JungleCamp:
			n.data = null
	# A spectator is sent every unit, so team vision is worked out here with
	# the offline rules; a player's comes from what the server sends.
	var vision = Vision.new() if watching else ClientVision.new()
	add_child(vision)
	Game.vision = vision
	add_child(FogOverlay.new())
	add_child(LastSeen.new())

	var rows := []
	if loading.cards:
		for team in loading.cards.seats:
			rows.append(team.map(func(card): return card.data))
	elif net.replaying:
		rows = ReplayPlayer.lineups(get_tree())
	if not await loading.step(62, "Preparing Teams"):
		return
	if not await loading.warm(rows):
		return
	if not net.is_client():
		_finish_loading(loading)
		_back_to_menu("Disconnected From The Server.")
		return
	# Record the map before draining buffered effects. A rejoining player
	# may already be paused when those copies enter the tree.
	for n in get_children():
		_stage[n.get_instance_id()] = true
	_sync_effect_pause()
	net.units_spawned.connect(_on_spawned)
	net.units_gone.connect(_on_gone)
	net.snapshot_received.connect(_on_snapshot)
	net.roster_received.connect(_apply_roster)
	var handlers := {&"effects": _on_effects, &"ping": _on_ping_received, &"died": _on_died, &"notice": _show_notice,
		&"chat": _on_chat}
	net.effects_received.connect(_on_effects)
	if combat_text != null:
		var show_combat_text := func(data: PackedInt32Array) -> void:
			combat_text.show_packed(data, func(id: int): return _units.get(id))
		net.combat_text_received.connect(show_combat_text)
		handlers[&"combat_text"] = show_combat_text
	net.unit_died.connect(_on_died)
	net.props_received.connect(_on_props)
	net.notice_received.connect(_show_notice)
	net.watch_received.connect(_on_watch)
	net.ping_received.connect(_on_ping_received)
	net.announce_received.connect(func(sender: String, text: String):
		var me = Game.player
		if me != null and is_instance_valid(me):
			Pings.ensure().show_announce(me.team, sender, text))
	net.stroke_received.connect(func(points: PackedVector2Array, sender: String):
		Pings.ensure().show_remote_stroke(points, sender))
	net.chat_received.connect(_on_chat)
	net.match_over.connect(_on_match_over)

	# Catch up on what arrived before this scene started. Our own champion
	# first, so Game.player is set before anything checks it.
	var spawns: Array = net.known_units.values()
	spawns.sort_custom(func(a, b) -> bool: return a.id == net.my_champ_id and b.id != net.my_champ_id)
	_on_spawned(spawns)
	_apply_roster(net.last_roster)
	if watching:
		_build_spectator_view()
		# Delayed spectators (never referees) see when play will appear; a
		# server notice sent with the welcome would arrive before this scene.
		if _spec_hud != null and net.display_spectator_delay > 0.0 and not bool(net.lobby.get("referee", false)) \
				and net.winner_team < 0:
			_spec_hud.notice("Spectator delay is on: the match appears in %d s." % ceili(net.display_spectator_delay), DarkRelay.UI_LINE)
	if not net.last_props.is_empty():
		_on_props(net.last_props)
	if not net.last_watch_state.is_empty():
		_on_watch(net.last_watch_state)
	net.catch_up_snapshot(_on_snapshot)
	for event in net.finish_world_load():
		if handlers.has(event[0]):
			handlers[event[0]].callv(event[1])
	if net.winner_team >= 0:
		_on_match_over(net.winner_team)
	var banner := PauseBanner.new()
	banner.net = net
	add_child(banner)
	if not watching and not net.replaying:
		var vote_box := SurrenderBanner.new()
		vote_box.net = net
		vote_box.scene = self
		add_child(vote_box)
	if not net.replaying:
		if not watching:
			net.send_loaded()
		if net.load_holding:
			if not await loading.step(100, "Waiting For Players"):
				return
			while net.load_holding and is_instance_valid(loading) and loading.live():
				await get_tree().process_frame
			if not is_instance_valid(loading) or not loading.live():
				return
	_finish_loading(loading)
	_build_screen = null
	_started = true


## No waves and no bots here: the server runs the match.
func _physics_process(_delta: float) -> void:
	pass


func _input(event: InputEvent) -> void:
	# R restarts an offline match; online the server starts the next one.
	# Not while typing (post-game chat): the R must reach the text box.
	if Game.game_over and Keybinds.pressed(event, "restart"):
		var focus := get_viewport().gui_get_focus_owner()
		if not (focus is LineEdit or focus is TextEdit):
			get_viewport().set_input_as_handled()


## Online there is no Voyager select mid-match (the server runs the draft).
func can_change_voyager() -> bool:
	return false


## Settings > Pause / Resume Match shows for players and referees in a live match; the
## server decides who may (tournament rules, net/competition.gd) and says why not.
func can_pause() -> bool:
	return net != null and not Game.game_over and not net.replaying \
		and (net.my_team >= 0 or bool(net.lobby.get("referee", false)))


## Settings > Pause / Resume Match and the pause_match key.
func toggle_pause() -> void:
	net.send_pause(not Game.paused)


func _unhandled_input(event: InputEvent) -> void:
	# Esc opens Settings (Leave Match is a button there); open panels, the
	# shop and targeting see Esc first and close or cancel instead.
	if event.is_action_pressed("main_menu") and _leave == null:
		get_viewport().set_input_as_handled()
		Audio.toggle_settings()
	elif Keybinds.pressed(event, "pause_match") and not Game.game_over and not net.replaying:
		get_viewport().set_input_as_handled()
		toggle_pause()
	elif Keybinds.pressed(event, "surrender") or Keybinds.pressed(event, "surrender_no"):
		get_viewport().set_input_as_handled()
		if Keybinds.pressed(event, "surrender"):
			surrender()
		else:
			_vote_surrender(false)


## Ctrl+F or Settings > Surrender: start a surrender vote for our team, or
## vote yes on the one running. The server checks the rules
## (data/surrender_rules.tres) and says why not.
func surrender() -> void:
	_vote_surrender(true)


func _vote_surrender(yes: bool) -> void:
	if Game.game_over or net.replaying or Game.spectating:
		return
	net.send_surrender(yes)


## Settings shows Surrender only for a player in a running match.
func can_surrender() -> bool:
	return not Game.game_over and not Game.spectating and net != null and not net.replaying \
		and not Game.is_eliminated(net.my_team)


## Settings > Leave Match: leave the server and go to the main menu. If the
## menu can't be loaded, stays connected and the leave box says why.
func leave_match() -> void:
	_back_to_menu("")


## Settings > Quit To Desktop: disconnect (stops a hosted server), then quit.
func quit_to_desktop() -> void:
	if net != null:
		net.leave()
	get_tree().quit()


## Settings > Leave Match's tooltip: what leaving does here.
func leave_note() -> String:
	if net.hosted_pid > 0:
		return "Back to the main menu. This stops the server you are hosting."
	if net.queue_mode() != "" and not Game.spectating and not Game.game_over:
		return "Back to the main menu. You can rejoin from there. Being gone more than 5 minutes %s." % (
			"costs points" if net.queue_mode() == RankedMatch.RANKED else "means a wait before your next match")
	return "Back to the main menu. You stop spectating." if Game.spectating \
		else "Back to the main menu. A bot takes over your Voyager."


## The leave box (Leave Match, Quit To Desktop, Stay).
func open_leave_prompt() -> void:
	if _leave != null:
		return
	_leave = LeavePrompt.new()
	var why := "This stops the server you are hosting." if net.hosted_pid > 0 \
		else "You stop spectating." if Game.spectating else "A bot takes over your Voyager."
	_leave.message = "Leave the online match?\n" + why
	if net.queue_mode() != "" and not Game.spectating and not Game.game_over:
		_leave.message = "Leave the %s match?\nYou can rejoin from the main menu. If you're gone more than 5 minutes in all,\nyou %swait before you can queue again." % [
			net.queue_mode(), "lose extra points and " if net.queue_mode() == RankedMatch.RANKED else ""]
	_leave.confirmed.connect(func() -> void:
		if not _back_to_menu(""):
			_leave.fail())
	_leave.quit_action = func() -> void:
		if net != null:
			net.leave()
	_leave.tree_exited.connect(func() -> void: _leave = null)
	add_child(_leave)


var _last_render_usec := 0


var _effects_paused := false
## Lists, not dictionaries keyed by node: once two freed keys shared an
## address, a loop over the dictionary never ends.
var _frozen_modes := []
var _frozen_sounds := []


func _freeze_effect(n: Node) -> void:
	if not n is Node3D or n is Unit or n is Camera3D or n is Jammer or n is TowerRuin or _stage.has(n.get_instance_id()):
		return
	if n.process_mode != Node.PROCESS_MODE_DISABLED:
		_frozen_modes.append([n, n.process_mode])
		n.process_mode = Node.PROCESS_MODE_DISABLED


func _sync_effect_pause() -> void:
	var freeze := Game.paused and net != null and not net.replaying and _clips == null and (net.tape == null or not net.tape.on_air)
	if not freeze:
		if _effects_paused:
			_resume_effects()
		return
	if not _effects_paused:
		_effects_paused = true
		Audio.pause_match_cues(true)
		child_entered_tree.connect(_freeze_effect)
		for n in get_children():
			_freeze_effect(n)
	# Positional one-shots start on the next physics tick, possibly after
	# the pause began. UI, music and ambient players are separate.
	for n in Audio.get_children():
		if n is AudioStreamPlayer3D and n.playing and not n.stream_paused:
			n.stream_paused = true
			_frozen_sounds.append(n)


func _resume_effects() -> void:
	_effects_paused = false
	Audio.pause_match_cues(false)
	child_entered_tree.disconnect(_freeze_effect)
	for pair in _frozen_modes:
		var n = pair[0]
		if is_instance_valid(n) and not n.is_queued_for_deletion():
			n.process_mode = pair[1]
	_frozen_modes.clear()
	for sound in _frozen_sounds:
		if is_instance_valid(sound):
			sound.stream_paused = false
	_frozen_sounds.clear()


func _process(delta: float) -> void:
	if _build_screen == null:
		_sync_effect_pause()
	var now := Time.get_ticks_usec()
	var render_delta := delta
	if _last_render_usec > 0 and net != null and not net.replaying:
		render_delta = (now - _last_render_usec) / 1000000.0 * Engine.time_scale
	_last_render_usec = now
	var k := 1.0 - exp(-SMOOTHING * render_delta)
	_move_player(delta)
	if _clock >= 0.0:
		_clock += render_delta * _rate
	var render_tick := _clock - _interp_delay_ticks(render_delta)
	var k_soft := 1.0 - exp(-SOFTEN * render_delta)
	for id in _targets:
		var u = _units.get(id)
		if u == null or not is_instance_valid(u) or u == player:
			continue
		if u is Champion:
			u.model_interpolation_delta = render_delta
		var t: Vector3 = _targets[id]
		var at = _sample_at(id, render_tick, u if u is Champion and u.alive else null)
		if at != null:
			# A light ease on top evens out the server's own uneven tick
			# lengths, which interpolation by tick number would copy.
			if Game.flat_dist(u.global_position, at) > SNAP_DISTANCE:
				u.global_position = at
				if u is Champion:
					u.reset_model_motion()
			else:
				_ease_to(u, at, k_soft)
		elif Game.flat_dist(u.global_position, t) > SNAP_DISTANCE:
			u.global_position = t
			if u is Champion:
				u.reset_model_motion()
		else:
			_ease_to(u, t, k)
		if Game.paused:
			continue
		if u is Champion and u.beam_channel_left > 0.0:
			if not u.alive or u.is_stunned() or u.is_silenced() or u.knocked or u.in_stasis():
				u.beam_channel_left = 0.0
			else:
				u.beam_channel_left = maxf(0.0, u.beam_channel_left - delta)
		if u is Ward or (u is ScanProbe and u.sight_radius > 0.0):
			# Puppets don't simulate: count their time bars down here (a probe
			# only once armed, which the server flags; it keeps its life until).
			u.life = maxf(0.0, u.life - delta)
		elif u is Champion and not u.alive:
			# Puppets don't simulate: count a dead Voyager's respawn down here
			# (the scoreboard and spectator HUD show it).
			if not Game.is_eliminated(u.team):
				u.respawn_left = maxf(0.0, u.respawn_left - delta)
				# An enemy respawning in our fog gets no snapshot to say so:
				# count it alive again (fog still hides it until it's seen).
				if u.respawn_left <= 0.0 and not Game.spectating and u.team != net.my_team \
						and not u.get_meta("net_seen", true):
					u.alive = true
					u.hp = u.max_hp
		elif u is Champion and u.recall_left > 0.0:
			# Puppets don't simulate: count recall down here between updates,
			# held above 0 until the snapshot clears the recalling flag.
			u.recall_left = maxf(0.0, u.recall_left - delta)


## Moves `u` the share `k` of the way to `to`. One that stands there already is
## left alone: setting its place again makes the engine refresh its whole model.
static func _ease_to(u: Node3D, to: Vector3, k: float) -> void:
	var here := u.global_position
	var next := here.lerp(to, k)
	if next != here:
		u.global_position = next


## Our own champion: walks ahead on a predicted move order, then eases
## toward the server's position as measured by _reconcile.
func _move_player(delta: float) -> void:
	var me := player
	if me == null or not is_instance_valid(me) or not _targets.has(net.my_champ_id):
		return
	var server: Vector3 = _targets[net.my_champ_id]
	if not me.alive or Game.flat_dist(me.global_position, server) > SNAP_DISTANCE:
		me.global_position = server
		me.reset_model_motion()
		_history.clear()
		_correction = Vector3.ZERO
		if not me.alive:
			me.predict_target = null
		return
	if me.can_predict_move():
		me.predict_step(delta)
	elif me.can_predict_chase():
		me.predict_chase_step(delta)
	if not Game.paused and not Game.game_over and me.move_speed > 0.0:
		me._collide_with_units(delta)
	# A dash or knockback is the server's alone: catch up with it quickly so
	# it doesn't look sluggish on our screen.
	var rate := CORRECTION_FAST if me.dashing or me.knocked or _correction.length() > 1.5 else CORRECTION
	var c := _correction * (1.0 - exp(-rate * delta))
	_correction -= c
	me.global_position += c
	me.exclude_model_displacement(c)
	for h in _history:
		h[1] += c
	var now := Time.get_ticks_usec()
	_history.append([now, me.global_position])
	while _history.size() > 2 and now - _history[0][0] > HISTORY_TIME * 1000000.0:
		_history.pop_front()
	if me.recall_left > 0.0 and not Game.paused:
		me.recall_left = maxf(0.0, me.recall_left - delta)


## A snapshot put our champion at `server`. The server was there about a
## round trip after we gave the orders we had drawn then, so compare with the
## path we drew around that time; the difference is eased out over the next
## frames (_move_player), which keeps prediction honest without jerks.
func _reconcile(server: Vector3) -> void:
	var lag := (net.steady_round_trip_ms() + 500.0 / float(Engine.physics_ticks_per_second)) * 1000.0
	if player.has_method("order_delay"):
		lag += player.order_delay() * 1000000.0  # a move held after a swing
	var off := path_offset(_history, server, Time.get_ticks_usec() - int(lag), player.global_position)
	_correction = off if off.length() > CORRECTION_DEADBAND else Vector3.ZERO


## How far `server` is from the path in `history` ([usec, Vector3], oldest
## first) as drawn around `at`: MATCH_EARLIER before it to MATCH_LATER after
## it. A place we were a few hundredths of a second sooner or later is only
## timing (the round trip is an estimate, and a speed buff starts and ends on
## our screen a round trip after the server's), and pulling us along our own
## path for it reads as sliding. `now` stands in for an empty history.
static func path_offset(history: Array, server: Vector3, at: int, now: Vector3) -> Vector3:
	var to := Vector2(server.x, server.z)
	var best := Vector2(now.x, now.z)
	var best_d := INF
	var from := at - int(MATCH_EARLIER * 1000000.0)
	var until := at + int(MATCH_LATER * 1000000.0)
	for i in range(history.size() - 1, -1, -1):
		var older: Array = history[i]
		if older[0] > until and i > 0 and history[i - 1][0] >= until:
			continue
		# The stretch from this point to the next newer one, or the point alone.
		var a := Vector2(older[1].x, older[1].z)
		var b := a
		if i + 1 < history.size() and history[i + 1][0] <= until:
			b = Vector2(history[i + 1][1].x, history[i + 1][1].z)
		var p := Geometry2D.get_closest_point_to_segment(to, a, b)
		var d := p.distance_squared_to(to)
		if d < best_d:
			best_d = d
			best = p
		if older[0] <= from:
			break
	return Vector3(to.x - best.x, 0.0, to.y - best.y)


# ------------------------------------------------------------------ units

func _on_spawned(spawns: Array) -> void:
	for d in spawns:
		var id: int = d.id
		var u = _units.get(id)
		if u != null and is_instance_valid(u):
			# A champion coming back into sight.
			u.set_meta("net_seen", true)
			_targets[id] = Vector3(d.x, 0.0, d.z)
			u.global_position = _targets[id]
			_samples_by_id.erase(id)
			if u is Champion:
				u.reset_model_motion()
				_bind_beam(id, u)
			_apply_recall(u, d)
			continue
		u = _make_unit(d)
		if u != null:
			u.set_meta("net_seen", true)
			if u is Champion:
				_bind_beam(id, u)
			_apply_recall(u, d)


func _bind_beam(id: int, caster) -> void:
	var beam = _beam_by_caster.get(id)
	if not is_instance_valid(beam) or beam.ended:
		return
	if not (caster is Champion) or not caster.get_meta("net_seen", true):
		beam.caster = null
		return
	beam.caster = caster
	if caster != player:
		caster.beam_channel_left = maxf(0.0, beam.delay + beam.duration - beam._time)


## A champion's recall time from its spawn message (it may come into sight
## mid-recall). Our own champion's comes from the private state instead.
func _apply_recall(u, d: Dictionary) -> void:
	if u is Champion and u != player and d.has("rl"):
		u.recall_left = d.rl
	# Replays know how long it has been going on.
	if u is Champion and d.has("recalling"):
		u.recall_left = maxf(0.1, u.recall_duration() - float(d.recalling))


func _make_unit(d: Dictionary):
	var u = null
	var team: int = d.team
	match d.kind:
		"champion":
			var spawn: Vector2 = d.get("spawn", Vector2(d.x, d.z))
			var c = _make_champion(d.id, team, d.get("data", ""), spawn, Vector3(d.x, 0.0, d.z), str(d.get("skin", "")))
			if c != null:
				c.player_name = str(d.get("ign", ""))
			return c
		"decoy":
			u = Decoy.new()
			u.bond_badges = int(d.get("badges", 0))
			u.set_meta("skin", str(d.get("skin", "")))
			u.setup_puppet(team, DedicatedServer.load_champion(str(d.get("data", ""))), d.get("max_hp", 600.0),
				int(d.get("lv", 1)), str(d.get("label", "")), float(d.get("mana_share", -1.0)))
			u.unit_name = d.name
			return _add_puppet(u, d.id, Vector3(d.x, 0.0, d.z))
		"twin":
			u = GeminiTwin.new()
			u.team = team
			u.radius = 0.4
			u.move_speed = 0.0
			u.max_hp = d.max_hp
			u.hp = u.max_hp
			u.sight_radius = d.sight
			u.pilot = _units.get(d.owner)
		"pet":
			var owner_data := DedicatedServer.load_champion(str(d.get("data", "")))
			if owner_data == null or owner_data.pet == null:
				return null
			u = Pet.new()
			u.setup_puppet(team, owner_data.pet, int(d.get("owner", -1)))
		"siege_walker":
			u = SiegeWalker.new()
			u.spec = preload("res://data/team_buffs/siege_walker.tres")
			u.configure("cannon", team)
			u.max_hp = d.max_hp
			u.hp = u.max_hp
			u.set_meta("siege_walker", true)
		"supply_pod":
			u = SupplyPod.new()
			u.setup_pod(team, preload("res://data/team_buffs/supply_pod.tres"))
			u.life = float(d.get("life", u.life))
		"allied_hauler":
			u = AlliedHauler.new()
			u.configure_ship(team, d.max_hp)
		"minion":
			u = Minion.new()
			u.configure(d.minion, team)
			u.look = int(d.get("look", 0))
			u.set_meta("druid_owner_id", int(d.get("druid_owner", 0)))
		"truss":
			u = TrussBuild.new()
			var life := float(d.get("life", -1.0))
			u.configure(team, str(d.get("role", "turret")), d.max_hp, life if life >= 0.0 else INF)
			u.sight_radius = float(d.get("sight", u.sight_radius))
			if float(d.get("fr", 0.0)) > 0.0:
				u.ability = AbilityData.new()
				u.ability.field_radius = float(d.fr)
		"mine":
			var ma := AbilityData.new()
			ma.mine_life = float(d.get("max_life", 60.0))
			ma.trigger_radius = float(d.get("tr", 1.2))
			ma.arm_time = 0.0
			u = TripwireMine.new()
			u.setup(team, null, ma, true)
			u.life = float(d.get("life", ma.mine_life))
		"shelter":
			u = ShelterDome.new()
			u.configure(team, d.radius, d.max_hp, d.life)
		"tower":
			u = Tower.new()
			u.configure(team, int(d.get("tier", 0)))
			u.is_recaptured = bool(d.get("recaptured", false))
		"fountain_turret":
			u = FountainTurret.new()
			u.configure(team)
		"core":
			u = CoreStructure.new()
			u.configure(team)
		"drone":
			u = SalvageDrone.new()
			u.configure_drone(TEAM_RULES)
			u.is_last = bool(d.get("last", false))
		"monster":
			u = JungleCamp.puppet(get_tree(), str(d.get("model", "minor_a")), bool(d.get("lead", false)))
			u.team = Game.TEAM_NEUTRAL
			u.is_monster = true
			u.radius = d.radius
			u.max_hp = d.max_hp
			u.hp = u.max_hp
			u.bar_width = 1.0 + u.radius
			u.bar_height_offset = u.radius * 2.4 + 0.6
		"gate":
			u = LaneGate.new()
			u.configure(team, d.max_hp, 0.0)
			u.rotation.y = float(d.get("rot", 0.0))
		"probe":
			u = ScanProbe.new()
			u.configure(team, d.scan, 0.0, d.max_life)
			u.life = d.life
			u.sight_radius = 0.0
		"kit_prop":
			var made := VoyagerKit.script_of(str(d.get("kit", "")))
			u = made.call("make_prop", str(d.get("prop", ""))) if made != null else KitProp.new()
			u.kit_id = str(d.get("kit", ""))
			u.kind = str(d.get("prop", ""))
			u.info = d.get("info", {})
			u.configure_prop(team, null, d.max_life, int(d.max_hp))
			u.life = d.life
			u.sight_radius = d.sight
		"mooring":
			u = MooringBuoy.new()
			u.configure_mooring(team, null, d.max_life, d.sight, d.max_hp)
			u.life = d.life
		"beacon":
			u = SignalBeacon.new()
			u.configure(team, TEAM_RULES)
			u.life = d.get("life", u.life)
			u.sight_radius = d.get("sight", u.sight_radius)
			u.max_hp = d.get("max_hp", u.max_hp)
			u.hp = u.max_hp
		"null_buoy":
			var nb_item := ItemData.new()
			nb_item.effect_params = {"sight_radius": d.sight, "hits_to_kill": d.max_hp}
			u = NullBuoy.new()
			u.configure(team, null, nb_item)
		"afterimage":
			var ai_data := DedicatedServer.load_champion(str(d.get("data", "")))
			if ai_data == null:
				return null
			u = Afterimage.new()
			u.setup_puppet(team, ai_data, str(d.name), float(d.get("life", 1.5)),
				int(d.get("lv", 1)), str(d.get("label", "")), float(d.get("mana_share", -1.0)))
			u.set_meta("skin", str(d.get("skin", "")))
		"ward":
			var item := ItemData.new()
			item.effect_params = {"duration": d.max_life, "sight_radius": d.sight}
			u = Ward.new()
			u.configure(team, null, item)
			u.life = d.life
			u.set_meta("skin", str(d.get("skin", "")))
		_:
			# A kind this client doesn't know yet: a plain capsule with a bar.
			u = Unit.new()
			u.radius = d.get("radius", 0.5)
			u.max_hp = d.get("max_hp", 100.0)
			u.hp = u.max_hp
			u.team = team
	u.unit_name = d.name
	return _add_puppet(u, d.id, Vector3(d.x, 0.0, d.z))


func _make_champion(id: int, team: int, path: String, spawn: Vector2, pos: Vector3, skin := ""):
	var data := DedicatedServer.load_champion(path)
	if data == null:
		push_warning("ClientWorld: unknown Voyager %s" % path)
		return null
	var mine := id == net.my_champ_id and _clips == null
	var c: Champion = NetChampion.new() if mine else Champion.new()
	# Before the model is built, so it is built in this look.
	c.set_meta("skin", skin)
	c.apply_data(data, team)
	c.spawn_point = Vector3(spawn.x, 0.0, spawn.y)
	if mine:
		player = c
		player.net = net
		player.is_player = true
		Game.player = player
	_add_puppet(c, id, pos)
	if mine:
		_build_player_view()
	return c


func _add_puppet(u, id: int, pos: Vector3):
	u.puppet = true
	u.set_meta("net_id", id)
	u.set_meta("net_seen", false)
	add_child(u)
	u.global_position = pos
	if Game.is_walk_structure(u):
		Game.invalidate_walk_obstacles()
	_units[id] = u
	_targets[id] = pos
	return u


func _build_player_view() -> void:
	var cam := CameraRig.new()
	cam.follow = player
	add_child(cam)
	Game.camera = cam

	var controller := PlayerController.new()
	controller.champ = player
	controller.cam = cam
	add_child(controller)

	_hud = Hud.new()
	_hud.champ = player
	_hud.online = true
	add_child(_hud)
	controller.hud = _hud
	_hud.minimap_move.connect(controller.minimap_move)
	_hud.team_buff_pressed.connect(controller.start_team_buff)
	_add_perf_counter()


## The FPS and ping line in the bottom-left corner, so a laggy connection is
## visible instead of just felt.
func _add_perf_counter() -> void:
	_perf_counter = PerfCounter.new()
	_perf_counter.net = net
	add_child(_perf_counter)


## Spectator: free camera over the middle of the map, and the spectator HUD.
func _build_spectator_view() -> void:
	var cam := CameraRig.new()
	cam.locked = false
	cam.key_pan = true
	cam.zoom = 1.25
	add_child(cam)
	Game.camera = cam
	_spec_hud = SpectatorHud.new()
	_spec_hud.cam = cam
	add_child(_spec_hud)


## Spectator: the match clock, knocked out teams and pool gold from the server.
func _on_watch(state: Dictionary) -> void:
	_sight_caps = state.get("caps", {})
	if Game.vision is Vision and state.get("sweep", []).size() == 3:
		Game.vision.reveal_all_until = state.sweep
		Game.vision.reveal_wards_until = state.ward_sweep
	for id in _units:
		var u = _units[id]
		if not is_instance_valid(u):
			continue
		# Older recordings have only the countdown started by the death event.
		if u is Champion and state.has("respawns"):
			u.respawn_left = float(state.respawns.get(id, 0.0))
		if state.has("reveals"):
			var times: Array = state.reveals.get(id, [0.0, 0.0, 0.0])
			u.reveal_team_until = times
			u.revealed_until = times.max()
		if state.has("caps"):
			u.sight_cap_time = 1.0 if _sight_caps.has(id) else 0.0
			if _sight_caps.has(id):
				u.sight_cap = _sight_caps[id]
	_apply_broods(state.get("broods", {}))
	_apply_buffs(state.get("status_buffs", {}), state.get("status_reach", {}))
	_apply_marks(state.get("marks", {}))
	_apply_kits(state.get("kits", {}))
	if state.has("sharkbite"):
		_apply_sharkbite(state.sharkbite)
	if state.has("sapper"):
		_apply_sapper(state.sapper)
	if state.has("gemini"):
		_apply_gemini(state.gemini)
	if state.has("airlock"):
		for id in _units:
			if is_instance_valid(_units[id]) and _units[id].is_champion:
				AirlockKit.show_mark(_units[id], id in state.airlock)
	if state.has("airlock_doors"):
		_sync_airlock_zones(state.airlock_doors)
	if state.has("launchpad"):
		_apply_launchpad(state.launchpad)
	if state.has("flyby"):
		_apply_flyby(state.flyby)
	if state.has("coupler"):
		_apply_coupler(state.coupler)
	if state.has("orbit_windups"):
		_apply_orbit_windups(state.orbit_windups)
	if state.has("geyser"):
		_apply_geyser(state.geyser)
	if state.has("hawser"):
		_apply_hawser(state.hawser)
	if state.has("zerus_watch"):
		_apply_zerus(state.zerus_watch)
	_apply_jammers(state.get("jammers", []))
	_apply_reactor(state.get("reactor", {}))
	Game.match_time = state.get("match_time", Game.match_time)
	if state.has("cooldowns"):
		watch_cooldowns = WatchFeed.read_cooldowns(state.cooldowns, state.get("cooldowns_at", Game.match_time))
	if state.has("objectives"):
		watch_objectives = state.objectives
	if state.has("stats"):
		watch_stats = WatchFeed.merge_stats(watch_stats, state.stats)
	for id in state.get("torque_spins", {}):
		var torque = _units.get(id)
		if torque is Champion:
			var value = state.torque_spins[id]
			if value is Array:
				torque.spin = float(value[0])
				torque.spectator_spin_cap = float(value[1])
			else:
				# Earlier recordings stored the spin amount alone.
				torque.spin = float(value)
				torque.spectator_spin_cap = 0.0
	_apply_breach_surges(state.get("breach_surges", {}))
	_apply_reactor_effects(state.get("reactor_effects", {}))
	var out: Array = state.get("eliminated", [])
	if out.size() != Game.eliminated.size():
		Game.set_eliminated_from_server(out)
	if Game.pool != null:
		var pool: Array = state.get("pool_gold", [])
		var unlocked: Array = state.get("pool_unlocked", [])
		for t in mini(pool.size(), Game.pool.gold.size()):
			Game.pool.gold[t] = float(pool[t])
		for t in mini(unlocked.size(), Game.pool.items_unlocked.size()):
			Game.pool.items_unlocked[t] = bool(unlocked[t])
		var cells: Array = state.get("cells", [])
		for t in mini(cells.size(), Game.pool.cells.size()):
			Game.pool.set_cell_counts(t, cells[t])


## The capture objective's state from the server (CaptureReactor.state_dict):
## a player's private state or a spectator's / replay's watch state.
func _apply_jammers(rows: Array) -> void:
	for row in rows:
		var prop: Jammer = null
		for existing in Game.jammers:
			if existing.team == row.team:
				prop = existing
				break
		if prop == null:
			prop = TeamSystems.JAMMER_SCENE.instantiate()
			prop.team = row.team
			prop.position = row.pos
			add_child(prop)
		prop.apply_snapshot(row)


func _apply_reactor(rs: Dictionary) -> void:
	if rs.is_empty():
		return
	var reactor = Game.map_info.get("reactor")
	if reactor is CaptureReactor:
		reactor.visual_only = true
		reactor.apply_state(rs)


## The net ids of the Voyagers in _units, in the same order.
func _voyager_ids() -> Array[int]:
	var ids: Array[int] = []
	for c in Game.voyagers:
		var id: int = c.get_meta("net_id", 0)
		if _units.get(id) == c:
			ids.append(id)
	return ids


## The owner recalculates once after inventory and rank updates. Remote
## puppets keep authoritative snapshot health, just like roster updates.
func _apply_reactor_effects(rows: Dictionary) -> bool:
	var owner_changed := false
	for id in _voyager_ids():
		var c = _units[id]
		if player != null and c.team != player.team:
			continue
		var row: Dictionary = rows.get(id, {})
		var state := ReactorPage.state(c)
		var stats: Dictionary = row.get("stats", {})
		var changed: bool = state.get("stats", {}) != stats
		if changed:
			state.stats = stats.duplicate()
		var timed: Dictionary = row.get("timed", {})
		for key in ReactorPage.TIMED_KEYS:
			if not timed.has(key):
				if c.timed_stats.erase(key):
					changed = true
			elif c.timed_stats.get(key) != timed[key]:
				# Aura refreshes often move only the deadline.
				if c.timed_stats.get(key, {}).get("stats") != timed[key].stats:
					changed = true
				c.timed_stats[key] = timed[key].duplicate(true)
		if not changed:
			continue
		if c == player:
			owner_changed = true
		else:
			var health: float = c.hp
			var maximum: float = c.max_hp
			c.recalculate_stats()
			c.max_hp = maximum
			c.hp = health
			c.inventory_changed.emit(c)
	return owner_changed


func _apply_breach_surges(state: Dictionary) -> void:
	for id in _voyager_ids():
		var u = _units[id]
		var ends: PackedFloat64Array = state.get(id, PackedFloat64Array())
		if ends != u.breach_surge_ends:
			u.breach_surge_ends = ends.duplicate()
			var health: float = u.hp
			var maximum: float = u.max_hp
			u.recalculate_stats()
			if u != player:
				u.max_hp = maximum
				u.hp = health
			u.sync_breach_surge_look()


func _on_gone(ids: PackedInt32Array) -> void:
	for id in ids:
		var u = _units.get(id)
		if u == null or not is_instance_valid(u):
			_units.erase(id)
			_targets.erase(id)
			_samples_by_id.erase(id)
			continue
		if u.is_champion:
			# Out of sight: keep it (hidden) for the scoreboard.
			u.set_meta("net_seen", false)
			var trail := u.get_node_or_null("JumpTrail") as JumpTrail
			if trail != null:
				trail.forget()
			_bind_beam(id, null)
			_samples_by_id.erase(id)
		else:
			_units.erase(id)
			_targets.erase(id)
			_samples_by_id.erase(id)
			u.queue_free()


func _on_snapshot(tick: int, rows: Array, me: Dictionary) -> void:
	if player != null and is_instance_valid(player):
		_apply_private(me)
	if tick > 0:
		_sync_clock(tick)
	for r in rows:
		var u = _units.get(r[0])
		if u == null or not is_instance_valid(u):
			continue
		_targets[r[0]] = Vector3(r[1], 0.0, r[2])
		var flags: int = r[6]
		if u is SalvageDrone:
			# A pack only promotes its survivor once. A stale row cannot undo it.
			if flags & DedicatedServer.FLAG_UNIT_MODE:
				u.is_last = true
		elif u is Monster and u.model_id() == "prism_koi":
			u.koi_flee_until = INF if flags & DedicatedServer.FLAG_UNIT_MODE else -1.0
		elif u is Monster and flags & DedicatedServer.FLAG_UNIT_MODE and u.model_id() == "relay_beast":
			# An enraged Leviathan glows red, also for late joiners.
			var la := MonsterAnim.of(u)
			if la is LeviathanAnim:
				la.enrage()
		var flags2: int = r[10] if r.size() > 10 else 0
		if (flags & DedicatedServer.FLAG_ALIVE) != 0:
			var parity := (flags2 & StatusFx.TELEPORT_PARITY_BIT) != 0
			if parity != u.teleport_parity or not u.alive:
				u.global_position = _targets[r[0]]
				if u is Champion:
					u.reset_model_motion()
				_samples_by_id.erase(r[0])
				if u == player:
					player.clear_move_intent()
					_history.clear()
					_correction = Vector3.ZERO
			u.teleport_parity = parity
		# The appearance byte belongs to the jumping Voyager. Keep the origin
		# with its pose sample so the landing packet cannot change it early.
		var origin := 0
		if u is Champion and r.size() > 11 and FxCatalog.champion_id(u) == "summit":
			origin = int(r[11])
		if tick > 0 and u != player:
			_push_sample(r[0], tick, _targets[r[0]], flags, flags2, origin)
		if u == player and ((not u.knocked and flags2 & StatusFx.KNOCKED_BIT) \
				or (not u.dashing and flags & DedicatedServer.FLAG_DASHING) \
				or (not u.in_stasis() and flags & DedicatedServer.FLAG_STASIS)):
			player.clear_move_intent()
		var delayed_pose: bool = u is Champion and u != player and tick > 0 and flags & DedicatedServer.FLAG_ALIVE
		if not delayed_pose:
			_apply_motion_flags(u, flags, flags2, origin)
		if u == player:
			_reconcile(_targets[r[0]])
			if player.takes_server_facing():
				u.rotation.y = r[3]
		else:
			# A gate's walk circles turn with it (LaneGate.walk_circles).
			if Game.is_walk_structure(u) and not is_equal_approx(u.rotation.y, r[3]):
				Game.invalidate_walk_obstacles()
			u.rotation.y = r[3]
		u.max_hp = r[5]
		u.hp = r[4]
		u.shield = r[7]
		# Puppets never tick shield_time; keep it set while a shield is up so
		# HUD checks that gate on it (ChampionPanel's health bar) show it.
		u.shield_time = 1.0 if u.shield > 0.0 else 0.0
		var alive_now := flags & DedicatedServer.FLAG_ALIVE != 0
		if Game.is_walk_structure(u) and u.alive != alive_now:
			Game.invalidate_walk_obstacles()
		u.alive = alive_now
		u.targetable = flags & DedicatedServer.FLAG_TARGETABLE != 0
		u.slow_time = 1.0 if flags & DedicatedServer.FLAG_SLOWED else 0.0
		u.silence_time = 1.0 if flags & DedicatedServer.FLAG_SILENCED else 0.0
		u.blind_time = 1.0 if flags & DedicatedServer.FLAG_BLINDED else 0.0
		StatusFx.apply_extra_flags(u, flags)
		StatusFx.apply_extra_flags2(u, flags2, delayed_pose)
		if u.sight_cap_time > 0.0 and _sight_caps.has(r[0]):
			u.sight_cap = _sight_caps[r[0]]
		if u is Tower:
			var overloaded := (flags & DedicatedServer.FLAG_UNIT_MODE) != 0
			if overloaded and u.overload_time <= 0.0:
				u.apply_overload(TEAM_RULES.overload_seconds, TEAM_RULES.overload_damage_mult, TEAM_RULES.overload_range_mult)
			elif not overloaded and u.overload_time > 0.0:
				u.clear_overload()
		if u is ScanProbe:
			u.sight_radius = u.scan_radius if flags & DedicatedServer.FLAG_UNIT_MODE else 0.0
		u._windup_left = 0.1 if flags & DedicatedServer.FLAG_WINDING_UP else -1.0
		if u.is_champion:
			u.second_wind_active = (flags & DedicatedServer.FLAG_UNIT_MODE) != 0
			# The owner updates level and derived stats together in _apply_private.
			if u != player:
				u.level = maxi(1, r[8])
				u.net_mana_ratio = r[9] / 255.0
				if u.shark != null:
					u.mana = u.net_mana_ratio * u.max_mana
				if r.size() > 11 and VelaKit.owns(u):
					u.vela_sail_ready = (int(r[11]) & 1) != 0
					u.vela_remote_solar = (int(r[11]) & 2) != 0
				elif r.size() > 11 and RocheKit.owns(u):
					u.roche_bank = float(r[11])
				elif r.size() > 11 and DedicatedServer._shows_stacks(u):
					u.passive_stacks = int(r[11])
		# Our own team's units are always drawn while alive; enemies follow the fog.
		if u.team == net.my_team:
			u.visible = u.alive or (u.is_champion and u.is_dying())


func _apply_motion_flags(u, flags: int, flags2: int, origin := 0) -> void:
	u.knocked = (flags2 & StatusFx.KNOCKED_BIT) != 0
	u.stun_time = 1.0 if flags & DedicatedServer.FLAG_STUNNED else 0.0
	u.stasis_time = 1.0 if flags & DedicatedServer.FLAG_STASIS else 0.0
	if u is Champion:
		u.dashing = (flags & DedicatedServer.FLAG_DASHING) != 0
		u.jump_origin = origin
		u.jump_time = 1.0 if flags2 & (1 << int(StatusFx.FLAGS2["jumping"][0])) else 0.0
		if u != player:
			if not flags & DedicatedServer.FLAG_RECALLING:
				u.recall_left = -1.0
			elif u.recall_left < 0.0:
				u.recall_left = u.recall_duration()


## Keeps _clock near the newest server tick and measures the tick rate.
## Late packets pull it back only a little, so arrival jitter is averaged out.
func _sync_clock(tick: int) -> void:
	var now := Time.get_ticks_usec()
	if fixed_rate > 0.0:
		_rate = fixed_rate
	elif _rate_from_tick < 0:
		_rate_from_tick = tick
		_rate_from_usec = now
	elif now - _rate_from_usec > 2000000 and tick > _rate_from_tick:
		var measured := float(tick - _rate_from_tick) / ((now - _rate_from_usec) / 1000000.0)
		_rate = clampf(roundf(measured), 10.0, 60.0)
		_rate_from_tick = tick
		_rate_from_usec = now
	if tick <= _synced_tick:
		return  # later messages of a tick we already counted
	_synced_tick = tick
	if _clock < 0.0 or absf(tick - _clock) > _rate * 0.5:
		_clock = float(tick)
	else:
		# Track the early edge of arrivals: an early snapshot pulls the clock
		# up, a late one only a hair back (a burst of late snapshots after a
		# stall used to drag the clock back several ticks in one frame, and
		# every unit froze, then lurched). Lateness goes to _late_peak, which
		# the draw delay covers.
		_late_peak = maxf(_late_peak, _clock - tick)
		_clock += (tick - _clock) * (0.05 if tick > _clock else 0.002)


## How far behind _clock to draw other units, in ticks: the floor, or enough
## to cover the late snapshots seen lately. It eases toward that target a
## little each frame (the units play a touch slower or faster meanwhile)
## instead of jumping, which would itself read as a hitch.
func _interp_delay_ticks(render_delta: float) -> float:
	var watching := Game.spectating and not (net != null and net.replaying)
	var floor_s := SPECTATOR_INTERP_DELAY if watching else INTERP_DELAY
	var cap_s := SPECTATOR_MAX_INTERP_DELAY if watching else MAX_INTERP_DELAY
	_late_peak *= exp(-LATE_DECAY * render_delta)
	var target := clampf(_late_peak + (_ticks_per_look() if watching else 1), floor_s * _rate, cap_s * _rate)
	if _interp_ticks < 0.0:
		_interp_ticks = target
	elif target > _interp_ticks:
		# Grow fairly quickly (playback at most 25% slower meanwhile)...
		_interp_ticks = move_toward(_interp_ticks, target, 0.25 * _rate * render_delta)
	else:
		# ...and shrink slowly (at most 5% faster).
		_interp_ticks = move_toward(_interp_ticks, target, 0.05 * _rate * render_delta)
	return _interp_ticks


## Server ticks between two snapshots: replays and casters get every fourth.
func _ticks_per_look() -> int:
	return DedicatedServer.RECORD_EVERY if net != null and (net.replaying or net.lobby.get("caster", false)) else 1


## Records where the server had unit `id` at `tick`. Unchanged units are left
## out of snapshots, so after a gap the old position is repeated just before
## the new one: the unit stood still, then moved, instead of drifting slowly
## across the whole gap. A jump (blink, recall, respawn) starts over.
func _push_sample(id: int, tick: int, pos: Vector3, flags := 0, flags2 := 0, origin := 0) -> void:
	var arr: Array = _samples_by_id.get(id, [])
	if not arr.is_empty():
		var last: Array = arr[arr.size() - 1]
		if tick < last[0]:
			return
		if tick == last[0]:
			arr[-1] = [tick, pos, flags, flags2, origin]
			return
		if Game.flat_dist(last[1], pos) > SNAP_DISTANCE:
			arr.clear()
		else:
			var interval := _ticks_per_look()
			# Short gaps can be continuous sub-quantum movement.
			if tick - last[0] > 3 * interval:
				arr.append([tick - interval, last[1], last[2], last[3], last[4]])
	arr.append([tick, pos, flags, flags2, origin])
	while arr.size() > 24:
		arr.pop_front()
	_samples_by_id[id] = arr


## Where to draw unit `id` at server tick `t` (fractional), interpolated
## between its two snapshots around `t`; held at the newest one past it.
## null if the unit has no snapshots yet.
func _sample_at(id: int, t: float, puppet: Champion = null):
	var arr: Array = _samples_by_id.get(id, [])
	if arr.is_empty() or _clock < 0.0:
		return null
	t = maxf(t, arr[0][0])
	for i in range(arr.size() - 1, -1, -1):
		var a: Array = arr[i]
		if a[0] <= t:
			if puppet != null:
				_apply_motion_flags(puppet, a[2], a[3], a[4])
			if i == arr.size() - 1:
				return a[1]
			var b: Array = arr[i + 1]
			return (a[1] as Vector3).lerp(b[1], (t - a[0]) / float(b[0] - a[0]))
	return arr[0][1]


## The player's pair synergies from the server (Synergies.hud_rows): kept
## for the HUD, and the stats of bonds that are on go into synergy_stats so
## the stat panel matches the server.
static func _set_bonds(c, rows: Array) -> void:
	if "bond_rows" in c:
		c.bond_rows = rows
	var stats := {}
	for r in rows:
		if r is Array and r.size() >= 7 and r[6] is Dictionary and not r[6].is_empty():
			stats[r[0]] = r[6]
	if stats != c.synergy_stats:
		c.synergy_stats = stats
		c.recalculate_stats()


## Our champion's private state: gold, mana, cooldowns, ranks, items...
## Apply the HUD's relic and picker state. Recalculate stats when the relic,
## tier or a timed bonus changes, including a change in stack strength.
static func _set_relic(c, r: Dictionary) -> bool:
	var id: String = r.get("id", "")
	var rd: RelicData = Relics.by_id(id) if id != "" else null
	var tier := int(r.get("tier", 0))
	var changed: bool = rd != c.relic or tier != c.relic_tier
	c.relic = rd
	c.relic_tier = tier
	c.relic_ready_at = float(r.get("ready", 0.0))
	c.relic_choice_pending = bool(r.get("pending", false))
	c.relic_choice_until = float(r.get("until", 0.0))
	var ids: Array = r.get("loadout", [])
	if c.relic_loadout.map(func(x): return x.id) != ids:
		var loadout := []
		for x in ids:
			var lr := Relics.by_id(x)
			if lr != null:
				loadout.append(lr)
		c.relic_loadout = loadout
	return changed


## Replace the owner's full set, including removals. Extending only a deadline
## does not require a stat rebuild or an inventory notification.
static func _set_timed_stats(c: Champion, timed: Dictionary) -> bool:
	if c.timed_stats == timed:
		return false
	var changed := c.timed_stats.size() != timed.size()
	for key in timed:
		if c.timed_stats.get(key, {}).get("stats") != timed[key].stats:
			changed = true
			break
	c.timed_stats = timed.duplicate(true)
	return changed


func _apply_private(me: Dictionary) -> void:
	if me.is_empty():
		return
	var c := player
	var restat := false
	c.stealthed = bool(me.get("stealthed", false))
	c.collision_teams = int(me.get("collision_teams", 0))
	c.passive_stacks = int(me.get("stacks", 0))
	c.passive_stack_left = float(me.get("sleft", 0.0))
	c.attack_counter = int(me.get("acount", 0))
	c.passive_cooldown_left = float(me.get("pcd", 0.0))
	c.beam_channel_left = float(me.get("beam_left", 0.0))
	c.orbit_windup = float(me.get("orbit_left", 0.0))
	c.gold = me.gold
	c.xp = me.xp
	c.kills = me.kills
	c.deaths = me.deaths
	c.assists = me.get("assists", 0)
	c.cs = me.cs
	c.respawn_left = me.respawn_left
	c.last_recap = me.get("recap", {})
	if is_instance_valid(c.pet):
		c.pet.respawn_left = float(me.get("pet_respawn", 0.0))
	c.recall_left = me.recall_left
	c.server_move_speed = me.get("move_speed", -1.0)
	c.skill_points = me.skill_points
	Game.match_time = me.match_time
	if Game.vision is ClientVision and Game.is_team(c.team):
		Game.vision.reveal_all_until[c.team] = float(me.get("sweep_until", 0.0))
	_apply_breach_surges(me.get("breach_surges", {}))
	c.module_ready_at = float(me.get("module_ready_at", 0.0))
	restat = _apply_reactor_effects(me.get("reactor_effects", {}))
	if me.get("eliminated", []).size() != Game.eliminated.size():
		Game.set_eliminated_from_server(me.eliminated)
	_apply_broods(me.get("broods", {}))
	_apply_buffs(me.get("status_buffs", {}), me.get("status_reach", {}))
	_apply_marks(me.get("marks", {}))
	_apply_kits(me.get("kits", {}))
	if c.kit != null:
		c._recast_until = me.get("kit_recasts", {}).duplicate()
		c.kit.apply_private(me.get("kit_own", {}))
	if me.has("sharkbite"):
		_apply_sharkbite(me.sharkbite)
	if me.has("sapper"):
		_apply_sapper(me.sapper)
	if me.has("gemini"):
		_apply_gemini(me.gemini)
	if me.has("airlock"):
		for id in _units:
			if is_instance_valid(_units[id]) and _units[id].is_champion:
				AirlockKit.show_mark(_units[id], id in me.airlock)
	if me.has("airlock_doors"):
		_sync_airlock_zones(me.airlock_doors)
	if me.has("launchpad"):
		_apply_launchpad(me.launchpad)
	if me.has("flyby"):
		_apply_flyby(me.flyby)
	if me.has("coupler"):
		_apply_coupler(me.coupler)
	if me.has("orbit_windups"):
		_apply_orbit_windups(me.orbit_windups)
	if me.has("geyser"):
		_apply_geyser(me.geyser)
	if me.has("hawser"):
		_apply_hawser(me.hawser)
	if me.has("zerus"):
		_apply_zerus(me.zerus)
	if c.zerus != null or c.shark != null or (c.kit != null and not c.inactive_cooldowns.is_empty()):
		c.inactive_cooldowns = me.get("inactive_cooldowns", c.inactive_cooldowns).duplicate()
	var awaiting_shift := c.pending_brood_shift != 0 and c.pending_brood_shift != int(me.get("druid_shift_ack", 0))
	if me.has("druid_brood") and not awaiting_shift:
		c.pending_brood_shift = 0
		DroneDruidKit.shift(c, int(me.druid_brood))
		c.druid_q_cooldowns = me.druid_q_cooldowns.duplicate()
	var pending_charges := c.pending_charge_keys(int(me.get("charge_ack", 0)))
	for k in me.cooldowns:
		if not pending_charges.has(k) and (not awaiting_shift or k not in ["Q", "R"]):
			c.cooldowns[k] = me.cooldowns[k]
	if c.level != me.level:
		c.level = me.level
		restat = true
	if c.ranks != me.ranks or c.talent_picks != me.talents:
		c.ranks = me.ranks
		c.talent_picks = me.talents
		for k in c.base_abilities:
			c._refresh_ability(k)
		restat = true
	if me.has("sapper_recasts"):
		c.sync_sapper_recast("Q", me.sapper_recasts[0])
		c.sync_sapper_recast("E", me.sapper_recasts[1])
	if me.has("flyby_recast") and c.flyby != null:
		c.flyby.second_until = me.flyby_recast
		c._recast_until.R = me.flyby_recast
	for key in c._recast_until.keys():
		if DedicatedServer.own_recast(c, key):
			c._recast_until.erase(key)
	for key in me.get("recasts", {}):
		if c.alive and me.recasts[key] > Game.match_time and DedicatedServer.own_recast(c, key):
			c._recast_until[key] = me.recasts[key]
	if me.has("paint_n") and PayloadKit.owns(c):
		c.attack_counter = int(me.paint_n)
		c.payload_paint_left = int(me.get("paint_left", 0))
		var rc := float(me.get("paint_rc", 0.0))
		if rc > Game.match_time and c.payload_paint_left > 0:
			c._recast_until["Q"] = rc
		else:
			c._recast_until.erase("Q")
	if me.has("stow_rc") and StowawayKit.owns(c):
		for pair in [["W", "stow_rc"], ["R", "bo_rc"]]:
			var until := float(me.get(pair[1], 0.0))
			if until > Game.match_time:
				c._recast_until[pair[0]] = until
			else:
				c._recast_until.erase(pair[0])
		c.stow_crit_until = float(me.get("stow_crit", 0.0))
		var mt = _units.get(int(me.get("bo_t", -1)))
		c.stow_mark_target = mt if mt != null and is_instance_valid(mt) else null
		c.stow_mark_until = float(me.get("bo_rc", 0.0))
	if me.has("spin"):
		c.spin = float(me.spin)
	if me.has("alert_time"):
		c.alert_time = float(me.alert_time)
	if me.has("orbit_ready") and DrogueKit.owns(c):
		c.drogue_combat_at = -100.0 if me.orbit_ready else Game.match_time
		c.drogue_blackout = bool(me.get("blackout", false))
	if me.has("tally") and StrafeKit.owns(c):
		restat = restat or c.strafe_tally != int(me.tally)
		c.strafe_tally = int(me.tally)
		c.strafe_next_gun = str(me.gun)
		c.strafe_reload_until = float(me.reload)
	if me.has("tide_bank") and RocheKit.owns(c):
		c.roche_bank = float(me.tide_bank)
	if me.has("sail") and VelaKit.owns(c):
		# Vela: Full Sail and Solar Sail drive her reach and move speed, which
		# the client's range ring and walk prediction read.
		c.vela_sail_ready = bool(me.sail)
		c.vela_solar_stacks = int(me.solar)
	c.way_time = float(me.get("way", 0.0))
	c.passive_alternate = bool(me.get("chord", false))
	c.supply_next = int(me.get("crate", 0))
	var rush: Array = me.get("rush", [0, 0.0])
	if rush.size() == 2:
		c.sample_rush_stacks = int(rush[0])
		c.sample_rush_left = float(rush[1])
	if c.samples_collected != int(me.get("samples", 0)):
		c.samples_collected = int(me.get("samples", 0))
		for k in c.base_abilities:
			c._refresh_ability(k)
	var sp: Dictionary = me.get("stat_points", {})
	if c.stat_point_picks != sp:
		c.stat_point_picks = sp
		restat = true
	var fg: Array = me.get("forge", [])
	if fg.size() == 4:
		if c.forge_picks != fg[0] or c.forge_over != fg[1]:
			c.forge_picks = fg[0]
			c.forge_over = fg[1]
			restat = true
		c.forge_bought = int(fg[2])
		c.forge_offer = fg[3]
	var charges: Dictionary = me.get("charges", {}).duplicate()
	for key in pending_charges:
		if c.charges.has(key):
			charges[key] = c.charges[key]
	c.charges = charges
	c._burst_until.clear()
	c._burst_gap_until.clear()
	for key in me.get("burst", {}):
		var timers: Array = me.burst[key]
		c._burst_until[key] = Game.match_time + float(timers[0])
		c._burst_gap_until[key] = Game.match_time + float(timers[1])
	var inv: Inventory = c.inventory
	if _set_items(c, me.items):
		restat = true
	inv.ward_charges = me.ward_charges
	inv.active_cooldowns = me.get("active_cooldowns", {}).duplicate()
	var pool_paid: Array = me.get("pool_paid", [])
	if pool_paid.size() == Inventory.ITEM_SLOTS + 1:
		inv.pool_paid = pool_paid
	var counts: Array = me.get("counts", [])
	if counts.size() == Inventory.ITEM_SLOTS and counts != inv.counts:
		inv.counts = counts
		c.inventory_changed.emit(c)
	# Only for display: the server runs the real restores.
	var running: Dictionary = me.get("restores", {})
	inv.restores = []
	for id in running:
		inv.restores.append({"id": id, "left": running[id], "hp_rate": 0.0, "mana_rate": 0.0})
	_set_spells(c, me.get("spells", []))
	var spell_cd: Array = me.get("spell_cooldowns", [])
	for i in mini(spell_cd.size(), c.spell_cooldowns.size()):
		c.spell_cooldowns[i] = spell_cd[i]
	inv.quest_gold = me.quest_gold
	# Shop.can_undo only asks whether there is history; the server keeps the real one.
	inv._undo = [{}] if me.can_undo else []
	inv.remote_undo_label = str(me.get("undo_label", ""))
	# A new relic or tier brings new stats (DedicatedServer._private_state
	# doesn't send derived stats).
	if me.has("timed_stats") and _set_timed_stats(c, me.timed_stats):
		restat = true
	if me.has("relic") and _set_relic(c, me["relic"]):
		restat = true
	if restat:
		c.recalculate_stats()
		c.inventory_changed.emit(c)
	c.max_mana = me.max_mana
	c.mana = me.mana
	c.channel_left = me.channel_left
	c.channel_time = me.channel_time
	c.channel_label = me.channel_label
	if me.has("objectives"):
		c.objective_timers = me["objectives"]
	if me.has("caps"):
		_sight_caps = me["caps"]
	if me.has("jammers"):
		_apply_jammers(me.jammers)
	_apply_reactor(me.get("reactor", {}))
	if me.has("buffs"):
		c.team_buffs = me["buffs"]
		_sync_calldown_warnings(c.team_buffs)
	if me.has("walkers"):
		c.walker_markers = me.walkers
	if me.has("bonds"):
		_set_bonds(c, me["bonds"])
	var tp: Dictionary = me.get("teleport", {})
	c.teleport_why = tp.get("why", "")
	c.teleport_dests.clear()
	for d in tp.get("dests", []):
		c.teleport_dests.append({"pos": Vector3(d[0], 0.0, d[1]), "label": d[2]})
	if Game.pool != null:
		Game.pool.gold[c.team] = me.pool_gold
		Game.pool.items_unlocked[c.team] = me.pool_unlocked
		Game.pool.set_cell_counts(c.team, me.get("cells", []))
	_apply_server_target(c, int(me.target))



## Takes the attack target from the server's private state (`target` is its
## net id, 0 for none). When the server says none but we still have one, we
## wait ATTACK_CLEAR_WAIT seconds of real time before dropping it, so a click
## has time to reach the server. This used to add one frame's delta per
## private state update (20 a second), which stretched the wait to 1-3 s
## depending on frame rate, so the target lingered after an attack-move.
func _apply_server_target(c, target: int, now_usec := -1) -> void:
	if now_usec < 0:
		now_usec = Time.get_ticks_usec()
	if c.has_method("trusts_server_target") and not c.trusts_server_target(target):
		_attack_cleared_at = 0  # our newer order hasn't reached the server yet
	elif target != 0:
		c.attack_target = _units.get(target)
		_attack_cleared_at = 0
	elif c.attack_target != null:
		if _attack_cleared_at == 0:
			_attack_cleared_at = now_usec
		elif now_usec - _attack_cleared_at >= int(ATTACK_CLEAR_WAIT * 1000000.0):
			c.attack_target = null
			_attack_cleared_at = 0
	else:
		_attack_cleared_at = 0

## Gives `c` the utility spells with these ids (D then F) if they changed.
func _set_spells(c, ids: Array) -> void:
	if ids.is_empty() or Spells.ids_of(c.spells) == ids:
		return
	var seen: Dictionary = c.seen_spells.duplicate()
	c.set_spells(Spells.from_ids(ids))
	c.seen_spells = seen


## Puts the items with these ids in `c`'s slots (ward slot last). Returns true
## if anything changed.
func _set_items(c, ids: Array) -> bool:
	var inv: Inventory = c.inventory
	var changed := false
	for slot in mini(ids.size(), Inventory.ITEM_SLOTS + 1):
		var id: String = ids[slot]
		var have = inv.get_slot(slot)
		if (have == null and id == "") or (have != null and have.id == id):
			continue
		var item = Shop.get_item(id) if id != "" else null
		if slot == Inventory.WARD_SLOT:
			inv.ward = item
		else:
			inv.slots[slot] = item
		changed = true
	return changed


## Every champion's level, score and items, once a second. Creates puppets for
## champions we have never seen, and drops ones the server replaced.
func _apply_roster(rows: Array) -> void:
	if rows.is_empty():
		return
	var ids := {}
	for r in rows:
		var id: int = r[0]
		ids[id] = true
		var c = _units.get(id)
		if c == null or not is_instance_valid(c):
			var spawn: Vector2 = r[9]
			c = _make_champion(id, r[1], r[2], spawn, Vector3(spawn.x, 0.0, spawn.y), str(r[18]) if r.size() > 18 else "")
			if c == null:
				continue
		# Dead Voyagers may have disappeared from snapshots before we joined.
		# Restore their public timer without replaying a kill or revealing them.
		if r.size() > 19 and c != player:
			c.alive = false
			c.hp = 0.0
			c.respawn_left = float(r[19])
		c.level = r[3]
		c.kills = r[4]
		c.deaths = r[5]
		c.cs = r[6]
		if r.size() > 12:
			c.assists = r[12]
		if r.size() > 13:
			c.bounty = r[13]
		if r.size() > 14:
			c.player_name = str(r[14])
		c.bond_badges = int(r[15]) if r.size() > 15 else 0
		c.set_meta("card", r[17] if r.size() > 17 else [])
		if r.size() > 16 and c.reactor_page != r[16]:
			c.reactor_page = r[16].duplicate(true)
			var old_hp: float = c.hp
			var old_max: float = c.max_hp
			c.recalculate_stats()
			c.max_hp = old_max
			c.hp = old_hp
		if r.size() > 11:
			_set_spells(c, r[10])
			# Spells that have been used: everyone sees their cooldown.
			var seen: Dictionary = r[11]
			for slot in seen:
				c.seen_spells[int(slot)] = true
				if c != player and int(slot) < c.spell_cooldowns.size():
					c.spell_cooldowns[int(slot)] = seen[slot]
		if c != player:
			c.gold = r[7]
			if _set_items(c, r[8]):
				# Health is authoritative in snapshots, including private bonuses.
				var health: float = c.hp
				var maximum: float = c.max_hp
				c.recalculate_stats()
				c.max_hp = maximum
				c.hp = health
				c.inventory_changed.emit(c)
	for id in _units.keys():
		var u = _units[id]
		if is_instance_valid(u) and u.is_champion and not ids.has(id) and u != player:
			_units.erase(id)
			_targets.erase(id)
			_samples_by_id.erase(id)
			u.queue_free()


# ---------------------------------------------------------------- effects

## Warning geometry is rebuilt from private snapshots, including on reconnect.
func _sync_calldown_warnings(state: Dictionary) -> void:
	for event in state.get("events", []):
		var key := "%s/%s/%s" % [event.team, event.id, event.start]
		if event.id == "siege_walker" or _calldown_warnings_seen.has(key) or event.landed:
			continue
		var recon: bool = event.id == "recon_satellite"
		var ends: float = event.expires_at if recon else event.land_at
		if ends <= Game.match_time:
			continue
		_calldown_warnings_seen[key] = true
		for row in state.get("rows", []):
			if row.id == event.id:
				_show_notice("%s called %s" % [Game.team_name(event.team), row.name], row.color)
				break
		var point: Vector3 = event.pos
		var kind := "calldown_pod_fall" if event.id == "supply_pod" else "calldown_rail_warn"
		if recon:
			kind = "calldown_recon"
			point = point.lerp(event.end_point, clampf(inverse_lerp(event.start, ends, Game.match_time), 0.0, 1.0))
		FxDirector.play({"e": kind, "x": point.x, "z": point.z, "end_point": event.get("end_point", point),
			"duration": ends - Game.match_time, "radius": event.radius})


func _visible_follow_unit(fx: Dictionary) -> Node3D:
	var u = _units.get(fx.get("fol", 0))
	if is_instance_valid(u) and (u == player or u.get_meta("net_seen", false) or Game.spectating):
		return u
	return null


func _add_standing_fx(node: Node, fx: Dictionary) -> void:
	add_child(node)
	if fx.has("eid"):
		var id: int = fx.eid
		_standing_fx[id] = node
		node.tree_exiting.connect(func():
			# Rewinding may already have restored a new copy of this effect.
			if _standing_fx.get(id) == node:
				_standing_fx.erase(id)
		, CONNECT_ONE_SHOT)


func _on_effects(effects: Array, restoring := false) -> void:
	if FrameLog.active:
		for fx in effects:
			# Server events ("ev") are noted with their names after decoding.
			if fx is Dictionary and fx.get("k", "") != "ev":
				FrameLog.note("effect " + str(fx.get("k", "")))
	for fx in effects:
		match fx.k:
			"launchpad":
				_receive_pad_zone(fx)
			"bound_marker":
				if AbilityFx.enabled():
					AbilityFx.summit_bound_marker(Vector3(fx.x, 0.0, fx.z), fx.team, FxCatalog.recipe("summit:E"), fx.air, fx.r)
			"bounce_marker":
				if AbilityFx.enabled():
					BivouacFx.landing_marker(Vector3(fx.x, 0.0, fx.z), fx.team,
						FxCatalog.recipe("bivouac:E"), fx.air, fx.r)
			"proj":
				var t = _units.get(fx.dst)
				if t == null or not is_instance_valid(t):
					continue
				var p := Projectile.new()
				p.setup(_units.get(fx.src), t, 0.0, fx.speed, fx.col)
				p.visual_only = true
				p.ramp_stage = int(fx.get("rs", -1))
				p.splash_radius = float(fx.get("spl", 0.0))
				p.strafe_gun = str(fx.get("sg", ""))
				add_child(p)
				p.global_position = Vector3(fx.x, fx.y, fx.z)
			"shot":
				var s := Skillshot.new()
				s.team = fx.team
				s.dir = Vector3(fx.dx, 0.0, fx.dz)
				s.speed = fx.speed
				s.max_range = fx.range
				s.width = fx.width
				s.fx_style = fx.get("st", "")
				s.caster = _units.get(fx.get("src", 0))
				s.visual_only = true
				s.hits = int(fx.get("hits", 1))
				s.voyager_targets_only = fx.get("vo", false)
				s.talent_pierce = fx.get("tp", false)
				_add_standing_fx(s, fx)
				s.global_position = Vector3(fx.x, fx.y, fx.z)
			"landed":
				# A circle with no delay fell before the server could send it.
				var spot := Vector3(fx.x, 0.0, fx.z)
				if Game.viewer_sees_landing(fx.team, spot):
					Audio.play_landing(fx.st, spot, fx.team)
			"area":
				var a := AreaEffect.new()
				a.radius = fx.r
				a.team = fx.get("team", 0)
				a.warning_lead = fx.get("warn", 0.0)
				if fx.has("ir"):
					a.set_meta("inner_radius", fx.ir)
				a.delay = fx.delay
				a.fx_style = fx.get("st", "")
				a.visual_only = true
				a.sounds_landing = fx.get("lands", false)
				if fx.has("ring_id"):
					a.wait_for_result = true
					a.name = "RedAlert%d" % int(fx.ring_id)
				var area_rim: int = int(fx.get("rim", 1 if fx.stun else 0))
				if area_rim != 0:
					a.ability = AbilityData.new()
					AbilityFx.apply_rim(a.ability, area_rim)
				if fx.get("sa", false):
					a.show_all = true
					a.caster = _units.get(fx.get("src", 0))
				a.follow_unit = _visible_follow_unit(fx)
				if a.follow_unit != null:
					a.follow_time = float(fx.get("fu", 0.0))
					a.follow_offset = Vector3(float(fx.get("fox", 0.0)), 0.0, float(fx.get("foz", 0.0)))
				_add_standing_fx(a, fx)
				a.global_position = Vector3(fx.x, 0.0, fx.z)
			"field":
				var f := FieldEffect.new()
				f.team = fx.get("team", 0)
				f.ability = AbilityData.new()
				f.caster = _visible_follow_unit(fx)
				f.ability.follow_caster = f.caster != null
				f.ability.radius = fx.r
				f.ability.delay = fx.delay
				f.ability.duration = fx.dur
				AbilityFx.apply_rim(f.ability, int(fx.get("rim", 0)))
				f.fx_style = fx.get("st", "")
				f.visual_only = true
				_add_standing_fx(f, fx)
				f.global_position = Vector3(fx.x, 0.0, fx.z)
			"cone":
				var cone := ConeEffect.new()
				cone.team = fx.team
				cone.dir = Vector3(fx.dx, 0.0, fx.dz)
				cone.length = fx.len
				cone.angle = fx.ang
				cone.fx_style = fx.get("st", "")
				if fx.get("slow", false) or fx.get("bw", 0.0) > 0.0:
					cone.ability = AbilityData.new()
					cone.ability.band_width = float(fx.get("bw", 0.0))
					cone.ability.slow_pct = 0.5 if fx.get("slow", false) else 0.0
				cone.visual_only = true
				add_child(cone)
				cone.global_position = Vector3(fx.x, 0.0, fx.z)
			"dstrike":
				var sid: int = int(fx.get("sid", 0))
				var known = _strikes.get(sid) if sid != 0 else null
				if is_instance_valid(known):
					if not known._landed:
						known.delay = known._time + float(fx.get("dl", 0.5))
					continue
				if fx.get("retime", false):
					# This peer already received the original and its visual has expired.
					continue
				var ds := DelayedStrike.new()
				ds.team = fx.team
				ds.mode = "unit" if fx.get("unit", false) else "point"
				ds.target = _units.get(fx.get("dst", 0))
				ds.caster = _units.get(fx.get("src", 0))
				ds.origin = Vector3(fx.get("ox", fx.x), 0.0, fx.get("oz", fx.z))
				ds.radius = fx.get("r", 1.0)
				ds.delay = fx.get("dl", 0.5)
				ds.fx_style = fx.get("st", "")
				ds.loop = fx.get("loop", false)
				ds.visual_only = true
				ds.sounds_landing = fx.get("lands", false)
				if ds.mode == "unit" and (ds.target == null or not is_instance_valid(ds.target)):
					ds.free()
					continue
				add_child(ds)
				ds.global_position = Vector3(fx.x, 0.0, fx.z)
				if sid != 0:
					for k in _strikes.keys():
						if not is_instance_valid(_strikes[k]):
							_strikes.erase(k)
					_strikes[sid] = ds
			"effect_end":
				var copy = _standing_fx.get(fx.eid)
				if is_instance_valid(copy):
					if copy is AreaEffect:
						copy.cancel()
					elif copy is Skillshot and fx.has("x"):
						copy.end_at(Vector3(fx.x, 0.0, fx.z))
					else:
						copy.queue_free()
			"beam_source":
				var tip = _beams.get(fx.eid)
				if is_instance_valid(tip) and not tip.ended:
					_beam_by_caster[fx.src] = tip
					_bind_beam(fx.src, _units.get(fx.src))
			"beam_end":
				var key = fx.get("eid", fx.get("src", 0))
				var active = _beams.get(key)
				_beams.erase(key)
				if is_instance_valid(active):
					var source_id = _beam_by_caster.find_key(active)
					if source_id != null:
						_beam_by_caster.erase(source_id)
					active.interrupt()
					if is_instance_valid(active.caster) and active.caster is Champion:
						active.caster.beam_channel_left = 0.0
			"beam":
				var bm := BeamEffect.new()
				bm.team = fx.team
				bm.caster = _units.get(fx.get("src", 0))
				bm.width = fx.get("w", 1.0)
				bm.delay = fx.get("dl", 0.0)
				bm.fx_style = fx.get("st", "")
				bm.channel = fx.get("ch", false)
				bm.length = fx.get("len", 10.0)
				bm.duration = fx.get("dur", 0.0)
				bm.dir = Vector3(fx.get("dx", 0.0), 0.0, fx.get("dz", 1.0))
				var pts: Array = fx.get("pts", [])
				var path := PackedVector3Array()
				for i in range(0, pts.size() - 1, 2):
					path.append(Vector3(pts[i], 0.0, pts[i + 1]))
				bm.points = path
				if path.size() >= 3:
					# Bent at a lens (Lensing): that lens is used up.
					LensEffect.consume_near(get_tree(), fx.team, path[1])
				if bm.channel:
					_beams[fx.get("eid", fx.src)] = bm
					if fx.src != 0:
						_beam_by_caster[fx.src] = bm
						_bind_beam(fx.src, bm.caster)
				bm.visual_only = true
				add_child(bm)
				bm.global_position = Vector3(fx.x, 0.0, fx.z)
			"lens":
				var ln := LensEffect.new()
				ln.team = fx.team
				ln.caster = _units.get(fx.get("src", 0))
				ln.duration = fx.get("dur", 5.0)
				ln.fx_style = fx.get("st", "")
				ln.visual_only = true
				if restoring:
					ln.set_meta("restored", true)
				_add_standing_fx(ln, fx)
				ln.global_position = Vector3(fx.x, 0.0, fx.z)
			"corridor":
				var c := CorridorEffect.new()
				c.team = fx.team
				c.wait_for_end = fx.has("eid") and fx.get("until_end", false)
				c.start = Vector3(fx.x, 0.0, fx.z)
				c.end = Vector3(fx.x2, 0.0, fx.z2)
				c.width = fx.w
				c.duration = fx.dur
				c.fx_style = fx.get("st", "")
				c.visual_only = true
				_add_standing_fx(c, fx)
				c.global_position = c.start
			"cons":
				var c := Construct.new()
				c.kind = fx.kind
				c.team = fx.team
				c.a = Vector3(fx.x1, 0.0, fx.z1)
				c.b = Vector3(fx.x2, 0.0, fx.z2)
				c.radius = fx.r
				c.delay = fx.delay
				c.duration = fx.dur
				c.spent = fx.get("sp", false)
				c.fx_style = fx.get("st", "")
				c.caster = _units.get(fx.get("src", 0))
				c.target = _units.get(fx.get("dst", 0))
				if c.kind == "lock" and is_instance_valid(c.caster) and c.caster is Champion:
					var wearer = c.caster.model
					if wearer != null and "orbit_lock_visual" in wearer:
						wearer.orbit_lock_visual = c
				if fx.get("sr", 0.0) > 0.0:
					c.ability = AbilityData.new()
					c.ability.radius = fx.sr
				c.visual_only = true
				_add_standing_fx(c, fx)
				if not (c.kind in ["wall", "fence", "blast"]):
					c.global_position = Vector3(fx.x, 0.0, fx.z)
			"line":
				var l := LineHazard.new()
				l.team = fx.team
				l.a = Vector3(fx.x1, 0.0, fx.z1)
				l.b = Vector3(fx.x2, 0.0, fx.z2)
				l.width = fx.w
				l.duration = fx.dur
				l.look = fx.get("look", "")
				l.fx_style = fx.get("st", "")
				l.caster = _units.get(fx.get("src", 0))
				l.visual_only = true
				_add_standing_fx(l, fx)
			"airlock_door":
				_show_airlock_zone(fx)
			"pick":
				var k := Pickup.new()
				k.pid = int(fx.id)
				k.kind = fx.kind
				k.team = fx.team
				k.delay = fx.delay
				k.duration = maxf(0.0, fx.dur - fx.delay)
				k.pickup_radius = fx.get("r", 1.0)
				k.power = fx.get("pw", 1.0)
				k.fx_style = fx.get("st", "")
				k.dropper = _units.get(fx.get("src", 0))
				k.homing_target = _visible_follow_unit(fx)
				k.homing_time = fx.get("homing_left", 0.0)
				k.visual_only = true
				if restoring:
					k.set_meta("restored", true)
				k.position = Vector3(fx.x, 0.0, fx.z)   # the client world sits at the origin
				add_child(k)
			"storm":
				var st := AllyStorm.new()
				st.team = fx.team
				st.radius = fx.r
				st.duration = fx.dur
				st.push_every = fx.get("pe", 0.0)
				st.fx_style = fx.get("st", "")
				st.caster = _units.get(fx.get("src", 0))
				st.target = _units.get(fx.get("dst", 0))
				st.visual_only = true
				_add_standing_fx(st, fx)
				st.global_position = Vector3(fx.x, 0.0, fx.z)
			"trail":
				var tr := TrailZone.new()
				tr.team = fx.team
				tr.a = Vector3(fx.x, 0.0, fx.z)
				tr.b = Vector3(fx.x2, 0.0, fx.z2)
				tr.width = fx.w
				tr.duration = fx.dur
				tr.look = fx.get("lk", "burn")
				tr.fx_style = fx.get("st", "")
				tr.caster = _units.get(fx.get("src", 0))
				tr.visual_only = true
				if restoring:
					tr.set_meta("restored", true)
				_add_standing_fx(tr, fx)
			"mirror":
				var known = Mirror.visual_by_id(int(fx.get("id", 0)))
				if known != null:
					known.duration = fx.dur
					known.refresh()
					continue
				var m := Mirror.new()
				m.team = fx.team
				m.duration = fx.dur
				m.mirror_id = int(fx.get("id", 0))
				m.fx_style = fx.get("st", "")
				m.caster = _units.get(fx.get("src", 0))
				# The mirrors the server dropped to make room for this one.
				Mirror.evict_visual(fx.get("ev", []))
				m.visual_only = true
				if restoring:
					m.set_meta("restored", true)
				add_child(m)
				m.global_position = Vector3(fx.x, 0.0, fx.z)
			"light_beam":
				var b := LightBeam.new()
				b.team = fx.team
				b.start = Vector3(fx.x, 0.0, fx.z)
				b.end = Vector3(fx.x2, 0.0, fx.z2)
				b.width = fx.w
				b.delay = fx.delay
				b.flash_only = fx.get("fo", false)
				b.branches = false
				b.fx_style = fx.get("st", "")
				b.visual_only = true
				add_child(b)
			"dome":
				var dm := VisionDome.new()
				dm.team = fx.team
				dm.radius = fx.r
				dm.duration = fx.dur
				dm.blind = fx.get("bl", false)
				dm.conceal = fx.get("cc", false)
				dm.fx_style = fx.get("st", "")
				if fx.get("slow", false):
					dm.ability = AbilityData.new()
					dm.ability.slow_pct = 0.3
				dm.visual_only = true
				if restoring:
					dm.set_meta("restored", true)
				_add_standing_fx(dm, fx)
				dm.global_position = Vector3(fx.x, 0.0, fx.z)
			"tangle":
				var e := Entangle.new()
				e.team = fx.team
				e.caster = _units.get(fx.get("src", 0))
				e.target = _units.get(fx.get("dst", 0))
				e.duration = fx.dur
				e.fx_style = fx.get("st", "")
				e.visual_only = true
				if e.caster == null or e.target == null:
					e.free()
					continue
				_add_standing_fx(e, fx)
			"hop":
				var t = _units.get(fx.get("dst", 0))
				if t == null or not is_instance_valid(t):
					continue
				var h := SignalHop.new()
				h.team = fx.team
				h.target = t
				h.speed = fx.speed
				h.fx_style = fx.get("st", "")
				h.mode = "heal" if fx.get("heal", false) else "hit"
				h.visual_only = true
				add_child(h)
				h.global_position = Vector3(fx.x, fx.y, fx.z)
			"planet":
				var host = _units.get(fx.get("dst", 0))
				if host == null or not is_instance_valid(host):
					continue
				var pl := PlanetOrbiter.new()
				pl.team = fx.team
				pl.owner_unit = _units.get(fx.get("src", 0))
				pl.host = host
				pl.duration = fx.dur
				pl.fx_style = fx.get("st", "")
				pl.visual_only = true
				_add_standing_fx(pl, fx)
				pl.global_position = host.global_position
			"ev":
				var ev := FxDirector.decode(fx, func(id: int): return _units.get(id))
				if restoring and ev.get("pe") in ["belt_lend", "belt_grow", "belt_break"]:
					if ev.get("unit") is Champion and is_instance_valid(ev.unit.belt):
						ev.unit.belt.restore_event(ev)
					continue
				if FrameLog.active:
					FrameLog.note_event(ev)
				if ev.e in ["cast", "channel_cancel"]:
					_remote_beam_pose(ev)
				if ev.e == "monster_died":
					JungleCamp.note_death(ev)
				if ev.e == "red_alert_result":
					var ring := get_node_or_null("RedAlert%d" % int(ev.ring_id)) as AreaEffect
					if ring != null:
						if ev.landed:
							ring.land()
						else:
							ring.cancel()
					if player != null and ev.unit == player:
						player.alert_time = 0.0
					continue
				if player != null and ev.e in ["calldown_recon", "calldown_pod_fall", "calldown_rail_warn"]:
					continue # The player draws these from authoritative private snapshots.
				if ev.get("e") == "calldown_walker_drop":
					_show_notice("%s called Siege Walker" % Game.team_name(ev.team), Game.team_color(ev.team))
				if ev.get("e") == "calldowns_unlocked":
					var team := int(ev.team)
					_show_notice("%s unlocked Ordnance" % Game.team_name(team), Game.team_color(team))
				if ev.get("e") == "attack" and is_instance_valid(ev.get("unit")) and ev.unit is Champion:
					var shooter = ev.unit
					if ev.has("gun"):
						shooter.strafe_gun = ev.gun
					if shooter.model != null and not (shooter is NetChampion and shooter.consume_model_swing()):
						shooter.model.on_attack()
						# Hot Mags skips the wind-up. The puppet may still be
						# turning into its walk when the attack packet arrives.
						if ev.has("gun") and shooter.model.gun_aim != null and is_instance_valid(ev.get("tgt")):
							shooter.model.gun_aim.moving_shot(ev.tgt.global_position - shooter.global_position, true)
				if ev.has("form") and is_instance_valid(ev.unit) and ev.unit.get("zerus") != null:
					ev.unit.zerus.change_form(ev.unit, ev.form)
				# Our own cast was drawn (and heard) when we sent it (NetChampion._show_cast).
				if ev.get("e", "") == "cast" and ev.get("unit") == player and player != null \
						and player.consume_predicted_fx(ev.get("st", "")):
					continue
				# Our own charge (Reel In) showed when the key went down; the
				# server only tells us when it ended.
				if ev.get("e", "") in ["charge_start", "charge_end"] and ev.get("unit") == player and player != null:
					if player.has_method("server_charge_event"):
						player.server_charge_event(ev)
					continue
				# Our own predicted swing already made its sound.
				if ev.get("e", "") == "attack" and ev.get("unit") == player and player != null \
						and player.consume_attack_echo():
					# Its tracers still come from the server, which knows which gun fired.
					if ev.has("gun"):
						BeamFx.gun_burst(player, str(ev["gun"]))
					# So does a charged hit: the prediction doesn't know the swing is charged.
					if player.projectile_speed <= 0.0:
						Audio.play_charged_hit(player, player.global_position, str(ev.get("ck", "")))
						AttackFx.charged_hit(player, ev.get("tgt"), str(ev.get("ck", "")))
					continue
				if ev.get("e") == "belt_stop":
					# Oort's belt stopped this attack: its drawn copy must not land.
					for child in get_children():
						if child is Projectile and not child.belt_stopped and child.source == ev.src and child.target == ev.unit:
							child.belt_stopped = true
							break
					continue
				if ev.get("e") == "hooked" and ev.get("st") == "monolith:E" and ev.get("src") != null:
					for child in get_children():
						if child is Skillshot and child.fx_style == "monolith:E" and child.caster == ev.src:
							child.queue_free()
				FxDirector.play(ev)
				Audio.play_net_event(ev)


## Tower ruins (recapture with G) and the salvage drop, drawn with the offline
## classes. Their logic runs on the server; here they only show where they are.
## A chat line from the server (core/chat.gd) for the HUD's chat box.
## Spectators have no chat box and the server sends them none.
func _on_chat(scope: int, team: int, sender: String, voyager: String, text: String) -> void:
	if _hud != null and not Social.is_blocked_name(sender):
		_hud.chat_line(scope, team, sender, voyager, text)


## A teammate's ping from the server (core/pings.gd draws it).
func _on_ping_received(type: int, pos: Vector3, sender: String, label: String, target_id := 0) -> void:
	Pings.ensure().show_remote(type, pos, sender, label, target_id)


var _buffed := {}
var _ring_units := {}

## Lasting buff bits per Voyager (DedicatedServer._status_buff_state), kept on each
## puppet as meta "sx" for its status looks (StatusFx).
func _apply_buffs(rows: Dictionary, reaches := {}) -> void:
	for id in _ring_units:
		if not reaches.has(id) and is_instance_valid(_units.get(id)):
			_units[id].remove_meta("status_reach")
	_ring_units = reaches
	for id in reaches:
		if is_instance_valid(_units.get(id)):
			_units[id].set_meta("status_reach", reaches[id])
	for id in _buffed:
		if not rows.has(id) and is_instance_valid(_units.get(id)):
			_units[id].set_meta("sx", 0)
	_buffed.clear()
	for id in rows:
		var u = _units.get(id)
		if is_instance_valid(u):
			u.set_meta("sx", int(rows[id]))
			_buffed[id] = true


var _marked := {}

## Stacking marks per unit (DedicatedServer._mark_state), kept on each puppet
## for MarkFx, with whoever put them there as a unit when we can see them.
func _apply_marks(states: Dictionary) -> void:
	for id in _marked:
		if not states.has(id) and is_instance_valid(_units.get(id)):
			_units[id].remove_meta(MarkFx.META)
	_marked.clear()
	for id in states:
		var u = _units.get(id)
		if not is_instance_valid(u):
			continue
		var rows := []
		for r in states[id]:
			rows.append([r[0], r[1], r[2], r[3], _units.get(r[4])])
		u.set_meta(MarkFx.META, rows)
		_marked[id] = true


var _brood_minions := {}

func _apply_broods(states: Dictionary) -> void:
	for id in _brood_minions:
		if not states.has(id) and is_instance_valid(_units.get(id)):
			var m = _units[id]
			m.druid_buff_until = 0.0
			m.druid_claim_until = 0.0
			m.druid_focus_until = 0.0
			m.druid_focus_target = null
			m.druid_claim_owner = null
			m.druid_guard_until = 0.0
	_brood_minions.clear()
	for id in states:
		var u = _units.get(id)
		var row: Array = states[id]
		if u is Champion and u != player:
			DroneDruidKit.shift(u, int(row[0]))
		elif u is Minion:
			_brood_minions[id] = true
			u.druid_buff_until = row[0]
			u.druid_claim_until = row[1]
			u.druid_focus_until = row[2]
			u.druid_focus_target = _units.get(row[3])
			if is_instance_valid(u.druid_focus_target):
				u.druid_focus_target.set_meta("druid_focus_end", Game.match_time + 0.3)
			u.druid_claim_owner = _units.get(row[4])
			if row.size() > 6:
				# Brood Shift's guard and the W/E variant, for the buff icons.
				u.druid_guard_until = float(row[5])
				var bits := int(row[6])
				u.druid_iron_herd = bits & 1 != 0
				u.druid_hornet_sting = bits & 2 != 0
				u.druid_trample = bits & 4 != 0


func _apply_sharkbite(swimmers: Dictionary) -> void:
	# A Sharkbite left out is in fog with no javelin we can see: drop any stale one.
	for uid in _voyager_ids():
		var c = _units[uid]
		if not swimmers.has(uid) and c.shark != null:
			c.shark.stuck = null
			c.shark.stick_point = Vector3.ZERO
			c._recast_until.erase("Q")
	for id in swimmers:
		var c = _units.get(id)
		if not is_instance_valid(c) or not c is Champion or c.shark == null:
			continue
		var row: Dictionary = swimmers[id]
		# A Sharkbite in fog sends only his stuck javelin (no form or timers).
		if row.has("form"):
			if c.shark_form != row.form:
				var health: float = c.hp
				var maximum: float = c.max_hp
				c.shark.form(c, row.form)
				c.max_hp = maximum
				c.hp = health
			c.shark.spent_left = row.spent
			c.shark.ride_left = row.ride
			c.shark.full_left = row.full
		c.shark.stuck = _units.get(row.get("target", 0))
		c.shark.stick_point = row.get("stick", Vector3.ZERO)
		if row.has("until"):
			c._recast_until.Q = row.until
		else:
			c._recast_until.erase("Q")


func _unit_or_null(id: int):
	var u = _units.get(id)
	return u if is_instance_valid(u) else null


## The other side of DedicatedServer._kits_state.
func _apply_kits(got: Dictionary) -> void:
	var kits: Dictionary = got.get("v", {})
	var carried: Dictionary = got.get("c", {})
	var states: Dictionary = got.get("s", {})
	for id in _units:
		var u = _units[id]
		if not is_instance_valid(u):
			continue
		var held: Array = states.get(id, [0.0, 0.0])
		u.fright_time = held[0]
		u.sleep_time = held[1]
		if u is KitProp and got.get("p", {}).has(id):
			u.info = got.p[id]
		if not u is Champion:
			continue
		if u == player and (held[0] > 0.0 or carried.has(id)) and u.carry == null:
			player.clear_move_intent()
		u.carry = Carry.from_row(u, carried[id], _unit_or_null) if carried.has(id) else null
		if u.kit != null:
			if kits.has(id):
				u.kit.apply_public(kits[id], _unit_or_null)
				u.set_meta("kit_state", true)
			elif u.has_meta("kit_state"):
				u.remove_meta("kit_state")
				u.kit.apply_public({}, _unit_or_null)
	KitZone.apply_rows(got.get("z", {}), self, _unit_or_null)


func _apply_sapper(mats: Array) -> void:
	for u in _units.values():
		if u is Champion and u.sapper != null:
			u.sapper.mat_left = 0
	for row in mats:
		var u = _units.get(row[0])
		if u is Champion and u.sapper != null:
			if u != player or player.takes_server_facing():
				u.rotation.y = row[1]
			u.sapper.mat_left = row[2]


func _apply_gemini(states: Dictionary) -> void:
	for id in states:
		var c = _units.get(id)
		if c is Champion and c.gemini != null:
			var row: Array = states[id]
			c.gemini.set_form(c, row[0])
			c.gemini.half = _units.get(row[1])
			if row[2] > Game.match_time:
				c._recast_until["R"] = row[2]
			else:
				c._recast_until.erase("R")


func _show_airlock_zone(row: Dictionary) -> void:
	var zone = _airlock_zones.get(row.id)
	if not is_instance_valid(zone) or zone.is_queued_for_deletion():
		zone = AirlockKit.new()
		zone.ability = AbilityData.new()
		zone.ability.kind = "outer_door"
		zone.ability.radius = row.r
		zone.serial = row.id
		zone.visual_only = true
		zone.caster = _units.get(row.src)
		zone.position = Vector3(row.x, 0.0, row.z)
		zone.left = row.dur
		add_child(zone)
		_airlock_zones[row.id] = zone
	zone.left = row.dur


func _sync_airlock_zones(rows: Array) -> void:
	var keep := {}
	for row in rows:
		keep[row.id] = true
		_show_airlock_zone(row)
	for id in _airlock_zones.keys():
		if not keep.has(id):
			if is_instance_valid(_airlock_zones[id]):
				_airlock_zones[id].queue_free()
			_airlock_zones.erase(id)


var _pad_zones := {}

func _receive_pad_zone(fx: Dictionary) -> void:
	var zone = _pad_zones.get(fx.id)
	if not is_instance_valid(zone) or zone.is_queued_for_deletion():
		zone = LaunchpadZone.new()
		zone.visual_only = true
		zone.mode = fx.mode
		zone.fx_style = fx.st
		zone.team = fx.team
		zone.dir = fx.dir
		zone.radius = fx.r
		zone.delay = fx.total
		zone.position = Vector3(fx.x, 0, fx.z)
		add_child(zone)
		_pad_zones[fx.id] = zone
	zone._time = fx.total - fx.left
	if fx.has("used"):
		zone.used.clear()
		for id in fx.used:
			zone.used[id] = true


func _apply_launchpad(state: Dictionary) -> void:
	for id in _units:
		var u = _units[id]
		if not u is Champion:
			continue
		var row: Array = state.riders.get(id, [])
		if u == player and not row.is_empty() and not u.pad_locked():
			player._clear_stop_intent()
			player.clear_move_intent()
		u.pad_countdown_remote = not row.is_empty() and row[0]
		u.pad_flight = {"left": row[1], "total": row[2]} if not row.is_empty() and row[2] > 0.0 else {}
	for id in _pad_zones.keys():
		if not state.zones.has(id):
			var zone = _pad_zones[id]
			if is_instance_valid(zone):
				zone.queue_free()
			_pad_zones.erase(id)
	for fx in state.zones.values():
		_receive_pad_zone(fx)


func _apply_flyby(rows: Array) -> void:
	for u in _units.values():
		if u is Champion and u.flyby != null:
			u.flyby.loop_left = 0
			u.flyby.assist_left = 0
			u.flyby.orbit_target = null
	for row in rows:
		var c = _units.get(row[0])
		if c is Champion and c.flyby != null:
			c.flyby.loop_left = row[1]
			c.flyby.assist_left = row[2]
			c.flyby.orbit_target = _units.get(row[3])
			c.flyby.kick_dir = row[4]


func _apply_coupler(pairs: Array) -> void:
	for id in _voyager_ids():
		if _units[id].coupler != null:
			_units[id].coupler.links.clear()
	# Pairs whose Coupler this client hasn't seen yet still draw (CouplerFx).
	CouplerFx.orphan_links.clear()
	for row in pairs:
		var c = _units.get(row[0])
		var a = _units.get(row[1])
		var b = _units.get(row[2])
		if not is_instance_valid(a) or not is_instance_valid(b):
			continue
		if is_instance_valid(c) and c is Champion and c.coupler != null:
			c.coupler.links.append({"a": a, "b": b, "left": row[3]})
		else:
			CouplerFx.orphan_links.append({"a": a, "b": b, "left": row[3]})
	if not pairs.is_empty():
		CouplerFx.ensure_drawer()


func _apply_orbit_windups(winding: Dictionary) -> void:
	for id in _voyager_ids():
		var c = _units[id]
		if c != player:
			c.orbit_windup = float(winding.get(id, 0.0))


func _apply_geyser(state: Dictionary) -> void:
	for id in _voyager_ids():
		var c = _units[id]
		if c.geyser != null:
			var hull: Array = state.hulls.get(id, [0.0, 0.0])
			c.geyser.mantle_left = hull[0]
			c.jump_time = hull[1]


func _apply_hawser(states: Dictionary) -> void:
	for id in _voyager_ids():
		var c = _units[id]
		if c.hawser == null:
			continue
		var kit: HawserKit = c.hawser
		if is_instance_valid(kit.snagged):
			kit.snagged.hawser_lines.erase(c.get_instance_id())
		var row: Array = states.get(id, [0, -1, 0.0, 0.0, Vector3.ZERO])
		c.belay_time = 1.0 if row[0] & HawserKit.BELAY_BIT else 0.0
		kit.snag_in_flight = bool(row[0] & HawserKit.FLIGHT_BIT)
		kit.snagged = _units.get(row[1]) if row[0] & HawserKit.SNAG_BIT else null
		if is_instance_valid(kit.snagged):
			kit.snagged.hawser_lines[c.get_instance_id()] = true
		c._recast_until.W = row[2]
		kit.snag_left = maxf(0.0, row[2] - Game.match_time)
		kit.windup = row[3]
		kit.fling_dir = row[4]


func _apply_zerus(states: Dictionary) -> void:
	for id in states:
		var c = _units.get(id)
		if is_instance_valid(c) and c.zerus != null:
			c.zerus.apply_snapshot(c, states[id], _units)


func _on_props(props: Dictionary) -> void:
	var koi: Array = Game.map_info.get("koi", [])
	var states: Array = props.get("koi", [])
	for i in mini(koi.size(), states.size()):
		var c: PrismKoiCamp = koi[i]
		c.owner_team = states[i][0]
		c.current_until = states[i][1]
		c.beacon_until = states[i][2]
		c.death_spot = states[i][3]
	if props.has("samples"):
		_on_samples(props["samples"])
	var ruins: Array = props.get("ruins", [])
	while _ruins.size() > ruins.size():
		_ruins.pop_back().queue_free()
	for i in ruins.size():
		var r: Array = ruins[i]
		if i >= _ruins.size():
			var ruin := TowerRuin.new()
			ruin.rules = TEAM_RULES
			add_child(ruin)
			_ruins.append(ruin)
		var node: TowerRuin = _ruins[i]
		node.global_position = Vector3(r[0], 0.0, r[1])
		node.flips = r[2]
		node.remote_standing = r[3] and r.size() > 4
		node.holder = int(r[4]) if r.size() > 4 else -1
		node.visible = not r[3] or node.remote_standing
	var drop: Array = props.get("drop", [])
	if drop.is_empty():
		if _drop != null and is_instance_valid(_drop):
			_drop.queue_free()
		_drop = null
	else:
		if _drop == null or not is_instance_valid(_drop):
			_drop = SalvageDrop.new()
			_drop.rules = TEAM_RULES
			add_child(_drop)
		_drop.global_position = Vector3(drop[0], 0.0, drop[1])
		_drop.time_left = drop[2] + 2.0  # the server removes it; never expire first
	var marks = props.get("reactor_marks", [])
	Game.reactor_minimap_marks = marks if marks is Array else []
	_sync_repair_nodes(props.get("repair", []), props.get("repair_by_team", []))


## Repair Nodes: the match time each lights up, in Game.map_info order (the
## server sends them in the same order; both build the map the same way).
func _sync_repair_nodes(lit_at: Array, by_team: Array = []) -> void:
	var nodes: Array = Game.map_info.get("repair_nodes", [])
	for i in mini(nodes.size(), lit_at.size()):
		if is_instance_valid(nodes[i]):
			nodes[i].ready_at = float(lit_at[i])
			var known := []
			for times in by_team:
				known.append(times[i] if i < times.size() else lit_at[i])
			nodes[i].watcher_ready_at = known


## Our team's field samples (Astronaut's passive), drawn where the server
## says they are; the server decides who collects them.
func _on_samples(list: Array) -> void:
	while _samples.size() > list.size():
		var gone = _samples.pop_back()
		if is_instance_valid(gone):
			gone.queue_free()
	for i in list.size():
		# A spectator's list carries each sample's team; a player's is all ours.
		var team: int = int(list[i][2]) if list[i].size() > 2 else net.my_team
		if i < _samples.size() and (not is_instance_valid(_samples[i]) or _samples[i].team != team):
			if is_instance_valid(_samples[i]):
				_samples[i].queue_free()
			_samples[i] = _new_sample(team)
		if i >= _samples.size():
			_samples.append(_new_sample(team))
		_samples[i].global_position = Vector3(list[i][0], 0.0, list[i][1])


func _new_sample(team: int) -> FieldSample:
	var s := FieldSample.new()
	s.team = team
	s.visual_only = true
	add_child(s)
	return s


func _remote_beam_pose(ev: Dictionary) -> void:
	var caster = ev.get("unit")
	if not is_instance_valid(caster) or caster == player or not caster is Champion:
		return
	if ev.e == "channel_cancel":
		caster.beam_channel_left = 0.0
	elif ev.get("ak") == "channel_beam" and caster.alive:
		var beam: AbilityData = caster.abilities.get("R")
		if beam != null and beam.kind == "channel_beam":
			caster.beam_channel_left = beam.delay + float(ev.get("dur", beam.duration))


func _on_died(victim_id: int, killer_id: int, shutdown := 0) -> void:
	var victim = _units.get(victim_id)
	if victim == null or not is_instance_valid(victim):
		return
	if Game.is_walk_structure(victim) and victim.alive:
		victim.alive = false
		Game.invalidate_walk_obstacles()
	if victim.is_champion:
		if victim == player:
			victim._recast_until.clear()
		victim.beam_channel_left = 0.0
		victim.last_shutdown = shutdown
		victim.bounty = 0
		# The server stops sending dead enemies (they drop out of sight), so
		# no snapshot would ever clear FLAG_ALIVE on their puppet: mark it dead
		# here, before the death message reaches the death anim, LastSeen and
		# the scoreboard. Allies and spectated Voyagers get a respawn timer
		# from the same rules the server uses; ours comes in the private state.
		victim.alive = false
		victim.remove_meta(MarkFx.META)
		victim.hp = 0.0
		victim.knocked = false
		victim.dashing = false
		victim.stun_time = 0.0
		victim._windup_left = -1.0
		victim.recall_left = -1.0
		victim.jump_time = 0.0
		_samples_by_id.erase(victim_id)
		# Whether we watched it die: an enemy that dies in our fog keeps its
		# body hidden (no death animation where we last saw it).
		victim.set_meta("net_died_seen", victim.team == net.my_team or Game.spectating or victim.get_meta("net_seen", true))
		if victim != player:
			var mr := Game.mode_rules()
			victim.respawn_left = mr.respawn_base + mr.respawn_per_level * victim.level
	var killer = _units.get(killer_id)
	if killer != null and not is_instance_valid(killer):
		killer = null
	Game.unit_died.emit(victim, killer)


# ------------------------------------------------------------ rewinding

## Unit kinds rewind_to() may leave standing when they're in both moments.
## Everything else carries a clock or a one-way change of its own (a ward's
## life, a Hauler pack's survivor), so it is built again as it was.
const REWIND_KEEPS := ["champion", "minion", "tower", "core", "gate", "fountain_turret"]


## Shows the match as it was at another moment of its recording. The map and
## the Voyagers stay; other units come and go to match `state`, and effects in
## flight are dropped. Replays only: nothing here asks the server.
func rewind_to(state: ReplayState) -> void:
	get_tree().call_group(MatchEnding.GROUP, "undo")
	# The Top Plays run behind the results of a match that stays over.
	Game.game_over = _clips != null
	Game.match_time = state.match_seconds
	Game.eliminated = state.watch.get("eliminated", []).duplicate()
	Game.refresh_lanes()
	_calldown_warnings_seen.clear()
	_samples_by_id.clear()
	_beams.clear()
	_beam_by_caster.clear()
	_standing_fx.clear()
	_strikes.clear()
	_clock = -1.0
	_synced_tick = -1
	_rate_from_tick = -1
	_late_peak = 0.0
	_interp_ticks = -1.0
	for id in _units.keys():
		var u = _units[id]
		if not is_instance_valid(u):
			_units.erase(id)
			_targets.erase(id)
			continue
		if u is Champion:
			_settle_champion(u, state.rows.get(id, []))
			if u.kit != null:
				u.kit.rewound()
			continue
		var d: Dictionary = state.units.get(id, {})
		if d.is_empty() or d.kind not in REWIND_KEEPS:
			_units.erase(id)
			_targets.erase(id)
			remove_child(u)
			u.queue_free()
	_clear_effects()
	_on_spawned(state.spawns())
	_apply_roster(state.roster)
	if not state.props.is_empty():
		_on_props(state.props)
	watch_cooldowns = {}
	watch_objectives = []
	watch_stats = {}
	if not state.watch.is_empty():
		_on_watch(state.watch)
	_on_snapshot(state.tick, state.rows.values(), {})
	# Belt roots are world children so they follow the borrower's fog.
	# Rebuild only for active puppets, never the frozen end-screen roster.
	for u in _units.values():
		if u is Champion and is_instance_valid(u.belt):
			u.belt.rewind()
	# Units must exist before following zones resolve their recorded targets.
	_on_effects(state.remaining_effects(), true)
	for d in state.rubble.values():
		StructureDebris.restore(self, d)
	# The Beacon may stand on a fallen tower's spot by now.
	var beacon := Game.reactor()
	if beacon != null and beacon.site >= 0:
		StructureDebris.show_near(get_tree(), beacon.global_position, false)
	Game.invalidate_walk_obstacles()
	if _spec_hud != null and _clips == null:
		_spec_hud.rewound()


## An instant replay has caught up with the match: back to the server's own pace.
func resume_live() -> void:
	fixed_rate = 0.0
	_clock = -1.0
	_synced_tick = -1
	_rate_from_tick = -1
	_late_peak = 0.0
	_interp_ticks = -1.0


## The Top Plays' player. The first call turns the finished match into a stage
## for them: the live match stops reaching it, everyone is shown the way a
## spectator sees them, our own Voyager included, and the HUD makes way.
func open_clips() -> ClipPlayer:
	if _clips != null:
		return _clips
	for from: Signal in [net.units_spawned, net.units_gone, net.snapshot_received, net.roster_received, net.effects_received,
			net.combat_text_received, net.unit_died, net.props_received, net.watch_received,
			net.ping_received, net.stroke_received, net.announce_received]:
		for c in from.get_connections():
			if c.callable.get_object() == self:
				from.disconnect(c.callable)
	Game.spectating = true
	Game.spectate_team = -1
	# The Voyagers stay as they ended the match, out of sight, for the HUD and
	# the scoreboard. The clips build their own.
	if _hud != null:
		_hud.freeze_scores()
	if _spec_hud != null:
		_spec_hud.freeze_scores()
	for id in _units.keys():
		var u = _units[id]
		if u is Champion and is_instance_valid(u):
			_units.erase(id)
			_targets.erase(id)
			Game.unregister(u)
			u.process_mode = Node.PROCESS_MODE_DISABLED
			u.hide()
	player = null
	Game.player = null
	if Game.vision is ClientVision:
		_stage.erase(Game.vision.get_instance_id())
		Game.vision.queue_free()
		Game.vision = Vision.new()
		add_child(Game.vision)
		_stage[Game.vision.get_instance_id()] = true
	if Game.camera is CameraRig:
		Game.camera.follow = null
		Game.camera.set_process(false)
		Game.camera.set_process_unhandled_input(false)
	if _hud != null:
		_hud.hide()
	if _spec_hud != null:
		_spec_hud.hide()
	if _perf_counter != null:
		_perf_counter.hide()
	_clips = ClipPlayer.new()
	_clips.world = self
	add_child(_clips)
	return _clips


## The unit the server calls `id`, or null.
func unit(id: int):
	var u = _units.get(id)
	return u if is_instance_valid(u) else null


## Puts a kept Voyager in the state its row says, without dying or respawning.
func _settle_champion(c: Champion, row: Array) -> void:
	c.recall_left = -1.0
	c.beam_channel_left = 0.0
	c.respawn_left = 0.0
	# Timed effects are rebuilt by the events leading up to the landing.
	c.root_until = 0.0
	c.airborne_until = 0.0
	c.charged_until = 0.0
	c.remove_meta("spellblade_until")
	c.remove_meta("rhythm_until")
	c.remove_meta(MarkFx.META)
	# The roster names the spells used by then.
	c.seen_spells.clear()
	if row.is_empty() or int(row[6]) & DedicatedServer.FLAG_ALIVE == 0:
		c.alive = false
		c.hp = 0.0
	if c.is_dying():
		c._end_death_anim()


## Clear the previous picture before restoring recorded effects and rubble.
func _clear_effects() -> void:
	_samples.clear()
	_drop = null
	FloorMarks.clear()
	for n in get_children():
		if n is LastSeen:
			n.forget()
		elif n is BrushSway or n is SnowPrints:
			n.clear()
		if not n is Node3D or n is Camera3D or n is Unit or n is Jammer or _stage.has(n.get_instance_id()):
			continue
		if n is TowerRuin:
			continue
		# Freed at the end of the frame: until then it must not look for
		# units that are already gone.
		n.process_mode = Node.PROCESS_MODE_DISABLED
		n.hide()
		n.queue_free()


# ------------------------------------------------------------ match flow

func _on_match_over(winner_team: int) -> void:
	Game.match_time = net.final_match_seconds
	Game.end_match(winner_team)


## The server started the next match and gave us a champion again.
func _show_notice(text: String, col: Color) -> void:
	text = TeamColors.local_text(text, col)
	col = TeamColors.local_color(col)
	if _clips != null:
		# The HUD is hidden: the results show it.
		_clips.noticed.emit(text, col)
	elif _hud != null:
		_hud.notice(text, col)
	elif _spec_hud != null:
		_spec_hud.notice(text, col)


func _cancel_build() -> void:
	if is_instance_valid(_build_screen) and _build_screen.live():
		_build_screen.cancelled = true
		_finish_loading(_build_screen)
		_build_screen = null


func _on_welcomed(_champ_id: int, _team: int) -> void:
	_cancel_build()
	_reload_match()


var _cues_retired := false


func retire_match_state() -> void:
	super()
	if not _cues_retired:
		_cues_retired = true
		Audio.discard_match_cues()


func _exit_tree() -> void:
	if _effects_paused:
		_effects_paused = false
		child_entered_tree.disconnect(_freeze_effect)
		_frozen_modes.clear()
		_frozen_sounds.clear()
	super()
	# The detached world can outlive its connection for several frames.
	if is_instance_valid(net):
		for connection in get_incoming_connections():
			var source: Signal = connection.signal
			if source.get_object() == net and source.is_connected(connection.callable):
				source.disconnect(connection.callable)


## After the results, the server goes back to the lobby for the next draft.
func _on_lobby(info: Dictionary) -> void:
	if info.get("phase", "") == DedicatedServer.PHASE_LOBBY:
		_cancel_build()
		MatchLoading.leave_match(get_tree(), load(LOBBY_SCENE))


func _on_disconnected() -> void:
	_cancel_build()
	_back_to_menu("Lost Connection To The Server.")


func _on_ranked_over(message: String) -> void:
	_cancel_build()
	_back_to_menu(message)


## Leaves the server and goes to the main menu. If the menu can't be loaded
## (the game's files were replaced while it ran), stays connected, so the
## player can keep playing, shows why with Quit to Desktop, and returns false.
func _back_to_menu(notice: String) -> bool:
	var menu := LeavePrompt.menu_scene()
	if menu == null:
		push_error("ClientWorld: can't load %s to leave the match" % MENU_SCENE)
		if _leave == null:
			_leave = LeavePrompt.new()
			_leave.quit_action = func() -> void:
				if net != null:
					net.leave()
			_leave.tree_exited.connect(func() -> void: _leave = null)
			_leave.fail(((notice + "\n") if notice != "" else "") + LeavePrompt.FAIL_TEXT)
			add_child(_leave)
		return false
	if net != null:
		if net.queue_mode() != "" and not net.spectating and not net.replaying:
			RankedClient.instance(get_tree()).open_screen = net.queue_mode()
		net.leave()
	MainMenu.notice = notice
	MatchLoading.leave_match(get_tree(), menu)
	return true
