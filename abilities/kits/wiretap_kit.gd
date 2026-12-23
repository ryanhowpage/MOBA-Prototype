class_name WiretapKit
extends VoyagerKit
## Wiretap, the Tape Machine. It records the ultimate of an enemy Voyager that
## goes off near it and plays it back once as its own. An enemy's Q, W or E
## leaves a Sound Bite instead, which the next Say Again to hit a Voyager uses.
##
## A held recording takes Playback's place in the R slot: a copy of the
## recorded ultimate with Playback's rank, cooldown, mana and share, its KIN
## scaling turned into NRG. Aiming, holding to charge, bots and clients then
## treat it as the ability it is, and the metas "fx_key" and "icon_id" keep its
## owner's effects and icon. With nothing recorded R is Playback's own static.

## Every ultimate that can be recorded: those that run on shared ability code
## with any caster. A recording is sent to clients as its place in this list,
## and Playback's tooltip names the same Voyagers (tests/wiretap_smoke.gd
## checks that and casts each one).
const CAN_RECORD := ["accretor", "albedo", "ansible", "astronaut", "ballast", "beepis", "bivouac", "bloom", "breach", "bulkhead",
	"capcom", "chorus", "cinder", "coil", "comet", "cordon", "corona", "corvid", "crucible", "drogue",
	"drydock", "equinox", "flashpoint", "glass", "gyre", "hush", "ion", "keel", "kessler", "kite",
	"lagrange", "lodestar", "lumen", "magnetar", "meridian", "mirage", "monolith", "null", "orrery", "parsec",
	"payload", "perihelion", "photon", "quasar", "redshift", "regolith", "rime", "rivet", "roche", "rover",
	"salvor", "shear", "spall", "summit", "tachyon", "truss", "vesper", "vigil", "wane"]
## What Playback's share changes: damage, healing and shields.
const SHARED_FIELDS := ["damage", "ap_ratio", "resist_ratio", "pace_ratio", "max_hp_ratio", "target_max_hp_ratio", "missing_hp_ratio",
	"bonus_hp_damage", "bonus_hp_ratio", "self_shield", "self_shield_ap_ratio", "self_shield_hp_ratio", "self_shield_per_target",
	"burn_flat", "trail_dps", "line_burst", "line_burst_ap_ratio", "line_burst_pace_ratio", "crate_heal", "crate_shield", "crate_per_rank",
	"dome_hp", "dome_hp_per_rank", "dome_hp_ratio", "ring_heal_pct", "shatter_cap", "shatter_ap_ratio", "replay_share", "scales_rate", "lifesteal_buff_pct"]
## Playback is spent once, so what would hand its cooldown back or let it be
## pressed again stays with the original.
const ONE_USE := {"burst_window": 0.0, "burst_gap": 0.0, "charges": 1, "takedown_reset_window": 0.0, "refund_on_hit": 0.0, "refund_on_kill": 0.0,
	"takedown_refund": 0.0, "refresh_on_takedown": 0.0, "kill_reset": false, "reset_on_takedown": false, "recast_window": 0.0, "replant_window": 0.0}
## Two Tracks: how long the first press waits for a second one.
const DOUBLE_PRESS := 0.3

static var _ultimates := {}

## Voyager ids of the ultimates held, oldest first, and which one plays next.
var recordings: Array[String] = []
var active := 0
## A Sound Bite waits for Say Again, and the match time the next can be taken.
var bite := false
var bite_ready_at := 0.0
## Match time when Fast Forward runs out.
var fast_until := 0.0
## Playback as its ranks and talents make it, without a recording in its place.
var _own: AbilityData
## Two Tracks: when R was pressed and where, while a second press may follow.
var _pressed_at := -1.0
var _press_point := Vector3.ZERO
## The first press ran out: put the recording in the slot and play it.
var _playing := false
## A bot never needs the wait: it always has the next recording in the slot.
var _is_bot := false


static func can_record(id: String) -> bool:
	return CAN_RECORD.has(id)


## Voyager `id`'s ultimate as its data has it.
static func ultimate_of(id: String) -> AbilityData:
	if not _ultimates.has(id):
		for a in load("res://data/%s.tres" % id).abilities:
			if a.key == "R":
				_ultimates[id] = a
	return _ultimates[id]


# --------------------------------------------------------------- recording

