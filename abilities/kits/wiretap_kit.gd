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
##
## Most ultimates run on shared ability code with any caster. One whose rules
## are in its owner's kit file runs through a guest of that kit (VoyagerKit.
## is_guest). One whose rules are written for its owner in shared code borrows
## what they need for as long as it runs (WiretapLoan). Either way a copy brings
## the ultimate only, never its owner's passive or other abilities.

const Fx := preload("res://visuals/fx_kits/wiretap.gd")
## Every ultimate that can be recorded: the Voyager's id, with the key of its
## effects and icon where it has several (Thrum's broods, Sharkbite on Jarvis).
## A recording is sent to clients as its place in this list, so add new ones at
## the end. tests/wiretap_smoke.gd checks that nobody is missing and casts each.
const CAN_RECORD := ["accretor", "albedo", "ansible", "astronaut", "ballast", "beepis", "bivouac", "bloom", "breach", "bulkhead",
	"capcom", "chorus", "cinder", "coil", "comet", "cordon", "corona", "corvid", "crucible", "drogue",
	"drydock", "equinox", "flashpoint", "glass", "gyre", "hush", "ion", "keel", "kessler", "kite",
	"lagrange", "lodestar", "lumen", "magnetar", "meridian", "mirage", "monolith", "null", "orrery", "parsec",
	"payload", "perihelion", "photon", "quasar", "redshift", "regolith", "rime", "rivet", "roche", "rover",
	"salvor", "shear", "spall", "summit", "tachyon", "truss", "vesper", "vigil", "wane",
	"broadside", "compactor", "infall", "knell", "maser", "matriarch", "retrograde", "stoker", "tardigrade", "torpor", "wingman",
	"airlock", "cadence", "coupler", "drone_druid:R1", "drone_druid:R2", "drone_druid:R3", "epoch", "ferrite", "flyby", "gemini",
	"geyser", "goobler", "hawser", "klaxon", "launchpad", "oort", "sable", "sapper", "sharkbite", "sharkbite:CR",
	"solstice", "stowaway", "strafe", "torque", "umbra", "vela", "zerus", "hoo_ahn"]
## Ultimates cast again within seconds: one only fills an empty tape.
const QUICK := ["drone_druid", "zerus"]
## Minions a Thrum ultimate on tape hatches, being one of his quick ones.
const BROOD := 3
## What Playback's share changes: damage, healing and shields.
const SHARED_FIELDS := ["damage", "ap_ratio", "resist_ratio", "pace_ratio", "max_hp_ratio", "target_max_hp_ratio", "missing_hp_ratio",
	"bonus_hp_damage", "bonus_hp_ratio", "self_shield", "self_shield_ap_ratio", "self_shield_hp_ratio", "self_shield_per_target",
	"burn_flat", "trail_dps", "line_burst", "line_burst_ap_ratio", "line_burst_pace_ratio", "crate_heal", "crate_shield", "crate_per_rank",
	"gun_kin", "sapper_structure_damage", "sapper_hp_share", "eclipse_gain", "eclipse_gain_hp_ratio", "eclipse_cap", "eclipse_cap_hp_ratio",
	"dome_hp", "dome_hp_per_rank", "dome_hp_ratio", "ring_heal_pct", "shatter_cap", "shatter_ap_ratio", "replay_share", "scales_rate", "lifesteal_buff_pct"]
## The same for ultimates and passives whose numbers are in kit_nums.
const SHARED_NUMS := {"knell": ["heal", "heal_nrg"], "torpor": ["wake", "wake_ratio"], "wingman": ["shield", "shield_nrg"]}
const SHARED_PASSIVE_NUMS := {"infall": ["burn", "nrg"], "wingman": ["damage", "nrg"]}
## Playback is spent once, so what would hand its cooldown back or let it be
## pressed again stays with the original.
const ONE_USE := {"burst_window": 0.0, "burst_gap": 0.0, "charges": 1, "takedown_reset_window": 0.0, "refund_on_hit": 0.0, "refund_on_kill": 0.0,
	"takedown_refund": 0.0, "refresh_on_takedown": 0.0, "kill_reset": false, "reset_on_takedown": false, "recast_window": 0.0, "replant_window": 0.0}
