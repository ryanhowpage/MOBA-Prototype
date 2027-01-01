class_name StatusFx
extends Node3D
## Lasting status effects drawn on a unit for as long as they last: stun,
## slow, silence, stasis, shield, burn, wounds, jammed (deals less, takes
## more), haste, revealed, empowered, amplified, guarded, crowd-control
## immunity (System Purge), healing over time, blinded wards, leashed
## (Safety Tether), and for pets and their prey: frenzied (Solar Flare),
## hunted (Binary Lock) and enlarged (Red Giant), and Chorus's next chord
## being Dissonance (a pink ring as wide as it reaches), and rooted (Ballast
## Plating: cargo straps pinning the feet), and airborne (knocked up by
## Anchor Drop: thrown into the air over a dust ring). Each has its
## own look. Presentation only: it reads the unit's state and
## never changes it.
##
## FxDirector adds one to every unit that can carry a status. Online, the
## server packs the statuses the snapshot didn't already carry into its unit
## flags (extra_flags) and clients unpack them (apply_extra_flags), so a
## puppet shows exactly what the server's unit has.

## Every status this draws, in drawing order. Roadmap Voyagers: Causality
## Loop replaying Tachyon's attacks (looping), Quasar's full core (fed), and
## Solstice's Night and dual stances (night, dual).
const IDS := ["stun", "slow", "silence", "stasis", "shield", "burn", "wounds", "jammed", "haste",
	"revealed", "empowered", "amplified", "guarded", "immune", "regen", "blinded", "leashed",
	"sight_capped", "grounded", "shredded", "marked",
	"frenzied", "hunted", "enlarged", "branded", "flocked", "scattered", "dissonant", "rooted", "airborne", "spellblade", "rhythm", "charged", "frosted",
	"looping", "fed", "night", "dual",
	"taunted", "parrying", "jumping", "flaring",
	"linked", "harmony", "broadcasting", "orbit_spin",
	"focused", "reflecting", "ghosted", "veiled",
	"nightmarked", "magnetized",
	"river_current", "overclocked",
	"eclipsed", "shield_locked", "drop_marked", "brood", "brood_prey", "fortified", "reinforced", "surging",
	"stowed", "stow_carrying", "clutch", "redline", "red_light", "drawn_fire", "steam_mantle",
	"frightened", "asleep"]
## Set on a unit whose own ability draws what holds it, so the golden stasis
## shell stays away.
const OWN_SHELL := &"own_shell"

## Statuses that come in stacks: MarkFx draws them, with their count.
const MARKS := ["nightmarked", "flocked", "shredded"]

## Looks made of solid pieces, which snap into place.
const SOLID := ["stun", "slow", "rooted", "haste", "grounded"]

## Statuses that also hang a sign beside the body (SignRack): status -> [the
## MarkMesh picture, 1 for what the unit suffers (right) or -1 for what helps
## it (left)], the most important first.
const SIGNS := {
	"silence": ["mute", 1],
	"taunted": ["bang", 1],
	"frightened": ["bang", 1],
	"eclipsed": ["eclipse", 1],
	"marked": ["cross", 1],
	"drop_marked": ["down", 1],
	"brood_prey": ["leaf", 1],
	"revealed": ["eye", 1],
	"sight_capped": ["blind_eye", 1],
	"magnetized": ["magnet", 1],
	"wounds": ["noheal", 1],
	"shield_locked": ["noward", 1],
	"branded": ["brand", 1],
	"drawn_fire": ["horn", 1],
	"red_light": ["stop", -1],
	"redline": ["flame", -1],
	"clutch": ["gear", -1],
	"looping": ["loop", -1],
	"overclocked": ["bolt", -1],
	"amplified": ["blade", -1],
	"surging": ["drop", -1],
	"reinforced": ["ward", -1],
	"linked": ["link", -1],
	"harmony": ["note", -1],
	"night": ["moon", -1],
}

## Buff bits the server sends per Voyager in "status_buffs" (DedicatedServer._status_buff_state),
## kept on the puppet as meta "sx": damage cut (Tow Cable, Grit and the
## like), bonus resists (Halo Field) and a lifesteal surge.
const SX_FORTIFIED := 1
const SX_REINFORCED := 2
const SX_SURGING := 4
## Its slow or its stun is ice (StatusBody).
const SX_CHILLED := 8
const SX_FROZEN := 16

## Snapshot flag bits for statuses (DedicatedServer.FLAG_* use the bits below 2048).
const FLAG_HASTE := 1 << 11
const FLAG_JAMMED := 1 << 12
const FLAG_BURN := 1 << 13
const FLAG_WOUNDS := 1 << 14
const FLAG_REVEALED := 1 << 15
const FLAG_EMPOWERED := 1 << 16
const FLAG_AMPLIFIED := 1 << 17
const FLAG_GUARDED := 1 << 18
const FLAG_IMMUNE := 1 << 19
const FLAG_REGEN := 1 << 20
const FLAG_LEASHED := 1 << 21
## Bit 21 is taken by "leashed" (Astronaut); the Nebula-Touched statuses
## start at 22.
const FLAG_SIGHT_CAPPED := 1 << 22
const FLAG_GROUNDED := 1 << 23
const FLAG_SHREDDED := 1 << 24
const FLAG_MARKED := 1 << 25
## Second status word (snapshot field flags2, protocol 45): status id ->
## [bit, field]. The status is on while the unit's `field` (seconds left)
## is above 0; online, a puppet's field is set to 1 or 0 from the bit. Add
## a status here, in IDS and COLORS, and give it a look in _make; nothing
## else in the netcode needs to change. Bits are reserved in blocks of four
## for the roadmap Voyager groups so parallel branches never collide:
##   0-3 Comet/Magnetar/Meridian, 4-7 Sable/Ferrite/Redshift,
##   8-11 Capcom/Accretor/Q.U.I.N.N., 12-15 Photon/Albedo/Mirage,
##   16-19 Ansible/Cadence/Orrery, 20-23 Oort/Gyre/Cinder,
##   24-27 Tachyon/Quasar/Solstice, 28-31 Perihelion/Equinox/Parsec.
## Bivouac's Pressurized state uses bit 1 of the second snapshot word.
const TELEPORT_PARITY_BIT := 1 << 3
const KNOCKED_BIT := 1 << 2
const PRESSURIZED_BIT := 1 << 1
const FLAGS2 := {
	# Comet's Coma: frost built, his next ability slows more.
	"red_light": [8, "red_light_time"],
	"drawn_fire": [9, "drawn_fire_time"],
	"frosted": [0, "coma_frost"],
	# Photon, Albedo, Mirage (bits 12-15).
	"focused": [12, "mirror_focus_time"],
	"reflecting": [13, "reflect_time"],
	"ghosted": [14, "ghost_time"],
	"veiled": [15, "veil_time"],
	# Tachyon's Causality Loop, Quasar's full core (Feed), Solstice's Night
	# stance and her dual stance (Solstice).
	"looping": [24, "loop_time"],
	"fed": [25, "fed_full"],
	"night": [26, "night_stance"],
	"dual": [27, "dual_time"],
	"taunted": [28, "taunt_time"], "parrying": [29, "parry_time"],
	"jumping": [30, "jump_time"], "flaring": [31, "flare_time"],
	# Ansible's Paired link (on her and her Linked ally), Cadence's Harmony
	# speed and her Broadcast, and Orrery's planets spinning.
	"linked": [16, "linked_time"],
	"harmony": [17, "harmony_time"],
	"broadcasting": [18, "broadcast_time"],
	"orbit_spin": [19, "orbit_spin_time"],
	# Sable, Ferrite and Redshift (bits 4-7): Sable's Mark and Ferrite's
	# magnetize. The mark count rides on "marks" passive events (StackMarks).
	"nightmarked": [4, "marks_time"],
	"magnetized": [5, "magnet_time"],
	# Relay Prime: the Overclock Sentinel's buff (+attack speed and haste
	# for its killer). Bit 11 of the Capcom/Accretor/Q.U.I.N.N. block, which they
	# shipped without using.
	"overclocked": [11, "overclock_time"],
	# Umbra's Full Eclipse (no healing or shielding at all) and Kessler
	# Syndrome (no shield gains). Bits 22-23 of the Oort/Gyre/Cinder block,
	# which they shipped without using.
	"eclipsed": [22, "heal_block_time"],
	"shield_locked": [23, "shield_lock_time"],
	# Drogue's Drop coming down on this unit (its warning ring follows it).
	"clutch": [10, "clutch_time"],
	"redline": [21, "redline_time"],
	"drop_marked": [20, "drop_marked_until"],
	# Stowaway riding inside a minion (on her), and the minion carrying her
	# (bits 6-7 of the Sable/Ferrite/Redshift block, which they left unused).
	"stowed": [6, "stow_left"],
	"stow_carrying": [7, "stow_carry_left"],
}

## A puppet only knows a sight cap is on, not how tight: fog is drawn at this.
const PUPPET_SIGHT_CAP := 4.0
## Pets (Goobler's Pickler) use bits 26-28.
const FLAG_FRENZIED := 1 << 26
const FLAG_HUNTED := 1 << 27
const FLAG_ENLARGED := 1 << 28
## Fixation Brand (Starless item), apart from Vigil's mark.
const FLAG_BRANDED := 1 << 29
## Corvid: Flock Mark drones on a unit, and Corvid scattered into her flock.
## Bit 31 is the last one the u32 snapshot field holds.
const FLAG_FLOCKED := 1 << 30
const FLAG_SCATTERED := 1 << 31