func voyager_cast(who: Champion, a: AbilityData, _point: Vector3) -> void:
	if not a.key in ["Q", "W", "E", "R"] or who.team == c.team or who.data == null or Game.flat_dist(c.global_position, who.global_position) > pnum("reach") or not Game.can_see(c.team, who):
		return
	if a.key != "R":
		_take_bite(who)
		return
	var id := who.data.id()
	if can_record(id):
		record(id)
		moment("passive", "passive", who, Vector3.INF, {"n": CAN_RECORD.find(id), "dur": pnum("sign")})
	else:
		moment("blocked", "passive", who, Vector3.INF, {"dur": pnum("sign")})


## A basic ability leaves one Sound Bite, at most every "bite_gap" seconds.
func _take_bite(who: Champion) -> void:
	if bite or Game.match_time < bite_ready_at:
		return
	bite = true
	bite_ready_at = Game.match_time + pnum("bite_gap")
	moment("bite", "passive", who)


## Say Again hit a Voyager, with its pulse or a repeat: the Sound Bite goes too.
func ability_hit(t) -> void:
	var by = Unit.pending_hit_ability
	if not bite or not t is Champion or not t.alive or not by is AbilityData or by.key != "Q":
		return
	bite = false
	moment("bite_hit", "passive", t)
	t.take_damage_as(c.data.passive, pnum("bite") + pnum("bite_nrg") * c.ability_power, c, Unit.DMG_ENERGY)


## Puts `id`'s ultimate on tape. The newest one plays next and pushes out the oldest.
func record(id: String) -> void:
	recordings.erase(id)
	recordings.append(id)
	while recordings.size() > maxi(1, int(pnum("tracks"))):
		recordings.pop_front()
	active = recordings.size() - 1
	_pressed_at = -1.0
	_sync_slot()


## `id`'s ultimate as Playback plays it now.
func copy_of(id: String) -> AbilityData:
	var from := ultimate_of(id)
	var a := from.at_rank(maxi(1, c.ability_rank("R")))
	a.key = "R"
	a.display_name = "Playback: " + from.display_name
	a.cooldown = _own.cooldown
	a.mana_cost = _own.mana_cost
	# Playback's tooltip reads its own numbers from whatever is in the slot.
	a.kit_nums = _own.kit_nums
	a.ap_ratio += a.ad_ratio + a.bonus_ad_ratio
	a.ad_ratio = 0.0
	a.bonus_ad_ratio = 0.0
	a.attack_crit = false
	for field in ONE_USE:
		a.set(field, ONE_USE[field])
	var share := _own.num("share") * (1.0 + _own.num("more"))
	for field in SHARED_FIELDS:
		a.set(field, a.get(field) * share)
	a.set_meta(&"fx_key", id + ":R")
	return a


## Keeps the R slot in line with what is on tape. Runs on clients too.
func _sync_slot() -> void:
	var now: AbilityData = c.abilities.get("R")
	if now == null:
		return
	if not now.has_meta(&"tape"):
		_own = now
	if _own == null or _slot_busy():
		return
	var next := recordings[active] if active < recordings.size() else ""
	var swap := next != "" and (recordings.size() == 1 or _is_bot or _playing)
	var want := "" if next == "" else next + (" plays" if swap else " waits")
	if str(now.get_meta(&"tape", "")) == want:
		return
	if want == "":
		c.abilities["R"] = _own
		return
	var a: AbilityData = copy_of(next) if swap else _own.duplicate()
	a.set_meta(&"tape", want)
	a.set_meta(&"icon_id", next + "_r")
	c.abilities["R"] = a


## While an ultimate from the slot is still being held, charged or flown.
func _slot_busy() -> bool:
	return c.is_charging() or c.dashing or c.orbit_windup > 0.0 or c.beam_channel_left > 0.0


# ----------------------------------------------------------------- casting

func cast(a: AbilityData, point: Vector3, dir: Vector3) -> void:
	match a.key:
		"Q":
			_run(a, "skillshot", point)
			var echo := Echo.new()
			echo.kind = "echo"
			echo.radius = a.width
			echo.dir = dir
			echo.pulse = _as_kind(a, "skillshot")
			echo.shares.append(1.0 + a.num("loud"))
			if a.num("third") > 0.0:
				echo.shares.append(a.num("third") * (1.0 + a.num("loud")))
			echo.gap = a.num("fast_echo") if fast_until > Game.match_time else a.num("echo")
			echo.next = echo.gap
			echo.place(c, c.global_position, echo.gap * echo.shares.size() + 0.5)
		"W":
			_run(a, "area", point)
		"E":
			c.apply_haste(a.move_speed_pct, 0.0, a.duration, true)
			fast_until = Game.match_time + a.duration
			Game.emit_fx("buffed", c, null, {"ability": a, "source": c})
		"R":
			if active < recordings.size():
				# Two Tracks before the second press could open: play at once.
				var b := copy_of(recordings[active])
				_spend()
				AbilityRunner.execute(c, b.charged(b.charge_time) if b.is_charged() else b, point)
			else:
				var noise := _as_kind(a, "wave")
				noise.damage = a.num("static") * (1.0 + a.num("more"))
				noise.ap_ratio = a.num("static_nrg") * (1.0 + a.num("more"))
				AbilityRunner.execute(c, noise, point)
				moment("r_static", "R")


