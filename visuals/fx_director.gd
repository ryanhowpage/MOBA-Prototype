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
const KINDS := ["cast", "buffed", "ability_hit", "spell_hit", "passive", "stasis", "amplified",
	"guarded", "healed", "shielded", "recall_depart", "recall_done", "teleport_start", "teleport_cancel",
	"crit", "rooted", "knocked_up", "cooldown_reset", "charge_start", "charge_end", "hooked", "stunned", "relic"]
## Events the server also sends that only make a sound on the client (a
## Voyager's basic attack: core/audio.gd play_net_event). Additive: an older
## client ignores them, and play() draws nothing for them.
const SOUND_KINDS := ["attack"]
## Events the server sends for things puppets can't show on their own: a lane
## minion or a jungle monster dying (the puppet just leaves the snapshot), a
## monster spawning or turning on someone, the Relay leviathan's slam. Offline
## the unit already showed them, so _on_fx ignores these. Additive too.
const NET_KINDS := ["creep_died", "monster_died", "monster_spawn", "monster_aggro", "beast_slam_windup", "beast_slam", "npc_move", "npc_impact"]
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
	# A Voyager's melee swing (visuals/attack_fx.gd). Online, puppets draw it
	# from the server's event (play) and our own from the predicted swing.
	if kind == "attack" and not info.get("ranged", true) and unit != null and is_instance_valid(unit) \
			and unit.get("is_champion") == true and not unit.puppet and Game.presentation and Game.can_see(Game.viewer_team(), unit):
		AttackFx.swing(unit, info.get("target"))
	if kind in KINDS or kind in ["npc_move", "npc_impact"] or CampFx.wants(kind, unit):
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


## The effect for a Game.fx event as a plain dictionary: e (kind), unit, src
## (who it came from), tgt (passive target), x/z (where), st (recipe key), ak
## (ability kind), px/pz (aim point), dur, rng, dl (duration, range, delay).
## Units stay objects here; encode() turns them into net ids.
static func describe(kind: String, unit, pos: Vector3, info: Dictionary) -> Dictionary:
	var a = info.get("ability")
	var src = info.get("source", info.get("guard"))
	var ev := {"e": kind, "unit": unit, "src": src, "x": pos.x, "z": pos.z, "st": "", "ak": ""}
	if kind == "relic":
		# Relay gate relic cues (visuals/relic_fx.gd): relic id, cue, other unit, radius.
		var rr = info.get("relic")
		ev["rid"] = rr.id if rr is RelicData else str(info.get("rid", ""))
		ev["rk"] = str(info.get("cue", ""))
		ev["tgt"] = info.get("target")
		ev["r"] = float(info.get("r", 0.0))
		ev["d"] = float(info.get("d", 0.0))
	var caster = unit if kind == "cast" or kind == "passive" else src
	if kind == "passive" or kind.begins_with("recall_") or kind.begins_with("teleport_"):
		ev["st"] = "passive:" + FxCatalog.champion_id(unit)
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
			# Vigil's charge: how long it lasts, so puppets show it.
			if pe in ["spellblade"] and unit.get("data") != null and unit.data.passive != null:
				ev["dur"] = unit.data.passive.duration
		# Alternating passives (Chorus): which effect comes next, so puppets show it.
		if kind == "passive" and unit != null and unit.get("passive_alternate") != null \
				and unit.data != null and unit.data.passive != null and unit.data.passive.has_alternate():
			ev["ch"] = 1 if unit.passive_alternate else 0
	elif a == null and info.has("fx_key"):
		# Effects with no ability (Bloom's Pollinate heal) name their recipe.
		ev["st"] = str(info["fx_key"])
	elif a != null:
		ev["st"] = FxCatalog.key_for(caster, a, info)
		if kind == "ability_hit" and ev["st"] == "hush:E":
			ev["st"] = "hush:E_hit"
		if kind == "stunned" and ev["st"] == "":
			# Stuns on hit often name only the ability (AbilityRunner's
			# on-hit stun): find whose it is, so its own stun cue plays.
			ev["st"] = FxCatalog.key_for(owner_of(a), a, info)
		ev["ak"] = a.kind
		ev["dur"] = a.duration
		if kind == "ability_hit" and a.damage_type_id() == Unit.DMG_KINETIC and a.deals_damage():
			# Kinetic hits throw white spark streaks (AbilityFx.kinetic_streaks).
			# Additive: an older client ignores it.
			ev["kin"] = true
		ev["rng"] = a.cast_range
		if kind == "cast":
			# The caster's own reach and width, talents included (puppets of
			# other players don't know their talent picks): Wide Nozzle's
			# foam cone, Witching Hour's Midnight telegraph. Additive keys.
			if a.radius > 0.0:
				ev["ar"] = a.radius
			if a.width > 0.0:
				ev["aw"] = a.width
			# Other players only know the untalented ability on their puppet.
			match ev["st"]:
				"bloom:R", "lumen:R":
					ev["ally_radius"] = a.ally_radius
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
		elif kind == "knocked_up":
			ev["dur"] = a.stun_duration
		# A shield that also dashes the caster to its target (Keel's Brace).
		if kind == "cast" and (a.get("dash_to_ally") == true):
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
	if kind == "attack" and info.get("empowered", false):
		ev["emp"] = true
	if kind == "attack" and not info.get("ranged", true) and unit != null and is_instance_valid(unit) and unit.get("is_champion") == true:
		# A Voyager's melee swing and who it hit, for its swing arc online.
		# Additive: an older client ignores it.
		ev["ml"] = true
		ev["tgt"] = info.get("target")
	if kind == "creep_died":
		# Enough to draw the wreck even if the puppet is already gone.
		ev["mk"] = str(info.get("kind", "melee"))
		ev["tm"] = unit.team if unit != null and is_instance_valid(unit) else 0
		ev["r"] = float(info.get("radius", 0.45))
		ev["ry"] = unit.rotation.y if unit != null and is_instance_valid(unit) else 0.0
	if kind.begins_with("monster_"):
		ev["mid"] = str(info.get("model", ""))
		ev["ld"] = bool(info.get("lead", false))
		ev["r"] = float(info.get("radius", 0.6))
		ev["ry"] = unit.rotation.y if unit != null and is_instance_valid(unit) else 0.0
	if kind in ["beast_slam_windup", "beast_slam"]:
		if info.has("r"):
			ev["r"] = float(info["r"])
		if info.has("delay"):
			ev["dl"] = float(info["delay"])
		if info.has("duration"):
			ev["dur"] = float(info["duration"])
	if kind in ["npc_move", "npc_impact"]:
		# The Leviathan's slam (visuals/npc_move_fx.gd).
		ev["mv"] = str(info.get("mv", ""))
		if info.has("dur"):
			ev["dur"] = float(info["dur"])
	if (unit is Minion or unit is Monster) and kind in ["attack", "creep_died", "monster_died", "monster_spawn", "monster_aggro"]:
		# Minions fire often: send only what the client uses.
		ev.erase("src")
		ev.erase("st")
		ev.erase("ak")
	if kind == "crit":
		ev["ck"] = int(info.get("crit", Crits.ATTACK))
		ev["amt"] = roundf(float(info.get("amount", 0.0)))
	var p = info.get("point")
	if p is Vector3:
		ev["px"] = p.x
		ev["pz"] = p.z
	return ev