## Colors, one per status, picked to stay apart from each other and from the
## team colors.
const COLORS := {
	"stun": Color("FFE04A"), "slow": Color("3FD6E8"), "silence": Color("B07CFF"), "stasis": Color("FFD873"),
	"steam_mantle": Color("8FF0FF"),
	"shield": Color("DDF3FF"), "burn": Color("FF9E1F"), "wounds": Color("B3125B"), "jammed": Color("FF3FD0"),
	"haste": Color("6CFFD0"), "revealed": Color("FFBE3D"), "empowered": Color("FFF2B0"), "amplified": Color("FF7AD9"),
	"guarded": Color("6FFFF5"), "immune": Color("9A86FF"), "regen": Color("5CFFD6"), "blinded": Color("8A90B8"),
	"leashed": Color("FFB347"),
	"sight_capped": Color("5B3FD0"), "grounded": Color("FFDB3C"), "shredded": Color("C9A6FF"), "marked": Color("E8ECF4"),
	"frenzied": Color("FFC93C"), "hunted": Color("FF4F9F"), "enlarged": Color("FFD13A"),
	"branded": Color("B8FF3C"),
	"flocked": Color("2B2F3A"), "scattered": Color("101218"),
	"dissonant": Color("FF73B3"),
	"rooted": Color("D9C27A"),
	"airborne": Color("9FF9FF"),
	"spellblade": Color("B39CFF"),
	"rhythm": Color("6AFDFF"),
	"charged": Color("E9B8FF"),
	"frosted": Color("CFF6FF"),
	"focused": Color("FFF3A8"),
	"reflecting": Color("D6F0FF"),
	"ghosted": Color("D9A6FF"),
	"veiled": Color("F2E2FF"),
	"looping": Color("FFCD4D"),
	"fed": Color("9D8CFF"),
	"night": Color("775FFF"),
	"dual": Color("FFE6A0"),
	"clutch": Color("FFB000"), "redline": Color("FF9D00"),
	"drop_marked": Color("FFBE3D"),
	"stowed": Color("E07BFF"), "stow_carrying": Color("C45BE6"),
	"red_light": Color("C62970"), "drawn_fire": Color("FF58A4"),
	"frightened": Color("C7F03A"), "asleep": Color("A9B8FF"),
	"taunted": Color("FFAC3C"), "parrying": Color("F4F1E0"), "jumping": Color("7FFFEC"), "flaring": Color("FFB13B"),
	"linked": Color("C9A8FF"),
	"brood": Color("A6E83A"), "brood_prey": Color("E6EE5A"),
	"fortified": Color("E8C27A"), "reinforced": Color("B8A0FF"), "surging": Color("FF5FC8"),
	"harmony": Color("7FFFE1"),
	"broadcasting": Color("A8EEFF"),
	"orbit_spin": Color("D9B36A"),
	# Sable's Mark and Ferrite's magnetize ride on passive effect events
	# online (see StackMarks and Magnetize), not snapshot bits.
	"nightmarked": Color("856FFF"), "magnetized": Color("E0D23A"),
	# The Overclock Sentinel's amber (NpcFx.SENTINEL family).
	"river_current": Color("aa88ff"),
	"overclocked": Color("FFE438"),
	"eclipsed": Color("FFC857"), "shield_locked": Color("39EBFF"),
}

var unit: Node3D
var _fx := {}
var _on := {}
var _sample := {}
## The unit's stacking marks (visuals/mark_fx.gd), from its first one on.
var _marks: MarkFx
var _signs: SignRack
## Ice and soot on the body itself (visuals/status_body.gd), from the first on.
var _body: StatusBody
const NPC_INTERVAL := 1.0 / 12.0
const MARK_INTERVAL := 0.05
static var _phase := 0
var _interval := 0.0
var _until_scan := 0.0
var _until_marks := 0.0
## Seconds since the last look while nobody can see the Voyager (_unseen).
var _rested := 0.0
## Those that skipped their look this frame (instance ids), for look_again().
static var _skipped: Array[int] = []


static func for_unit(u: Node3D) -> StatusFx:
	var s := StatusFx.new()
	s.name = "StatusFx"
	s.unit = u
	if u is Minion or u is Monster or u is Ward:
		s._interval = NPC_INTERVAL
		# A stride coprime with 17 spreads even a single small wave across the interval.
		s._until_scan = NPC_INTERVAL * _phase / 17.0
		_phase = (_phase + 7) % 17
	return s


func _process(delta: float) -> void:
	if unit == null or not is_instance_valid(unit):
		queue_free()
		return
	if _interval > 0.0 and Engine.time_scale > 0.0:
		_until_scan -= delta / Engine.time_scale
		if _until_scan > 0.0:
			return
		_until_scan = _interval - fposmod(-_until_scan, _interval)
		if Offstage.away(unit.global_position) and Offstage.in_match(self):
			return
	elif _interval <= 0.0 and _unseen():
		# Its sounds are still heard, so it is looked at, only less often.
		_rested += delta
		if _rested < NPC_INTERVAL:
			_skipped.append(get_instance_id())
			return
		delta = _rested
	_look(delta)


## The camera may have jumped after the units had their turn: whoever it shows
## now gets its signs of this frame, not those of its last look (Offstage).
static func look_again() -> void:
	for id in _skipped:
		var s := instance_from_id(id) as StatusFx
		if s != null and is_instance_valid(s.unit) and not s._unseen():
			s._look(s._rested)
	_skipped.clear()


func _look(delta: float) -> void:
	_rested = 0.0
	StatusFx.active(unit, _sample)
	_dress_body()
	# A talent or a late snapshot can resize a cached or already active ring.
	if _sample.has("flaring") or _sample.has("broadcasting"):
		var id := "flaring" if _sample.has("flaring") else "broadcasting"
		if _fx.has(id) and not is_equal_approx(_fx[id].get_meta("reach"), _reach(id)):
			_fx[id].queue_free()
			_fx.erase(id)
			if _on.has(id):
				_fx[id] = _build(id)
				_show(_fx[id], true)
	# Counts change with hits, not frames: twenty looks a second are plenty.
	_until_marks -= maxf(delta, _interval)
	if _until_marks <= 0.0 or _sample != _on:
		_until_marks = MARK_INTERVAL
		var marks := MarkFx.shown(unit)
		if _marks == null and not marks.is_empty():
			_marks = MarkFx.for_unit(unit)
			add_child(_marks)
		if _marks != null:
			_marks.show_marks(marks)
		_hang_signs(MarkFx.signs(marks))
	if _sample == _on:
		return
	for id in IDS:
		if id in MARKS:
			continue
		var want: bool = _sample.has(id)
		if want == _on.get(id, false):
			continue
		# Summit can switch between a standard launch and his own pose.
		if want and id == "jumping" and _fx.has(id) and FxCatalog.champion_id(unit) == "summit":
			_fx[id].queue_free()
			_fx.erase(id)
		if want and not _fx.has(id):
			_fx[id] = _build(id)
		if _fx.has(id):
			_show(_fx[id], want)
		# Decoys sound like the Voyager they copy, or silence would tell them apart.
		if want and (unit is Champion or unit is Decoy or unit is Afterimage) and Audio.STATUS_HITS.has(id):
			Audio.play_status(id, unit, unit.global_position)
	var previous := _on
	_on = _sample
	_sample = previous


## Whether nobody can see this Voyager or copy now: hidden in the fog, or far
## out of view. Its statuses show from the first frame it is seen again.
func _unseen() -> bool:
	return not unit.visible or Offstage.away(unit.global_position) and Offstage.in_match(self)


## Ice and fire on a Voyager's body, or on a copy's.
func _dress_body() -> void:
	if not (unit is Champion or unit is Decoy or unit is Afterimage):
		return
	if not Display.effect("status_bodies"):
		if is_instance_valid(_body):
			_body.queue_free()
		_body = null
		return
	var cold := StatusBody.cold_of(unit)
	var burning: bool = _sample.has("burn")
	# A skin that changes form drops its old body, and this with it.
	if not is_instance_valid(_body):
		_body = null
		if cold == StatusBody.Cold.NONE and not burning:
			return
		_body = StatusBody.for_unit(unit)
		if _body == null:
			return
	if cold != _body.cold or burning != _body.burning:
		_body.set_state(cold, burning)


## Hangs the signs of the statuses in _sample and of `marks` (MarkFx.signs).
func _hang_signs(marks: Array) -> void:
	var list := []
	if not _sample.is_empty():
		for id in SIGNS:
			# A minion being seen changes nothing for anyone in the fight.
			if id == "revealed" and unit is Minion:
				continue
			if _sample.has(id):
				list.append([id, SIGNS[id][0], SIGNS[id][1], COLORS[id], MarkFx.LASTS])
	list.append_array(marks)
	if _signs == null:
		if list.is_empty():
			return
		_signs = SignRack.for_unit(unit)
		add_child(_signs)
	elif list.is_empty() and _signs.bare():
		return
	_signs.show_signs(list)


## The statuses `u` has right now, as {id: true}.
static func active(u, on: Dictionary = {}) -> Dictionary:
	on.clear()
	if u == null or not is_instance_valid(u) or not u.alive:
		return on
	if u is Champion and u.geyser != null and u.geyser.mantle_left > 0:
		on["steam_mantle"] = true
	if Game.is_team(u.team) and PrismKoiCamp.current_at(u.team, u.global_position):
		on["river_current"] = true
	if u is Minion:
		if not BroodIcons.shown(u).is_empty():
			on["brood"] = true
	elif u.is_champion and u.get_meta("druid_focus_end", 0.0) > Game.match_time:
		on["brood_prey"] = true
	# Most units have no status most of the time: is_plain answers for all of
	# these at once, so only a unit with one of them is asked one by one.
	var plain := is_plain(u)
	if not plain:
		if u.is_asleep():
			on["asleep"] = true
		elif u.is_stunned():
			on["stun"] = true
		if u.is_frightened():
			on["frightened"] = true
		if u.is_slowed():
			on["slow"] = true
		if u.is_silenced():
			on["silence"] = true
		if u.in_stasis():
			on["stasis"] = true
		if u.burn_time > 0.0:
			on["burn"] = true
		if u.jam_time > 0.0:
			on["jammed"] = true
		if u.haste_time > 0.0:
			on["haste"] = true
		if u.revealed_until > Game.match_time:
			on["revealed"] = true
		if u.guard_time > 0.0:
			on["guarded"] = true
		# What Truss builds is always immune: nothing to point out.
		if u.cc_immune_time > 0.0 and not u is TrussBuild:
			on["immune"] = true
		if u.blind_time > 0.0:
			on["blinded"] = true
		if u.leash_time > 0.0:
			on["leashed"] = true
		if u.sight_cap_time > 0.0:
			on["sight_capped"] = true
		if u.grounded_time > 0.0:
			on["grounded"] = true
		if u.shred_time > 0.0:
			on["shredded"] = true
		if u.mark_time > 0.0:
			on["marked"] = true
		if u.brand_time > 0.0:
			on["branded"] = true
		if u.flock_stacks > 0.0:
			on["flocked"] = true
		if u.scatter_time > 0.0:
			on["scattered"] = true
		if u.hunted_time > 0.0:
			on["hunted"] = true
	if u.shield > 0.0:
		on["shield"] = true
	# Rooted is a match time, so puppets show it from the "rooted" effect event.
	if u.root_until > Game.match_time:
		on["rooted"] = true
	# Airborne too: puppets show it from the "knocked_up" effect event.
	if u.airborne_until > Game.match_time:
		on["airborne"] = true
	# Online these come from the server's buff bits (DedicatedServer._status_buff_state).
	var sx: int = int(u.get_meta("sx", 0)) if u.puppet else 0
	if u.damage_cut_time > 0.0 or sx & SX_FORTIFIED:
		on["fortified"] = true
	if u.resist_bonus_time > 0.0 or sx & SX_REINFORCED:
		on["reinforced"] = true
	if sx & SX_SURGING:
		on["surging"] = true
	# Vigil's Fixation charge. Puppets learn it from the passive's effect
	# events (FxDirector.play keeps a "spellblade_until" match time on them).
	if u.has_meta("spellblade_until") and float(u.get_meta("spellblade_until")) > Game.match_time:
		on["spellblade"] = true
	# Beepis's Courier's Rhythm charge; puppets keep a "rhythm_until" time
	# from the passive's events (FxDirector.play), like Vigil's charge.
	if u.has_meta("rhythm_until") and float(u.get_meta("rhythm_until")) > Game.match_time:
		on["rhythm"] = true
	if u is Champion:
		_active_voyager(u, on)
	elif u is Pet:
		if u.frenzy_time > 0.0:
			on["frenzied"] = true
		if u.grow_time > 0.0:
			on["enlarged"] = true
	if not plain or (u is Champion and not _is_plain_voyager(u)):
		for f in _flag_fields(u):
			if float(u.get(f[1])) > 0.0:
				on[f[0]] = true
	# A full healing block (Full Eclipse) shows as its own look, not as wounds.
	if on.has("eclipsed"):
		on.erase("wounds")
	if on.has("stasis") and u.has_meta(OWN_SHELL):
		on.erase("stasis")
	# Parsec Jump uses stasis to leave the fight, but he's in the sky, not in a shell.
	if on.has("jumping"):
		on.erase("stasis")
	if on.has("stow_carrying") and u is Minion and not sees_stow(u):
		on.erase("stow_carrying")
	return on


