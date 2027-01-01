class_name NetChampion
extends Champion
## The player's own champion in an online match. It is a puppet (the server
## runs the real one), but PlayerController, the HUD, the shop and the talent
## picker talk to it exactly as they do offline: every order_* call is sent to
## the server instead of changing anything here. The answer shows up in the
## next snapshots, which net/client_world.gd copies onto this node.
##
## Holding right-click calls order_move every frame; moves are sent at most
## MOVE_SEND_RATE times a second (the newest point wins) so the server's order
## limit is never used up by steering.
##
## Movement is predicted: a move order starts walking this champion on
## screen at once, the same way the server will (Unit._move_toward, with the
## move speed the server reports), instead of waiting a round trip for the
## snapshot. Attack orders are predicted the same way: we walk toward the
## target until it is in range, as the server will. net/client_world.gd compares each snapshot with where we were
## drawn a round trip earlier and eases out any difference. Cooldowns also
## count down here between private updates, so an ability is ready on screen
## the moment the server will accept it.

const MOVE_SEND_RATE := 10.0

## Absolute server match time, restored even if the trigger cue was missed.
var module_ready_at := 0.0

## Enemy waves in the local collision neighborhood that can see this Voyager.
var collision_teams := 0

var net: DedicatedServer = null
## Base teleport (T, 5v5), from the server's private state: why it can't
## start now ("" if it can) and the destinations ({"pos", "label"}) to light
## on the minimap while picking.
var teleport_why := "Base Teleport is unavailable on this map"
var teleport_dests: Array = []
## Objective respawn timers our team knows (core/objective_timers.gd), from
## the server's private state, for the HUD.
var objective_timers: Array = []
## 5v5: the team buff strip from the server's private state
## (DedicatedServer._buff_state), drawn by ui/team_buff_bar.gd; {} elsewhere.
var team_buffs: Dictionary = {}
var walker_markers: Array = []
## Pair synergies from the server (Synergies.hud_rows), for the HUD.
var bond_rows: Array = []
var _pending_move = null    ## Vector3 waiting to be sent, or null.
var _move_wait := 0.0
## Where the last move order sent us (predicted locally), or null.
var predict_target = null
## Move speed after slows and haste, from the server's private state (-1
## until it arrives).
var server_move_speed := -1.0
## Predicted auto-attack wind-up (seconds left, -1 for none): starts the
## moment we are in range of our attack target, so the nose glow and attack
## swing don't wait a round trip. The server's own wind-up flags for those
## attacks are ignored until _swallow_until_usec, so each swing shows once.
var _pred_windup := -1.0
var _pred_started_usec := 0
var _swallow_until_usec := 0
## After a swing ends on our screen, the server is still a little behind
## with that same swing (about half a round trip). A move or cast sent before
## then would cancel the real hit there, so it is held until this time (usec);
## our screen still moves at once. See hold_left().
var _hold_until_usec := 0
## When we last gave an order that sets our attack target (move, attack,
## stop), so the server's copy of the target, which lags it by a round trip
## and any hold, doesn't take it back (see trusts_server_target).
var _ordered_usec := 0
## Longest we keep our own attack target over the server's after an order (s).
const TARGET_PATIENCE := 0.7
## How long our last move was held back after a swing (s), and until when
## (usec) that still matters: the server walks that much later than our
## screen, so reconciling compares it with where we were drawn that much
## earlier (see order_delay).
var _order_delay := 0.0
## A move clicked during a dash (m, null for none). The server ignores moves
## while it dashes us, so it is sent again the moment the dash ends instead
## of leaving us standing until the next click.
var _after_dash_move = null
## Attack-move given mid-dash: where to start the predicted walk once the
## dash ends (the server already has the order and starts it then too).
var _after_dash_amove = null
## Attack-move sent and not yet replaced by another order: net id of the
## target we had when we sent it, so only that stale target is distrusted
## (any other target the server reports is one the attack-move picked).
var _amove_old_id := -1
## Counts orders that replace an attack-move, so one held back after a swing
## (hold_left) isn't sent after a newer move, attack or stop.
var _amove_seq := 0
## True while an attack-move waits out hold_left() before it is sent.
var _amove_held := false
var _order_delay_until_usec := 0
## When we last turned ourselves (predicted move, chase, swing or cast), so
## the server's lagging facing doesn't turn us back (takes_server_facing).
var _faced_usec := 0
## Attack period measured from the server's own wind-ups (s, 0 until known),
## which includes attack speed buffs the client doesn't simulate.
var _server_period := 0.0
var _server_winding := false
var _server_windup_usec := 0
## Effect keys of casts we already drew ourselves -> when to stop expecting
## the server's echo (usec); see consume_predicted_fx.
var _predicted_fx := {}
var _sapper_recast_guard := {}
var _snag_prediction_until := 0.0
## Swings we already played the attack sound for -> when to stop expecting
## the server's echo of each (usec); see consume_attack_echo.
var _attack_echoes: Array = []
## The server's swing came first, so the one we are winding up was already
## heard and drawn: finish it in silence.
var _swing_heard := false
## Until when a Hot Mags we cast counts as on without the server's word (usec).
var _hot_mags_expected_usec := 0
## Until when (usec) the server's next attack event is the echo of a melee
## swing the model already finished; see consume_model_swing.
var _model_swung_until_usec := 0


