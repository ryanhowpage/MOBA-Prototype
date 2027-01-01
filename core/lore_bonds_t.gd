class_name LoreBondsT
extends Node
## Bonds of the eighteen Voyagers on Voyager Test. Kits ask the static
## functions below at the moment a bond matters; the rest follows the signals.
## Rival bonds need nothing here (Synergies pays them).

## Ability of the first partner -> the bond whose mark it leaves. The partner's
## follow-up fires the bond (claim), so the cooldown starts when it pays off.
const MARKS := {"Snap Shut": "both_doors", "Full Load": "both_doors", "Paint": "painted_target",
	"Close Pass": "home_on_fumes", "Escape Velocity": "home_on_fumes"}

var syn: Synergies


func _ready() -> void:
	syn = get_parent()
	syn.ability_cast.connect(_cast)
	syn.ability_hit.connect(_hit)
	syn.rescue_ready.connect(_rescue)


## `c`'s bond `id` when `c` is its first partner (or its second), else {}.
static func first(c, id: String) -> Dictionary:
	var b := LoreBondsA._bond(id, c)
	return b if not b.is_empty() and b.a == c else {}


static func second(c, id: String) -> Dictionary:
	var b := LoreBondsA._bond(id, c)
	return b if not b.is_empty() and b.b == c else {}


static func _key(id: String, c) -> String:
	return "%s:%d" % [id, c.get_instance_id()]


# ------------------------------------------------------------ ultimate echoes

func _cast(c, a: AbilityData) -> void:
	if a == null or a.key != "R":
		return
	match a.display_name:
		"Call Back":
			_ready_again(first(c, "thirty_nine_rings"), "Trumpet")
		"Midnight":
			_ready_again(first(c, "nine_seconds"), "Take It Back")
		"Point Of No Return":
			_constance_calling(first(c, "constance_calling"))
		"Groundbreaker":
			_ready_again(first(c, "the_landing_field"), "Hard-Light Barrier")
		"No Retreat":
			# Pressing R again to stop counts as a cast too.
			if c.kit is HooAhnKit and c.kit.quit_at != Game.match_time:
				_ready_again(first(c, "the_landing_field"), "Hard-Light Barrier")


func _ready_again(b: Dictionary, ability: String) -> void:
	if not b.is_empty() and LoreBondsA._near(b.a, b.b, b.data.params.range_m) and syn.fire(b, b.a, b.b):
		syn.refresh_ability(b.b, ability)


## Infall's ultimate goes on Wiretap's empty tape, as an enemy's would.
func _constance_calling(b: Dictionary) -> void:
	if b.is_empty() or not b.b.kit is WiretapKit or not b.b.kit.recordings.is_empty() \
			or not LoreBondsA._near(b.a, b.b, b.data.params.range_m) or not syn.fire(b, b.a, b.b):
		return
	b.b.kit.record_from(b.a, "infall")


# ------------------------------------------------------- marks and follow-ups

func _hit(c, target, a: AbilityData) -> void:
	if a == null or not c is Champion or not target.is_champion or target.team == c.team:
		return
	if MARKS.has(a.display_name):
		var b := first(c, MARKS[a.display_name])
		if not b.is_empty() and b.b.alive and Game.match_time >= float(b.ready_at):
			syn.mark(target, _key(b.data.bond_id, b.b), b.data.params.window_s)
	elif a.display_name == "Shaped Charge" and a == c.abilities.get("Q"):
		# Not the charges his hammer sticks on people: those hit with a copy.
		_scrap_for_supper(first(c, "scrap_for_supper"), target)
	elif a.display_name == "Grav Well":
		_the_other_half(first(c, "the_other_half"), target)
	elif a.display_name == "Last Call":
		_fourth_and_fifth(first(c, "fourth_and_fifth"), c, target)
	elif a.display_name == "Long Pulse":
		_fourth_and_fifth(second(c, "fourth_and_fifth"), c, target)


## Fourth And Fifth: `c`'s long shot hit `target`. The second of the two cracks
## it, like Blast and Bore.
func _fourth_and_fifth(b: Dictionary, c, target) -> void:
	if b.is_empty():
		return
	var partner = b.b if b.a == c else b.a
	if syn.has_mark(target, _key("fourth_and_fifth", c)) and syn.fire(b, c, partner, target):
		target.get_meta("bond_marks").erase(_key("fourth_and_fifth", c))
		target.set_meta("cracked_pct", b.data.params.damage_taken_pct)
		syn.mark(target, "cracked", b.data.params.duration_s)
		return
	if partner.alive:
		syn.mark(target, _key("fourth_and_fifth", partner), b.data.params.window_s)


