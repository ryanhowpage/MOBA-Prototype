class_name FxDirector
extends Node
## Turns presentation events into ability effects (visuals/ability_fx.gd) and
## gives every unit its status effects (visuals/status_fx.gd). Presentation
## only. One lives in each match world that has a display: core/main.gd adds
## it offline, net/client_world.gd online. A headless server never makes one.
##
## Offline it listens to Game.fx. Online the client's units are puppets that
## never emit events, so the server sends them instead: describe() turns an
## event into a plain dictionary, DedicatedServer packs its units as net ids
## (encode()), and the client unpacks them (decode()) and calls play(). Both
## paths end in play() with the same dictionary, so an online client draws
## exactly what an offline game draws.

## The Game.fx kinds that have an effect.
const KINDS := ["cast", "buffed", "ability_hit", "band_hit", "spell_hit", "passive", "stasis", "amplified",
	"guarded", "healed", "shielded", "recall_depart", "recall_done", "teleport_start", "teleport_cancel",
	"crit", "signal_marked", "rooted", "knocked_up", "cooldown_reset", "charge_start", "charge_end", "hooked",
	"axe_drop_strike", "shell_burst", "pickup", "parried", "landed", "stunned", "shelter_end",
	"truss_bolt", "truss_pulse", "truss_mine_blast", "truss_keystone_land", "truss_wall_spent",
	"npc_move", "npc_impact", "relic", "bond", "reactor", "kit"]
## Events the server also sends that only make a sound on the client (a
## Voyager's basic attack: core/audio.gd play_net_event). Additive: an older
## client ignores them, and play() draws nothing for them.
const SOUND_KINDS := ["attack", "monolith_cue", "ruin_recapture", "channel_start", "channel_cancel"]
## Sound-only events use the existing effect envelope. Only the controlling
## peer receives personal cues. Positional cues use sight at the instant of
## the event, before a dying unit can disappear from the next snapshot.
const PERSONAL_SOUNDS := ["level_up", "skill_learn", "item_buy", "item_sell", "respawn"]
const POSITIONAL_SOUNDS := ["ward_place", "ward_destroyed", "hit", "hit_champion", "hit_structure", "shield_break"]

## Events only the server sends, for things puppets can't show on their own:
## a lane minion dying (its puppet just vanishes from the snapshot). Offline
## the unit already showed them, so _on_fx ignores these.
## Jungle monsters send their death (the puppet just leaves the snapshot),
## spawn and aggro the same way, with their model id ("mid") so the client's
## effects and sounds match the creature.
## The camp monsters' own moves go the same way: the Raider Pack's frenzy,
## the Sentinel's pulse, a Scrap Scout's scatter and the Overclock buff.
## cell_stored: a cleared major camp's relay cell rises as its team stores it.
## belt_stop: Oort's belt stopped a basic attack, so its drawn copy mustn't land.
const NET_KINDS := ["creep_died", "monster_died", "monster_spawn", "monster_aggro", "monster_frenzy",
	"sentinel_pulse", "scout_scatter", "overclock_granted", "beast_slam_windup", "beast_slam", "root_cleansed", "red_alert_result", "belt_stop", "cell_stored"]
## Seconds between looking for units that still need their status effects.
const SCAN_EVERY := 0.25

## True on an online client: effects come from the server, not from Game.fx.
var online := false
var _scan_left := 0.0


## Adds a director to `world`, unless effects are off (headless). Returns it.
static func attach(world: Node, is_online := false) -> FxDirector:
	if not AbilityFx.enabled():
		return null
	var d := FxDirector.new()
	d.name = "FxDirector"
	d.online = is_online
	world.add_child(d)
	var lights := FxLights.new()
	lights.name = "FxLights"
	world.add_child(lights)
	world.add_child(FloorMarks.new())
	var offstage := Offstage.new()
	offstage.name = "Offstage"
	world.add_child(offstage)
	if is_online:
		# Monster puppets' hits (the server sends no hit events): visuals/camp_fx.gd.
		var camp := CampFx.new()
		camp.name = "CampFx"
		d.add_child(camp)
	return d


func _ready() -> void:
	if not online:
		Game.fx.connect(_on_fx)
	# Destroyed towers, gates and cores crumble into rubble that stays. Online
	# clients get Game.unit_died from the server's death message too.
	Game.unit_died.connect(_on_unit_died)


func _on_unit_died(u, _killer) -> void:
	if Game.presentation and is_instance_valid(u) and u.is_structure:
		StructureDebris.crumble(get_parent(), u)


func _process(delta: float) -> void:
	_scan_left -= delta
	if _scan_left > 0.0:
		return
	_scan_left = SCAN_EVERY
	for u in Game.units:
		if is_instance_valid(u) and not u.is_structure and not u.has_meta("status_fx"):
			dress_unit(u, online)


## Gives `u` its StatusFx, and a champion its RecallFx (and, with an
## always-on passive, that passive's idle shimmer). `is_online`: on an online
## client.
static func dress_unit(u, is_online := false) -> void:
	u.set_meta("status_fx", true)
	u.add_child(StatusFx.for_unit(u))
	if u.is_champion:
		u.add_child(RecallFx.for_champion(u, is_online))
		# Level up, ranks, death, respawn, purchases (visuals/moment_fx.gd).
		u.add_child(MomentFx.for_champion(u))
		var jumps := JumpTrail.new()
		jumps.name = "JumpTrail"
		u.add_child(jumps)
	if u.is_champion and ChargeFx.wanted(u):
		u.add_child(ChargeFx.for_champion(u))
	if u.is_champion and u.get("data") != null and u.data.passive != null and u.data.passive.trigger == "always":
		AbilityFx.passive_idle(u, "passive:" + FxCatalog.champion_id(u))


func _on_fx(kind: String, unit, pos: Vector3, info: Dictionary) -> void:
	if kind in FxCatalog.CALLDOWNS and kind not in FxCatalog.GLOBAL_CALLDOWNS:
		var viewer := Game.viewer_team()
		var owner := int(info.get("team", -1))
		if is_instance_valid(unit):
			owner = unit.team
		if not Game.viewer_sees_landing(owner, pos) and not (is_instance_valid(unit) and Game.can_see(viewer, unit)):
			return
	# A Voyager's melee swing (visuals/attack_fx.gd). Online, puppets draw it
	# from the server's event (play) and our own from the predicted swing.
	if kind == "attack" and not info.get("ranged", true) and unit != null and is_instance_valid(unit) \
			and unit.get("is_champion") == true and not unit.puppet and Game.presentation and Game.can_see(Game.viewer_team(), unit):
		AttackFx.swing(unit, info.get("target"), str(info.get("charged", "")))
	# A dual-wielder's attack (Strafe) also draws its gun's tracers.
	if kind in FxCatalog.CALLDOWNS or kind in KINDS or CampFx.wants(kind, unit) or (kind == "attack" and info.has("gun")):
		play(describe(kind, unit, pos, info))