func _process(delta: float) -> void:
	super._process(delta)
	if stow_left > 0.0:
		clear_move_intent()
		attack_target = null
		_cancel_predicted_swing()
	_move_wait = maxf(0.0, _move_wait - delta)
	if _pending_move != null and _move_wait <= 0.0:
		_flush_move()
	if _after_dash_move != null and not dashing:
		var p: Vector3 = _after_dash_move
		_after_dash_move = null
		order_move(p)
	if _after_dash_amove != null and not dashing:
		predict_target = walk_destination(_after_dash_amove)
		_after_dash_amove = null
	# Drop a local attack intent once the target is gone, so holding
	# right-click steers again.
	if attack_target != null and (not is_instance_valid(attack_target) or not attack_target.alive):
		attack_target = null
	_count_down(delta)
	_check_charge_answer()
	_measure_server_period()
	_predict_windup(delta)


## Times the server's wind-ups while we keep attacking, for _attack_period.
func _measure_server_period() -> void:
	var winding := _windup_left >= 0.0
	if winding and not _server_winding:
		var now := Time.get_ticks_usec()
		var gap := (now - _server_windup_usec) / 1000000.0
		if _server_windup_usec > 0 and gap > 0.15 and gap < 3.0:
			_server_period = gap if _server_period <= 0.0 else lerpf(_server_period, gap, 0.5)
		elif gap >= 3.0:
			# After a break the old cadence may be from a buff long gone.
			_server_period = 0.0
		_server_windup_usec = now
	_server_winding = winding


## Seconds between our swings: the server's measured cadence when we have
## one, else our attack speed.
func _attack_period() -> float:
	var own := 1.0 / maxf(0.1, current_attack_speed())
	if _server_period > 0.0 and Time.get_ticks_usec() - _server_windup_usec < 3000000:
		return clampf(_server_period, own * 0.5, own * 1.5)
	return own


## Starts or advances the predicted wind-up (see _pred_windup). Swings come
## no faster than our attack speed allows, as on the server.
func _predict_windup(delta: float) -> void:
	if knocked or pad_locked():
		_cancel_predicted_swing()
		return
	if _pred_windup >= 0.0:
		# Its end plays the swing (Champion._update_model sees the wind-up end).
		_pred_windup -= delta
		if _pred_windup < 0.0:
			var behind := net.round_trip_ms() / 2000.0 + 1.5 / float(maxi(1, Engine.physics_ticks_per_second))
			_hold_until_usec = Time.get_ticks_usec() + int(behind * 1000000.0)
			# The weapon follows through now. Waiting for the server's event would
			# pull it back first and then strike a second time.
			if model != null and model.melee_windup > 0.0 and not _swing_heard and not is_stunned() \
					and attack_target != null and is_instance_valid(attack_target):
				model.on_attack()
				_model_swung_until_usec = Time.get_ticks_usec() + int((net.round_trip_ms() / 1000.0 + 0.25) * 1000000.0)
			if attack_target != null and is_instance_valid(attack_target) and not StrafeKit.owns(self) and not _swing_heard:
				# Strafe plays the authoritative gun sound with its replicated tracer.
				# The swing's sound too, now; the server's echo of it is skipped.
				Audio.play_attack(self, projectile_speed > 0.0, bonus_next_attack > 0.0, global_position)
				if projectile_speed <= 0.0:
					AttackFx.swing(self, attack_target)
				_attack_echoes.append(Time.get_ticks_usec() + int((net.round_trip_ms() / 1000.0 + 0.4) * 1000000.0))
		return
	if attack_target == null or not attack_target.targetable or not alive or is_stunned() \
			or in_stasis() or dashing or channel_left > 0.0 or not in_attack_range(attack_target) or not attack_ready(attack_target):
		return
	var period := _attack_period()
	var now := Time.get_ticks_usec()
	if now - _pred_started_usec < int(period * 1000000.0):
		return
	_pred_started_usec = now
	_swing_heard = false
	_pred_windup = period * windup_fraction
	face_point(attack_target.global_position)
	_faced_usec = now
	_swallow_until_usec = now + int((period * windup_fraction + net.round_trip_ms() / 1000.0 + 0.15) * 1000000.0)


## Drops a predicted swing that hasn't landed yet (a move, stop, new target
## or cast cancels the wind-up on the server too), so the screen doesn't
## show a swing that never happens. The next swing may start at once, as the
## server's cancel_attack resets the attack timer.
func _cancel_predicted_swing() -> void:
	if _pred_windup >= 0.0:
		_pred_windup = -1.0
		_swallow_until_usec = 0
		_pred_started_usec = 0


## Seconds to hold an order that would cancel a swing the server hasn't
## finished yet (see _hold_until_usec); 0 if none.
func hold_left() -> float:
	return maxf(0.0, (_hold_until_usec - Time.get_ticks_usec()) / 1000000.0)