## Spends the mark that `c`'s partner left on `target` and fires the bond.
## Returns the bond's numbers, or {} when there is nothing to spend.
static func claim(c, target, id: String) -> Dictionary:
	if not is_instance_valid(target) or not is_instance_valid(Game.synergies) or not Game.synergies.has_mark(target, _key(id, c)):
		return {}
	var b := second(c, id)
	if b.is_empty() or not Game.synergies.fire(b, c, b.a, target):
		return {}
	target.get_meta("bond_marks").erase(_key(id, c))
	return b.data.params


## Painted Target: this Both Sides hits harder and loads shells.
static func both_sides(c, target) -> Dictionary:
	var p := claim(c, target, "painted_target")
	if not p.is_empty():
		c.kit.load_shells(int(p.shells))
	return p


## Home On Fumes: the step In Phase starts from on `target`, if that is more
## than the `count` it has.
static func head_start(c, target, count: int) -> int:
	var b := second(c, "home_on_fumes")
	if b.is_empty() or count >= int(b.data.params.steps) or claim(c, target, "home_on_fumes").is_empty():
		return count
	return int(b.data.params.steps)


# --------------------------------------------------------------------- relays

func _scrap_for_supper(b: Dictionary, target) -> void:
	if b.is_empty() or not b.b.kit is CompactorKit or not LoreBondsA._near(b.b, target, b.data.params.range_m) \
			or not syn.fire(b, b.a, b.b, target):
		return
	b.b.kit.drop_cube(target.global_position, b.b.abilities["Q"])


## Everyone one Grav Well hits is marked. The bond fires when Infall's disc
## first burns one of them.
func _the_other_half(b: Dictionary, target) -> void:
	if b.is_empty() or not b.b.alive or Game.match_time < float(b.ready_at):
		return
	b.unpaid = true
	syn.mark(target, _key("the_other_half", b.b), b.data.params.duration_s)


## How much harder Hot Disc burns `target`.
static func disc_mult(c, target) -> float:
	if not is_instance_valid(Game.synergies) or not Game.synergies.has_mark(target, _key("the_other_half", c)):
		return 1.0
	var b := second(c, "the_other_half")
	if b.is_empty():
		return 1.0
	if b.get("unpaid", false):
		b.unpaid = false
		Game.synergies.fire(b, c, b.a, target)
	return 1.0 + b.data.params.bonus_damage_pct / 100.0


## Look, Don't Listen: true when a pulse along this line is charged by one of
## Photon's mirrors.
static func mirror_charges(c, from: Vector3, to: Vector3, half_width: float) -> bool:
	var b := second(c, "look_dont_listen")
	return not b.is_empty() and Game.match_time >= float(b.ready_at) and Mirror.passed(b.a, from, to, half_width) != null \
			and Game.synergies.fire(b, c, b.a)


## Vault Two-Eleven: true when Wingbeat leaves a second dust on `target`. One
## Wingbeat counts once, however many it hits in the field.
static func second_dust(c, target) -> bool:
	var by = Unit.pending_hit_ability
	if not by is AbilityData or by.display_name != "Wingbeat":
		return false
	var b := second(c, "vault_two_eleven")
	if b.is_empty() or LoreBondsB.zone_at(b.a, "Cryo Field", target.global_position) == null:
		return false
	if float(b.get("beat_at", -INF)) != Game.match_time:
		if not Game.synergies.fire(b, c, b.a, target):
			return false
		b.beat_at = Game.match_time
	return true


## The Tenth Sun: Heat Flare lit on Stoker's coals reaches farther, and the
## coals under her burn longer.
static func cast_ability(c, a: AbilityData) -> AbilityData:
	if a.kind != "flare_aura":
		return a
	var b := first(c, "the_tenth_sun")
	if b.is_empty():
		return a
	var beds := KitZone.active.filter(func(z): return z is StokerKit.CoalBed and z.caster == b.b and not z.visual_only \
			and not z.is_queued_for_deletion() and z.covers(c))
	if beds.is_empty() or not Game.synergies.fire(b, c, b.b):
		return a
	for bed in beds:
		bed.total += b.data.params.extra_coal_s
		bed.left += b.data.params.extra_coal_s
	var wider: AbilityData = a.duplicate()
	wider.radius *= 1.0 + b.data.params.size_bonus_pct / 100.0
	return wider