## The Voyager whose ability `a` is (one of its ranked copies), or null.
static func owner_of(a) -> Object:
	if a == null:
		return null
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion and u.get("abilities") is Dictionary:
			for k in u.abilities:
				if u.abilities[k] == a:
					return u
	return null


## A burst ultimate's cast (Null's Event Void): which charge it spent (bn),
## how many the burst holds (bt), its recast window (bw), and qc on a free
## Quick Collapse recast. Read after the cast spent its charge, so the
## caster's charges left say where in the burst it is. Additive keys for
## visuals/null_fx.gd and core/audio.gd; an older client ignores them.
static func burst_info(caster, a: AbilityData, key: String) -> Dictionary:
	var bt := maxi(a.charges, 1)
	var bn := bt
	if a.is_burst() and caster != null and is_instance_valid(caster) and caster.get("charges") is Dictionary:
		var left := int(caster.charges.get(key, 0))
		bn = clampi(bt - left, 1, bt)
	var out := {"bn": bn, "bt": bt, "bw": a.burst_window}
	if a.burst_free_recasts and bn > 1:
		out["qc"] = true
	return out


## The effect for a Game.fx event as a plain dictionary: e (kind), unit, src
## (who it came from), tgt (passive target), x/z (where), st (recipe key), ak
## (ability kind), px/pz (aim point), dur, rng, dl (duration, range, delay).
## Units stay objects here; encode() turns them into net ids.
static func describe(kind: String, unit, pos: Vector3, info: Dictionary) -> Dictionary:
	var a = info.get("ability")
	var src = info.get("source", info.get("guard"))
	var ev := {"e": kind, "unit": unit, "src": src, "x": pos.x, "z": pos.z, "st": "", "ak": ""}
	if kind == "red_alert_result" or kind in FxCatalog.CALLDOWNS:
		ev.merge(info)
		return ev
	if kind == "bond":
		ev.merge({"bond": info.bond, "template": info.template, "label": info.label, "count": int(info.get("count", 0)), "src": info.partner, "tgt": info.get("target")}, true)
		return ev
	if kind == "kit":
		# A kit's own moment (VoyagerKit.moment): its name, what key it belongs
		# to, the other unit, a point and plain numbers.
		var whose := str(info.get("id", FxCatalog.champion_id(src)))
		ev["st"] = "%s:%s" % [whose, info.get("key", "")] if str(info.get("key", "")) != "passive" else "passive:" + whose
		ev["pe"] = str(info.get("name", ""))
		ev["tgt"] = info.get("target")
		for k in ["r", "dur", "n", "px", "pz"]:
			if info.has(k):
				ev[k] = info[k]
		# On a bare spot: whose it is, so that team always gets it, also in fog.
		if unit == null and src != null and is_instance_valid(src):
			ev["tm"] = src.team
		return ev
	if kind == "ruin_recapture":
		ev["team"] = info.team
		ev["unit"] = null
	if kind == "cell_stored":
		ev["team"] = info.team
		ev["cell"] = info.cell
	if kind.begins_with("truss_"):
		# Truss's constructs (visuals/truss_fx.gd): the bolt's target and the
		# pulse or blast radius.
		ev["tgt"] = info.get("target")
		if kind == "truss_bolt" and is_instance_valid(ev.tgt) and ev.tgt.is_monster:
			ev["monster"] = true
		ev["r"] = float(info.get("r", 0.0))
	if kind == "relic":
		# Relay Gate relic cues (visuals/relic_fx.gd): relic id, cue, other unit, radius.
		var rr = info.get("relic")
		ev["rid"] = rr.id if rr is RelicData else str(info.get("rid", ""))
		ev["rk"] = str(info.get("cue", ""))
		ev["tgt"] = info.get("target")
		ev["r"] = float(info.get("r", 0.0))
		ev["d"] = float(info.get("d", 0.0))
	if kind == "reactor":
		# Reactor page Module triggers (visuals/reactor_fx.gd): option id,
		# other unit, radius, duration.
		ev["mid"] = str(info.get("id", ""))
		ev["tgt"] = info.get("target")
		if info.has("r"):
			ev["r"] = float(info.r)
		if info.has("d"):
			ev["d"] = float(info.d)
	if kind == "npc_move" or kind == "npc_impact":
		# The Leviathan's and Haulers' moves (visuals/npc_move_fx.gd): which
		# move, its wind-up, and its warning shape's size and facing.
		for k in ["mv", "dur", "r", "len", "ang", "yaw"]:
			if info.has(k):
				ev[k] = info[k]
	if kind == "channel_start":
		ev["dur"] = float(info.get("dur", 0.0))  # its sound ends with it
	if info.has("form"):
		ev["form"] = info.form
	var caster = unit if kind == "cast" or kind == "passive" else src
	if kind == "passive" or kind.begins_with("recall_") or kind.begins_with("teleport_"):
		ev["st"] = "passive:" + (FxCatalog.playing_id(unit) if kind == "passive" else FxCatalog.champion_id(unit))
		if kind.begins_with("teleport_"):
			ev["tk"] = info.get("kind", "base")
			if info.has("dur"):
				ev["dur"] = info["dur"]
		ev["tgt"] = info.get("target")
		# Which effect fired, so reworked passives get their own look and
		# sound (Chorus's chords, Ballast's cleave, Corvid's pop, Keel's escort).
		# Additive: an older client ignores it.
		if kind == "passive":
			var pe: String = "flock_pop" if info.get("flock_pop", false) else str(info.get("effect", ""))
			if pe != "":
				ev["pe"] = pe
			# Oort's Belt: shards left, how long a lend or growth lasts, and the
			# grown ring's radius, so puppets' belts follow the server's.
			if info.has("stacks"):
				ev["n"] = int(info.stacks)
			# Epoch's strikes: Midnight's strength multiplier ("mult"). Zerus's
			# Residue: "decay" marks a stack fading, which plays no gain sound.
			# Geyser's Crackline: where the line starts ("sx", "sz"); a
			# landing or blast point some kits send ("px", "pz").
			for k in ["n", "dur", "r", "mult", "decay", "wall", "sx", "sz", "px", "pz"]:
				if info.has(k):
					ev[k] = info[k]
			# Vigil's charge: how long it lasts, so puppets show it.
			if pe in ["spellblade", "double_shot"] and unit.get("data") != null and unit.data.passive != null:
				ev["dur"] = unit.data.passive.duration
			# Stacking marks (Sable) and magnetize (Ferrite): the count and how
			# long it lasts, so puppets show it (no snapshot bit needed).
			if pe in ["marks", "magnetized"]:
				ev["n"] = int(info.get("n", 1))
				ev["dur"] = float(info.get("dur", 0.0))
		# Alternating passives (Chorus): which effect comes next, so puppets show it.
		if kind == "passive" and unit != null and unit.get("passive_alternate") != null \
				and unit.data != null and unit.data.passive != null and unit.data.passive.has_alternate():
			ev["ch"] = 1 if unit.passive_alternate else 0
	elif a == null and info.has("fx_key"):
		# Effects with no ability (Bloom's Pollinate heal) name their recipe.
		ev["st"] = str(info["fx_key"])
	elif a != null:
		ev["st"] = FxCatalog.key_for(caster, a, info)
		if kind == "cast" and info.get("key", "") in ["CQ", "CW", "CE"]:
			ev["st"] = FxCatalog.champion_id(caster) + ":" + str(info.key)
		if kind == "ability_hit" and ev["st"] == "hush:E":
			ev["st"] = "hush:E_hit"
		if kind == "stunned" and ev["st"] == "":
			# Stuns on hit often name only the ability (AbilityRunner's
			# on-hit stun): find whose it is, so its own stun cue plays.
			ev["st"] = FxCatalog.key_for(owner_of(a), a, info)
		ev["ak"] = a.look_kind()
		ev["dur"] = a.duration
		if kind == "ability_hit" and a.damage_type_id() == Unit.DMG_KINETIC and a.deals_damage():
			# Kinetic hits throw white spark streaks (AbilityFx.kinetic_streaks).
			# Additive: an older client ignores it.
			ev["kin"] = true
		if kind == "ability_hit" and ev["st"] == "summit:Q":
			ev["dur"] = a.slow_duration if a.slow_pct > 0.0 else 0.0
		if a.kind == "seep":
			ev["field_reach"] = a.field_reach
		ev["rng"] = a.cast_range
		if kind == "cast":
			# The caster's own reach and width, talents included (puppets of
			# other players don't know their talent picks): Wide Nozzle's
			# foam cone, Witching Hour's Midnight telegraph. Additive keys.
			if a.kind == "crossover" and info.has("n"):
				ev["n"] = info.n
			if a.radius > 0.0:
				ev["ar"] = a.radius
			if a.width > 0.0:
				ev["aw"] = a.width
			# Other players only know the untalented ability on their puppet.
			match ev["st"]:
				"drogue:R":
					ev["flight_time"] = a.flight_time
				"bloom:R", "lumen:R":
					ev["ally_radius"] = a.ally_radius
				"truss:W":
					ev["wall_length"] = a.wall_length
				"parsec:W":
					ev["dur"] = a.self_damage_cut_duration
		if kind == "cast" and a is AbilityData and a.burst_window > 0.0:
			ev.merge(burst_info(caster, a, str(info.get("key", ""))))
		if kind == "axe_drop_strike":
			ev["width"] = a.rectangle_width
		ev["dl"] = a.delay
		if kind == "rooted":
			# A cast root (Ballast Plating) or a readied attack's (Hull Patch).
			var nar = a.get("next_attack_root")
			ev["dur"] = maxf(a.root_duration, float(nar) if nar != null else 0.0)
			if info.has("dur"):
				# Roots that last the ability's duration (Drill Anchor).
				ev["dur"] = float(info["dur"])
		# A hook that latched onto a wall and pulls its caster there (Tow Line).
		if kind == "hooked" and info.get("terrain", false):
			ev["tr"] = true
		elif kind == "hooked" and info.get("meet", false):
			# A hook hauling its caster in too (Tow Line on a Voyager).
			ev["mt"] = true
		elif kind == "signal_marked":
			ev["st"] = "hush:W_mark"
			ev["dur"] = info.dur
		elif kind == "knocked_up":
			ev["dur"] = a.stun_duration
		# A shield that also dashes the caster to its target (Keel's Brace).
		if kind == "cast" and (a.get("dash_to_ally") == true or (a is AbilityData and a.empower_dash_distance > 0.0)):
			ev["dash"] = true
		# A heal that cleanses (Broadcast) and a buff with bonus resists
		# (Halo Field, Last Line) draw extra layers. Additive keys.
		# A buff or heal naming its effect (Breach Surge) and stack count, so
		# it gets its own cue. Additive keys.
		if kind in ["buffed", "healed"] and info.has("effect"):
			ev["pe"] = str(info["effect"])
			if info.has("stacks"):
				ev["n"] = int(info["stacks"])
		if kind in ["buffed", "healed", "shielded"] and a.get("cleanses") == true:
			ev["cl"] = true
		var rb = a.get("resist_buff")
		if kind in ["shielded", "buffed", "guarded"] and rb != null and float(rb) > 0.0:
			ev["rb"] = true
	if kind == "shelter_end":
		ev["sid"] = unit.get_meta("net_id", 0)
	if kind == "charge_start" or kind == "charge_end":
		# Hold-to-charge (Reel In): which key, how long a full charge takes,
		# and whether the charge ended by firing.
		ev["key"] = info.get("key", "")
		if info.has("dur"):
			ev["dur"] = info["dur"]
		if kind == "charge_start" and unit != null and is_instance_valid(unit) and unit.get("charge_point") is Vector3:
			# Where it aims, so a charge whose reach grows (Molten Breach)
			# draws its aim lane the right way on every screen.
			ev["px"] = unit.charge_point.x
			ev["pz"] = unit.charge_point.z
		if kind == "charge_end":
			ev["fired"] = info.get("fired", false)
	if kind == "pickup":
		# A pickup taken or pulled (abilities/pickup.gd): which one, what
		# happened, its kind and (pull) its speed.
		ev["pid"] = int(info.get("pid", 0))
		ev["act"] = str(info.get("act", ""))
		ev["pk"] = str(info.get("pk", ""))
		if info.has("spd"):
			ev["spd"] = float(info["spd"])
	if kind == "attack" and info.get("empowered", false):
		ev["emp"] = true
	if kind == "attack" and info.has("charged"):
		# The key of the ability that charged this blow. Additive: an older
		# client ignores it.
		ev["ck"] = str(info["charged"])
	if kind == "attack" and not info.get("ranged", true) and unit != null and is_instance_valid(unit) and unit.get("is_champion") == true:
		# A Voyager's melee swing and who it hit, for its swing arc online.
		# Additive: an older client ignores it.
		ev["ml"] = true
		ev["tgt"] = info.get("target")
	if kind == "attack" and info.has("gun"):
		# Which gun fired (Strafe's Twin Rhythm: "R", "L" or "both"), for
		# its tracer colors and sound, and who it was fired at. Additive: an
		# older client ignores it.
		ev["gun"] = str(info["gun"])
		ev["tgt"] = info.get("target")
	if kind == "creep_died":
		# Enough to draw the wreck even if the puppet is already gone.
		ev["mk"] = str(info.get("kind", "melee"))
		# A Siege Walker is a cannon minion underneath; its wreck is its own.
		if unit is SiegeWalker:
			ev["mk"] = "walker"
		ev["tm"] = unit.team if unit != null and is_instance_valid(unit) else 0
		ev["r"] = float(info.get("radius", 0.45))
		# Its armor look (Minion.look). Additive: an older client ignores it.
		if int(info.get("look", 0)) > 0:
			ev["lk"] = int(info["look"])
		ev["ry"] = unit.rotation.y if unit != null and is_instance_valid(unit) else 0.0
	if kind.begins_with("monster_"):
		ev["mid"] = str(info.get("model", ""))
		ev["ld"] = bool(info.get("lead", false))
		ev["r"] = float(info.get("radius", 0.6))
		ev["ry"] = unit.rotation.y if unit != null and is_instance_valid(unit) else 0.0
	if kind in ["monster_frenzy", "sentinel_pulse", "scout_scatter", "overclock_granted", "beast_slam_windup", "beast_slam"]:
		if info.has("r"):
			ev["r"] = float(info["r"])
		if info.has("delay"):
			ev["dl"] = float(info["delay"])
		if info.has("duration"):
			ev["dur"] = float(info["duration"])
		if info.has("stacks"):
			ev["n"] = int(info["stacks"])
	if (unit is Minion or unit is Monster) and kind in ["attack", "creep_died", "monster_died", "monster_spawn", "monster_aggro"]:
		# Minions fire often: send only what the client uses.
		ev.erase("src")
		ev.erase("st")
		ev.erase("ak")
	if kind == "attack" and info.has("rs"):
		# A tower's ramp stage, for its shot sound online. Additive.
		ev["rs"] = int(info["rs"])
	if kind == "crit":
		ev["ck"] = int(info.get("crit", Crits.ATTACK))
		ev["amt"] = roundf(float(info.get("amount", 0.0)))
	var p = info.get("point")
	if kind == "cast" and a is AbilityData and a.kind == "shaped_charge" and p is Vector3:
		p = unit.global_position + AbilityRunner.cast_direction(unit, p) * a.cast_range
	if kind == "cast" and a is AbilityData and a.brood_slot > 0 and a.key == "E" and p is Vector3:
		ev["tgt"] = DroneDruidKit.focus_target(caster, p)
	if kind == "cast" and a is AbilityData and a.kind == "target_shot" and p is Vector3:
		var locked = AbilityRunner.strike_target(caster, p, a.cast_range)
		if locked != null:
			p = locked.global_position
	if kind == "cast" and a is AbilityData and a.kind == "homing_beacon" and p is Vector3 and is_instance_valid(caster):
		# Homing Beacon tags the ally nearest the cursor (or Capcom): aim the
		# lock-on effect at them, not at the empty ground under the cursor.
		p = AbilityRunner.ally_target(caster, p, a.cast_range, false, false).global_position
	if kind == "cast" and a is AbilityData and p is Vector3 and caster is Champion:
		var land := _cast_landing(caster, a, p)
		if land.is_finite():
			ev["land_x"] = land.x
			ev["land_z"] = land.z
			if a.leap_seconds > 0.0:
				# The server filters and sends marker-only leaps by px/pz.
				p = land
				ev["tm"] = unit.team
				ev["dur"] = a.leap_seconds
				ev["r"] = a.radius
	# Peak Drop's cast describes its takeoff. Its separately filtered zone
	# carries the landing coordinates to viewers who can see them.
	if p is Vector3 and not (kind == "cast" and ev.get("st") == "summit:R"):
		ev["px"] = p.x
		ev["pz"] = p.z
	if kind == "cast" and info.has("witnesses"):
		ev["left"] = info.left
		ev["witnesses"] = info.witnesses
	if impact_only(ev):
		ev.unit = null
		ev.src = null
		if is_instance_valid(ev.tgt):
			ev.x = ev.tgt.global_position.x
			ev.z = ev.tgt.global_position.z
			ev["tt"] = ev.tgt.team
		else:
			# A missing target must never fall back to the caster position.
			ev.x = 0.0
			ev.z = 0.0
			ev.erase("pe")
	return ev