## What a single ultimate loses or gains on tape: Ferrite's needs no magnetized
## targets, and takedowns pay nothing back.
const ON_TAPE := {"ferrite": {"magnetized_only": false}, "stowaway": {"mark_takedown_refund": 0.0, "takedown_camo": 0.0},
	"sharkbite:CR": {"takedown_extension": 0.0}}
## A borrowed ultimate gives back what it borrowed this long after it is over,
## when its last shots, throws and effects have landed.
const LINGER := 1.0
## Borrowed ultimates the shared bot has no rule for.
const BOT_PLAYS := ["airlock", "corvid", "coupler", "drone_druid", "epoch", "flyby", "gemini", "geyser", "goobler", "hawser", "launchpad",
	"sable", "sapper", "sharkbite", "zerus"]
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
## The recorded ultimate that is still running, and the ability it runs as. It
## holds the R slot until it is over.
var live := ""
var _live_copy: AbilityData
## Seconds since a borrowed ultimate was last doing something.
var _quiet := 0.0
## Voyager id -> its kit as a guest here (as_kit). Kept for the match: what a
## recording left on the ground may outlast it.
var _guests := {}
## The window that waits for a second press is this kit's, not a recording's.
var _choice_open := false


## Whether Voyager `id`'s ultimate can be recorded.
static func can_record(id: String) -> bool:
	return CAN_RECORD.any(func(track): return owner_of(track) == id)


## The Voyager whose ultimate a recording is.
static func owner_of(track: String) -> String:
	return track.get_slice(":", 0)


## "R", or the key of its effects and icon for one of several.
static func key_of(track: String) -> String:
	return track.get_slice(":", 1) if track.contains(":") else "R"


## The recording `who` leaves by casting `a`. An enemy Wiretap's Playback is the
## ultimate it plays.
static func track_of(who: Champion, a: AbilityData) -> String:
	if a.has_meta(&"fx_key"):
		var key := str(a.get_meta(&"fx_key"))
		return key.trim_suffix(":R")
	var id := who.data.id()
	if a.brood_slot > 0:
		return "%s:R%d" % [id, a.brood_slot]
	return id + ":CR" if a.kind == "last_bite" else id


## The recorded ultimate as its owner's data has it.
static func ultimate_of(track: String) -> AbilityData:
	if not _ultimates.has(track):
		var d: ChampionData = load("res://data/%s.tres" % owner_of(track))
		for a in d.abilities:
			if a.key == "R":
				_ultimates[track] = a
		match key_of(track):
			"CR":
				_ultimates[track] = _ultimates[track].form_variant
			"R2":
				_ultimates[track] = d.brood_variants[0]
			"R3":
				_ultimates[track] = d.brood_variants[3]
	return _ultimates[track]


# --------------------------------------------------------------- recording

func voyager_cast(who: Champion, a: AbilityData, _point: Vector3) -> void:
	if not _listens_to(who, a) or Game.flat_dist(c.global_position, who.global_position) > pnum("reach") or not Game.can_see(c.team, who):
		return
	# Busy Signal's noise has caught it already.
	for z in KitZone.active:
		if z is BusyLine and z.caster == c and z.covers(who):
			return
	if a.key != "R":
		_take_bite(who)
		return
	var id := track_of(who, a)
	if owner_of(id) in QUICK and not recordings.is_empty():
		return
	if CAN_RECORD.has(id):
		record_from(who, id)
	else:
		moment("blocked", "passive", who, Vector3.INF, {"dur": pnum("sign")})


## True for a Q, W, E or R of an enemy Voyager.
func _listens_to(who: Champion, a: AbilityData) -> bool:
	return a.key in ["Q", "W", "E", "R"] and who.team != c.team and who.data != null