## Seconds the server's walk lags our screen beyond the round trip, because
## the send rate or an attack wind-up held our move.
## It lasts while that walk goes on, and a moment after it ends.
func order_delay() -> float:
	var now := Time.get_ticks_usec()
	if _order_delay <= 0.0:
		return 0.0
	if predict_target != null:
		var rtt := net.round_trip_ms() / 1000.0 if net != null else 0.0
		_order_delay_until_usec = now + int((rtt + _order_delay + 0.2) * 1000000.0)
	elif now > _order_delay_until_usec:
		_order_delay = 0.0
	return _order_delay


## True when the attack target in the server's private state (`server_id`,
## 0 for none) should replace ours. Not right after one of our own orders:
## until that order has reached the server (a round trip, plus any hold), the
## server still reports the old target, and taking it back would stop our
## walk mid-step after an attack. A private state update can also arrive
## late, so we wait up to TARGET_PATIENCE for the server to agree with us.
func trusts_server_target(server_id: int) -> bool:
	var ours := 0
	if attack_target != null and is_instance_valid(attack_target) and attack_target.has_meta("net_id"):
		ours = attack_target.get_meta("net_id")
	if server_id == ours:
		_ordered_usec = 0  # the server caught up with our order
		return true
	if _amove_old_id >= 0 and server_id != _amove_old_id:
		return true  # a target our attack-move picked up on the server
	return Time.get_ticks_usec() - _ordered_usec > int(TARGET_PATIENCE * 1000000.0)


## True when a snapshot's facing should turn us: we haven't turned ourselves
## lately (the server's facing lags ours by a round trip), or the server is
## moving us (a dash or knockback).
func takes_server_facing() -> bool:
	if dashing or knocked:
		return true
	if predict_target != null or _pred_windup >= 0.0 or can_predict_chase():
		return false
	var hold := int((net.round_trip_ms() / 1000.0 + 0.25) * 1000000.0)
	return Time.get_ticks_usec() - _faced_usec > hold


func is_winding_up() -> bool:
	if _pred_windup >= 0.0:
		return true
	if Time.get_ticks_usec() < _swallow_until_usec:
		return false  # the server's copy of a swing we already showed
	return super.is_winding_up()


## True (once) if the server's attack event is the echo of a swing whose
## sound we already played (see _predict_windup).
func consume_attack_echo() -> bool:
	var now := Time.get_ticks_usec()
	while not _attack_echoes.is_empty() and _attack_echoes[0] < now:
		_attack_echoes.pop_front()
	if _attack_echoes.is_empty():
		# Not one of ours yet: the server is ahead of us (it picked the target
		# itself, our dash ended later here, or the connection is very quick).
		# A swing we are winding up is this one, and our next one waits as long
		# as the server's.
		if not StrafeKit.owns(self):
			_swing_heard = _pred_windup >= 0.0
			_pred_started_usec = now - int((_attack_period() * windup_fraction + net.round_trip_ms() / 2000.0) * 1000000.0)
		return false
	_attack_echoes.pop_front()
	return true


## True (once) if the server's attack event is the echo of a melee swing our
## model already finished (see _predict_windup).
func consume_model_swing() -> bool:
	var ours := Time.get_ticks_usec() < _model_swung_until_usec
	_model_swung_until_usec = 0
	return ours


## True (once) if the server's cast effect `st` is the echo of a cast we
## already drew when we sent it, so the client draws it only once.
func consume_predicted_fx(st: String) -> bool:
	var until: int = _predicted_fx.get(st, 0)
	if until == 0:
		return false
	_predicted_fx.erase(st)
	return Time.get_ticks_usec() < until


## Puppets don't simulate, so count cooldowns down between private updates
## (each update sets them to the server's values again).
func _count_down(delta: float) -> void:
	alert_time = maxf(0.0, alert_time - delta)
	for k in inactive_cooldowns:
		inactive_cooldowns[k] = maxf(0.0, inactive_cooldowns[k] - delta)
	for k in cooldowns:
		cooldowns[k] = maxf(0.0, cooldowns[k] - delta)
	for i in spell_cooldowns.size():
		spell_cooldowns[i] = maxf(0.0, spell_cooldowns[i] - delta)
	# The Drone Druid: Q cooldowns of the broods he isn't in keep ticking.
	if data != null and not data.brood_variants.is_empty():
		for i in druid_q_cooldowns.size():
			if i != druid_brood:
				druid_q_cooldowns[i] = maxf(0.0, druid_q_cooldowns[i] - delta)
	# The passive's cooldown shade and stack timer bar on the HUD.
	passive_cooldown_left = maxf(0.0, passive_cooldown_left - delta)
	passive_stack_left = maxf(0.0, passive_stack_left - delta)
	if inventory != null:
		for k in inventory.active_cooldowns:
			inventory.active_cooldowns[k] = maxf(0.0, inventory.active_cooldowns[k] - delta)


func current_move_speed() -> float:
	return server_move_speed if server_move_speed >= 0.0 else super.current_move_speed()