## The Tenth Sun on screen. Online only this event tells a viewer the size.
static func draw(ev: Dictionary) -> void:
	var u = ev.get("unit")
	if ev.get("bond", "") != "the_tenth_sun" or not is_instance_valid(u) or not u is Champion:
		return
	u.set_meta("wide_flare_until", Game.match_time + _flare_of(u).duration)
	StatusFx.refit_flare(u)


static func _flare_of(u) -> AbilityData:
	return u.data.abilities.filter(func(a): return a != null and a.kind == "flare_aura")[0]


## How much wider than usual `u`'s Heat Flare is, for a viewer.
static func flare_size(u) -> float:
	if u.get_meta("wide_flare_until", -INF) <= Game.match_time:
		return 1.0
	return 1.0 + load("res://data/synergies/the_tenth_sun.tres").params.size_bonus_pct / 100.0


## The Empty Wing: Beepis's second round hit `target`.
static func second_round(c, target) -> void:
	if not target is Champion or not target.alive or target.team == c.team:
		return
	var b := first(c, "the_empty_wing")
	if not b.is_empty() and b.b.kit is WingmanKit and b.b.kit.cover_from_wing(c, target):
		Game.synergies.fire(b, b.b, c, target)


# -------------------------------------------------------------------- rescues

func _rescue(b: Dictionary, hurt, rescuer) -> void:
	if b.data.bond_id != "three_was_enough" or hurt != b.b or not syn.fire(b, rescuer, hurt):
		return
	syn.refresh_ability(rescuer, "Take It Back")
	syn.arm(rescuer, "Take It Back", "three_was_enough", b.data.params.window_s)
	syn.rescue_order(rescuer, hurt, "Take It Back", b.data.params.window_s, b.data.params.range_m)


## The ally whose steps Retrograde keeps as well as his own, or null.
static func walks_with(c):
	var b := first(c, "three_was_enough")
	return b.b if not b.is_empty() else null


## Take It Back takes Gemini along, to where they stood `seconds` ago. `from`
## is where he cast it; Airlock's closed door between the two of them stops it.
static func take_along(c, from: Vector3, seconds: float) -> void:
	var b := first(c, "three_was_enough")
	if b.is_empty() or not b.b.alive or not Game.synergies.consume_armed(c, "Take It Back", "three_was_enough"):
		return
	var friend: Champion = b.b
	if AirlockKit.separated(from, friend.global_position):
		return
	if friend.carry == null and not friend.in_stasis() and not friend.moved_by_others():
		var here := friend.global_position
		var spot: Vector3 = c.kit.was_at(friend, seconds)
		friend.cancel_dash()
		friend.teleport_to(Vector3(spot.x, here.y, spot.z))
		friend._last_pos = friend.global_position
		friend.knocked = false
		friend.move_target = null
		c.kit.moment("undo", "W", friend, here, {"px": friend.global_position.x, "pz": friend.global_position.z})
	var p: Dictionary = b.data.params
	friend.grant_shield(p.shield + p.shield_per_level * (c.level - 1), p.window_s, c)


## Thawed Out: Tardigrade just curled up. Bivouac has until it ends to patch it.
static func curled(c, seconds: float) -> void:
	var b := second(c, "thawed_out")
	if b.is_empty() or not LoreBondsA._near(b.a, c, b.data.params.range_m) or not Game.synergies.fire(b, b.a, c):
		return
	Game.synergies.refresh_ability(b.a, "Patch")
	Game.synergies.arm(b.a, "Patch", "thawed_out", seconds)
	Game.synergies.rescue_order(b.a, c, "Patch", seconds)


static func patched(c, target, a: AbilityData) -> void:
	if a.display_name != "Patch":
		return
	var b := first(c, "thawed_out")
	if not b.is_empty() and target == b.b and target.kit is TardigradeKit and target.kit.husk > 0.0 \
			and Game.synergies.consume_armed(c, "Patch", "thawed_out"):
		target.kit.thaw = b.data.params.extra_wake_pct / 100.0