## The statuses only a Voyager can have, outside the FLAGS2 table.
static func _active_voyager(u: Champion, on: Dictionary) -> void:
	if u.wounded_time > 0.0 or (not u.puppet and u.heal_cut_pct() > 0.0):
		on["wounds"] = true
	if u.timed_stats.has("hot_mags"):
		on["haste"] = true
	if u.empower_time > 0.0:
		on["empowered"] = true
	if u.spellblade_time > 0.0:
		on["spellblade"] = true
	if u.double_shot_time > 0.0:
		on["rhythm"] = true
	if u.amplify_time > 0.0:
		on["amplified"] = true
	if u.surge_time > 0.0:
		on["surging"] = true
	if u.hot_time > 0.0:
		on["regen"] = true
	# Chorus: her next chord is Dissonance (it hurts enemies close to her).
	# Online, puppets learn this from her passive's effect events.
	if u.passive_alternate:
		on["dissonant"] = true
	# Coil's Polarity at full charges: every attack shocks the crowd.
	# Puppets (online): from the shock effect events, see FxDirector.
	if u.charged_until > Game.match_time or _charged_stacks(u):
		on["charged"] = true
	if u.timed_stats.has("twin_overclock"):
		on["overclocked"] = true


## True when none of the FLAGS2 fields only a Voyager has is set. A new one
## needs a line here; tests/status_flags_smoke.gd tries every field alone.
static func _is_plain_voyager(u: Champion) -> bool:
	return u.red_light_time <= 0.0 and u.coma_frost <= 0.0 and u.mirror_focus_time <= 0.0 and u.reflect_time <= 0.0 \
		and u.ghost_time <= 0.0 and u.veil_time <= 0.0 and u.loop_time <= 0.0 and u.fed_full <= 0.0 \
		and u.night_stance <= 0.0 and u.dual_time <= 0.0 and u.jump_time <= 0.0 and u.flare_time <= 0.0 \
		and u.heal_block_time <= 0.0 and u.shield_lock_time <= 0.0 and u.clutch_time <= 0.0 and u.stow_left <= 0.0


## Stowaway's carrier shimmer shows to her team (and spectators), and to an
## enemy only when its own Voyager stands within STOW_SHIMMER_RANGE.
const STOW_SHIMMER_RANGE := 6.0
static func sees_stow(m) -> bool:
	var viewer := Game.viewer_team()
	if viewer < 0:
		return true
	var rider = m.get("stow_rider")
	if rider != null and is_instance_valid(rider):
		if rider.team == viewer:
			return true
	else:
		# A puppet minion doesn't know its rider: an allied Voyager shown as
		# stowed right on top of it is hers.
		for c in Game.units:
			if is_instance_valid(c) and c.is_champion and c.team == viewer and c.get("stow_left") != null \
					and c.stow_left > 0.0 and Game.flat_dist(c.global_position, m.global_position) <= 1.0:
				return true
	return in_shimmer_range(m, Game.player)


static func in_shimmer_range(m, me) -> bool:
	return me != null and is_instance_valid(me) and me.alive \
		and Game.flat_dist(me.global_position, m.global_position) <= STOW_SHIMMER_RANGE + m.radius


## Other counters (such as Accretor's debris) do not charge an attack.
static func _charged_stacks(u: Champion) -> bool:
	var p: PassiveData = u.data.passive if u.data != null else null
	return p != null and p.trigger in ["attack_stacks", "flux"] and u.passive_stacks >= maxi(p.count, 1)


## Snapshot bits for the statuses the server's flags didn't carry before.
## The server calls this for every unit it sends, up to 60 times a second, so
## it reads the timers directly instead of building active()'s dictionary.
## Keep each line in step with active(); tests/status_flags_smoke compares them.
static func extra_flags(u) -> int:
	if u == null or not is_instance_valid(u) or not u.alive:
		return 0
	var f := 0
	var now: float = Game.match_time
	if u.haste_time > 0.0:
		f |= FLAG_HASTE
	if u.jam_time > 0.0:
		f |= FLAG_JAMMED
	if u.burn_time > 0.0:
		f |= FLAG_BURN
	if u.revealed_until > now:
		f |= FLAG_REVEALED
	if u.guard_time > 0.0:
		f |= FLAG_GUARDED
	if u.cc_immune_time > 0.0 and not u is TrussBuild:
		f |= FLAG_IMMUNE
	if u.leash_time > 0.0:
		f |= FLAG_LEASHED
	if u.sight_cap_time > 0.0:
		f |= FLAG_SIGHT_CAPPED
	if u.grounded_time > 0.0:
		f |= FLAG_GROUNDED
	if u.shred_time > 0.0:
		f |= FLAG_SHREDDED
	if u.mark_time > 0.0:
		f |= FLAG_MARKED
	if u.brand_time > 0.0:
		f |= FLAG_BRANDED
	if u.hunted_time > 0.0:
		f |= FLAG_HUNTED
	if u.flock_stacks > 0.0:
		f |= FLAG_FLOCKED
	if u.scatter_time > 0.0:
		f |= FLAG_SCATTERED
	if u is Champion:
		if u.timed_stats.has("hot_mags"):
			f |= FLAG_HASTE
		if u.empower_time > 0.0:
			f |= FLAG_EMPOWERED
		if u.amplify_time > 0.0:
			f |= FLAG_AMPLIFIED
		if u.hot_time > 0.0:
			f |= FLAG_REGEN
		# A full healing block (Full Eclipse) shows as its own look, not as wounds.
		if (u.wounded_time > 0.0 or (not u.puppet and u.heal_cut_pct() > 0.0)) and u.heal_block_time <= 0.0:
			f |= FLAG_WOUNDS
	elif u is Pet:
		if u.frenzy_time > 0.0:
			f |= FLAG_FRENZIED
		if u.grow_time > 0.0:
			f |= FLAG_ENLARGED
	return f


## True when neither snapshot status word has anything to say about `m`, a unit
## that is no Voyager or pet, beyond the basics (alive, targetable, winding up,
## teleport parity, its kind's own mode): most minions, monsters and structures,
## most of the time, so the server can skip asking about each status.
## tests/shared_snapshot_smoke.gd checks it against the full answer.
static func is_plain(m: Unit) -> bool:
	return m.alive and not m.knocked and m.stun_time <= 0.0 and m.sleep_time <= 0.0 and m.fright_time <= 0.0 and m.slow_time <= 0.0 and m.proximity_slows.is_empty() \
		and m.silence_time <= 0.0 and m.blind_time <= 0.0 and m.stasis_time <= 0.0 \
		and m.haste_time <= 0.0 and m.jam_time <= 0.0 and m.burn_time <= 0.0 and m.guard_time <= 0.0 \
		and m.cc_immune_time <= 0.0 and m.leash_time <= 0.0 and m.sight_cap_time <= 0.0 and m.grounded_time <= 0.0 \
		and m.shred_time <= 0.0 and m.mark_time <= 0.0 and m.brand_time <= 0.0 and m.hunted_time <= 0.0 \
		and m.flock_stacks <= 0 and m.scatter_time <= 0.0 and m.drawn_fire_time <= 0.0 and m.taunt_time <= 0.0 \
		and m.parry_time <= 0.0 and m.linked_time <= 0.0 and m.harmony_time <= 0.0 and m.broadcast_time <= 0.0 \
		and m.orbit_spin_time <= 0.0 and m.marks_time <= 0.0 and m.magnet_time <= 0.0 and m.overclock_time <= 0.0 \
		and m.redline_time <= 0.0 and m.drop_marked_until <= 0.0 and m.stow_carry_left <= 0.0 \
		and m.revealed_until <= Game.match_time


## Snapshot bits for the statuses in FLAGS2 (the second status word).
static func extra_flags2(u) -> int:
	if FLAGS2.is_empty() or u == null or not is_instance_valid(u) or not u.alive:
		return 0
	var f := PRESSURIZED_BIT if u.is_champion and u.passive_active else 0
	if u.teleport_parity:
		f |= TELEPORT_PARITY_BIT
	if u.knocked:
		f |= KNOCKED_BIT
	if u.is_champion and u.timed_stats.has("twin_overclock"):
		f |= 1 << int(FLAGS2["overclocked"][0])
	for field in _flag_fields(u):
		if float(u.get(field[1])) > 0.0:
			f |= field[2]
	return f


## Sets a puppet's FLAGS2 status fields from snapshot `flags2` (client side).
static func apply_extra_flags2(u, flags2: int, defer_jump := false) -> void:
	if u.is_champion:
		u.net_passive_active = (flags2 & PRESSURIZED_BIT) != 0
	# The fields this kind of unit has are worked out once: this runs for every
	# unit in every snapshot.
	for field in _flag_fields(u):
		if not (defer_jump and field[1] == &"jump_time"):
			u.set(field[1], 1.0 if flags2 & field[2] else 0.0)