## Draws event `ev` (from describe() or decode()).
static func play(ev: Dictionary, pose_already_played := false) -> void:
	# Jungle monsters: attacks, hits, spawns and aggro (visuals/camp_fx.gd).
	CampFx.on_event(ev)
	match ev.get("e", ""):
		"relic":
			RelicFx.play(ev)
		"attack":
			# Online: a minion, monster or tower puppet strikes
			# when the server says it fired (offline its _release_attack did).
			var au = ev.get("unit")
			if (au is Minion or au is Monster or au is Tower) and au.puppet:
				au.play_strike()
			if ev.get("ml", false) and au != null and is_instance_valid(au) and au.puppet:
				AttackFx.swing(au, ev.get("tgt"))
		"creep_died":
			_creep_died(ev)
		"monster_died":
			_monster_died(ev)
		"npc_move":
			NpcMoveFx.move(ev)
		"npc_impact":
			NpcMoveFx.impact(ev)
		"beast_slam_windup":
			# Online: the Relay leviathan's slam ring (offline RelayBeast drew it).
			_beast_slam_ring(ev)
		"beast_slam":
			# Online: the slam lands (offline RelayBeast._land_slam drew it).
			if Game.presentation and Game.world != null:
				NpcFx.death(Game.world, Vector3(float(ev.get("x", 0.0)), 0.0, float(ev.get("z", 0.0))), "relay_beast", DarkRelay.NEBULA, 1.2)
		"cast":
			AbilityFx.cast(ev)
			if not pose_already_played:
				_puppet_cast_pose(ev)
		"buffed", "stasis", "amplified", "guarded", "healed", "shielded":
			AbilityFx.buff(ev)
		"ability_hit", "spell_hit":
			AbilityFx.impact(ev)
		"passive":
			var pu = ev.get("unit")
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
			# Vigil's Fixation: a puppet holds its charge until it's spent or runs out.
			if pu != null and is_instance_valid(pu) and pu.get("puppet") == true:
				if ev.get("pe", "") == "spellblade":
					pu.set_meta("spellblade_until", Game.match_time + float(ev.get("dur", 0.0)))
				elif ev.get("pe", "") == "spellblade_hit":
					pu.set_meta("spellblade_until", 0.0)
			AbilityFx.passive(ev)
		"recall_depart":
			RecallFx.depart(ev)
		"recall_done":
			RecallFx.arrive(ev)
		"teleport_start":
			RecallFx.teleport_start(ev)
		"teleport_cancel":
			RecallFx.teleport_cancel(ev)
		"crit":
			CritFx.pop(ev)
		"cooldown_reset":
			AbilityFx.reset(ev)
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
	NpcFx.death(world, pos, kind, tc, r)
	var model := NpcModels.lane_creep(kind, tc)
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
