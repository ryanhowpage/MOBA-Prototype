class_name VoyagerKit
extends RefCounted
## One Voyager's own rules, in one file: abilities/kits/<id>_kit.gd. A Voyager
## whose file exists gets one in Champion.kit; every other Voyager has null.
## Champion, AbilityRunner, the bots and the netcode call the methods below, so
## a new Voyager needs no branches of its own in them. Override what the kit
## needs. Guide with examples: docs/design/voyager-kits.md.
##
## The simulation hooks run on the server and offline. Online clients run only
## the ones under "Shown on clients" (and can_use, why_not, move_locked and
## recast_ready, which must read state that apply_public or apply_private set).

const FOLDER := "res://abilities/kits/%s_kit.gd"

## The Voyager this kit belongs to.
var c: Champion
## Set when `c` is a Wiretap playing this kit's recorded ultimate: the Voyager
## whose kit this is. Such a guest runs the ultimate and nothing else, so every
## part of a kit that isn't its ultimate asks is_guest() first.
var guest_of := ""
## A guest's ultimate as Playback plays it, and the passive its numbers are in.
var tape: AbilityData = null
var guest_passive: PassiveData = null
## What Playback pays of the original's numbers. `tape` already has it applied.
var guest_share := 1.0

static var _scripts := {}


## The kit for `owner`, or null when its Voyager has no kit file.
static func make(owner: Champion) -> VoyagerKit:
	var s := script_of(owner.data.id() if owner.data != null else "")
	if s == null:
		return null
	var k: VoyagerKit = s.new()
	k.c = owner
	return k


static func script_of(id: String) -> Script:
	if not _scripts.has(id):
		var path := FOLDER % id
		_scripts[id] = load(path) if id != "" and ResourceLoader.exists(path) else null
	return _scripts[id]


## True when `a` is run by the kit of `who`: its kind is "kit". A kit Voyager's
## other abilities run by their own kind, so a plain skillshot needs no code.
static func runs(who, a: AbilityData) -> bool:
	return who is Champion and who.kit != null and a != null and a.is_kit()


## True when the kit of `who` runs the second press of `a`: every "kit" ability,
## and one of any other kind with "kit_recast" in its kit_flags. The first press
## of such an ability stays as its kind has it.
static func recasts(who, a: AbilityData) -> bool:
	return who is Champion and who.kit != null and a != null and (a.is_kit() or "kit_recast" in a.kit_flags)


# ----------------------------------------------------------- as a guest

func is_guest() -> bool:
	return guest_of != ""


## The Voyager whose kit this is, which isn't `c` for a guest.
func id() -> String:
	return guest_of if is_guest() else c.data.id()


## This kit's ultimate at its rank: the slot's, or a guest's copy of it.
func ult() -> AbilityData:
	return tape if is_guest() else c.abilities["R"]


func passive() -> PassiveData:
	return guest_passive if is_guest() else c.data.passive


## True while the ultimate is still going, so Wiretap's R slot has to wait.
func playing() -> bool:
	return false


## The kit that runs Voyager `id`'s rules for `c`: this one, or a guest of it.
func as_kit(_id: String) -> VoyagerKit:
	return self


## Whether Wiretap holds or plays `id`'s ultimate. A guest that has to watch the
## match ahead of its cast only does so while this is true.
func on_tape(_id: String) -> bool:
	return true


## A guest's ultimate fizzled before it began: Wiretap keeps the recording.
func put_back(_id: String) -> void:
	pass


## The kit with Voyager `id`'s rules on `u`, or null.
static func of(u, id: String) -> VoyagerKit:
	return u.kit.as_kit(id) if u is Champion and u.kit != null else null


# ---------------------------------------------------------------- numbers