## Casts precede movement. Resolve on the simulation side, where walls,
## targets and talents are known. Keep aim separate for directional hits.
static func _cast_landing(c: Champion, a: AbilityData, point: Vector3) -> Vector3:
	if a.leap_seconds > 0.0:
		return AbilityRunner.dash_landing(c, AbilityRunner.engage_destination(c, a, point, true))
	match a.kind:
		"deep_dive":
			return SharkbiteKit.destination(c, point, a.cast_range)
		"chomp":
			var end := c.global_position + AbilityRunner.cast_direction(c, point) * a.cast_range
			return AbilityRunner.dash_landing(c, SharkbiteKit.destination(c, end, a.cast_range))
		"mooring_line":
			var stop := OrbitKit.mooring_stop(c, a, point, AbilityRunner.cast_direction(c, point))
			return AbilityRunner.dash_landing(c, stop[0])
		"dash":
			if a.display_name == "Aphelion":
				return AbilityRunner.dash_landing(c, AbilityRunner.forward_dash(c, a, point))
		"blink":
			if not a.backward and not a is SpellData:
				var dest := AbilityRunner.blink_destination(c, a, point)
				if c.alive and not Construct.barriers.is_empty() and Game.flat_dist(c.global_position, dest) <= 12.0:
					dest = Construct.clip_blink(c.global_position, dest)
					dest = Game.push_out_of_rocks(dest, c.radius, c.global_position)
				return dest
	return Vector3.INF