## `who` cast `a` inside Busy Signal. An ultimate goes on tape, seen or not;
## anything else, or one the tape won't take, leaves a Sound Bite right away
## and doesn't count for the wait between two of them.
func catch_in_noise(who: Champion, a: AbilityData) -> void:
	moment("caught", "W", who, who.global_position)
	if a.key == "R":
		var id := track_of(who, a)
		if CAN_RECORD.has(id) and not (owner_of(id) in QUICK and not recordings.is_empty()):
			record_from(who, id)
			return
	if not bite:
		bite = true
		moment("bite", "passive", who)


## Puts `who`'s ultimate `id` on tape, with the sign over them.
func record_from(who: Champion, id: String) -> void:
	record(id)
	moment("passive", "passive", who, Vector3.INF, {"n": CAN_RECORD.find(id), "dur": pnum("sign")})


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
	while recordings.size() > _tracks():
		recordings.pop_front()
	active = recordings.size() - 1
	_pressed_at = -1.0
	_sync_slot()


## What Playback pays of the original's damage, healing and shields.
func share() -> float:
	return _own.num("share") * (1.0 + _own.num("more"))


## `id`'s ultimate as Playback plays it now.
func copy_of(id: String) -> AbilityData:
	var from := ultimate_of(id)
	var a := from.at_rank(maxi(1, c.ability_rank("R")))
	a.key = "R"
	a.display_name = "Playback: " + from.display_name
	a.cooldown = _own.cooldown
	a.mana_cost = _own.mana_cost
	a.cost_label = ""
	for field in ONE_USE:
		a.set(field, ONE_USE[field])
	var changes: Dictionary = ON_TAPE.get(id, {})
	for field in changes:
		a.set(field, changes[field])
	shrink(a)
	if a.cable_rules.has("collision_damage"):
		a.cable_rules = a.cable_rules.duplicate()
		a.cable_rules.collision_damage *= share()
	if a.brood_slot > 0:
		a.set_meta(&"brood", BROOD)
	if a.is_kit():
		for field in SHARED_NUMS.get(id, []):
			a.kit_nums[field] = a.num(field) * share()
	else:
		a.kit_nums = _own.kit_nums
	a.set_meta(&"fx_key", owner_of(id) + ":" + key_of(id))
	# Playback's tooltip reads its own numbers from here.
	a.set_meta(&"own", _own)
	return a


## Turns `a`'s KIN scaling into NRG and pays Playback's share of it.
func shrink(a: AbilityData) -> void:
	a.ap_ratio += a.ad_ratio + a.bonus_ad_ratio
	a.ad_ratio = 0.0
	a.bonus_ad_ratio = 0.0
	a.attack_crit = false
	for field in SHARED_FIELDS:
		a.set(field, a.get(field) * share())


# ------------------------------------------------------------------ guests

func as_kit(id: String) -> VoyagerKit:
	if id == c.data.id():
		return self
	if not _guests.has(id):
		var s := script_of(id)
		if s == null:
			return null
		var k: VoyagerKit = s.new()
		k.c = c
		k.guest_of = id
		k.guest_passive = load("res://data/%s.tres" % id).passive.duplicate()
		k.guest_passive.kit_nums = k.guest_passive.kit_nums.duplicate(true)
		_guests[id] = k
	return _guests[id]


## The guest gets `a` to play, and its passive's damage at Playback's share.
func _hand_over(id: String, a: AbilityData) -> void:
	var k := as_kit(id)
	k.tape = a
	k.guest_share = share()
	var from: Dictionary = load("res://data/%s.tres" % id).passive.kit_nums
	for field in SHARED_PASSIVE_NUMS.get(id, []):
		var v = from[field]
		k.guest_passive.kit_nums[field] = v.map(func(n): return n * share()) if v is Array else v * share()


## The guest whose ultimate is running, or null.
func _guest() -> VoyagerKit:
	var k: VoyagerKit = _guests.get(live)
	return k if k != null and k.playing() else null


func on_tape(id: String) -> bool:
	return live == id or recordings.has(id)


func put_back(id: String) -> void:
	if recordings.size() < _tracks():
		recordings.append(id)
		active = recordings.size() - 1