## Sets a puppet's status timers from snapshot `flags` (client side). Only
## what StatusFx reads: puppets never simulate, so nothing ticks them down.
static func apply_extra_flags(u, flags: int) -> void:
	u.haste_time = 1.0 if flags & FLAG_HASTE else 0.0
	u.jam_time = 1.0 if flags & FLAG_JAMMED else 0.0
	u.revealed_until = 1.0e9 if flags & FLAG_REVEALED else 0.0
	u.guard_time = 1.0 if flags & FLAG_GUARDED else 0.0
	u.cc_immune_time = 1.0 if flags & FLAG_IMMUNE else 0.0
	u.leash_time = 1.0 if flags & FLAG_LEASHED else 0.0
	u.sight_cap_time = 1.0 if flags & FLAG_SIGHT_CAPPED else 0.0
	u.sight_cap = PUPPET_SIGHT_CAP
	u.grounded_time = 1.0 if flags & FLAG_GROUNDED else 0.0
	u.shred_time = 1.0 if flags & FLAG_SHREDDED else 0.0
	u.shred_stacks = 1 if flags & FLAG_SHREDDED else 0
	u.mark_time = 1.0 if flags & FLAG_MARKED else 0.0
	u.brand_time = 1.0 if flags & FLAG_BRANDED else 0.0
	u.hunted_time = 1.0 if flags & FLAG_HUNTED else 0.0
	u.flock_stacks = 1 if flags & FLAG_FLOCKED else 0
	u.scatter_time = 1.0 if flags & FLAG_SCATTERED else 0.0
	if u is Pet:
		u.frenzy_time = 1.0 if flags & FLAG_FRENZIED else 0.0
		u.grow_time = 1.0 if flags & FLAG_ENLARGED else 0.0
	# Every unit can burn now; the other timers are on champions only.
	if "burn_time" in u:
		u.burn_time = 1.0 if flags & FLAG_BURN else 0.0
	if "wounded_time" in u:
		u.wounded_time = 1.0 if flags & FLAG_WOUNDS else 0.0
		u.empower_time = 1.0 if flags & FLAG_EMPOWERED else 0.0
		u.amplify_time = 1.0 if flags & FLAG_AMPLIFIED else 0.0
		u.hot_time = 1.0 if flags & FLAG_REGEN else 0.0


## Which of the FLAGS2 fields a kind of unit has, worked out once per script:
## [[status id, field, snapshot bit]]. Most units have only a few of them.
static var _fields_of := {}


static func _flag_fields(u) -> Array:
	var script = u.get_script()
	if not _fields_of.has(script):
		var list := []
		for id in FLAGS2:
			if FLAGS2[id][1] in u:
				list.append([id, StringName(FLAGS2[id][1]), 1 << int(FLAGS2[id][0])])
		_fields_of[script] = list
	return _fields_of[script]