## A number from the passive's kit_nums, with talents: a plain number, or
## [base, per level after 1].
func pnum(field: String) -> float:
	var p: PassiveData = passive()
	var v = p.kit_nums.get(field, 0.0)
	var n: float = float(v[0]) + float(v[1]) * (c.level - 1) if v is Array else float(v)
	if is_guest():
		return n
	for opt in c.picked_talents():
		n += float(opt.passive_mods.get(field, 0.0))
	return n


## A number from ability `key` at its current rank, with talents.
func num(key: String, field: String) -> float:
	if is_guest():
		return tape.num(field) if key == "R" and tape != null else 0.0
	return c.abilities[key].num(field) if c.abilities.has(key) else 0.0


# ----------------------------------------------------------------- casting

## Runs one of the kit's abilities. `a` is at the caster's rank with talents;
## `dir` is the flat direction to the cursor. Mana and cooldown are spent.
func cast(_a: AbilityData, _point: Vector3, _dir: Vector3) -> void:
	pass


## Any of this Voyager's abilities, of whatever kind, was just cast at `_point`:
## for a kit that adds to one that runs by its own kind.
func cast_done(_a: AbilityData, _point: Vector3) -> void:
	pass


## A second press while Champion._recast_until (open_recast) is running.
## Return false when it can't happen now; the window then stays open.
func recast(_a: AbilityData, _point: Vector3) -> bool:
	return false


## True keeps the recast window open after a recast worked (several recasts).
func keeps_recast(_a: AbilityData) -> bool:
	return false


## For an ability with "hold_free" in kit_flags: true while holding its key to a
## full charge_time would do something. False: a press casts it at once, with no
## charge. It also runs on clients.
func hold_ready(_key: String) -> bool:
	return false


## The key of a "hold_free" ability was held all the way. Nothing was spent.
func hold_done(_a: AbilityData, _point: Vector3) -> void:
	pass


## False refuses the key right now, on the server and on the client's bar.
func can_use(_key: String, _a: AbilityData) -> bool:
	return true


## Why the cast can't happen at `point` ("No enemy Voyager in range"), or "".
func why_not(_a: AbilityData, _point: Vector3) -> String:
	return ""


## While true the Voyager takes no orders, attacks or casts, and tick() moves
## it (a roll, a channel). An open recast still works.
func move_locked() -> bool:
	return false


## True lets `key` be cast in the middle of a dash, which goes on. It also runs
## on clients.
func casts_in_dash(_key: String) -> bool:
	return false


## Opens `key` for a free second press for `seconds`.
func open_recast(key: String, seconds: float) -> void:
	c._recast_until[key] = Game.match_time + seconds


func close_recast(key: String) -> void:
	c._recast_until.erase(key)


## True lets an open second press of `key` work while this Voyager is in stasis
## (its own ability put it there). Checked on clients too.
func recast_in_stasis(_key: String) -> bool:
	return false


## Costs other than mana (health). Checked on clients too.
func can_pay(_a: AbilityData) -> bool:
	return true


func pay(_a: AbilityData) -> void:
	pass


# ------------------------------------------------------------- two forms

## True while the second of its two forms is out: every ability with a
## form_variant uses that variant (its talents are "CQ", "CE", "CR"). Call
## swap_form() after the answer changes. It also runs on clients.
func second_form() -> bool:
	return false


## False makes both forms of `key` share one cooldown.
func splits_cooldown(_key: String) -> bool:
	return true


## Puts the abilities of the form that is out now in the slots, each with its
## own cooldown. (Clients are told their cooldowns.)
func swap_form() -> void:
	for key in c.base_abilities:
		if c.base_abilities[key].form_variant == null:
			continue
		if c.inactive_cooldowns.has(key) and not c.puppet:
			var other: float = c.inactive_cooldowns[key]
			c.inactive_cooldowns[key] = c.cooldowns[key]
			c.cooldowns[key] = other
		c._refresh_ability(key)
	c.recalculate_stats()


## The last word on ability `a` as it goes into its slot, at its rank and with
## its talents: a state that changes its reach or damage. Call
## c._refresh_ability(key) when the answer changes. It also runs on clients.
func tune(_a: AbilityData) -> void:
	pass