## Match the server's visibility rules for local games and team-fog spectators.
static func needs_unit_sight(kind: String, u) -> bool:
	return kind in ["cast", "buffed", "passive", "ability_hit", "spell_hit", "band_hit", "healed", "stunned", "shielded"] \
		and is_instance_valid(u) and u is Champion and (u.alive or kind in ["cast", "buffed", "passive"])


## These cues have no caster-side component. They must also work after
## the victim has despawned (in particular a shattered afterimage).
static func impact_only(ev: Dictionary) -> bool:
	return ev.get("e") == "passive" and ev.get("pe") in ["decoy_feedback", "image_pop", "route_toll"]


static func target_passive(ev: Dictionary) -> bool:
	return impact_only(ev) or CouplerFx.is_target_passive(ev) or ZerusFx.is_target_passive(ev) \
		or (ev.get("st") == "passive:sharkbite" and ev.get("pe") in ["javelin_stick", "mark", "cash", "execute"]) \
		or (ev.get("st") == "passive:flyby" and ev.get("pe") in ["kick", "kick_hit", "kick_land", "assist_hit"]) \
		or (ev.get("st") == "passive:sapper" and ev.get("pe") in ["hammer", "charge_stuck", "charge_blow", "demo_plant", "demo_tick", "demo_drop", "demo_blow"])