## True when a move order would be walking us right now on the server.
func can_predict_move() -> bool:
	return predict_target != null and alive and attack_target == null and not dashing and not Game.paused \
		and not is_stunned() and not in_stasis() and channel_left <= 0.0 and recall_left < 0.0 \
		and move_speed > 0.0 and not _held_in_place() and not KitZone.shifts(self)


## Roots, taunts and Transfer Orbit's wind-up hold us on the server, so the
## client must not walk ahead either (it would snap back on reconcile).
## A puppet only has the taunt flag (taunt_by stays null), not is_taunted().
func _held_in_place() -> bool:
	return pad_locked() or carry != null or fright_time > 0.0 or stow_left > 0.0 or knocked or is_rooted() or taunt_time > 0.0 or orbit_windup > 0.0 or alert_time > 0.0 or hard_over_winding() or beam_channel_left > 0.0


## True when an attack order would be walking us toward its target right now
## on the server (Unit._simulate chases until in range).
func can_predict_chase() -> bool:
	return attack_target != null and is_instance_valid(attack_target) and attack_target.alive \
		and alive and not dashing and not is_stunned() and not in_stasis() and not Game.paused \
		and channel_left <= 0.0 and recall_left < 0.0 and move_speed > 0.0 \
		and not _held_in_place() and not is_winding_up() and not in_attack_range(attack_target)


## One frame of the predicted chase toward attack_target, so a right-click on
## an enemy starts walking at once instead of a round trip later.
func predict_chase_step(delta: float) -> void:
	_move_toward(attack_target.global_position, delta)


## One frame of the predicted walk toward predict_target.
func predict_step(delta: float) -> void:
	if Game.flat_dist(global_position, predict_target) < 0.08:
		predict_target = null
		return
	_move_toward(predict_target, delta)


func _flush_move() -> void:
	net.send_move(_pending_move)
	_pending_move = null
	_move_wait = 1.0 / MOVE_SEND_RATE


func order_move(p: Vector3) -> void:
	if pad_locked() or stow_left > 0.0:
		return
	if jump_time > 0.0 and (geyser != null or DrogueKit.owns(self)):
		return
	if not alive or orbit_windup > 0.0 or alert_time > 0.0 or hard_over_winding():
		return
	if beam_channel_left > 0.0:
		_order_delay = 0.0
		# Channeling a beam roots us: the move steers the beam on the server,
		# so nothing walks here.
		_pending_move = Game.clamp_to_map(p)
		predict_target = null
		if _move_wait <= 0.0:
			_flush_move()
		return
	attack_target = null
	_amove_old_id = -1
	_amove_seq += 1
	_amove_held = false
	_after_dash_amove = null
	_ordered_usec = Time.get_ticks_usec()
	_cancel_predicted_swing()
	_pending_move = Game.clamp_to_map(p)
	if not dashing:
		predict_target = null if knocked else walk_destination(_pending_move)
		recall_left = -1.0  # a move cancels recall on the server too
		_after_dash_move = null
	else:
		_after_dash_move = _pending_move
	# Moving right after a swing: walk now on screen, but let the server
	# land that swing before the move reaches it.
	_move_wait = maxf(_move_wait, hold_left())
	_order_delay = _move_wait if predict_target != null else 0.0
	_order_delay_until_usec = _ordered_usec + int((_order_delay + 0.5) * 1000000.0)
	if _move_wait <= 0.0:
		_flush_move()


func order_attack(t) -> void:
	if pad_locked() or stow_left > 0.0:
		return
	if not alive or t == null or not t.has_meta("net_id"):
		return
	_order_delay = 0.0
	_pending_move = null
	predict_target = null
	if beam_channel_left > 0.0:
		# The server uses the target to aim the beam without starting a chase.
		net.send_attack(t.get_meta("net_id"))
		return
	_after_dash_move = null
	_after_dash_amove = null
	_amove_old_id = -1
	_amove_seq += 1
	_amove_held = false
	if t != attack_target:
		_cancel_predicted_swing()
	attack_target = t
	_ordered_usec = Time.get_ticks_usec()
	net.send_attack(t.get_meta("net_id"))