func _show(n: Node3D, on: bool) -> void:
	n.set_meta("on", on)
	if on and n.name in SOLID:
		# Solid pieces snap into place.
		n.scale = Vector3(1.5, 0.05, 1.5)
		n.create_tween().tween_property(n, "scale", Vector3.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if n.name == "scattered" and unit != null and is_instance_valid(unit):
		# Scatter: the body is gone, only the flock shows.
		var m = unit.get("model")
		if m != null and is_instance_valid(m):
			m.visible = not on
	for c in n.get_children():
		if c is CPUParticles3D:
			c.emitting = on
		elif c is Node3D:
			c.visible = on


func _reach(id: String) -> float:
	if unit.has_meta("status_reach"):
		return unit.get_meta("status_reach")
	if id == "broadcasting":
		return unit.get_meta("broadcast_radius", 10.0)
	var fa = unit.get("flare_ability")
	if fa != null:
		return fa.radius
	if unit.get("data") != null:
		for ab in unit.data.abilities:
			if ab != null and ab.kind == "flare_aura":
				return ab.radius
	return 2.5


## Builds the look of status `id` under a new child node.
func _build(id: String) -> Node3D:
	var n := Node3D.new()
	n.name = id
	add_child(n)
	var c: Color = COLORS[id]
	var sc: float = clampf(unit.radius / 0.55, 0.6, 2.5)
	var top: float = maxf(unit.get("bar_height_offset") if unit.get("bar_height_offset") != null else 2.0, 1.2)
	var head := Vector3(0, top - 0.25, 0)
	var chest := Vector3(0, 1.0 * sc, 0)
	match id:
		"stun":
			# Gold stars reeling round the head, just under the health bar, and
			# sparks jumping between them. The far side dips so the bar stays clear.
			var tilt := Node3D.new()
			tilt.position = Vector3(0, minf(1.55 * sc, top - 1.05), 0)
			tilt.rotation.x = 0.42
			n.add_child(tilt)
			var spin := AbilityFx.Spin.new()
			spin.rate = 4.2
			tilt.add_child(spin)
			var at := []
			for i in 4:
				var a := TAU * i / 4.0
				at.append(Transform3D(Basis.from_scale(Vector3.ONE * 0.46 * sc), Vector3(sin(a), 0, cos(a)) * 0.74 * sc))
			spin.add_child(MarkFx.pieces("star", at, Color("C98A12"), Color("FFE98A"), c, {"glow": 1.1, "face": 1.0, "rim": 0.1}))
			_emit(n, {"tex": "bolt", "col": c.lightened(0.35), "ring": [0.66 * sc, 0.72 * sc], "pos": tilt.position, "amount": 5,
				"life": 0.14, "speed": 0.0, "size": 0.30, "spin": true})
		"slow":
			# Thick cyan gel clinging to the feet, and drips dragging behind.
			var at := []
			for i in 7:
				var a := TAU * (i + 0.4 * RiseFx.odd(i)) / 7.0
				var big := (0.34 + 0.20 * RiseFx.odd(i + 3)) * sc
				at.append(Transform3D(Basis(Vector3.UP, a).scaled(Vector3(big, big * 1.1, big)), Vector3(sin(a), 0, cos(a)) * (0.42 + 0.16 * RiseFx.odd(i + 9)) * sc))
			n.add_child(MarkFx.pieces("glob", at, c.lightened(0.1), c.lightened(0.7), c, {"glow": 1.5, "rim": 0.6, "rough": 0.45, "flap": 0.10, "flap_rate": 3.0}))
			_emit(n, {"tex": "dot", "col": c, "ring": [0.35 * sc, 0.6 * sc], "pos": Vector3(0, 0.12, 0), "amount": 12,
				"life": 0.9, "speed": 0.1, "gravity": Vector3(0, -0.1, 0), "size": 0.24, "world": true})
		"silence":
			# No abilities: the crossed-out speaker hangs in SIGNS.
			_emit(n, {"tex": "ring", "col": Color(c, 0.8), "pos": Vector3(0, 1.45 * sc, 0), "amount": 2, "life": 0.7,
				"speed": 0.0, "size": 0.45})
		"stasis":
			# Gold motes and hexes orbiting the shell.
			_emit(n, {"tex": "hex", "col": c, "ring": [0.85 * sc, 0.9 * sc], "pos": chest, "amount": 10,
				"life": 1.4, "speed": 0.3, "dir": Vector3.UP, "size": 0.32, "swirl": 4.0})
			_emit(n, {"tex": "dot", "col": c.lightened(0.3), "sphere": 0.9 * sc, "pos": chest, "amount": 14,
				"life": 1.0, "speed": 0.1, "size": 0.08})
		"steam_mantle":
			# Steam curling off him. The shield under it has the shell.
			_emit(n, {"tex": "smoke", "col": Color(0.86, 0.95, 1.0, 0.34), "add": false, "ring": [0.5 * sc, 0.75 * sc], "pos": Vector3(0, 0.5 * sc, 0),
				"amount": 14, "life": 1.0, "speed": 0.9, "dir": Vector3.UP, "size": 0.6, "grow": 2.0, "world": true})
		"shield":
			# A thin hex-lined shell.
			var mi := MeshInstance3D.new()
			var sph := SphereMesh.new()
			sph.radius = unit.radius + 0.35
			sph.height = (unit.radius + 0.35) * 2.0
			sph.radial_segments = 24
			sph.rings = 12
			mi.mesh = sph
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var m := ShaderMaterial.new()
			m.shader = AbilityFx.BUBBLE_SHADER
			m.set_shader_parameter("color", c)
			m.set_shader_parameter("alpha", 0.55)
			m.set_shader_parameter("hex", 0.8)
			m.set_shader_parameter("power", 3.0)
			mi.material_override = m
			mi.position = Vector3(0, 0.95 * sc, 0)
			n.add_child(mi)
		"burn":
			_emit(n, {"tex": "dot", "col": c, "box": Vector3(0.3 * sc, 0.5 * sc, 0.3 * sc), "pos": chest, "amount": 28,
				"life": 0.7, "speed": 0.8, "dir": Vector3.UP, "gravity": Vector3(0, 1.5, 0), "size": 0.38, "world": true})
			_emit(n, {"tex": "spark", "col": Color("FFD060"), "box": Vector3(0.3, 0.4, 0.3) * sc, "pos": chest, "amount": 10,
				"life": 0.5, "speed": 1.6, "dir": Vector3.UP, "spread": 25.0, "size": 0.09, "world": true})
			_emit(n, {"tex": "smoke", "col": Color(0.12, 0.08, 0.06, 0.55), "add": false, "box": Vector3(0.25, 0.2, 0.25) * sc,
				"pos": chest + Vector3(0, 0.5, 0), "amount": 8, "life": 1.2, "speed": 0.7, "dir": Vector3.UP, "size": 0.55, "grow": 2.0, "world": true})
		"wounds":
			# Broken crosses sinking: healing is cut.
			_emit(n, {"tex": "plus", "col": c, "box": Vector3(0.4 * sc, 0.2, 0.4 * sc), "pos": chest + Vector3(0, 0.3 * sc, 0), "amount": 8,
				"life": 1.2, "speed": 0.3, "dir": Vector3.DOWN, "gravity": Vector3(0, -0.8, 0), "size": 0.36, "spin": true})
		"jammed":
			# Glitch pixels flickering around the body, and a spinning static ring.
			_emit(n, {"tex": "square", "col": c, "box": Vector3(0.45, 0.6, 0.45) * sc, "pos": chest, "amount": 18,
				"life": 0.18, "speed": 0.0, "size": 0.22})
			_emit(n, {"tex": "bolt", "col": c.lightened(0.3), "ring": [0.7 * sc, 0.75 * sc], "pos": Vector3(0, 0.3, 0),
				"amount": 8, "life": 0.15, "speed": 0.0, "size": 0.5, "spin": true})
		"haste":
			# Little wings beating at the ankles, and streaks left behind.
			var wings := []
			for side: float in [1.0, -1.0]:
				for back: float in [0.0, 1.0]:
					wings.append(Transform3D(Basis(Vector3.UP, (0.5 + back * 0.9) * side + (PI if side > 0.0 else 0.0)).scaled(Vector3.ONE * (0.62 - 0.12 * back) * sc),
						Vector3((unit.radius * 0.55 + 0.05) * side, 0.16 * sc, 0.12 - 0.25 * back)))
			n.add_child(MarkFx.pieces("wing", wings, c.darkened(0.45), c.lightened(0.6), c, {"glow": 0.9, "rim": 0.1, "flap": 0.16, "flap_rate": 13.0}))
			_emit(n, {"tex": "spark", "col": c.lightened(0.2), "box": Vector3(0.3, 0.3, 0.3) * sc, "pos": Vector3(0, 0.3 * sc, 0), "amount": 16,
				"life": 0.45, "speed": 0.1, "size": 0.14, "world": true})
		"revealed":
			# The enemy can see you: sweeping motes under the eye in SIGNS.
			_emit(n, {"tex": "ring", "col": Color(c, 0.6), "pos": Vector3(0, 0.08, 0), "amount": 2, "life": 1.2,
				"speed": 0.0, "size": 1.3 * sc, "grow_out": true})
		"empowered":
			# Bright sparks circling at hand height: the next attack hits harder.
			_emit(n, {"tex": "spark", "col": c, "ring": [0.55 * sc, 0.6 * sc], "pos": chest, "amount": 20,
				"life": 0.5, "speed": 0.0, "size": 0.24, "swirl": 9.0})
		"amplified":
			_emit(n, {"tex": "ring", "col": c, "pos": Vector3(0, 0.2, 0), "amount": 4, "life": 1.0, "speed": 1.6,
				"dir": Vector3.UP, "spread": 0.0, "size": 1.4 * sc})
		"guarded":
			var p := _emit(n, {"tex": "hex", "col": c, "ring": [0.7 * sc, 0.75 * sc], "pos": chest, "amount": 6,
				"life": 1.2, "speed": 0.0, "size": 0.38, "swirl": 2.5})
			p.scale_amount_curve = null
		"immune":
			# A tilted violet hoop turning around the body with glints rising: nothing
			# sticks. Off the ground, where a white ring marks your own Voyager.
			var spin := AbilityFx.Spin.new()
			spin.rate = 4.0
			n.add_child(spin)
			var ring := MeshInstance3D.new()
			var t := TorusMesh.new()
			t.inner_radius = unit.radius + 0.3
			t.outer_radius = unit.radius + 0.38
			ring.mesh = t
			ring.material_override = DarkRelay.glow_mat(c, 1.2)
			ring.position = chest
			ring.rotation.x = 0.32
			ring.scale.y = 0.5
			spin.add_child(ring)
			_emit(n, {"tex": "spark", "col": c, "ring": [0.5 * sc, 0.6 * sc], "pos": Vector3(0, 0.1, 0), "amount": 14,
				"life": 0.6, "speed": 2.0, "dir": Vector3.UP, "spread": 5.0, "size": 0.1})
		"regen":
			_emit(n, {"tex": "plus", "col": c, "box": Vector3(0.4, 0.3, 0.4) * sc, "pos": chest, "amount": 12, "life": 1.0,
				"speed": 0.8, "dir": Vector3.UP, "size": 0.5})
		"leashed":
			# A loop of tether line cinched round the waist, with amber links
			# slowly turning: stray too far and it snaps.
			var spin := AbilityFx.Spin.new()
			spin.rate = 1.6
			n.add_child(spin)
			var loop := MeshInstance3D.new()
			var lt := TorusMesh.new()
			lt.inner_radius = unit.radius + 0.12
			lt.outer_radius = unit.radius + 0.18
			loop.mesh = lt
			loop.material_override = DarkRelay.glow_mat(c, 2.2)
			loop.position.y = 0.9 * sc
			loop.scale.y = 0.35
			spin.add_child(loop)
			_emit(n, {"tex": "ring", "col": c.lightened(0.2), "ring": [0.5 * sc, 0.55 * sc], "pos": Vector3(0, 0.9 * sc, 0),
				"amount": 8, "life": 0.8, "speed": 0.0, "size": 0.16})
		"frenzied":
			# Solar Flare: a pulsing golden corona round the body, flares licking up.
			var pulse := MeshInstance3D.new()
			var pt := TorusMesh.new()
			pt.inner_radius = unit.radius + 0.05
			pt.outer_radius = unit.radius + 0.16
			pulse.mesh = pt
			pulse.material_override = DarkRelay.glow_mat(c, 3.0)
			pulse.position.y = 0.55 * sc
			pulse.scale.y = 0.3
			n.add_child(pulse)
			_emit(n, {"tex": "spark", "col": c, "ring": [0.35 * sc, 0.45 * sc], "pos": Vector3(0, 0.4 * sc, 0), "amount": 16,
				"life": 0.5, "speed": 1.6, "dir": Vector3.UP, "spread": 12.0, "size": 0.22})
		"hunted":
			# Binary Lock: two crimson reticle rings orbit the target in step.
			var spin := AbilityFx.Spin.new()
			spin.rate = -2.4
			n.add_child(spin)
			for i in 2:
				var r := MeshInstance3D.new()
				var rt := TorusMesh.new()
				rt.inner_radius = 0.16
				rt.outer_radius = 0.21
				r.mesh = rt
				r.material_override = DarkRelay.glow_mat(c, 2.6)
				var ang := PI * i
				r.position = Vector3(cos(ang) * (unit.radius + 0.35), 1.6 * sc, sin(ang) * (unit.radius + 0.35))
				r.rotation_degrees.x = 90.0
				spin.add_child(r)
			_emit(n, {"tex": "ring", "col": c, "ring": [0.3 * sc, 0.32 * sc], "pos": Vector3(0, 0.05, 0), "amount": 6,
				"life": 0.9, "speed": 0.0, "size": 0.5})
		"scattered":
			# Scatter: a tight cloud of dark drones where the body was.
			var spin := AbilityFx.Spin.new()
			spin.rate = 6.0
			n.add_child(spin)
			for i in 10:
				var dr := KitProps.build("corvid_drone", Color(1.0, 0.3, 0.62), Game.team_color(unit.team))
				var ang := TAU * i / 10.0
				var rr := 0.35 + 0.25 * float(i % 3)
				dr.scale = Vector3.ONE * 0.85
				dr.position = Vector3(cos(ang) * rr, (0.5 + 0.35 * float(i % 4)) * sc, sin(ang) * rr)
				dr.rotation = Vector3(0, PI - ang, -0.35)
				spin.add_child(dr)
			_emit(n, {"tex": "smoke", "col": Color(0.1, 0.1, 0.14, 0.5), "sphere": 0.6 * sc, "pos": chest, "amount": 10,
				"life": 0.5, "speed": 0.8, "size": 0.5})
		"enlarged":
			# Red Giant: a slow red-orange heat haze rising off the body.
			_emit(n, {"tex": "smoke", "col": Color(c, 0.55), "sphere": 0.5 * sc, "pos": chest, "amount": 12,
				"life": 1.2, "speed": 0.6, "dir": Vector3.UP, "size": 0.7, "grow": 1.8})
			_emit(n, {"tex": "spark", "col": c.lightened(0.25), "ring": [0.6 * sc, 0.7 * sc], "pos": Vector3(0, 0.1, 0),
				"amount": 12, "life": 0.7, "speed": 1.2, "dir": Vector3.UP, "spread": 20.0, "size": 0.12})
		"blinded":
			_emit(n, {"tex": "smoke", "col": Color(c, 0.7), "sphere": 0.4 * sc, "pos": chest, "amount": 10,
				"life": 1.4, "speed": 0.2, "size": 0.8, "grow": 1.6})
		"sight_capped":
			# Dark violet motes drifting close around the head: the dark closes in.
			_emit(n, {"tex": "dot", "col": c, "ring": [0.35 * sc, 0.45 * sc], "pos": head, "amount": 12,
				"life": 1.2, "speed": 0.05, "size": 0.16, "swirl": 1.5})
		"grounded":
			# A cast iron weight dragging on a short chain: no dashing.
			n.add_child(MarkFx.pieces("weight", [Transform3D(Basis.from_scale(Vector3.ONE * 0.62 * sc), Vector3(0.62, 0.0, 0.62) * (unit.radius + 0.45 * sc))],
				Color("23252C"), Color("6E7280"), c, {"glow": 0.12, "rim": 0.12}))
			n.add_child(MarkFx.pieces("chain", [Transform3D(Basis(Vector3.UP, PI * 0.25) * Basis.from_scale(Vector3(1.5 * sc, 1.5 * sc, (unit.radius + 0.45 * sc) * 0.88)),
				Vector3(0.62, 0.22 * sc, 0.62) * Vector3(unit.radius + 0.45 * sc, 1.6, unit.radius + 0.45 * sc))], Color("4A443A"), Color("E8D28A"), c, {"glow": 0.7, "rim": 0.1}))
			_emit(n, {"tex": "ring", "col": Color(c, 0.7), "pos": Vector3(0, 0.06, 0), "amount": 2, "life": 1.0,
				"speed": 0.0, "size": 1.2 * sc})
		"brood":
			# Drone Druid's brood buffs: one leaf-green aura (leaves drifting up
			# from a ring at the feet) and a small icon over the head for each
			# buff it carries (BroodIcons).
			_emit(n, {"tex": "petal", "col": c, "ring": [0.4 * sc, 0.5 * sc], "pos": Vector3(0, 0.15, 0), "amount": 8,
				"life": 1.1, "speed": 0.5, "dir": Vector3.UP, "spread": 15.0, "size": 0.2, "spin": true})
			_emit(n, {"tex": "ring", "col": Color(c, 0.55), "pos": Vector3(0, 0.06, 0), "amount": 2, "life": 1.0,
				"speed": 0.0, "size": 1.2 * sc, "grow_out": true})
			var icons := BroodIcons.new()
			# Above the health bar, not beside it.
			icons.position = head + Vector3(0, 0.85, 0)
			n.add_child(icons)
		"brood_prey":
			# Drone Druid's Swarm Focus: his brood is hunting you. Leaves
			# circle in.
			_emit(n, {"tex": "petal", "col": COLORS["brood"], "ring": [0.6 * sc, 0.7 * sc], "pos": chest, "amount": 10,
				"life": 0.8, "speed": 0.0, "size": 0.28, "spin": true, "radial": -1.5, "swirl": 4.0})
		"fortified":
			# Takes less damage: four amber armor plates hang round the chest,
			# turning slowly, with a glint running over them.
			var spin := AbilityFx.Spin.new()
			spin.rate = 1.2
			spin.position = chest
			n.add_child(spin)
			for i in 4:
				var a := i * TAU / 4.0
				var plate := MeshInstance3D.new()
				var bm := BoxMesh.new()
				bm.size = Vector3(0.26, 0.34, 0.03) * sc
				plate.mesh = bm
				plate.material_override = DarkRelay.glow_mat(c, 1.2)
				plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				plate.position = Vector3(sin(a), 0.0, cos(a)) * (unit.radius + 0.28)
				plate.rotation.y = a
				spin.add_child(plate)
			_emit(n, {"tex": "spark", "col": c.lightened(0.4), "ring": [unit.radius + 0.25, unit.radius + 0.3], "pos": chest,
				"amount": 4, "life": 0.5, "speed": 0.0, "size": 0.16})
		"reinforced":
			# Bonus resists: violet square plates rise from a square at the feet.
			_emit(n, {"tex": "square", "col": c, "ring": [0.45 * sc, 0.5 * sc], "pos": Vector3(0, 0.1, 0), "amount": 8,
				"life": 1.0, "speed": 0.9, "dir": Vector3.UP, "spread": 4.0, "size": 0.2})
			_emit(n, {"tex": "frame", "col": Color(c, 0.6), "pos": Vector3(0, 0.06, 0), "amount": 2, "life": 1.0,
				"speed": 0.0, "size": 1.1 * sc, "grow_out": true})
		"surging":
			# Lifesteal surge: magenta drops are drawn into the body from round it.
			_emit(n, {"tex": "dot", "col": c, "sphere": 1.1 * sc, "pos": chest, "amount": 14, "life": 0.6,
				"speed": 0.0, "radial": -2.5, "size": 0.14})
			_emit(n, {"tex": "petal", "col": c.lightened(0.25), "ring": [0.3 * sc, 0.35 * sc], "pos": chest, "amount": 4,
				"life": 0.7, "speed": 0.3, "dir": Vector3.UP, "size": 0.18})
		"marked":
			# Vigil has chosen you: cold glints close in under the crosshair.
			_emit(n, {"tex": "spark", "col": c, "ring": [0.9 * sc, 1.0 * sc], "pos": Vector3(0, 0.2, 0), "amount": 10,
				"life": 0.6, "speed": 0.0, "size": 0.18, "radial": -4.0})
		"frosted":
			# Comet's Coma: frost crystals spiral round the body and a pale
			# cold mist streams off the shoulders.
			_emit(n, {"tex": "flake", "col": c, "ring": [0.45 * sc, 0.55 * sc], "pos": chest, "amount": 12,
				"life": 0.9, "speed": 0.2, "dir": Vector3.UP, "size": 0.2, "spin": true, "swirl": 5.0})
			_emit(n, {"tex": "smoke", "col": Color(c, 0.35), "sphere": 0.35 * sc, "pos": chest + Vector3(0, 0.4 * sc, 0), "amount": 8,
				"life": 0.8, "speed": 0.3, "dir": Vector3.DOWN, "size": 0.45, "grow": 1.6})
		"charged":
			# Coil's Polarity at 5 charges: violet-white sparks crackle up and
			# down both arms and a thin arc ring hums around the waist.
			_emit(n, {"tex": "spark", "col": c, "ring": [0.35 * sc, 0.5 * sc], "pos": chest, "amount": 18,
				"life": 0.25, "speed": 1.4, "spread": 180.0, "size": 0.14, "swirl": 14.0})
			_emit(n, {"tex": "bolt", "col": Color(c.lightened(0.3), 0.9), "sphere": 0.45 * sc, "pos": chest, "amount": 6,
				"life": 0.12, "speed": 0.0, "size": 0.3})
			_emit(n, {"tex": "ring", "col": Color(c, 0.5), "pos": Vector3(0, 0.9 * sc, 0), "amount": 3, "life": 0.4,
				"speed": 0.0, "size": 1.2 * sc})
		"rooted":
			# Four steel claws bite the deck round the feet and haul their chains
			# tight: can't walk or dash.
			var claws := []
			var chains := []
			for i in 4:
				var a := TAU * (i + 0.5) / 4.0
				var turn := Basis(Vector3.UP, a)
				var far: float = unit.radius + 0.42 * sc
				claws.append(Transform3D(turn.scaled(Vector3.ONE) * Basis.from_scale(Vector3(0.62, 0.62, 0.62) * sc), Vector3(sin(a), 0, cos(a)) * far))
				chains.append(Transform3D(turn * Basis.from_scale(Vector3(1.5 * sc, 1.5 * sc, far)), Vector3(sin(a) * far, 0.26 * sc, cos(a) * far)))
			n.add_child(MarkFx.pieces("claw", claws, Color("3D3A38"), Color("C9A95A"), c, {"glow": 1.3, "rim": 0.1}))
			n.add_child(MarkFx.pieces("chain", chains, Color("4A443A"), Color("E8D28A"), c, {"glow": 0.9, "rim": 0.1}))
			_emit(n, {"tex": "smoke", "col": Color(c.darkened(0.4), 0.35), "ring": [0.5 * sc, 0.9 * sc], "pos": Vector3(0, 0.1, 0),
				"amount": 6, "life": 0.9, "speed": 0.1, "size": 0.4})
		"airborne":
			# Thrown into the air: the body hops up and drops back, over a
			# pale ring of kicked-up dust with streaks rushing past.
			_emit(n, {"tex": "ring", "col": Color(c, 0.6), "pos": Vector3(0, 0.05, 0), "amount": 2, "life": 0.6,
				"speed": 0.0, "size": 1.3 * sc, "grow_out": true})
			_emit(n, {"tex": "smoke", "col": Color(c.darkened(0.5), 0.4), "ring": [0.4 * sc, 0.6 * sc], "pos": Vector3(0, 0.1, 0),
				"amount": 8, "life": 0.7, "speed": 0.8, "dir": Vector3.UP, "spread": 40.0, "size": 0.5})
			_emit(n, {"tex": "spark", "col": c, "box": Vector3(0.3, 0.6, 0.3) * sc, "pos": chest, "amount": 8,
				"life": 0.4, "speed": 2.5, "dir": Vector3.DOWN, "size": 0.14})
			n.add_child(Lift.new())
		"spellblade":
			# Fixation charged: violet glass shards orbit the arm and a blade
			# of light hangs off the hand, so everyone sees the next hit is loaded.
			_emit(n, {"tex": "shard", "col": c, "ring": [0.45 * sc, 0.5 * sc], "pos": chest, "amount": 10,
				"life": 0.7, "speed": 0.0, "size": 0.2, "swirl": 7.0})
			_emit(n, {"tex": "flake", "col": Color(1, 1, 1, 0.8), "box": Vector3(0.12, 0.35, 0.12) * sc,
				"pos": chest + Vector3(0.45 * sc, -0.2 * sc, 0), "amount": 8, "life": 0.4, "speed": 0.2, "size": 0.12})
		"rhythm":
			# Courier's Rhythm charged: two cyan rail rounds circle the gun
			# hand, one bright and one dim, so everyone sees the next attack
			# fires twice.
			_emit(n, {"tex": "spark", "col": c, "ring": [0.4 * sc, 0.45 * sc], "pos": chest + Vector3(0, -0.1 * sc, 0),
				"amount": 2, "life": 0.5, "speed": 0.0, "size": 0.22, "swirl": 9.0})
			_emit(n, {"tex": "dot", "col": Color(1, 1, 1, 0.85), "box": Vector3(0.08, 0.08, 0.08) * sc,
				"pos": chest + Vector3(0.45 * sc, -0.15 * sc, 0), "amount": 6, "life": 0.3, "speed": 0.3, "size": 0.09})
		"dissonant":
			# Chorus's next chord hurts: a pink ring on the floor as wide as
			# Dissonance reaches, pulsing, with sour notes jittering around her.
			var reach := 1.4 * sc
			var d = unit.get("data")
			if d != null and d.passive != null and d.passive.alternate_radius > 0.0:
				reach = d.passive.alternate_radius
			n.add_child(ReachRing.make(c, reach).quiet_for(unit))
			_emit(n, {"tex": "dot", "col": c, "ring": [0.55 * sc, 0.65 * sc], "pos": chest, "amount": 8,
				"life": 0.5, "speed": 0.4, "spread": 180.0, "size": 0.12})
			n.add_child(Pulse.new())
		"looping":
			# Causality Loop: a clock face turning backwards at the feet, its
			# tick marks orbiting, and orange afterimages trailing the body.
			_emit(n, {"tex": "frame", "col": c, "ring": [0.62 * sc, 0.66 * sc], "pos": Vector3(0, 0.12, 0),
				"amount": 12, "life": 0.6, "speed": 0.0, "size": 0.16, "swirl": -9.0})
			_emit(n, {"tex": "ring", "col": Color(c, 0.6), "pos": Vector3(0, 0.07, 0), "amount": 2, "life": 1.0,
				"speed": 0.0, "size": 1.5 * sc})
			_emit(n, {"tex": "dot", "col": Color(c.lightened(0.2), 0.5), "box": Vector3(0.25, 0.6, 0.25) * sc, "pos": chest,
				"amount": 12, "life": 0.5, "speed": 0.0, "size": 0.3, "world": true})
		"fed":
			# Quasar's core fully fed: a violet star spinning in the chest and
			# jets of light leaking up and down from it.
			_emit(n, {"tex": "star", "col": c, "ring": [0.2 * sc, 0.25 * sc], "pos": chest + Vector3(0, 0.2 * sc, 0),
				"amount": 6, "life": 0.5, "speed": 0.0, "size": 0.22, "swirl": 10.0})
			_emit(n, {"tex": "spark", "col": c.lightened(0.35), "pos": chest + Vector3(0, 0.2 * sc, 0), "amount": 12,
				"life": 0.4, "speed": 2.4, "dir": Vector3.UP, "spread": 6.0, "size": 0.1})
			_emit(n, {"tex": "spark", "col": c.lightened(0.35), "pos": chest + Vector3(0, 0.2 * sc, 0), "amount": 8,
				"life": 0.3, "speed": 2.0, "dir": Vector3.DOWN, "spread": 6.0, "size": 0.08})
		"night":
			# Solstice in Night: pale blue stars drifting down around her and a
			# cold ring of moonlight on the floor.
			_emit(n, {"tex": "star", "col": c, "box": Vector3(0.45, 0.2, 0.45) * sc, "pos": head + Vector3(0, 0.3, 0),
				"amount": 8, "life": 1.4, "speed": 0.15, "dir": Vector3.DOWN, "gravity": Vector3(0, -0.4, 0), "size": 0.14})
			_emit(n, {"tex": "ring", "col": Color(c, 0.4), "pos": Vector3(0, 0.06, 0), "amount": 2, "life": 1.6,
				"speed": 0.0, "size": 1.3 * sc})
		"dual":
			# Solstice in both stances: a gold sun mote and a blue moon mote
			# chasing each other round her, over a half-gold, half-blue ring.
			_emit(n, {"tex": "star", "col": c, "ring": [0.7 * sc, 0.72 * sc], "pos": chest + Vector3(0, 0.3, 0),
				"amount": 5, "life": 0.5, "speed": 0.0, "size": 0.26, "swirl": 8.0})
			_emit(n, {"tex": "dot", "col": COLORS["night"], "ring": [0.7 * sc, 0.72 * sc], "pos": chest - Vector3(0, 0.1, 0),
				"amount": 5, "life": 0.5, "speed": 0.0, "size": 0.24, "swirl": -8.0})
			_emit(n, {"tex": "ring", "col": Color(c, 0.55), "pos": Vector3(0, 0.07, 0), "amount": 2, "life": 0.9,
				"speed": 0.0, "size": 1.7 * sc, "grow_out": true})
		"linked":
			# Ansible's Paired: small violet signal orbs circle the chest.
			var p := _emit(n, {"tex": "dot", "col": c, "ring": [0.42 * sc, 0.45 * sc], "pos": chest,
				"amount": 4, "life": 1.0, "speed": 0.0, "size": 0.26, "swirl": 5.0})
			p.scale_amount_curve = null
		"harmony":
			# Cadence's Harmony: pale-cyan chevrons stream up in step, like a
			# signal locked on, with a beat ring at the feet.
			_emit(n, {"tex": "chevron", "col": c, "box": Vector3(0.25, 0.1, 0.25) * sc, "pos": Vector3(0, 0.4, 0), "amount": 10,
				"life": 0.7, "speed": 1.5, "dir": Vector3.UP, "spread": 5.0, "size": 0.3})
			_emit(n, {"tex": "ring", "col": Color(c, 0.7), "pos": Vector3(0, 0.06, 0), "amount": 3, "life": 0.5,
				"speed": 0.0, "size": 1.1 * sc, "grow_out": true})
		"broadcasting":
			# Cadence's Broadcast: wide signal rings roll out to her reach and an
			# antenna glint pulses over her head.
			var reach := _reach(id)
			n.set_meta("reach", reach)
			n.add_child(ReachRing.make(c, reach, 1.0).quiet_for(unit))
			n.add_child(AbilityFx.sprite(c, 0.5, "chevron", head + Vector3(0, 0.55, 0)))
			n.add_child(Pulse.new())
		"orbit_spin":
			# Orrery's Spin: brass gear teeth whirl round her waist (her
			# planets race on their own).
			_emit(n, {"tex": "square", "col": c, "ring": [0.65 * sc, 0.7 * sc], "pos": chest, "amount": 12,
				"life": 0.5, "speed": 0.0, "size": 0.14, "spin": true, "swirl": 16.0})
		"river_current":
			# The river carries you: violet glints swept round the shins.
			_emit(n, {"tex": "star", "col": c, "ring": [0.5 * sc, 0.7 * sc], "pos": Vector3(0, 0.25 * sc, 0), "amount": 9,
				"life": 0.8, "speed": 0.1, "size": 0.22, "swirl": 6.0})
		"overclocked":
			# Overclock Sentinel buff: two thin amber gear-tooth rings turning
			# opposite ways at the waist, heat sparks rising off the shoulders.
			for k in 2:
				_emit(n, {"tex": "square", "col": c if k == 0 else c.lightened(0.25),
					"ring": [(0.62 + 0.12 * k) * sc, (0.64 + 0.12 * k) * sc], "pos": chest - Vector3(0, 0.15 + 0.12 * k, 0),
					"amount": 14, "life": 0.45, "speed": 0.0, "size": 0.1, "spin": true, "swirl": 14.0 if k == 0 else -14.0})
			_emit(n, {"tex": "spark", "col": c.lightened(0.2), "box": Vector3(0.35, 0.05, 0.15) * sc,
				"pos": chest + Vector3(0, 0.35 * sc, 0), "amount": 8, "life": 0.6, "speed": 1.4, "dir": Vector3.UP,
				"spread": 15.0, "size": 0.07, "world": true})
		"eclipsed":
			# Umbra's Full Eclipse: dark motes sink into the body (no healing).
			_emit(n, {"tex": "spark", "col": Color(0.15, 0.1, 0.25, 0.8), "box": Vector3(0.4, 0.05, 0.4) * sc,
				"pos": chest + Vector3(0, 0.5 * sc, 0), "amount": 8, "life": 0.7, "speed": 0.8, "dir": Vector3.DOWN,
				"spread": 10.0, "size": 0.08})
		"red_light", "drawn_fire":
			_emit(n, {"tex": "ring" if id == "red_light" else "spark", "col": c, "ring": [0.5 * sc, 0.6 * sc], "pos": chest, "amount": 8,
				"life": 0.45, "speed": 0.0, "size": 0.26})
		"shield_locked":
			# Kessler Syndrome: cracked cyan shards circling the chest (no
			# shield can form).
			var spin2 := AbilityFx.Spin.new()
			spin2.rate = -3.0
			n.add_child(spin2)
			for i in 3:
				var shard := MeshInstance3D.new()
				var pm := PrismMesh.new()
				pm.size = Vector3(0.1, 0.16, 0.04)
				shard.mesh = pm
				shard.material_override = DarkRelay.glow_mat(c, 2.5)
				var ang := TAU * float(i) / 3.0
				shard.position = Vector3(cos(ang) * 0.5 * sc, 0.0, sin(ang) * 0.5 * sc)
				spin2.add_child(shard)
			spin2.position = chest
		"magnetized":
			# Ferrite's magnetize: rust-orange field rings pulling in toward the
			# body and two small pole caps orbiting the chest.
			_emit(n, {"tex": "ring", "col": Color(c, 0.7), "ring": [0.7 * sc, 0.75 * sc], "pos": chest, "amount": 6,
				"life": 0.6, "speed": 0.0, "size": 0.3, "radial": -2.5})
			var spin := AbilityFx.Spin.new()
			spin.rate = 2.4
			n.add_child(spin)
			for i in 2:
				var cap := MeshInstance3D.new()
				var bm := BoxMesh.new()
				bm.size = Vector3(0.12, 0.12, 0.12)
				cap.mesh = bm
				cap.material_override = DarkRelay.glow_mat(c if i == 0 else Color("FF4A3A"), 2.2)
				var ang := PI * i
				cap.position = Vector3(cos(ang) * (unit.radius + 0.25), 1.1 * sc, sin(ang) * (unit.radius + 0.25))
				spin.add_child(cap)
		"branded":
			# Fixation Brand burns you for its owner from the dark: acid-green
			# embers lift off the body.
			_emit(n, {"tex": "tri", "col": c, "box": Vector3(0.3, 0.4, 0.3) * sc, "pos": chest,
				"amount": 10, "life": 0.7, "speed": 0.7, "dir": Vector3.UP, "size": 0.20})
		"focused":
			# Photon's Focus: pale-gold shards of light spin fast around her
			# hands and a thin halo hangs over the head.
			_emit(n, {"tex": "shard", "col": c, "ring": [0.5 * sc, 0.55 * sc], "pos": chest, "amount": 12,
				"life": 0.5, "speed": 0.0, "size": 0.16, "spin": true, "swirl": 16.0})
			_emit(n, {"tex": "ring", "col": Color(c, 0.7), "pos": head + Vector3(0, 0.25, 0), "amount": 2, "life": 0.6,
				"speed": 0.0, "size": 0.6})
		"reflecting":
			# Albedo's Mirror Plate: a pale mirror shell all around him with
			# glints sliding over it, so enemies see shots will bounce.
			n.add_child(AbilityFx.sprite(Color(c, 0.35), 2.0 * sc, "hex", chest))
			_emit(n, {"tex": "star", "col": Color.WHITE, "sphere": 0.85 * sc, "pos": chest, "amount": 8,
				"life": 0.35, "speed": 0.0, "size": 0.22})
			n.add_child(Pulse.new())
		"ghosted":
			# Mirage's Fade: lilac heat haze rising off her and soft
			# afterimages trailing, shots pass straight through.
			_emit(n, {"tex": "smoke", "col": Color(c, 0.35), "box": Vector3(0.3, 0.8, 0.3) * sc, "pos": chest,
				"amount": 12, "life": 0.6, "speed": 0.6, "dir": Vector3.UP, "size": 0.5, "grow_out": true})
			_emit(n, {"tex": "dot", "col": c, "ring": [0.4 * sc, 0.6 * sc], "pos": Vector3(0, 0.2, 0), "amount": 10,
				"life": 0.8, "speed": 0.4, "dir": Vector3.UP, "size": 0.1})
		"veiled":
			# Shimmer's veil: saved from a lethal hit, the Voyager blurs into a
			# bright lilac mirage ring, hidden and untargetable for a moment.
			_emit(n, {"tex": "ring", "col": Color(c, 0.8), "pos": Vector3(0, 0.08, 0), "amount": 3, "life": 0.5,
				"speed": 0.0, "size": 1.6 * sc, "grow_out": true})
			_emit(n, {"tex": "petal", "col": c, "sphere": 0.6 * sc, "pos": chest, "amount": 14, "life": 0.7,
				"speed": 0.8, "spread": 180.0, "size": 0.16, "spin": true})
		"stowed":
			# Stowaway inside a minion (her allies see it): a faint magenta
			# ring where she hides.
			_emit(n, {"tex": "ring", "col": Color(c, 0.45), "pos": Vector3(0, 0.06, 0), "amount": 2, "life": 0.9,
				"speed": 0.0, "size": 1.2 * sc})
		"stow_carrying":
			# The minion carrying Stowaway: a faint magenta shimmer rising off
			# it and a small hatch glint over its head (readable combat).
			_emit(n, {"tex": "petal", "col": Color(c, 0.5), "sphere": 0.45 * sc, "pos": chest * 0.6, "amount": 8,
				"life": 0.8, "speed": 0.35, "dir": Vector3.UP, "spread": 25.0, "size": 0.12})
			n.add_child(AbilityFx.sprite(Color(c, 0.85), 0.32, "shard", head + Vector3(0, 0.3, 0)))
		"clutch", "redline":
			_emit(n, {"tex": "ring" if id == "clutch" else "slash", "col": c, "ring": [0.5 * sc, 0.6 * sc], "pos": chest, "amount": 8,
				"life": 0.5, "speed": 0.0, "size": 0.32})
		"drop_marked":
			# Drogue's Drop is coming down here: a wide ember warning ring that
			# keeps closing in at the feet and a falling streak overhead.
			n.add_child(ReachRing.make(c, 1.6, -1.0))
			_emit(n, {"tex": "slash", "col": c, "box": Vector3(0.2, 0.1, 0.2), "pos": head + Vector3(0, 2.5, 0), "amount": 6,
				"life": 0.5, "speed": 5.0, "dir": Vector3.DOWN, "spread": 6.0, "size": 0.3})
			n.add_child(Pulse.new())
		"frightened":
			# Nerves shaken loose: sharp sparks thrown off the head, and dust
			# kicked up behind the running feet.
			_emit(n, {"tex": "shard", "col": c, "ring": [0.35 * sc, 0.45 * sc], "pos": head - Vector3(0, 0.45, 0), "amount": 9,
				"life": 0.35, "speed": 1.8, "dir": Vector3.UP, "spread": 60.0, "size": 0.2})
			_emit(n, {"tex": "smoke", "col": Color(0.75, 0.8, 0.6, 0.4), "add": false, "ring": [0.2 * sc, 0.4 * sc], "pos": Vector3(0, 0.1, 0),
				"amount": 8, "life": 0.6, "speed": 0.4, "dir": Vector3.UP, "size": 0.4, "grow": 1.8, "world": true})
		"asleep":
			# Slow rings let go from the head, one breath at a time, and a soft
			# drift settling round the body.
			_emit(n, {"tex": "ring", "col": Color(c, 0.8), "pos": head - Vector3(0, 0.35, 0), "amount": 2, "life": 1.8,
				"speed": 0.35, "dir": Vector3.UP, "size": 0.42, "grow": 1.8, "world": true})
			_emit(n, {"tex": "dot", "col": c, "ring": [0.45 * sc, 0.7 * sc], "pos": chest, "amount": 10,
				"life": 1.8, "speed": 0.15, "dir": Vector3.DOWN, "size": 0.12})
		"taunted":
			# Parsec's Bulwark: an angry ring at the feet; this unit can only go
			# for the taunter.
			_emit(n, {"tex": "ring", "col": Color(c, 0.7), "pos": Vector3(0, 0.06, 0), "amount": 3, "life": 0.5,
				"speed": 0.0, "size": 1.1 * sc})
			n.add_child(Pulse.new())
		"parrying":
			# Equinox's Parry: a bright blade-edge glint circling at chest
			# height, crossed light and dark: the next hit is turned aside.
			_emit(n, {"tex": "shard", "col": c, "ring": [0.6 * sc, 0.62 * sc], "pos": chest, "amount": 8,
				"life": 0.4, "speed": 0.0, "size": 0.32, "swirl": 16.0})
			_emit(n, {"tex": "spark", "col": Color("2A2F55"), "ring": [0.5 * sc, 0.55 * sc], "pos": chest, "amount": 8,
				"life": 0.35, "speed": 0.0, "size": 0.14})
		"jumping":
			# Parsec Jump: the body rockets out of sight; only a thruster
			# trail is left where he took off.
			_emit(n, {"tex": "smoke", "add": false, "col": Color(c.lerp(Color(0.72, 0.74, 0.78), 0.85), 0.35), "ring": [0.3 * sc, 0.6 * sc], "pos": Vector3(0, 0.1, 0),
				"amount": 10, "life": 0.9, "speed": 1.2, "dir": Vector3.UP, "spread": 25.0, "size": 0.6, "grow": 1.5})
			# Summit animates the complete ascent and landing in its own model.
			if FxCatalog.champion_id(unit) != "summit" or unit.get("jump_origin") == Champion.JumpOrigin.CARRIED:
				n.add_child(Launch.new())
		"flaring":
			# Perihelion's Heat Flare: a ring of fire as wide as the burn,
			# with embers boiling off her.
			var reach := _reach(id)
			n.set_meta("reach", reach)
			n.add_child(ReachRing.make(c, reach).quiet_for(unit))
			_emit(n, {"tex": "dot", "col": c, "ring": [reach * 0.9, reach], "pos": Vector3(0, 0.15, 0), "amount": 26,
				"life": 0.6, "speed": 1.0, "dir": Vector3.UP, "size": 0.3, "world": true})
			_emit(n, {"tex": "spark", "col": Color("FFF0B0"), "box": Vector3(0.3, 0.5, 0.3) * sc, "pos": chest, "amount": 10,
				"life": 0.5, "speed": 1.4, "dir": Vector3.UP, "spread": 30.0, "size": 0.1, "world": true})
	return n


func _emit(parent: Node3D, s: Dictionary) -> CPUParticles3D:
	var p := AbilityFx.particles(parent, s)
	if not p.local_coords:
		# A hidden emitter retains its old world positions. Clear them before
		# the first frame back in sight, even if the status ended in fog.
		p.visibility_changed.connect(_reset_trail.bind(p))
	return p


func _reset_trail(p: CPUParticles3D) -> void:
	if p.is_visible_in_tree():
		var active_now := p.emitting
		p.restart()
		p.emitting = active_now


## Lifts the unit's model while its status is on (airborne) and sets it
## back down when it ends. Presentation only.
class Lift extends Node:
	var _t := 0.0
	var _was_on := false

	func _process(delta: float) -> void:
		var st := get_parent()
		var sfx: Node = st.get_parent() if st != null else null
		var u = sfx.get("unit") if sfx != null else null
		if u == null or not is_instance_valid(u):
			return
		var m = u.get("model")
		if m == null or not is_instance_valid(m):
			return
		var on: bool = st.get_meta("on", false)
		if on:
			_t += delta
			# Up fast and back down over about a second.
			m.position.y = 1.1 * sin(clampf(_t / 0.9, 0.0, 1.0) * PI)
			_was_on = true
		elif _was_on:
			_was_on = false
			_t = 0.0
			m.position.y = 0.0


## Parsec Jump: flies the unit's model up out of sight while the status is
## on and drops it back when it ends. Presentation only.
class Launch extends Node:
	var _t := 0.0
	var _was_on := false

	func _process(delta: float) -> void:
		var st := get_parent()
		var sfx: Node = st.get_parent() if st != null else null
		var u = sfx.get("unit") if sfx != null else null
		if u == null or not is_instance_valid(u):
			return
		var m = u.get("model")
		if m == null or not is_instance_valid(m):
			return
		var on: bool = st.get_meta("on", false)
		if on:
			_t += delta
			m.position.y = 14.0 * ease(clampf(_t / 0.45, 0.0, 1.0), 0.4)
			_was_on = true
		elif _was_on:
			_was_on = false
			_t = 0.0
			m.position.y = 0.0


## Gently pulses its sibling sprites (silence, revealed) so they catch the eye.
class Pulse extends Node:
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		if not get_parent().get_meta("on", false):
			return
		var k := 1.0 + 0.12 * sin(_t * 6.0)
		for c in get_parent().get_children():
			if c is MeshInstance3D:
				c.scale = Vector3.ONE * k


## A thin, crisp ring on the floor at exactly the reach a status has. The line
## stays put, so it can be read as a border; `roll` adds two fainter lines that
## travel out to it (1) or close in from it (-1).
class ReachRing extends Node3D:
	const SEGMENTS := 96
	const PERIOD := 1.6
	## The line's profile, in meters from its middle: ink, color, color, ink.
	const PROFILE := [[-0.13, 0.0], [-0.075, 0.55], [-0.045, 1.0], [0.045, 1.0], [0.075, 0.55], [0.13, 0.0]]
	var _roll := 0.0
	var _t := 0.0
	var _rollers := []
	var _reach := 0.0
	var _fade: RingFade

	## An ally's reach can't hurt the viewer, so it steps back in a fight. An
	## enemy's stays at full strength: it says where not to stand.
	func quiet_for(u) -> ReachRing:
		if Game.viewer_team() >= 0 and u.team == Game.viewer_team():
			_fade = RingFade.new()
		return self

	static func make(c: Color, reach: float, roll := 0.0) -> ReachRing:
		var r := ReachRing.new()
		r.name = "ReachRing"
		r.position.y = 0.08
		r._roll = roll
		r._reach = reach
		r._line(c, reach, 0.8)
		if roll != 0.0:
			for i in 2:
				r._rollers.append(r._line(c, reach, 0.4))
		return r

	func _line(c: Color, reach: float, alpha: float) -> MeshInstance3D:
		var mi := MeshInstance3D.new()
		mi.mesh = _hoop(reach)
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.vertex_color_use_as_albedo = true
		mat.albedo_color = Color(c, alpha)
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.set_meta("alpha", alpha)
		add_child(mi)
		return mi

	static func _hoop(reach: float) -> ArrayMesh:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in SEGMENTS + 1:
			var a := TAU * i / SEGMENTS
			for p in PROFILE:
				# The edges are ink, so the line reads on a pale deck too.
				var lit: float = 1.0 if p[1] == 1.0 else 0.0
				st.set_color(Color(lit, lit, lit, p[1]))
				st.add_vertex(Vector3(sin(a), 0, cos(a)) * (reach + p[0]))
		var n := PROFILE.size()
		for i in SEGMENTS:
			for j in n - 1:
				var v := i * n + j
				for k in [v, v + 1, v + n, v + 1, v + n + 1, v + n]:
					st.add_index(k)
		return st.commit()

	func _process(delta: float) -> void:
		_t += delta
		if not visible:
			return
		if _fade != null:
			_fade.step(self, _reach, delta)
		for i in _rollers.size():
			var k := fposmod(_t / PERIOD + 0.5 * i, 1.0)
			var out := k if _roll > 0.0 else 1.0 - k
			var mi: MeshInstance3D = _rollers[i]
			mi.scale = Vector3.ONE * maxf(out, 0.02)
			mi.material_override.albedo_color.a = float(mi.get_meta("alpha")) * sin(PI * k)


## Drone Druid's brood buffs on a minion, one small icon each over its head,
## side by side: Brood Shift's guard (hex), Swarm Rally (chevron), Iron Herd
## (square), Hornet Sting (bolt), a claimed minion (link), Swarm Focus (cross)
## and Trample (triangle). Presentation only.
class BroodIcons extends Node3D:
	const ICONS := {"guard": ["hex", "C9EE7A"], "rally": ["chevron", "D7F26A"], "iron": ["square", "C3D49A"],
		"sting": ["bolt", "EEE43A"], "claim": ["link", "B9F07A"], "focus": ["cross", "E6EE5A"], "trample": ["tri", "F2E86A"]}
	const GAP := 0.34
	var _icons := {}

	## The buffs minion `m` shows now, in display order.
	static func shown(m) -> Array:
		var out := []
		var now := Game.match_time
		if m.druid_guard_until > now and (m.druid_guard_pct > 0.0 or m.puppet):
			out.append("guard")
		if m.druid_buff_until > now:
			out.append("iron" if m.druid_iron_herd else ("sting" if m.druid_hornet_sting else "rally"))
		if m.druid_claim_until > now:
			out.append("claim")
		if m.druid_focus_until > now:
			out.append("trample" if m.druid_trample else "focus")
		return out

	func _ready() -> void:
		for id in ICONS:
			var spec: Array = ICONS[id]
			var sp := AbilityFx.sprite(Color(spec[1]), 0.34, spec[0], Vector3.ZERO)
			sp.name = id
			sp.visible = false
			add_child(sp)
			_icons[id] = sp

	func _process(_delta: float) -> void:
		var sfx: Node = get_parent().get_parent() if get_parent() != null else null
		var u = sfx.get("unit") if sfx != null else null
		if u == null or not is_instance_valid(u) or not (u is Minion):
			return
		var list := shown(u)
		var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
		var right := cam.global_basis.x if cam != null else Vector3.RIGHT
		for id in _icons:
			var sp: Node3D = _icons[id]
			var i := list.find(id)
			sp.visible = i >= 0 and get_parent().get_meta("on", false)
			if i >= 0:
				sp.global_position = global_position + right * (float(i) - float(list.size() - 1) * 0.5) * GAP