static func _event_seen(ev: Dictionary) -> bool:
	var viewer := Game.viewer_team()
	var kind: String = ev.get("e", "")
	# The server already filtered what an online player gets, by rules this
	# client can't always repeat (a unit it no longer has, a far endpoint).
	if Game.vision is ClientVision and not Game.spectating:
		return true
	# These only clear a look that is already on screen.
	if kind in ["shelter_end", "teleport_cancel"]:
		return true
	if viewer < 0 or Game.vision == null or ev.get("show_all", false) or kind in FxCatalog.GLOBAL_CALLDOWNS or kind in ["bond", "ruin_recapture", "red_alert_result"]:
		return true
	var u = ev.get("unit")
	var style: String = ev.get("st", "")
	var pe: String = ev.get("pe", "")
	if target_passive(ev):
		var victim = ev.get("tgt")
		if is_instance_valid(victim) and victim.alive:
			return Game.can_see(viewer, victim)
		var team := int(victim.team if is_instance_valid(victim) else ev.get("tt", -1))
		return Game.viewer_sees_landing(team, Vector3(ev.get("x", 0.0), 0.0, ev.get("z", 0.0)))
	if style == "passive:epoch" and pe in ["clock", "strike"]:
		u = ev.get("tgt")
	var owner := int(u.team if is_instance_valid(u) else ev.get("team", ev.get("tm", -1)))
	if kind.begins_with("teleport_") and (ev.get("tk") == "base" or (ev.has("px") and Game.viewer_sees_landing(owner, Vector3(ev.px, 0.0, ev.pz)))):
		return true
	# These casts already separate the unseen takeoff from the landing.
	if kind == "cast" and style in ["summit:E", "bivouac:E", "null:R"]:
		return true
	if GeyserFx.is_ground_event(ev):
		return Game.viewer_sees_landing(owner, Vector3(ev.x, 0.0, ev.z))
	if needs_unit_sight(kind, u):
		return Game.can_see(viewer, u)
	if ev.has("x") and Game.viewer_sees_landing(owner, Vector3(ev.x, 0.0, ev.z)):
		return true
	if (kind == "monolith_cue" and style == "q_hum") or (kind == "npc_move" and ev.get("mv") == "dive") or (ev.get("mv") == "hauler_slam" and u is SalvageHauler):
		return false
	return is_instance_valid(u) and Game.can_see(viewer, u)


## Never forward a hidden endpoint, the requested aim or the audience mask.
static func jump_for(ev: Dictionary, team: int, arrived: bool) -> Dictionary:
	var departed: bool = team < 0 or (int(ev.witnesses) & (1 << team)) != 0
	if not arrived:
		if not departed:
			return {}
		return {"k": "ev", "e": "jump_depart", "x": ev.left.x, "z": ev.left.z}
	var out := ev.duplicate()
	for key in ["witnesses", "px", "pz", "land_x", "land_z"]:
		out.erase(key)
	if not departed:
		out["left"] = Vector3(ev.x, 0, ev.z)
	return out