## Shovel Load at the rank of Say Again, for Burn The Pile.
func shovel_load() -> AbilityData:
	for from in load("res://data/stoker.tres").abilities:
		if from.key == "Q":
			var a: AbilityData = from.at_rank(maxi(1, c.ability_rank("Q")))
			# Not "Q": it must not count as Say Again.
			a.key = "R"
			shrink(a)
			a.set_meta(&"fx_key", "stoker:Q")
			return a
	return null


func _tracks() -> int:
	return maxi(1, int(pnum("tracks")))


## A played ultimate that isn't over at once keeps the slot from here on.
func _go_live(id: String, a: AbilityData) -> void:
	live = id
	_live_copy = a
	_quiet = 0.0
	if a.is_kit():
		_hand_over(id, a)
	elif owner_of(id) in WiretapLoan.IDS:
		WiretapLoan.start(c, owner_of(id), a, share())


func _still_running(delta: float) -> bool:
	if not c.is_borrower():
		return _guests.has(live) and _guests[live].playing()
	WiretapLoan.tick(c, c.borrowing, delta)
	_quiet = 0.0 if WiretapLoan.running(c, c.borrowing) else _quiet + delta
	return _quiet < LINGER


func _end_live() -> void:
	if c.is_borrower():
		WiretapLoan.stop(c, c.borrowing)
	live = ""
	_live_copy = null


## The file name of a recording's icon.
static func icon_of(track: String) -> String:
	return owner_of(track) + "_" + key_of(track).to_lower()


## Keeps the R slot in line with what is on tape. Runs on clients too.
func _sync_slot() -> void:
	var now: AbilityData = c.abilities.get("R")
	if now == null:
		return
	if not now.has_meta(&"tape"):
		_own = now
	if _own == null:
		return
	if live != "":
		# A new rank or talent rebuilt the slot in the middle of it.
		if now != _live_copy:
			_live_copy.set_meta(&"tape", live + " runs")
			_live_copy.set_meta(&"icon_id", icon_of(live))
			c.abilities["R"] = _live_copy
		return
	if _slot_busy():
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
	a.set_meta(&"icon_id", icon_of(next))
	if swap and a.is_kit():
		_hand_over(next, a)
	c.abilities["R"] = a


## While an ultimate from the slot is still being held, charged or flown.
func _slot_busy() -> bool:
	return c.is_charging() or c.dashing or c.orbit_windup > 0.0 or c.beam_channel_left > 0.0


# ----------------------------------------------------------------- casting

func cast(a: AbilityData, point: Vector3, dir: Vector3) -> void:
	if a.has_meta(&"fx_key"):
		_guests[live].cast(a, point, dir)
		return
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
			var noise := BusyLine.new()
			noise.kind = "noise"
			noise.radius = a.radius
			noise.wave = a
			noise.info = {"d": a.delay}
			noise.place(c, point, a.delay + a.num("stay"))
		"E":
			fast_forward(a)
		"R":
			if active < recordings.size():
				# Two Tracks before the second press could open: play at once.
				var b := copy_of(recordings[active])
				_spend(b)
				AbilityRunner.execute(c, b.charged(b.charge_time) if b.is_charged() else b, point)
			else:
				var noise := _as_kind(a, "wave")
				noise.damage = a.num("static") * (1.0 + a.num("more"))
				noise.ap_ratio = a.num("static_nrg") * (1.0 + a.num("more"))
				AbilityRunner.execute(c, noise, point)
				moment("r_static", "R", c)


## Fast Forward, for allies too while Cadence's Open Channel plays.
func fast_forward(a: AbilityData) -> void:
	fast_until = Game.match_time + a.duration
	for u in [c] + CrewPassives.broadcast_allies(c, [c]):
		u.apply_haste(a.move_speed_pct, 0.0, a.duration, true)
		Game.emit_fx("buffed", u, null, {"ability": a, "source": c})


## One of the kit's abilities run by shared code of another kind.
func _run(a: AbilityData, kind: String, point: Vector3) -> void:
	AbilityRunner.execute(c, _as_kind(a, kind), point)


func _as_kind(a: AbilityData, kind: String) -> AbilityData:
	var b: AbilityData = a.duplicate()
	b.kind = kind
	return b