## The last word on the stats, after items, talents and percent bonuses. `b` is
## what add_stats() saw. It also runs on clients.
func final_stats(_b: Dictionary) -> void:
	pass


## Attacks per second, `rate` being what its stats and hastes come to. It also
## runs on clients.
func attack_rate(rate: float) -> float:
	return rate


## The form's name, over the Voyager's name on the ability bar ("Cannon"), or "".
func form_text() -> String:
	return ""


## True while it stands still by itself but can still attack and cast. Unlike
## move_locked(), only walking stops. It also runs on clients.
func planted() -> bool:
	return false


## Meters added to how far it attacks. It also runs on clients.
func reach_bonus() -> float:
	return 0.0


## Meters added to how far it sees. It also runs on its team's clients.
func sight_bonus() -> float:
	return 0.0


# -------------------------------------------------------------- simulation

## Its player (or bot) ordered it to walk to `_to`, also while planted().
func move_ordered(_to: Vector3) -> void:
	pass


## Every simulated frame, alive or dead, before movement and attacks.
func tick(_delta: float) -> void:
	pass


## False holds the next attack (reloading). It also runs on clients.
func can_attack(_t) -> bool:
	return true


## The damage an attack on `t` is about to carry, before resists.
func attack_damage(_t, dmg: float) -> float:
	return dmg


## The attack left (melee: is landing). Ammunition is spent here.
func attack_released(_t) -> void:
	pass


## The attack landed for `amount` after resists (0 when it was parried).
func attack_landed(_t, _amount: float) -> void:
	pass


## The passive's trigger went off on `t`, for a passive with the effect "kit"
## (every `count`-th attack, say; Champion keeps the count and shows it).
func passive_fired(_t) -> void:
	pass


## One of this Voyager's abilities hit `t`.
func ability_hit(_t) -> void:
	pass


## A built-in passive of this Voyager damaged `t` (chain_shock, each enemy).
func passive_hit(_t) -> void:
	pass


## One of this Voyager's skillshots hit `t`, or a wall when `t` is null (only
## with the "stops_at_walls" flag). shot.ability says which one, and
## shot.caster is `c` unless an enemy threw it back.
func shot_hit(_shot: Skillshot, _t) -> void:
	pass


# ------------------------------------------------------ marks on other units

## A unit's marks from kits: "<kind>/<caster>" -> {kind, src, n, full, until}.
const MARKS := "kit_marks"


## Puts `n` marks of `kind` (a row in MarkFx.KINDS, which draws them for both
## teams, online too) from this Voyager on `t` for `seconds`. Zero takes them off.
func set_marks(t, kind: String, n: int, full: int, seconds: float) -> void:
	var all: Dictionary = t.get_meta(MARKS, {})
	var id := "%s/%d" % [kind, c.get_instance_id()]
	all.erase(id)
	if n > 0:
		all[id] = {"kind": kind, "src": c, "n": n, "full": full, "until": Game.match_time + seconds}
	if not all.is_empty():
		t.set_meta(MARKS, all)
	elif t.has_meta(MARKS):
		t.remove_meta(MARKS)


## How many of this Voyager's marks of `kind` are on `t` now.
func marks_on(t, kind: String) -> int:
	if t == null or not is_instance_valid(t) or not t.alive or not t.has_meta(MARKS):
		return 0
	var m: Dictionary = t.get_meta(MARKS).get("%s/%d" % [kind, c.get_instance_id()], {})
	return int(m.n) if not m.is_empty() and m.until > Game.match_time else 0


## Multiplies all damage this Voyager deals to `t`.
func outgoing_mult(_t) -> float:
	return 1.0


## Changes a hit before resists and shields. Return what is left of it.
func incoming(_src, amount: float, _kind: int) -> float:
	return amount


## A shield on this Voyager took `amount` of a hit.
func shield_took(_amount: float) -> void:
	pass


