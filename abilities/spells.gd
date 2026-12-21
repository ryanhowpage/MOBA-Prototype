class_name Spells
extends RefCounted
## Utility spells: loads the pool (data/spells/*.tres, in the order of
## data/spell_rules.tres), the per-class pairs bots take, checks a player's
## two picks, and writes the text the pick screen and tooltips show.
## Every player takes two different spells, on D (index 0) and F (index 1).

const DIR := "res://data/spells/"
const RULES_PATH := "res://data/spell_rules.tres"
## Keys shown for spell slot 0 and 1. The real binding is the spell_1 and
## spell_2 input actions (Game._setup_input).
const KEYS := ["D", "F"]

static var _cache: Array = []
static var _rules: SpellRules = null


static func rules() -> SpellRules:
	if _rules == null:
		_rules = load(RULES_PATH)
	return _rules


## Every spell in the pool, in pick-screen order.
static func all() -> Array:
	if not _cache.is_empty():
		return _cache
	var found := {}
	var dir := DirAccess.open(DIR)
	if dir == null:
		return []
	for f in dir.get_files():
		# Exported builds list "x.tres.remap"; load() still takes "x.tres".
		var file := f.trim_suffix(".remap")
		if file.ends_with(".tres"):
			var res = load(DIR + file)
			if res is SpellData and res.id != "":
				found[res.id] = res
	for id in rules().pool:
		if found.has(id):
			_cache.append(found[id])
	return _cache


static func by_id(id: String) -> SpellData:
	for s in all():
		if s.id == id:
			return s
	return null


## The pair (two ids, D then F) bots of `champion_class` take; also the hint
## on the pick screen.
static func default_ids(champion_class: String) -> Array:
	var r := rules()
	var pair = r.bot_defaults.get(champion_class, r.fallback)
	return checked_ids(Array(pair), Array(r.fallback))


## `ids` made valid: known spells, no repeats, exactly rules().picks of them.
## Gaps are filled from `fill` (then from the pool), so the result is always
## a full set of different spells.
static func checked_ids(ids: Array, fill: Array = []) -> Array:
	var want := rules().picks
	var out: Array = []
	for list in [ids, fill, all().map(func(s): return s.id)]:
		for id in list:
			if out.size() >= want:
				break
			if id is String and by_id(id) != null and not out.has(id):
				out.append(id)
	return out


## SpellData for each id (skipping unknown ones).
static func from_ids(ids: Array) -> Array:
	var out: Array = []
	for id in ids:
		var s := by_id(str(id))
		if s != null:
			out.append(s)
	return out


## The spells' ids, for sending and saving.
static func ids_of(spells: Array) -> Array:
	return spells.map(func(s): return s.id if s != null else "")


## Tooltip: name, what it does (numbers at `champion_level`, or "per level"
## when it's 0), what it's for, and the cooldown.
static func describe(s: SpellData, champion_level := 0, key := "") -> String:
	if s == null:
		return ""
	var lines := PackedStringArray()
	lines.append(("[%s] " % key if key != "" else "") + s.display_name)
	lines.append(AbilityText.wrap_text(effect(s, champion_level)))
	var passive := jungle_regen_text(s)
	if passive != "":
		lines.append(AbilityText.wrap_text(passive))
	if s.purpose != "":
		lines.append(AbilityText.wrap_text("For: " + s.purpose))
	var cd := "Cooldown %s s (fixed)" % _n(s.cooldown)
	if s.usable_from > 0.0:
		cd += ", usable from %d:%02d" % [int(s.usable_from) / 60, int(s.usable_from) % 60]
	lines.append(cd)
	return "\n".join(lines)


## The passive line for a spell that gives regen in the jungle while
## equipped, or "" when it gives none.
static func jungle_regen_text(s: SpellData) -> String:
	if s == null or (s.jungle_hp_regen <= 0.0 and s.jungle_mana_regen <= 0.0):
		return ""
	var parts := PackedStringArray()
	if s.jungle_hp_regen > 0.0:
		parts.append("+%s health" % _n(s.jungle_hp_regen))
	if s.jungle_mana_regen > 0.0:
		parts.append("+%s mana" % _n(s.jungle_mana_regen))
	return "Passive while equipped: %s regen per second while you are in the jungle (off the lanes and outside the bases)." % " and ".join(parts)


## The sentence saying what the spell does.
static func effect(s: SpellData, champion_level := 0) -> String:
	var amt := _amount(s, champion_level)
	match s.kind:
		"blink":
			return "Teleports you up to %s m toward the cursor, instantly." % _n(s.cast_range)
		"haste":
			return "+%d%% move speed%s over %s s. You pass through units." % [roundi(s.move_speed_pct * 100.0), ", fading" if s.haste_fades else "", _n(s.duration)]
		"medkit":
			return "Heals you and the most hurt allied Voyager within %s m for %s. Both get +%d%% move speed for %s s." % [_n(s.radius), amt, roundi(s.move_speed_pct * 100.0), _n(s.duration)]
		"team_shield":
			return "Shields you and every allied Voyager within %s m for %s for %s s." % [_n(s.radius), amt, _n(s.duration)]
		"burn":
			var extra := PackedStringArray()
			if s.reveal:
				extra.append("revealed")
			if s.wound_pct > 0.0:
				extra.append("healing cut %d%%" % roundi(s.wound_pct * 100.0))
			return "Marks the enemy Voyager nearest the cursor within %s m: %s %s damage over %s s%s." % [_n(s.cast_range), amt, s.damage_type_name(), _n(s.duration), (", " + ", ".join(extra)) if not extra.is_empty() else ""]
		"jammer":
			return "The enemy Voyager nearest the cursor within %s m is slowed %d%%, deals %d%% less damage and takes %d%% more damage for %s s." % [_n(s.cast_range), roundi(s.slow_pct * 100.0), roundi(s.damage_dealt_cut * 100.0), roundi(s.damage_taken_pct * 100.0), _n(s.duration)]
		"cleanse":
			return "Removes stuns, slows and silences on you, then %s s of immunity to new ones. Works while stunned." % _n(s.immunity)
		"salvage_claw":
			return "%s %s damage to the monster, Salvage drone or enemy minion nearest the cursor within %s m (never a Voyager). Heals you %d%% of your max health." % [amt, s.damage_type_name(), _n(s.cast_range), roundi(s.heal_max_hp_pct * 100.0)]
		"transit":
			return "Channel %s s, then arrive at the allied tower (recaptured ruins too), minion or ward nearest the cursor (beside a minion where it stood when you started). Taking damage or losing the destination cancels the channel without starting its cooldown." % _n(s.delay)
		"revive":
			return "Usable only while dead: respawn at once in your fountain."
	return s.kind


static func _amount(s: SpellData, champion_level: int) -> String:
	if champion_level > 0:
		return str(int(s.amount_at(champion_level)))
	if s.damage_per_level > 0.0:
		return "%s + %s per level after 1" % [_n(s.damage), _n(s.damage_per_level)]
	return _n(s.damage)


static func _n(v: float) -> String:
	return str(int(v)) if is_equal_approx(v, roundf(v)) else "%.1f" % v