## Attack-move: the server walks us to `p` and picks the targets on the way
## (Champion.order_attack_move). Here we start the predicted walk, or, when
## an enemy is already in attack range, take the same target the server's
## first attack-move tick will pick (attack_move_candidate), so we don't walk
## off on screen while the server stands and attacks. Later targets arrive
## with private state (trusts_server_target).
func order_attack_move(p: Vector3) -> void:
	if pad_locked() or stow_left > 0.0:
		return
	if jump_time > 0.0 and (geyser != null or DrogueKit.owns(self)):
		return
	if not alive or orbit_windup > 0.0 or alert_time > 0.0 or hard_over_winding() or beam_channel_left > 0.0:
		return
	_order_delay = 0.0
	var ours := 0
	if attack_target != null and is_instance_valid(attack_target) and attack_target.has_meta("net_id"):
		ours = attack_target.get_meta("net_id")
	_amove_old_id = ours
	_amove_seq += 1
	_amove_held = false
	_pending_move = null
	_after_dash_move = null
	_ordered_usec = Time.get_ticks_usec()
	var dest := Game.clamp_to_map(p)
	var pick = null
	# Hot Mags keeps walking past enemies, so there is no target to stand for.
	if not knocked and not dashing and scatter_time <= 0.0 and not _shoots_walking():
		pick = attack_move_candidate()
		if pick != null and not pick.has_meta("net_id"):
			pick = null
	_cancel_predicted_swing()  # the server's order_move cancels the wind-up
	attack_target = pick
	if dashing:
		_after_dash_amove = dest
	elif knocked or pick != null:
		predict_target = null
		recall_left = -1.0  # it cancels recall on the server too
	else:
		predict_target = walk_destination(dest)
		recall_left = -1.0
	# Right after a swing: let the server land it before the attack-move
	# (which cancels a wind-up there) reaches it, as moves and casts do.
	var held := hold_left()
	if held <= 0.0:
		net.send_attack_move(dest)
		return
	# Only a predicted walk lags the server by the hold; a standing attack
	# or a dash leaves no delay for the next order to inherit.
	if predict_target != null and not dashing:
		_order_delay = held
		_order_delay_until_usec = Time.get_ticks_usec() + int((held + 0.5) * 1000000.0)
	var seq := _amove_seq
	_amove_held = true
	get_tree().create_timer(held).timeout.connect(func() -> void:
		if net != null and seq == _amove_seq:
			_amove_held = false
			net.send_attack_move(dest))


## Strafe's Hot Mags as we expect it on the server: on from the moment we cast
## it, since the attack-move often follows before the server has answered.
func _shoots_walking() -> bool:
	return StrafeKit.shoots_walking(self) or Time.get_ticks_usec() < _hot_mags_expected_usec


func clear_move_intent() -> void:
	_drop_held_attack_move()
	_order_delay = 0.0
	_pending_move = null
	predict_target = null
	_after_dash_move = null
	_after_dash_amove = null


func _clear_stop_intent() -> void:
	clear_move_intent()
	_amove_old_id = -1
	_amove_seq += 1
	_amove_held = false
	attack_target = null
	_ordered_usec = Time.get_ticks_usec()
	_cancel_predicted_swing()


func stop() -> void:
	if pad_locked():
		return
	_clear_stop_intent()
	if net != null:
		net.send_stop()


## A cast or charge the server will run replaces an attack-move still held
## after a swing: never send it, and stop the walk we predicted for it.
func _drop_held_attack_move() -> void:
	if not _amove_held:
		return
	_amove_held = false
	_amove_seq += 1
	_after_dash_amove = null
	_amove_old_id = -1
	predict_target = null
	_order_delay = 0.0
	# The target it picked never reached the server: let the server's own
	# target through again at once.
	attack_target = null
	_ordered_usec = 0


var pending_brood_shift := 0
## A held swing can delay sending a predicted cast. Assign its sequence number
## on transmission so the reliable channel and acknowledgements share an order.
var _charge_sequence := 0
var _pending_charge_casts: Array[Dictionary] = []


func _send_predicted_cast(key: String, point: Vector3, shift_request: int, pending: Dictionary) -> void:
	if net == null:
		return
	if not pending.is_empty():
		_charge_sequence = maxi(_charge_sequence + 1, Time.get_ticks_usec())
		pending.seq = _charge_sequence
	net.send_cast(key, point, shift_request, pending.get("seq", 0))


## Keys whose local count and recharge clock still include unconfirmed input.
func pending_charge_keys(ack: int) -> Dictionary:
	var keys := {}
	for i in range(_pending_charge_casts.size() - 1, -1, -1):
		var request := _pending_charge_casts[i]
		if request.seq > 0 and request.seq <= ack:
			_pending_charge_casts.remove_at(i)
		else:
			keys[request.key] = true
	return keys