## Health was lost, after resists and shields.
func damaged(_amount: float, _src) -> void:
	pass


## A hit would kill this Voyager. Return true to stay alive at 1 health.
func survive(_killer) -> bool:
	return false


func died(_killer) -> void:
	pass


func respawned() -> void:
	pass


## Stunned, asleep, frightened, taunted, rooted, knocked, put in stasis, inside
## someone (friend or enemy) or walked off by an enemy: drop channels and
## holds. `what`: "stun", "sleep", "fright", "taunt", "root", "knock",
## "stasis", "carry".
func controlled(_what: String) -> void:
	pass


## Any unit died within the match (`by_us`: this Voyager gets the credit).
func unit_died(_u, _killer, _by_us: bool) -> void:
	pass


## This Voyager got a kill or an assist on an enemy Voyager.
func takedown(_victim) -> void:
	pass


## Another living Voyager cast `a` (Wiretap records ultimates).
func voyager_cast(_who: Champion, _a: AbilityData, _point: Vector3) -> void:
	pass


## An allied Voyager was hit by enemy Voyager `by` (Wingman covers them).
func ally_hit(_ally: Champion, _by: Champion, _amount: float) -> void:
	pass


## An allied Voyager's basic attack landed on enemy `target`.
func ally_attack_landed(_ally: Champion, _target, _amount: float) -> void:
	pass


## Multiplies walking speed.
func move_mult() -> float:
	return 1.0


## Adds to the stats from items and talents ("armor", "attack_speed_pct",
## "tenacity" and so on). Call c.recalculate_stats() when the answer changes.
func add_stats(_b: Dictionary) -> void:
	pass


## Shows and plays something of the kit's own for everyone who can see it:
## visuals/fx_kits/<id>.gd draws moment(`what`), and the sound is
## audio/sfx/champions/<id>_<what>.wav. `key` ("Q", "W", "E", "R" or "passive")
## picks its colors. It happens at `at`, or on `on` when no point is given.
## `extra` may hold r, dur, n, px and pz (plain numbers).
func moment(what: String, key: String, on = null, at := Vector3.INF, extra := {}) -> void:
	var info := {"name": what, "key": key, "source": c, "target": on}
	if is_guest():
		info["id"] = guest_of
	info.merge(extra)
	# Seen where `on` is seen, or by sight of the spot; never through the
	# caster, who may be in fog.
	Game.emit_fx("kit", on, at if at.is_finite() else null, info)


## True when our team can't see the spot where `u` is now, so a moment on them
## won't reach us. Asked of the spot, because sight of a unit is only worked
## out again after this tick: right after a blink they still count as seen.
func lost_sight(u) -> bool:
	return Game.vision != null and not Game.vision.point_seen(c.team, Vector2(u.global_position.x, u.global_position.z))


## The pose this kit holds its Voyager's body in now ("door", "prone"), or "". The
## model fades it in and out (ChampionModel.hold). It also runs on clients.
func held_pose() -> String:
	return ""


## The same for any Voyager: a zone may hold somebody else's body too.
static func pose_for(u: Champion) -> String:
	for z in KitZone.active:
		var what: String = z.pose_of(u)
		if what != "":
			return what
	return u.kit.held_pose() if u.kit != null else ""


# -------------------------------------------------------------------- bots

## One decision. Return true when it cast or ordered something.
## `ai` is the BotAI (ai.enemy, ai._enemy_valid(), ai._predict(seconds)).
func bot(_ai, _hp_ratio: float) -> bool:
	return false


## Heals, shields and saves for allies, asked at the bot's pace for those: also
## while it retreats, never at the fountain. Return true when it cast.
func bot_support(_ai) -> bool:
	return false


## A decision made before the bot thinks about anything else, also while
## move_locked() (steering a roll, letting go early).
func bot_urgent(_ai) -> bool:
	return false