## The recorded ultimate left the slot: it is off the tape now.
func pay(a: AbilityData) -> void:
	if a.key == "R" and a.has_meta(&"fx_key"):
		_spend(a)


func _spend(a: AbilityData) -> void:
	if active >= recordings.size():
		return
	_go_live(recordings[active], a)
	moment("played", "R", null, c.global_position, {"n": CAN_RECORD.find(recordings[active])})
	recordings.remove_at(active)
	active = maxi(0, recordings.size() - 1)
	_playing = false
	_pressed_at = -1.0


## Two Tracks: R waits a moment for a second press, which switches to the other
## recording. Neither press costs anything yet, so both answer false and tick()
## casts what is chosen.
func recast(a: AbilityData, point: Vector3) -> bool:
	if a.has_meta(&"fx_key"):
		return _guests.has(live) and _guests[live].recast(a, point)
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


func keeps_recast(a: AbilityData) -> bool:
	return a.has_meta(&"fx_key") and _guests.has(live) and _guests[live].keeps_recast(a)


func why_not(a: AbilityData, point: Vector3) -> String:
	if a.key != "R" or recordings.is_empty():
		return ""
	if a.has_meta(&"fx_key"):
		return as_kit(recordings[active]).why_not(a, point)
	# Two recordings and no choice yet: the one that plays decides.
	var b := copy_of(recordings[active])
	if b.is_kit():
		_hand_over(recordings[active], b)
	return AbilityRunner.why_no_target(c, b, point)


func can_use(key: String, a: AbilityData) -> bool:
	# The slot still holds the ultimate that is running: only its recast is left.
	if key == "R" and live != "" and c._recast_until.get("R", 0.0) <= Game.match_time:
		return false
	var k := _guest()
	return k == null or k.can_use(key, a)


func move_locked() -> bool:
	var k := _guest()
	return k != null and k.move_locked()


func tick(delta: float) -> void:
	for k in _guests.values():
		k.tick(delta)
	if live != "" and not _still_running(delta):
		_end_live()
	while recordings.size() > _tracks():
		recordings.pop_front()
	active = clampi(active, 0, maxi(0, recordings.size() - 1))
	_playing = _playing and c.is_charging()
	if _pressed_at >= 0.0 and Game.match_time - _pressed_at >= DOUBLE_PRESS:
		_pressed_at = -1.0
		close_recast("R")
		_choice_open = false
		_playing = true
		_sync_slot()
		c.cast("R", _press_point)
		_playing = c.is_charging()
	_sync_slot()
	_keep_choice_open()


## While two recordings wait and R is ready, presses go to recast().
func _keep_choice_open() -> void:
	var r: AbilityData = c.abilities.get("R")
	var ready: bool = r != null and r.is_kit() and not r.has_meta(&"fx_key") and recordings.size() > 1 and not _is_bot and c.alive \
		and c.ability_rank("R") > 0 and c.cooldowns.get("R", 0.0) <= 0.0 and c.mana >= r.mana_cost
	if not ready:
		if _choice_open:
			close_recast("R")
		_choice_open = false
		_pressed_at = -1.0
	elif c._recast_until.get("R", 0.0) < Game.match_time + 1.0:
		open_recast("R", 2.0)
		_choice_open = true


func controlled(what: String) -> void:
	_pressed_at = -1.0
	for k in _guests.values():
		k.controlled(what)


func respawned() -> void:
	for k in _guests.values():
		k.respawned()


func damaged(amount: float, src) -> void:
	var k := _guest()
	if k != null:
		k.damaged(amount, src)


func incoming(src, amount: float, kind: int) -> float:
	var k := _guest()
	return k.incoming(src, amount, kind) if k != null else amount


func outgoing_mult(t) -> float:
	var k := _guest()
	return k.outgoing_mult(t) if k != null else 1.0


func can_attack(t) -> bool:
	var k := _guest()
	return k == null or k.can_attack(t)


func attack_landed(t, amount: float) -> void:
	var k := _guest()
	if k != null:
		k.attack_landed(t, amount)