## Draws event `ev` (from describe() or decode()).
static func play(ev: Dictionary, pose_already_played := false) -> void:
	var landed := false
	if ev.has("witnesses"):
		# In a local match this comes right after the jump, before Vision has
		# looked again: go by the ground where they stand now.
		var jumper = ev.get("unit")
		var arrived := _event_seen(ev)
		if is_instance_valid(jumper) and not jumper.puppet and not jumper.stealthed:
			arrived = Game.viewer_sees_landing(jumper.team, jumper.global_position)
		ev = jump_for(ev, Game.viewer_team(), arrived)
		landed = arrived
		if ev.is_empty():
			return
	if ev.get("e") == "jump_depart":
		var at := Vector3(ev.x, 0, ev.z)
		if Game.viewer_sees_landing(-1, at):
			preload("res://visuals/fx_kits/spell.gd").departure(at)
		return
	# Players receive already clipped stretches. Local matches and spectators
	# have the whole line and must clip it before the endpoint visibility gate.
	if ev.get("pe") in ["line", "line_erupt"] and GeyserFx.is_crackline(ev) and not (Game.vision is ClientVision and not Game.spectating):
		var viewer := Game.viewer_team()
		var caster = ev.get("unit")
		if viewer >= 0 and (not is_instance_valid(caster) or caster.team != viewer):
			for part in GeyserFx.visible_lines(ev, viewer, caster):
				AbilityFx.passive(part)
			return
	if not landed and not _event_seen(ev):
		# Ordinary blinks announce before moving. Draw only the visible
		# landing, with no pose, takeoff or direction back into fog.
		if ev.get("e") == "cast" and ev.get("ak") == "blink" and ev.has("land_x"):
			var caster = ev.get("unit")
			var land := AbilityFx.cast_landing(ev, Vector3.INF)
			if is_instance_valid(caster) and not caster.stealthed and Game.viewer_sees_landing(caster.team, land):
				var rec := FxCatalog.recipe(ev.st, "blink", caster)
				if rec.ground in ["blink_door", "signal_jump", "starfall"]:
					var kit := FxKit.for_rec(rec)
					var root := AbilityFx.spawn_root(land, 1.6)
					if kit != null and root != null:
						var arrival := ev.duplicate()
						arrival.x = land.x
						arrival.z = land.z
						arrival.px = land.x
						arrival.pz = land.z
						kit.acted(arrival, caster, root, rec)
		return
	UltImpact.on_event(ev)
	# Relay Prime camps: monster attacks, hits, spawns, aggro, the Sentinel's
	# pulse and buff, scout scatter (visuals/camp_fx.gd).
	if ev.get("e", "") in FxCatalog.CALLDOWNS:
		_play_calldown(ev)
		return
	CampFx.on_event(ev)
	_tell_model(ev)
	match ev.get("e", ""):
		"bond":
			LoreBondsA.draw_relay(ev)
			LoreBondsT.draw(ev)
			BondFx.play({"template": ev.template, "unit": ev.get("unit"), "partner": ev.get("src"), "target": ev.get("tgt")})
			if ev.bond == "kill_count" or ev.template == "rival":
				var who = ev.get("unit")
				var label := "Kill Count ×%d" % ev.count if ev.bond == "kill_count" else "Rivalry"
				Game.bond_feed.emit(label, who.team if is_instance_valid(who) else -1)
			Game.bond_callout.emit(ev.bond, ev.template, ev.label + "!", ev.get("unit"), ev.get("src"))
			var viewer := Game.viewer_team()
			if ev.template == "rescue" and is_instance_valid(ev.get("src")) and (viewer < 0 or ev.src.team == viewer):
				Pings.ensure().show_remote(Pings.ASSIST, ev.src.global_position, ev.label, ev.label)
		"kit":
			AbilityFx.kit_moment(ev)
		"cell_stored":
			if Game.world != null:
				RelayCell.show_stored(Game.world, str(ev.cell), Vector3(float(ev.x), 0.0, float(ev.z)))
			if int(ev.team) == Game.viewer_team():
				Audio.play_ui("ui_confirm", -4.0)
		"relic":
			RelicFx.play(ev)
		"reactor":
			Game.reactor_cue.emit(ev.get("unit"), str(ev.get("mid", "")))
			ReactorFx.play(ev)
		"truss_bolt":
			var tu = ev.get("unit")
			var tt = ev.get("tgt")
			TrussFx.bolt(tu, tt, Vector3(ev.x, 0.0, ev.z) if ev.has("x") and ev.has("z") else Vector3.INF, ev.get("monster", false))
		"truss_wall_spent":
			Construct.mark_spent_near(Vector3(float(ev.get("x", 0.0)), 0.0, float(ev.get("z", 0.0))), float(ev.get("r", 0.0)))
		"truss_pulse", "truss_mine_blast", "truss_keystone_land":
			var col := TrussFx.ARC if ev.e != "truss_keystone_land" else TrussFx.AMBER
			TrussFx.shock(Vector3(float(ev.get("x", 0.0)), 0.0, float(ev.get("z", 0.0))), maxf(0.5, float(ev.get("r", 2.0))), col, ev.e, ev.get("unit") if is_instance_valid(ev.get("unit")) else ev.get("src"))
		"attack":
			# Online: a minion, monster, tower or fountain turret puppet strikes
			# when the server says it fired (offline its _release_attack did).
			var au = ev.get("unit")
			if (au is Minion or au is Monster or au is Tower or au is FountainTurret) and au.puppet:
				au.play_strike()
			if ev.has("gun"):
				BeamFx.gun_burst(au, str(ev["gun"]))
			elif ev.get("ml", false) and au != null and is_instance_valid(au) and au.puppet:
				AttackFx.swing(au, ev.get("tgt"), str(ev.get("ck", "")))
		"shelter_end":
			for look in _shelter_looks(ev):
				if ev.st == "r_pop":
					look.pop()
				else:
					look.deflate()
		"creep_died":
			_creep_died(ev)
		"monster_died":
			_monster_died(ev)
		"monster_frenzy":
			# Online: a Raider puppet's visor flares (offline RaiderBrain did it).
			var fu = ev.get("unit")
			if fu is Monster and fu.puppet and is_instance_valid(fu):
				var fa := MonsterAnim.of(fu)
				if fa != null and fa.has_method("frenzy"):
					fa.frenzy(int(ev.get("n", 1)))
		"sentinel_pulse":
			# Online: the Overclock Sentinel puppet slams for its pulse
			# (offline Monster._on_attack_landed did it).
			var pu = ev.get("unit")
			if pu is Monster and pu.puppet and is_instance_valid(pu):
				var sa := SentinelAnim.of_sentinel(pu)
				if sa != null:
					sa.pulse()
		"npc_move":
			NpcMoveFx.move(ev)
		"npc_impact":
			NpcMoveFx.impact(ev)
		"beast_slam_windup":
			# Online: the Relay leviathan's slam ring (offline RelayBeast drew it).
			if _beast_slam_seen(ev):
				_beast_slam_ring(ev)
		"beast_slam":
			# Online: the slam lands (offline RelayBeast._land_slam drew it).
			if Game.presentation and Game.world != null and _beast_slam_seen(ev):
				NpcFx.death(Game.world, Vector3(float(ev.get("x", 0.0)), 0.0, float(ev.get("z", 0.0))), "relay_beast", DarkRelay.NEBULA, 1.2)
		"axe_drop_strike":
			AbilityFx.summit_axe_strike(ev)
		"cast":
			AbilityFx.cast(ev)
			if not pose_already_played:
				_puppet_cast_pose(ev)
		"buffed", "stasis", "amplified", "guarded", "healed", "shielded":
			AbilityFx.buff(ev)
		"pickup":
			Pickup.on_event(ev)
		"ability_hit", "band_hit", "spell_hit":
			AbilityFx.impact(ev)
		"passive":
			var pu = ev.get("unit")
			if ev.get("pe") == "paint" and pu is Champion \
					and is_instance_valid(pu.model) and pu.model.has_method("on_paint"):
				pu.model.on_paint()
			if ev.has("ch") and pu != null and is_instance_valid(pu) and pu.get("puppet") == true:
				pu.passive_alternate = int(ev["ch"]) == 1
			# Coil's Polarity: other players' Coil shows its charged look from
			# "charged_on" until "charged_off" (BETA has no status bit left for
			# it).
			if pu != null and is_instance_valid(pu) and pu.get("puppet") == true and "charged_until" in pu:
				# Every attack at full charge shocks, so each shock keeps it on;
				# a missed "charged_off" (out of sight) still runs out.
				var life: float = pu.data.passive.stack_duration if pu.get("data") != null and pu.data.passive != null else 4.0
				match ev.get("pe", ""):
					"charged_on", "chain_shock":
						pu.charged_until = Game.match_time + life
					"charged_off":
						pu.charged_until = 0.0
			# Oort's Belt: a puppet's drawn belt follows the server's breaks,
			# lends and growth (the server's own belt already changed).
			if pu != null and is_instance_valid(pu) and pu.get("puppet") == true and str(ev.get("pe", "")).begins_with("belt_"):
				var belt = pu.get("belt")
				if belt != null and is_instance_valid(belt):
					belt.apply_event(ev)
			# Vigil's Fixation: a puppet holds its charge until it's spent or runs out.
			if pu != null and is_instance_valid(pu) and pu.get("puppet") == true:
				if ev.get("pe", "") == "spellblade":
					pu.set_meta("spellblade_until", Game.match_time + float(ev.get("dur", 0.0)))
				elif ev.get("pe", "") == "spellblade_hit":
					pu.set_meta("spellblade_until", 0.0)
				# Beepis's Courier's Rhythm: same idea, its own status look.
				elif ev.get("pe", "") == "double_shot":
					pu.set_meta("rhythm_until", Game.match_time + float(ev.get("dur", 0.0)))
				elif ev.get("pe", "") in ["double_shot_spent", "double_shot_fire"]:
					pu.set_meta("rhythm_until", Game.match_time + float(ev.get("dur", 0.0)))
			# Beepis's second round: its laser runs down the gun again. Offline
			# and on every client alike, since no attack release announces it.
			if ev.get("pe", "") == "double_shot_fire" and pu != null and is_instance_valid(pu):
				var pm = pu.get("model")
				if pm != null and is_instance_valid(pm) and pm.has_method("on_second_shot"):
					pm.on_second_shot()
			if ev.get("pe") != "double_shot_spent":
				AbilityFx.passive(ev)
		"recall_depart":
			RecallFx.depart(ev)
		"recall_done":
			RecallFx.arrive(ev)
		"teleport_start":
			RecallFx.teleport_start(ev)
			_camera_preview(ev)
		"teleport_cancel":
			RecallFx.teleport_cancel(ev)
			if ev.get("tk", "") == "orbit":
				_cancel_orbit_ring(ev.get("unit"))
			if Game.camera is CameraRig:
				Game.camera.end_travel_preview(ev.get("unit"))
		"crit":
			CritFx.pop(ev)
		"cooldown_reset":
			if ev.get("st") == "hush:E" and is_instance_valid(ev.get("unit")):
				ev.unit.set_meta("signal_jump_flash_until", Time.get_ticks_msec() + 350)
			AbilityFx.reset(ev)
		"shell_burst":
			AbilityFx.shell_burst(ev)
		"parried", "landed":
			# Equinox's Parry blocking a hit, Parsec landing a jump.
			AbilityFx.impact(ev)
			var lander = ev.get("unit")
			if ev.e == "landed" and AbilityFx.viewer_sees(lander):
				FloorMarks.zone(FxCatalog.recipe(str(ev.get("st", "")), "", lander), lander.team, lander.global_position, FloorMarks.LANDING)
		"stunned":
			# A stun with its own cue (Finishing Cut's empowered hit); others
			# show only StatusFx's stun look.
			if FxCatalog.RECIPES.has(str(ev.get("st", "")) + "/stun"):
				AbilityFx.stun_cue(ev)
		"rooted":
			# Offline the unit is already rooted; a puppet learns it here and
			# StatusFx shows it until the root's match time runs out.
			var ru = ev.get("unit")
			if ru != null and is_instance_valid(ru) and ru.get("puppet") == true:
				ru.root_until = maxf(ru.root_until, Game.match_time + float(ev.get("dur", 0.0)))
		"root_cleansed":
			var ru = ev.get("unit")
			if is_instance_valid(ru) and ru.get("puppet") == true:
				ru.root_until = 0.0
		"signal_marked":
			# The mark itself hangs beside the body while it lasts (MarkFx).
			pass
		"knocked_up":
			var ku = ev.get("unit")
			if ku != null and is_instance_valid(ku) and ku.get("puppet") == true:
				ku.airborne_until = maxf(ku.airborne_until, Game.match_time + float(ev.get("dur", 0.0)))
		"charge_start", "charge_end":
			# A puppet learns it is charging here; its ChargeFx draws the rings.
			# (Offline the simulation's own charge state drives ChargeFx.)
			var cu = ev.get("unit")
			if cu != null and is_instance_valid(cu) and cu.get("puppet") == true and cu.get("charging_key") != null:
				cu.charging_key = str(ev.get("key", "")) if ev["e"] == "charge_start" else ""
				cu.charge_held = 0.0
				if ev.has("px") and cu.get("charge_point") != null:
					cu.charge_point = Vector3(float(ev["px"]), 0.0, float(ev.get("pz", 0.0)))
		"hooked":
			# Only the wall latch draws here; a caught unit already shows the
			# hook's tether and impact. Online this event also carries the
			# hook-hit sound (core/audio.gd play_net_event).
			# (A Voyager's own kit may tie a line to them: FxKit.caught.)
			if ev.get("tr", false):
				AbilityFx.latch(ev)
			else:
				AbilityFx.caught(ev)
				if ev.get("mt", false):
					AbilityFx.hauled_in(ev)