## True asks bot_urgent() every frame instead of at each decision, for a window
## shorter than the bot takes to think (the middle of a dash).
func bot_hurry() -> bool:
	return false


## True holds `key` back from the usual ability code, which knows it only by its
## kind (skillshot, dash). bot() and bot_urgent() may still cast it.
func bot_keeps(_ai, _key: String) -> bool:
	return false


## Enemy Voyagers the bot can see and hit within `r` of it, nearest first.
func bot_foes(ai, r: float) -> Array:
	var out: Array = ai._visible_enemies().filter(func(u) -> bool:
		return u.counts_as_voyager() and u.alive and u.targetable and Game.flat_dist(c.global_position, u.global_position) <= r + u.radius)
	out.sort_custom(func(x, y) -> bool: return Game.flat_dist(c.global_position, x.global_position) < Game.flat_dist(c.global_position, y.global_position))
	return out


# -------------------------------------------------------- shown on clients

## What everyone who sees this Voyager may know, sent each snapshot. Keep it
## small: numbers, bools and short arrays. {} sends nothing. `team` is the
## viewer's team (-1 for spectators); never put a unit it can't see in here.
## `id_of` turns a unit into the id clients know it by.
func public_state(_team: int, _id_of: Callable) -> Dictionary:
	return {}


## The client's side of public_state. `unit_of` turns an id back into a unit
## (or null). It gets {} once when the state stops being sent.
func apply_public(_state: Dictionary, _unit_of: Callable) -> void:
	pass


## A replay jumped: what comes next is the picture at that moment, not news.
func rewound() -> void:
	pass


## The owner's client just showed the cast of `_key`, before the server answered:
## a second press that must be ready at once can open here (_recast_until).
func cast_shown(_key: String) -> void:
	pass


## What only the owning player may know.
func private_state() -> Dictionary:
	return {}


func apply_private(_state: Dictionary) -> void:
	pass


## Every frame wherever there is a picture: offline and on clients. Draw
## rings, counters and trails here from the same fields apply_public sets.
func present(_delta: float) -> void:
	pass


## The picture ability `key` shows right now (a file name in art/abilities/
## without ".png"), when its state changes what it does. "" is its usual one.
func icon_now(_key: String) -> String:
	return ""


## A few words behind the name plate ("4/5"), or "".
func plate_text() -> String:
	return ""


## A count for the passive's icon and the scoreboard ("37"), or "".
func counter_text() -> String:
	return ""


## A meter of the kit's own, drawn along the owner's mana bar: [how full it is
## (0 to 1), its color, its words ("Heat 75")], or [] for none.
func gauge() -> Array:
	return []


## Words for the scoreboard in place of the class line, for both teams ("Dry
## Spell 154 s"), or "".
func score_text() -> String:
	return ""


## Health it is about to lose: the dark end of its health bars.
func owed_health() -> float:
	return 0.0


## The ground shapes drawn while aiming `a`, when kit_flags can't say it. Each
## is {"shape": "strip", "disc" or "fan", "size": Vector2(width, length), or
## (radius, 0) for a disc, or (degrees, length) for a fan, "yaw": radians from
## the aim, "at": meters along that direction where it starts (a disc: its
## center). A disc or strip with "at" -1 is centered on the cursor}.
static func aim_shapes(_a: AbilityData) -> Array:
	return []


## Builds the kit's ground object `kind` on a client (see KitZone.sync).
static func make_zone(_kind: String) -> KitZone:
	return KitZone.new()


## Builds the kit's breakable object `kind` on a client (see KitProp).
static func make_prop(_kind: String) -> KitProp:
	return KitProp.new()


# ---------------------------------------------------------------- tooltips

## The ability's kit_text with its numbers filled in: {name} is the kit
## number `name`, {name%} the same as a percent, and {damage}, {cooldown},
## {cast_range} and any other AbilityData field works too. Every rank is
## listed, the current one in brackets, unless `learned` has a talent on it.
static func text_of(a: AbilityData, rank := 0, learned: AbilityData = null) -> String:
	if learned != null and learned.has_meta(&"own"):
		# A recording is in the slot; the tooltip is still Playback's.
		learned = learned.get_meta(&"own")
	return _fill(a.kit_text, a, rank, learned)