## One of the kit's abilities run by shared code of another kind.
func _run(a: AbilityData, kind: String, point: Vector3) -> void:
	AbilityRunner.execute(c, _as_kind(a, kind), point)


func _as_kind(a: AbilityData, kind: String) -> AbilityData:
	var b: AbilityData = a.duplicate()
	b.kind = kind
	b.silence_duration = a.num("silence")
	return b


## The recorded ultimate left the slot: it is off the tape now.
func pay(a: AbilityData) -> void:
	if a.key == "R" and a.has_meta(&"fx_key"):
		_spend()


func _spend() -> void:
	if active >= recordings.size():
		return
	moment("played", "R", null, c.global_position, {"n": CAN_RECORD.find(recordings[active])})
	recordings.remove_at(active)
	active = maxi(0, recordings.size() - 1)
	_playing = false
	_pressed_at = -1.0


## Two Tracks: R waits a moment for a second press, which switches to the other
## recording. Neither press costs anything yet, so both answer false and tick()
## casts what is chosen.
func recast(a: AbilityData, point: Vector3) -> bool:
	if a.key != "R":
		return false
	if _pressed_at >= 0.0:
		_pressed_at = -1.0
		active = (active + 1) % recordings.size()
		moment("switched", "R", c, Vector3.INF, {"n": CAN_RECORD.find(recordings[active])})
	else:
		_pressed_at = Game.match_time
		_press_point = point
	return false


func tick(_delta: float) -> void:
	while recordings.size() > maxi(1, int(pnum("tracks"))):
		recordings.pop_front()
	active = clampi(active, 0, maxi(0, recordings.size() - 1))
	_playing = _playing and c.is_charging()
	if _pressed_at >= 0.0 and Game.match_time - _pressed_at >= DOUBLE_PRESS:
		_pressed_at = -1.0
		close_recast("R")
		_playing = true
		_sync_slot()
		c.cast("R", _press_point)
		_playing = c.is_charging()
	_sync_slot()
	_keep_choice_open()


## While two recordings wait and R is ready, presses go to recast().
func _keep_choice_open() -> void:
	var r: AbilityData = c.abilities.get("R")
	var ready: bool = r != null and r.is_kit() and recordings.size() > 1 and not _is_bot and c.alive \
		and c.ability_rank("R") > 0 and c.cooldowns.get("R", 0.0) <= 0.0 and c.mana >= r.mana_cost
	if not ready:
		close_recast("R")
		_pressed_at = -1.0
	elif c._recast_until.get("R", 0.0) < Game.match_time + 1.0:
		open_recast("R", 2.0)


func controlled(_what: String) -> void:
	_pressed_at = -1.0


func died(_killer) -> void:
	_pressed_at = -1.0
	_playing = false
	fast_until = 0.0


# -------------------------------------------------------------------- bots

func bot_urgent(ai) -> bool:
	_is_bot = true
	# Out of a losing fight on fast tape, still doing whatever it was doing.
	if c.hp < c.max_hp * 0.4 and ai._enemy_valid() and ai.enemy.is_champion and Game.flat_dist(c.global_position, ai.enemy.global_position) <= 6.0 and c.can_cast("E"):
		c.cast("E", c.global_position)
	return false


func bot(ai, hp_ratio: float) -> bool:
	if not ai._enemy_valid() or not Game.can_see(c.team, ai.enemy):
		return _bot_listen(ai, hp_ratio)
	var foe = ai.enemy
	var dist := Game.flat_dist(c.global_position, foe.global_position)
	if foe.is_champion:
		var q: AbilityData = c.abilities.Q
		# Both pulses on someone who can't step aside.
		if foe.is_stunned() and dist <= q.cast_range and c.can_cast("Q") and c.can_cast("E") and c.mana >= q.mana_cost + c.abilities.E.mana_cost:
			return c.cast("E", c.global_position)
		if recordings.is_empty() and c.can_cast("R") and _in_static(foe.global_position) >= 2:
			return c.cast("R", foe.global_position)
		if dist <= c.abilities.W.cast_range and c.can_cast("W"):
			return c.cast("W", ai._predict(c.abilities.W.delay))
		if dist <= q.cast_range - 0.3 and c.can_cast("Q"):
			return c.cast("Q", ai._predict(dist / q.speed))
	elif foe.is_proc_target() and dist <= c.abilities.Q.cast_range - 0.3 and c.mana > c.max_mana * 0.6 and c.can_cast("Q"):
		return c.cast("Q", foe.global_position)
	return _bot_listen(ai, hp_ratio)