## The dome (or a dome just closing) a "shelter_end" event is about.
static func _shelter_looks(ev: Dictionary) -> Array:
	var id := int(ev.get("sid", 0))
	if id <= 0 or Game.world == null:
		return []
	return Game.world.get_tree().get_nodes_in_group("bivouac_dome_fx").filter(func(look): return look.get_meta("shelter_id", 0) == id)


## Whose dome a "shelter_end" event is about, or -1 if it was never seen here.
static func shelter_team(ev: Dictionary) -> int:
	for look in _shelter_looks(ev):
		return int(look.get_meta("shelter_team", -1))
	return -1


## Online, other players' Voyagers are puppets that never cast themselves:
## their cast event plays the model's cast animation (Coil's spin and slam
## poses need the key). Offline and for your own predicted casts the model
## already got on_cast.
static func _puppet_cast_pose(ev: Dictionary) -> void:
	var u = ev.get("unit")
	if u == null or not is_instance_valid(u) or u.get("puppet") != true:
		return
	var m = u.get("model")
	if m == null or not is_instance_valid(m) or not m.has_method("on_cast"):
		return
	var st: String = ev.get("st", "")
	m.cast_key = puppet_cast_key(st)
	m.on_cast(ev.get("ak", ""))
	if m is ChampionModel and ev.has("px") and ev.has("pz"):
		m.aim_cast(u.abilities.get(m.cast_key.trim_prefix("C")) if u is Champion else null, u.global_position, Vector3(ev.px, 0.0, ev.pz))


## Poses that follow more than the cast itself: where it was aimed, and what the
## Voyager's kit showed (ChampionModel.cast_yaw and act).
static func _tell_model(ev: Dictionary) -> void:
	var kind: String = ev.get("e", "")
	if kind != "cast" and kind != "kit":
		return
	var u = ev.get("unit") if kind == "cast" else ev.get("src")
	if not is_instance_valid(u) or not (u is Champion) or not is_instance_valid(u.model):
		return
	if kind == "kit":
		# A passive's sign often follows an ability in the same tick (Corona's
		# flare lights a glow) and would end that ability's pose.
		var style := str(ev.get("st", ""))
		if not style.begins_with("passive:") and not style.ends_with(":P"):
			u.model.on_act(str(ev.get("pe", "")))
	elif ev.has("px") and ev.has("pz"):
		var way := Vector2(float(ev.px) - u.global_position.x, float(ev.pz) - u.global_position.z)
		u.model.cast_yaw = wrapf(atan2(way.x, way.y) - u.rotation.y, -PI, PI) if way.length() > 0.05 else 0.0


## The model's cast key ("Q", "CQ", ...) from a cast effect key: "solstice:Q/night"
## (a stance variant) and "drone_druid:W2" (a brood ability) both name the
## plain key the model poses, as your own and offline casts already do.
static func puppet_cast_key(st: String) -> String:
	if not st.contains(":") or st.begins_with("item:") or st.begins_with("spell:"):
		return ""
	var k := st.get_slice(":", 1).get_slice("/", 0)
	if k.length() == 2 and k[0] in "QWER" and k[1].is_valid_int():
		k = k[0]
	return k


## Server side: `ev` with its units replaced by net ids (`id_of` maps a unit
## to its id, 0 for none), ready to send. Keys: k "ev", u/s/t unit ids.
static func encode(ev: Dictionary, id_of: Callable) -> Dictionary:
	var out := {"k": "ev"}
	for key in ev:
		match key:
			"unit":
				out["u"] = id_of.call(ev[key])
			"src":
				out["s"] = id_of.call(ev[key])
			"tgt":
				out["t"] = id_of.call(ev[key])
			_:
				out[key] = ev[key]
	return out


## Client side: the event back from encode(), units looked up with `unit_of`
## (net id -> unit or null).
static func decode(msg: Dictionary, unit_of: Callable) -> Dictionary:
	var ev := {}
	for key in msg:
		match key:
			"k":
				pass
			"u":
				if msg.get("e") == "passive" and msg.get("st") == "passive:epoch":
					ev["uid"] = int(msg[key])
				ev["unit"] = unit_of.call(msg[key])
			"s":
				ev["src"] = unit_of.call(msg[key])
			"t":
				ev["tgt"] = unit_of.call(msg[key])
			_:
				ev[key] = msg[key]
	return ev