func cast(key: String, target_point: Vector3) -> bool:
	if not can_cast(key):
		return false
	if can_leave_carry() or _kit_recast_open(key):
		# Let out, or a kit's second press: the server draws what happens.
		net.send_cast(key, target_point)
		return true
	_cancel_predicted_swing()
	var surfacing := shark != null and shark.ready_to_surface(self)
	var a: AbilityData = inactive_abilities[key] if surfacing else abilities.get(key)
	if a != null and (_starts_charge(key) if not surfacing else a.is_charged()):
		return begin_charge(key, target_point)
	var recasting: bool = not surfacing and _recast_until.get(key, 0.0) > Game.match_time
	if a != null and a.kind == "snag" and not recasting:
		if Game.match_time < _snag_prediction_until:
			return false
		_snag_prediction_until = Game.match_time + hold_left() + net.round_trip_ms() / 1000.0 + a.cast_range / a.speed
	if a != null and not recasting and AbilityRunner.why_no_target(self, a, target_point) != "":
		# The server refuses this one too (an ally-only cast with no ally in
		# range): send it so it answers with its notice, but draw nothing.
		net.send_cast(key, target_point)
		return true
	if a.is_mobility() or (_recast_until.get(key, 0.0) > Game.match_time and a.recast_moves_caster()):
		clear_move_intent()
	else:
		_drop_held_attack_move()
	var shift_request := 0
	if a.kind == "brood_shift":
		shift_request = maxi(1, Time.get_ticks_usec())
		pending_brood_shift = shift_request
	var pending := {}
	if a.charges > 1 and not a.is_burst():
		pending = {"key": key, "seq": 0}
		_pending_charge_casts.append(pending)
	var wait := hold_left()
	if wait > 0.0:
		# Right after a swing: let the server land it first (see hold_left).
		get_tree().create_timer(wait).timeout.connect(_send_predicted_cast.bind(key, target_point, shift_request, pending))
	else:
		_send_predicted_cast(key, target_point, shift_request, pending)
	if a.kind in ["shaped_charge", "blast_mat"]:
		_sapper_recast_guard[key] = Time.get_ticks_usec() + int((wait + net.round_trip_ms() / 1000.0 + 0.25) * 1000000)
	if recasting and a.kind in ["shaped_charge", "blast_mat", "escape_velocity"]:
		_recast_until.erase(key)
		return true
	if recasting and DedicatedServer.own_recast(self, key):
		# One free second cast. A refusal restores the window from private state.
		_recast_until.erase(key)
		return true
	if surfacing or (recasting and a.kind in ["snag", "javelin_of_jarvis", "breakout"]):
		return true # The server sends the form change or recast effect.
	if recasting and a.kind == "undock":
		return true # Rejoin: the server sends the blink; R's cooldown keeps running.
	_show_cast(key, target_point)
	# Turn toward the aim at once, as the server will, so the cast reads
	# as answered before the snapshot comes back.
	var facing := target_point
	if a.kind == "drawbar" and coupler != null:
		var linked = coupler.draw_pick(self, target_point)
		if is_instance_valid(linked):
			facing = linked.global_position
	if not is_stunned() and not dashing and Game.flat_dist(global_position, facing) > 0.1:
		face_point(facing)
		_faced_usec = Time.get_ticks_usec()
	return true


# ------------------------------------------------- hold-to-charge abilities
# The server runs the charge (Champion.begin_charge); here we only show it
# the moment the key goes down and send the press and the release. The
# server answers with charge_start (it accepted the press) and charge_end
# (it fired or dropped it), through server_charge_event(). If it refuses the
# press (no charge_start within a round trip and a half), the charge we show
# is dropped. A release before the server's answer only shows the cast once
# the server says it fired, so a refused charge never draws a cast.

## Seconds past a round trip to wait for the server's charge_start.
const CHARGE_ANSWER_GRACE := 0.5
## When we sent the press (usec), and whether the server accepted it.
var _charge_sent_usec := 0
var _charge_aim_sent_usec := 0
var _charge_confirmed := false
var _held_charge := {}
## Completed taps still waiting for the swing, in input order.
var _held_taps: Array[Dictionary] = []
## A release sent before the server's answer: [key, point], or [].
var _release_unconfirmed: Array = []


func begin_charge(key: String, target_point: Vector3, _hold := -1.0) -> bool:
	if charging_key != "" or not abilities.has(key) or not can_cast(key):
		return false
	_drop_held_attack_move()
	charging_key = key
	charge_held = 0.0
	charge_point = target_point
	_charge_sent_usec = Time.get_ticks_usec()
	_charge_confirmed = false
	_release_unconfirmed = []
	# Keep press and release in order when the last swing is still
	# winding up on the server. Prediction and audio start immediately.
	var wait := hold_left()
	if wait > 0.0:
		_held_charge = {"key": key, "point": target_point}
		get_tree().create_timer(wait).timeout.connect(_send_held_charge.bind(_held_charge))
	else:
		# The hold can expire before the timer runs at the end of the frame.
		_send_taps()
		net.send_cast(key, target_point)
	Audio.play_charge(self, key)
	return true


func _send_held_charge(order: Dictionary) -> void:
	if net == null or order.is_empty():
		return
	if order.has("release"):
		_send_taps(order)
	elif is_same(order, _held_charge):
		_send_taps()
		_held_charge = {}
		_charge_sent_usec = Time.get_ticks_usec()
		net.send_cast(order.key, order.point)


func _send_taps(through: Dictionary = {}) -> void:
	while not _held_taps.is_empty():
		var tap: Dictionary = _held_taps.pop_front()
		_charge_sent_usec = Time.get_ticks_usec()
		net.send_cast(tap.key, tap.point)
		net.send_release_charge(tap.key, tap.release)
		tap.clear()  # its timer may still be pending
		if is_same(tap, through):
			break


func update_charge_aim(point: Vector3) -> void:
	super.update_charge_aim(point)
	if not _held_charge.is_empty():
		_held_charge.point = point
		return
	var now := Time.get_ticks_usec()
	if net != null and charging_key != "" and now - _charge_aim_sent_usec >= 100000:
		_charge_aim_sent_usec = now
		net.rpc_charge_aim.rpc_id(1, charging_key, Vector2(point.x, point.z))