## Enemy Voyagers a line of static toward `point` would cross.
func _in_static(point: Vector3) -> int:
	var r: AbilityData = c.abilities.R
	var way := AbilityRunner.cast_direction(c, point)
	var n := 0
	for u in Game.visible_enemies_of(c.team):
		var to: Vector3 = u.global_position - c.global_position
		var along := to.dot(way)
		if u.is_champion and along > 0.0 and along <= r.cast_range and absf(to.dot(way.cross(Vector3.UP))) <= r.width * 0.5 + u.radius:
			n += 1
	return n


## Steps back into earshot of an enemy whose ultimate is ready.
func _bot_listen(ai, hp_ratio: float) -> bool:
	if hp_ratio < 0.6 or not recordings.is_empty() or c.ability_rank("R") <= 0:
		return false
	var reach := pnum("reach")
	for u in Game.visible_enemies_of(c.team):
		if not (u is Champion) or not can_record(u.data.id()) or u.ability_rank("R") <= 0 or u.cooldowns.get("R", 0.0) > 0.0:
			continue
		var d := Game.flat_dist(c.global_position, u.global_position)
		if d <= reach or d > reach + 3.0:
			continue
		var spot: Vector3 = u.global_position + (c.global_position - u.global_position).normalized() * (reach - 1.0)
		if not ai._in_enemy_tower_range(spot, c.radius):
			c.order_move(spot)
			return true
	return false


# -------------------------------------------------------- shown on clients

func public_state(_team: int, _id_of: Callable) -> Dictionary:
	var out := {}
	if not recordings.is_empty():
		out["r"] = recordings.map(func(id): return CAN_RECORD.find(id))
		out["a"] = active
	if bite:
		out["b"] = 1
	if fast_until > Game.match_time:
		out["f"] = snappedf(fast_until, 0.01)
	return out


func apply_public(state: Dictionary, _unit_of: Callable) -> void:
	recordings.clear()
	for i in state.get("r", []):
		if i >= 0 and i < CAN_RECORD.size():
			recordings.append(CAN_RECORD[i])
	active = clampi(int(state.get("a", 0)), 0, maxi(0, recordings.size() - 1))
	bite = state.has("b")
	fast_until = state.get("f", 0.0)
	_sync_slot()


func present(delta: float) -> void:
	if c.puppet:
		# A new rank or talent rebuilds the slot without the recording.
		_sync_slot()
	FxKit.of("wiretap").tapes(c, recordings, active, fast_until > Game.match_time, delta)
	FxKit.of("wiretap").bite_light(c, bite)


## The recording's name, for both teams.
func plate_text() -> String:
	return ultimate_of(recordings[active]).display_name if active < recordings.size() else ""


## A held Sound Bite counts on the passive's icon.
func counter_text() -> String:
	return "1" if bite else ""


static func make_zone(_kind: String) -> KitZone:
	return Echo.new()


## Where Say Again was cast: the same pulse leaves from here once more, or
## twice with Third Take. It goes on without Wiretap.
class Echo extends KitZone:
	## The pulse, and what each repeat deals of it.
	var pulse: AbilityData
	var shares: Array[float] = []
	var gap := 1.0
	var next := 1.0
	var _mark: Node3D

	func simulate(delta: float) -> void:
		next -= delta
		if next > 0.0:
			return
		next += gap
		if is_instance_valid(caster) and not shares.is_empty():
			var again: AbilityData = pulse.duplicate()
			var share: float = shares.pop_front()
			again.damage *= share
			again.ap_ratio *= share
			AirlockKit.at_origin(global_position, func(): AbilityRunner._fire_projectiles(caster, again, global_position, dir))
			caster.kit.moment("q_repeat", "Q", null, global_position, {"px": dir.x, "pz": dir.z})
		if shares.is_empty():
			finish()

	func present(_delta: float) -> void:
		if _mark == null:
			_mark = FxKit.of("wiretap").echo_mark(self)