## What the ability costs instead of mana ("4% Health"), or "".
static func cost_of(a: AbilityData, rank := 0) -> String:
	return _fill(a.cost_label, a, rank)


static func _fill(text_in: String, a: AbilityData, rank := 0, learned: AbilityData = null) -> String:
	var out := text_in
	var find := RegEx.create_from_string("\\{(\\w+)(%?)\\}")
	for m in find.search_all(text_in):
		var field := m.get_string(1)
		var scale := 100.0 if m.get_string(2) == "%" else 1.0
		var shown := PackedStringArray()
		for r in range(1, AbilityText._rank_count(a) + 1):
			var at := a.at_rank(r)
			var v: float = at.num(field) if a.kit_nums.has(field) else float(at.get(field)) if field in at else 0.0
			var text := _short(v * scale) + m.get_string(2)
			shown.append("[%s]" % text if r == rank else text)
		var flat := true
		for t in shown:
			flat = flat and t.trim_prefix("[").trim_suffix("]") == shown[0].trim_prefix("[").trim_suffix("]")
		if flat:
			shown = PackedStringArray([shown[0].trim_prefix("[").trim_suffix("]")])
		if learned != null and rank > 0:
			var now: float = learned.num(field) if a.kit_nums.has(field) else float(learned.get(field)) if field in learned else 0.0
			var plain := a.at_rank(rank)
			var before: float = plain.num(field) if a.kit_nums.has(field) else float(plain.get(field)) if field in plain else 0.0
			if not is_equal_approx(now, before):
				shown = PackedStringArray([_short(now * scale) + m.get_string(2)])
		out = out.replace(m.get_string(), " / ".join(shown))
	return out


## A passive's description with {name} and {name%} filled in from its kit_nums:
## what it is for `champ` now, or "20 (+5 per level)" when nobody is playing it.
static func passive_text_of(p: PassiveData, champ = null) -> String:
	var out := p.description
	var find := RegEx.create_from_string("\\{(\\w+)(%?)\\}")
	for m in find.search_all(p.description):
		var field := m.get_string(1)
		var scale := 100.0 if m.get_string(2) == "%" else 1.0
		var v = p.kit_nums.get(field, 0.0)
		var text := ""
		if champ is Champion and champ.kit != null:
			text = _short(champ.kit.pnum(field) * scale) + m.get_string(2)
		elif v is Array:
			text = "%s%s (+%s%s per level)" % [_short(v[0] * scale), m.get_string(2), _short(v[1] * scale), m.get_string(2)]
		else:
			text = _short(v * scale) + m.get_string(2)
		out = out.replace(m.get_string(), text)
	return out


static func _short(v: float) -> String:
	return String.num(v, 2).trim_suffix(".0")


## Tells every zone and every living Voyager's kit that `who` cast `a`.
static func note_cast(who: Champion, a: AbilityData, point: Vector3) -> void:
	for z in KitZone.active:
		if not z.visual_only and not z.is_queued_for_deletion():
			z.voyager_cast(who, a, point)
	for u in Game.units:
		if u is Champion and u != who and u.kit != null and u.alive:
			u.kit.voyager_cast(who, a, point)


static func note_ally_hit(ally: Champion, by: Champion, amount: float) -> void:
	for u in Game.units:
		if u is Champion and u != ally and u.team == ally.team and u.kit != null and u.alive:
			u.kit.ally_hit(ally, by, amount)


static func note_ally_attack(ally: Champion, target, amount: float) -> void:
	for u in Game.units:
		if u is Champion and u != ally and u.team == ally.team and u.kit != null and u.alive:
			u.kit.ally_attack_landed(ally, target, amount)