func release_charge(target_point = null) -> bool:
	if charging_key == "":
		return false
	var key := charging_key
	var p: Vector3 = target_point if target_point is Vector3 else charge_point
	charging_key = ""
	charge_held = 0.0
	Audio.stop_charge(self)
	if _held_charge.is_empty():
		net.send_release_charge(key, p)
	else:
		_held_charge["release"] = p
		_held_taps.append(_held_charge)
		_held_charge = {}
	if _charge_confirmed:
		if not abilities[key].hold_is_free() or can_spend(key):
			_show_cast(key, p)
	else:
		# Not accepted yet: show the cast when the server says it fired.
		_release_unconfirmed = [key, p]
	if not is_stunned() and not dashing and Game.flat_dist(global_position, p) > 0.1:
		face_point(p)
		_faced_usec = Time.get_ticks_usec()
	return true


func cancel_charge() -> void:
	_held_charge.clear()
	charging_key = ""
	charge_held = 0.0
	_release_unconfirmed = []
	Audio.stop_charge(self)


## Drops a charge (or a waiting release) the server never accepted.
func _check_charge_answer() -> void:
	if not _held_charge.is_empty() or not _held_taps.is_empty() or _charge_confirmed or (charging_key == "" and _release_unconfirmed.is_empty()):
		return
	var wait := (net.round_trip_ms() / 1000.0 if net != null else 0.2) + CHARGE_ANSWER_GRACE
	if Time.get_ticks_usec() - _charge_sent_usec > int(wait * 1000000.0):
		cancel_charge()


## The server's charge_start (it accepted our press) or charge_end (it fired
## by itself at full charge, fired our release, or a stun or silence dropped
## it) for us.
func server_charge_event(ev: Dictionary) -> void:
	var key := str(ev.get("key", ""))
	if ev.get("e", "") == "charge_start":
		if charging_key == key or (not _release_unconfirmed.is_empty() and _release_unconfirmed[0] == key):
			_charge_confirmed = true
		return
	if ev.get("e", "") != "charge_end":
		return
	var fired: bool = ev.get("fired", false)
	if not _release_unconfirmed.is_empty() and _release_unconfirmed[0] == key:
		var p: Vector3 = _release_unconfirmed[1]
		_release_unconfirmed = []
		if fired and (not abilities[key].hold_is_free() or can_spend(key)):
			_show_cast(key, p)
		return
	if charging_key == "" or charging_key != key:
		return
	charging_key = ""
	charge_held = 0.0
	Audio.stop_charge(self)
	# Held all the way: a free hold spends nothing, and the kit draws it.
	if fired and not abilities[key].hold_is_free():
		_show_cast(key, charge_point)


## A cast we just sent, drawn now instead of a round trip later: the cast
## animation and effect play and the cooldown starts. The server's answer
## then corrects the cooldown (a refused cast comes back ready), and its echo
## of the effect is skipped (consume_predicted_fx).
func _show_cast(key: String, target_point: Vector3) -> void:
	var a: AbilityData = abilities.get(key)
	if a == null:
		return
	if a.burst_window > 0.0:
		mana -= burst_mana_cost(key, a)
	if a.is_burst():
		_spend_burst(key, a)
	elif a.charges > 1:
		_spend_charge(key, a)
	elif a.kind != "snag" and not (a.kind in ["paint", "stow", "breakout"] and _recast_until.get(key, 0.0) > Game.match_time):
		# (A Paint recast doesn't restart the cooldown, as on the server.)
		cooldowns[key] = cooldown_after_haste(a)
	if a.kind in ["shaped_charge", "blast_mat"]:
		_recast_until[key] = Game.match_time + a.recast_window
	if a.kind == "paint" and a.recast_window > 0.0:
		# Paint: open the recast window now; the server's private state corrects it.
		if _recast_until.get(key, 0.0) <= Game.match_time:
			_recast_until[key] = Game.match_time + a.recast_window
			payload_paint_left = maxi(a.paint_spots - 1, 0)
		else:
			payload_paint_left = maxi(payload_paint_left - 1, 0)
			if payload_paint_left <= 0:
				_recast_until.erase(key)
	if a.kind == "hot_mags":
		_hot_mags_expected_usec = Time.get_ticks_usec() + int((hold_left() + net.round_trip_ms() / 1000.0 + 0.25) * 1000000.0)
	if a.kind == "brood_shift":
		DroneDruidKit.shift(self, (druid_brood + 1) % 3)
	if kit != null:
		kit.cast_shown(key)
	if zerus != null:
		# Let the server's form transition select the cast sound and effects.
		return
	if model != null:
		model.cast_key = key
		model.on_cast(a.kind)
		model.aim_cast(a, global_position, target_point)
	# Heard now too; the server's echo of the cast is skipped (consume_predicted_fx).
	Audio.play_cast(self, key, a.kind, global_position, FxDirector.burst_info(self, a, key) if a.burst_window > 0.0 else {})
	_predicted_fx[FxCatalog.key_for(self, a)] = Time.get_ticks_usec() + int((net.round_trip_ms() / 1000.0 + 0.5) * 1000000.0)
	if AbilityFx.enabled():
		var ev := FxDirector.describe("cast", self, global_position, {"ability": a, "key": key, "point": target_point})
		FxDirector.play(ev, true)  # The model already posed above.