## Online: the Relay leviathan winds up a slam. The same ground ring as
## offline (RelayBeast._start_slam), for the wind-up's length.
static func _beast_slam_ring(ev: Dictionary) -> void:
	if not Game.presentation or Game.world == null:
		return
	var r := float(ev.get("r", 5.0))
	# Fills over the wind-up, then frees itself (NpcCue).
	NpcCue.warning_disc(Game.world, Vector3(float(ev.get("x", 0.0)), 0.0, float(ev.get("z", 0.0))), r,
		DarkRelay.NEBULA.lightened(0.2), maxf(float(ev.get("dur", 1.4)), 0.1), "beast_slam_ring")


## A spectator watching one team's fog only sees the slam where that team
## has sight (players are only sent what their team sees).
static func _beast_slam_seen(ev: Dictionary) -> bool:
	if not Game.spectating or Game.spectate_team < 0:
		return true
	return RecallFx._seen_point(ev.get("unit"), Vector3(float(ev.get("x", 0.0)), 0.0, float(ev.get("z", 0.0))))


## Online: a lane minion died on the server. Its puppet (if still here)
## shows the burst and collapse; if the snapshot already removed it, a fresh
## wreck of the same kind collapses where it fell.
static func _creep_died(ev: Dictionary) -> void:
	if not Game.presentation:
		return
	var u = ev.get("unit")
	if u is Minion and is_instance_valid(u):
		u.show_death()
		return
	var world = Game.world
	if world == null or not world.is_inside_tree():
		return
	var kind := str(ev.get("mk", "melee"))
	var tc := Game.team_color(int(ev.get("tm", 0)))
	var r := float(ev.get("r", 0.45))
	var pos := Vector3(float(ev.get("x", 0.0)), 0.0, float(ev.get("z", 0.0)))
	if kind == "walker":
		# Online the puppet is usually gone before this event arrives
		# (_gone is sent before _effects): draw the walker's own fall.
		NpcFx.death(world, pos, "cannon", tc, r)
		var wreck := CalldownFx.walker_model(tc)
		world.add_child(wreck)
		wreck.global_position = pos
		wreck.rotation.y = float(ev.get("ry", 0.0))
		CalldownFx.walker_death(wreck, world)
		return
	NpcFx.death(world, pos, kind, tc, r)
	var model := NpcModels.lane_creep(kind, tc, int(ev.get("lk", 0)))
	model.scale = Vector3.ONE * r
	world.add_child(model)
	model.global_position = pos
	model.rotation.y = float(ev.get("ry", 0.0))
	var a = model.get_node_or_null("CreepAnim")
	if a is CreepAnim:
		a.die_in(world)


## Online: a jungle monster died on the server. Its puppet (if still here)
## shows the burst and collapse; if the snapshot already removed it, a fresh
## model of the same creature collapses where it fell.
static func _monster_died(ev: Dictionary) -> void:
	if not Game.presentation:
		return
	var u = ev.get("unit")
	if u is Monster and is_instance_valid(u):
		if u is SalvageDrone:
			u.is_last = str(ev.get("mid", "")) == "salvage_last"
		u.show_death()
		return
	var world = Game.world
	if world == null or not world.is_inside_tree():
		return
	var id := str(ev.get("mid", "minor_a"))
	var r := float(ev.get("r", 0.6))
	var pos := Vector3(float(ev.get("x", 0.0)), 0.0, float(ev.get("z", 0.0)))
	var gold := id == "salvage_last"
	if gold or id == "salvage":
		NpcFx.death(world, pos, id, NpcModels.LOOT if gold else DarkRelay.NEBULA.lightened(0.25), r)
	else:
		NpcFx.death(world, pos, id, DarkRelay.NEBULA, r)
	var model: Node3D
	if gold or id == "salvage":
		model = NpcModels.salvage_drone(gold)
	else:
		model = NpcModels.jungle(id, bool(ev.get("ld", false)) and id != "major")
		model.scale = Vector3.ONE * r
	world.add_child(model)
	model.global_position = pos
	model.rotation.y = float(ev.get("ry", 0.0))
	var a = model.get_node_or_null("MonsterAnim")
	if a is MonsterAnim:
		a.die_in(world)


## Settings > Camera "Teleport landing preview": the player's own teleport
## channel shows its landing (CameraRig.preview_travel checks it is theirs).
static func _camera_preview(ev: Dictionary) -> void:
	if not (Game.camera is CameraRig):
		return
	var land := Vector3(ev.get("px", ev.get("x", 0.0)), 0.0, ev.get("pz", ev.get("z", 0.0)))
	Game.camera.preview_travel(ev.get("unit"), land, float(ev.get("dur", 3.0)))


## A canceled Transfer Orbit: on an online client the landing ring is a
## visual_only AreaEffect the server never ends, so take it away here.
static func _cancel_orbit_ring(u) -> void:
	if u == null or not is_instance_valid(u) or u.get("puppet") != true:
		return
	var tree := Engine.get_main_loop() as SceneTree
	for n in tree.root.find_children("*", "AreaEffect", true, false):
		if n.show_all and n.caster == u and n.visual_only:
			n.cancel()

static func _play_calldown(ev: Dictionary) -> void:
	var cue: Array = FxCatalog.CALLDOWNS[ev.e]
	if cue[0] != "":
		Audio.play_announcer(cue[0])
	if ev.e == "calldown_walker_step":
		if AbilityFx.enabled() and is_instance_valid(ev.get("unit")) and ev.unit is SiegeWalker:
			CalldownFx.walker_step(ev.unit.walker_model)
		Audio.play_at(cue[1], Vector3(ev.x, 0.0, ev.z))
		return
	if cue[1] != "":
		Audio.play_ui(cue[1])
	if not AbilityFx.enabled() or not is_instance_valid(Game.world):
		return
	var pos := Vector3(ev.x, 0.08, ev.z)
	var radius := float(ev.get("radius", 1.5))
	var duration := float(ev.get("duration", 0.5))
	match ev.e:
		"calldown_recon":
			CalldownFx.recon_sweep(pos, ev.end_point, duration, Game.map_half.length() * 2.0)
		"calldown_reveal_mark":
			if is_instance_valid(ev.get("unit")):
				CalldownFx.reveal_mark(ev.unit, duration)
		"calldown_rail_warn":
			CalldownFx.rail_warn(pos, radius, duration)
		"calldown_pod_fall":
			CalldownFx.pod_fall(pos, duration)
		"calldown_pod_open":
			if is_instance_valid(ev.get("unit")):
				CalldownFx.pod_open(ev.unit)
		"calldown_rail_hit", "calldown_pod_land":
			if ev.e == "calldown_rail_hit":
				CalldownFx.rail_hit(pos, radius, duration)
			else:
				CalldownFx.pod_land(pos, radius)
			if is_instance_valid(Game.player) and Game.flat_dist(Game.player.global_position, pos) <= preload("res://data/team_rules.tres").impact_shake_range:
				EpochFx.shake(0.08, 0.15)
		"calldown_pod_end":
			CalldownFx.pod_break(pos)
		"calldown_walker_drop":
			CalldownFx.walker_drop(pos, duration, Game.team_color(ev.team))