func move_mult() -> float:
	var k := _guest()
	return k.move_mult() if k != null else 1.0


func ally_hit(ally: Champion, by: Champion, amount: float) -> void:
	var k := _guest()
	if k != null:
		k.ally_hit(ally, by, amount)


## Knell's Call Back needs to know where allies fell while it is on tape.
func unit_died(u, killer, by_us: bool) -> void:
	for id in recordings:
		if script_of(id) != null:
			as_kit(id).unit_died(u, killer, by_us)


func died(killer) -> void:
	for k in _guests.values():
		k.died(killer)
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
		if _bot_play(ai, foe, dist, hp_ratio):
			return true
		if c.can_cast("W") and _bot_busy_signal(ai):
			return true
		if dist <= q.cast_range - 0.3 and c.can_cast("Q"):
			return c.cast("Q", ai._predict(dist / q.speed))
	elif foe.is_proc_target() and dist <= c.abilities.Q.cast_range - 0.3 and c.mana > c.max_mana * 0.6 and c.can_cast("Q"):
		return c.cast("Q", foe.global_position)
	return _bot_listen(ai, hp_ratio)


## Busy Signal goes on whoever is most likely to cast next: an enemy with the
## ultimate ready first, then one who was just hit, then the nearest.
func _bot_busy_signal(ai) -> bool:
	var w: AbilityData = c.abilities.W
	var best = null
	var most := -1.0
	for u in Game.visible_enemies_of(c.team):
		if not u is Champion:
			continue
		var d := Game.flat_dist(c.global_position, u.global_position)
		if d > w.cast_range:
			continue
		var worth := 1.0 - d / w.cast_range
		if u.ability_rank("R") > 0 and u.cooldowns.get("R", 0.0) <= w.delay:
			worth += 4.0
		if Game.match_time - u._last_damaged_at < 1.5:
			worth += 2.0
		if u == ai.enemy:
			worth += 0.5
		if worth > most:
			most = worth
			best = u
	if best == null:
		return false
	return c.cast("W", Game.clamp_to_map(best.global_position + best.velocity * w.delay))


## Plays a recording that only its owner's bot knows how to use. The shared bot
## (BotAI) plays the others once they are in the slot.
func _bot_play(ai, foe, dist: float, hp_ratio: float) -> bool:
	if live == "gemini" and hp_ratio < 0.25 and is_instance_valid(c.gemini.half):
		return c.cast("R", c.gemini.half.global_position)
	var r: AbilityData = c.abilities.R
	if recordings.is_empty() or live != "" or not r.has_meta(&"fx_key") or not c.can_cast("R"):
		return false
	var id := owner_of(recordings[active])
	if not r.is_kit() and not id in BOT_PLAYS:
		return false
	if id == "knell":
		return _bot_call_back(r)
	var own_spot := r.cast_range <= 0.0
	var reach := minf(maxf(r.cast_range, r.radius) if maxf(r.cast_range, r.radius) > 0.0 else c.attack_range, 10.0)
	if dist > reach or hp_ratio < (0.45 if r.is_mobility() else 0.2):
		return false
	var at: Vector3 = c.global_position if own_spot else ai._predict(r.delay + (dist / r.speed if r.speed > 0.0 else 0.0))
	return AbilityRunner.why_no_target(c, r, at) == "" and c.cast("R", at)


## Call Back: a fallen ally's light in reach, else an ally who is badly hurt.
func _bot_call_back(r: AbilityData) -> bool:
	var spots := []
	for light in as_kit("knell").lights():
		spots.append(light.global_position)
	for u in Game.units:
		if is_instance_valid(u) and u is Champion and u.alive and u.team == c.team and u.hp < u.max_hp * 0.4:
			spots.append(u.global_position)
	for at in spots:
		if Game.flat_dist(c.global_position, at) <= r.cast_range and AbilityRunner.why_no_target(c, r, at) == "" and c.cast("R", at):
			return true
	return false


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