func sync_sapper_recast(key: String, until: float) -> void:
	# A snapshot emitted before the order can otherwise undo either tap.
	if _sapper_recast_guard.get(key, 0) > Time.get_ticks_usec():
		return
	_sapper_recast_guard.erase(key)
	if until > Game.match_time:
		_recast_until[key] = until
	else:
		_recast_until.erase(key)


func use_active(index: int, target_point: Vector3) -> bool:
	if not can_use_active(index):
		return false
	net.send_use_active(index, target_point)
	return true


## D / F: the server checks again and answers with a notice if it did nothing.
func use_spell(index: int, target_point: Vector3) -> bool:
	last_spell_error = why_cannot_spell(index)
	if last_spell_error != "":
		return false
	if spells[index].id == "relay_transit":
		_clear_stop_intent()
	elif spells[index].id == "jump_drive":
		clear_move_intent()
	net.send_use_spell(index, target_point)
	return true


func order_level_ability(key: String) -> bool:
	if not can_level_ability(key):
		return false
	net.send_level_ability(key)
	return true


func order_pick_talent(index: int) -> bool:
	if pending_talent_tier() == null:
		return false
	net.send_pick_talent(index)
	return true


func order_stat_point(index: int) -> bool:
	if not can_buy_stat_point(index):
		return false
	net.send_stat_point(index)
	return true


func can_bump_enemy_wave(enemy_team: int) -> bool:
	return (collision_teams & (1 << enemy_team)) != 0


func order_forge_pick(index: int) -> bool:
	if index < 0 or index >= forge_offer.size():
		return false
	net.send_forge_pick(index)
	return true


func order_buy(item_id: String) -> bool:
	var item := Shop.get_item(item_id)
	if item == null or not Shop.can_buy(self, item):
		return false
	net.send_buy(item_id)
	return true


func order_sell(slot: int) -> bool:
	if not Shop.can_sell(self, slot):
		return false
	net.send_sell(slot)
	return true


func order_undo() -> bool:
	if not Shop.can_undo(self):
		return false
	net.send_undo()
	return true


func order_swap_slots(a: int, b: int) -> bool:
	if inventory == null or a == b or a < 0 or b < 0 or a >= Inventory.ITEM_SLOTS or b >= Inventory.ITEM_SLOTS:
		return false
	if inventory.get_slot(a) == null and inventory.get_slot(b) == null:
		return false
	net.send_swap_slots(a, b)
	return true


func order_use_consumable(item_id: String) -> bool:
	var it := Shop.get_item(item_id)
	if it == null or inventory == null or inventory.why_cannot_use(it) != "":
		return false
	net.send_use_consumable(item_id)
	Game.emit_fx("consumable_use", self, null, {"item": it})
	return true


func order_place_ward(p: Vector3) -> bool:
	if not alive or inventory == null or inventory.ward_item() == null or inventory.ward_charges <= 0:
		return false
	net.send_place_ward(p)
	return true


func order_place_null_buoy(p: Vector3, item_id: String) -> bool:
	var it := Shop.get_item(item_id)
	if it == null or inventory == null or inventory.why_cannot_use(it) != "":
		return false
	net.send_place_null_buoy(p, item_id)
	return true


## F5..F8 (5v5): ask the server to start team buff `index`. It answers with
## a notice if it didn't start.
func order_team_buff(index: int, point := Vector3.INF, lane_index := -1) -> void:
	if alive:
		net.send_team_buff(index, point, lane_index)


## 5: ask the server to fire our relic's active. Checked here first so the
## usual reasons (no relic, passive, cooldown) show at once; the server
## checks again and answers with a notice if it still didn't fire.
func order_relic_active() -> String:
	var why := ""
	if relic == null:
		why = "No relic yet: win one at the Relay Gate"
	elif not relic.active:
		why = "%s is passive" % relic.display_name
	elif relic_ready_at > Game.match_time:
		why = "%s is on cooldown (%d s)" % [relic.display_name, ceili(relic_ready_at - Game.match_time)]
	if why == "":
		net.send_relic_active()
	return why


## Sends the relic pick; the private state then shows the relic.
func order_pick_relic(index: int) -> bool:
	if not relic_choice_pending or relic_loadout.is_empty():
		return false
	net.send_pick_relic(index)
	relic_choice_pending = false  # hide the picker now; the server confirms
	return true


func start_recall() -> void:
	if pad_locked():
		return
	if alive and not is_recalling():
		_clear_stop_intent()
		net.send_recall()


## T then a click (5v5): base teleport to the destination nearest `p`. The
## server checks it and answers with a notice if it didn't start.
func order_base_teleport(p: Vector3) -> void:
	if pad_locked():
		return
	if alive:
		_clear_stop_intent()
		net.send_base_teleport(p)


## G (5v5): recapture a ruin or pick up the salvage. The server checks range
## and gold and answers with a notice if it didn't work.
func order_interact() -> void:
	if pad_locked():
		return
	if alive:
		_clear_stop_intent()
		net.send_interact()
