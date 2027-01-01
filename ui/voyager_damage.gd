class_name VoyagerDamage
## Which kind of damage a Voyager's abilities mostly deal, for the Kinetic and
## Energy filters in Voyager select. Read from the abilities themselves, so a
## rework can't leave it wrong. Basic attacks don't count: they are kinetic for
## nearly everyone.

const KINETIC := "Kinetic"
const ENERGY := "Energy"
const COLORS := {KINETIC: Color("FF9F5A"), ENERGY: Color("C29BFF")}
## KIN and NRG of a Voyager in the middle of a match.
const MID_KIN := 120.0
const MID_NRG := 150.0

static var _known := {}


static func of(d: ChampionData) -> String:
	if d == null:
		return ""
	if not _known.has(d.resource_path):
		_known[d.resource_path] = _read(d)
	return _known[d.resource_path]


static func _read(d: ChampionData) -> String:
	var dealt := {"kinetic": 0.0, "energy": 0.0, "true": 0.0}
	var kit := {}
	for a: AbilityData in d.abilities:
		if a == null:
			continue
		kit[a.key] = a
		var hit := (a.damage + 2.0 * a.damage_per_rank + (a.ad_ratio + a.bonus_ad_ratio) * MID_KIN + a.ap_ratio * MID_NRG) / maxf(a.cooldown, 4.0)
		dealt[["kinetic", "energy", "true"][a.damage_type_id()]] += hit
	if is_equal_approx(dealt.kinetic, dealt.energy):
		return ENERGY if Champion.kit_is_energy(kit, d.champion_class in ["Mage", "Enchanter"]) else KINETIC
	return KINETIC if dealt.kinetic > dealt.energy else ENERGY