func public_state(team: int, id_of: Callable) -> Dictionary:
	var out := {}
	if live != "":
		out["p"] = CAN_RECORD.find(live)
	var guests := {}
	for id in _guests:
		var row: Dictionary = _guests[id].public_state(team, id_of)
		if not row.is_empty():
			guests[CAN_RECORD.find(id)] = row
	if not guests.is_empty():
		out["g"] = guests
	if not recordings.is_empty():
		out["r"] = recordings.map(func(id): return CAN_RECORD.find(id))
		out["a"] = active
	if bite:
		out["b"] = 1
	if fast_until > Game.match_time:
		out["f"] = snappedf(fast_until, 0.01)
	return out


func apply_public(state: Dictionary, unit_of: Callable) -> void:
	recordings.clear()
	for i in state.get("r", []):
		if i >= 0 and i < CAN_RECORD.size():
			recordings.append(CAN_RECORD[i])
	active = clampi(int(state.get("a", 0)), 0, maxi(0, recordings.size() - 1))
	bite = state.has("b")
	fast_until = state.get("f", 0.0)
	_apply_live(CAN_RECORD[state.p] if state.has("p") else "")
	var guests: Dictionary = state.get("g", {})
	for i in guests:
		as_kit(CAN_RECORD[i]).apply_public(guests[i], unit_of)
	for id in _guests:
		if not guests.has(CAN_RECORD.find(id)):
			_guests[id].apply_public({}, unit_of)
	_sync_slot()


## The client's side of _go_live and _end_live.
func _apply_live(id: String) -> void:
	if id == live:
		return
	if live != "":
		_end_live()
	if id != "":
		if _own == null:
			_sync_slot()
		var a: AbilityData = c.abilities["R"]
		_go_live(id, a if str(a.get_meta(&"tape", "")).begins_with(id + " ") and a.has_meta(&"fx_key") else copy_of(id))


func present(delta: float) -> void:
	if c.puppet:
		# A new rank or talent rebuilds the slot without the recording.
		_sync_slot()
	for k in _guests.values():
		k.present(delta)
	Fx.worn(c, func(fx) -> void:
		fx.tapes(c, recordings, active, fast_until > Game.match_time, delta)
		fx.bite_light(c, bite))


## The recording's name, for both teams.
func plate_text() -> String:
	return ultimate_of(recordings[active]).display_name if active < recordings.size() else ""


## A held Sound Bite counts on the passive's icon.
func counter_text() -> String:
	return "1" if bite else ""


## Aiming a recorded ultimate looks like aiming the original.
static func aim_shapes(a: AbilityData) -> Array:
	if not a.has_meta(&"fx_key") or not a.is_kit():
		return []
	return script_of(str(a.get_meta(&"fx_key")).get_slice(":", 0)).aim_shapes(a)


static func make_zone(kind: String) -> KitZone:
	return BusyLine.new() if kind == "noise" else Echo.new()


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
			Fx.worn(self, func(fx) -> void: _mark = fx.echo_mark(self))


## Busy Signal's noise. It is there from the cast on, silent until the burst has
## landed. Then whatever an enemy Voyager casts in it is caught, whether or not
## anyone sees them, and it goes on without Wiretap.
class BusyLine extends KitZone:
	var wave: AbilityData
	## Who cast in it since the last tick. They pay once their cast is out.
	var _owed: Array[Champion] = []
	var _look: Node3D

	func loud() -> bool:
		return total - left >= info.get("d", 0.0)

	func covers(who) -> bool:
		return loud() and holds(who)

	func voyager_cast(who: Champion, a: AbilityData, _point: Vector3) -> void:
		if is_instance_valid(caster) and covers(who) and caster.kit._listens_to(who, a):
			caster.kit.catch_in_noise(who, a)
			_owed.append(who)

	func simulate(_delta: float) -> void:
		for who in _owed:
			if is_instance_valid(who) and who.alive and is_instance_valid(caster):
				who.take_damage_as(wave, wave.num("toll") + wave.num("toll_nrg") * caster.ability_power, caster, Unit.DMG_ENERGY)
		_owed.clear()

	func present(_delta: float) -> void:
		if _look == null and loud():
			Fx.worn(self, func(fx) -> void: _look = fx.noise(self))
