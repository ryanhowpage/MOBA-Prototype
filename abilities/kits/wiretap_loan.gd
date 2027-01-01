class_name WiretapLoan
extends RefCounted
## What Wiretap borrows while Playback runs an ultimate whose rules are written
## for its owner in shared code (Flyby's kit object, Epoch's clocks, Oort's
## belt). start() puts it on Wiretap when the recording is played, on the server
## and on clients, tick() does what the owner's own tick would, and stop() takes
## it back once running() says it is over.
##
## Only the ultimate is borrowed. Champion.is_borrower() keeps the owner's
## passive and other abilities out, and Champion.rules() hands the ultimate the
## passive numbers it is built on, their damage and shields at Playback's share.

const IDS := ["airlock", "cadence", "coupler", "epoch", "flyby", "gemini", "geyser", "goobler", "hawser", "klaxon", "launchpad",
	"oort", "sable", "sapper", "sharkbite", "solstice", "stowaway", "strafe", "torque", "umbra", "vela", "zerus"]
## The numbers of a borrowed passive that Playback's share changes.
const SHARED := {"epoch": ["amount", "amount_per_level", "ap_ratio"], "sable": ["amount", "amount_per_level", "ap_ratio"],
	"umbra": ["cap", "cap_hp_ratio"]}
## Epoch strikes the clocks and Sable the marks their other abilities leave. A
## copy puts this many on every enemy in reach first.
const CLOCKS := 2
const MARKS := 2
## Zerus changes form every few seconds, so one change on tape is this much
## stronger and lasts this long.
const PHASE_SHIELD := 3.0
const PHASE_TIME := 4.0
## The Pickler goes for enemy Voyagers this close to Wiretap.
const PET_REACH := 9.0


## The owner's passive as `share` of Playback pays it.
static func passive_of(id: String, share: float) -> PassiveData:
	var p: PassiveData = load("res://data/%s.tres" % id).passive.duplicate()
	p.ap_ratio += p.ad_ratio
	p.ad_ratio = 0.0
	for field in SHARED.get(id, []):
		p.set(field, p.get(field) * share)
	return p


static func start(c: Champion, id: String, a: AbilityData, share: float) -> void:
	c.borrowing = id
	c.borrowed_passive = passive_of(id, share)
	match id:
		"coupler":
			c.coupler = CouplerKit.new()
		"epoch":
			c.clocks = ClockMarks.new()
		"flyby":
			c.flyby = FlybyKit.new()
		"gemini":
			c.gemini = GeminiKit.new()
		"geyser":
			c.geyser = GeyserKit.new()
		"hawser":
			c.hawser = HawserKit.new()
		"launchpad":
			c.launchpad = LaunchpadKit.new()
		"sapper":
			c.sapper = SapperKit.new()
		"sharkbite":
			c.borrowed_shark = SharkbiteKit.new()
		"oort":
			c.belt = OrbitBelt.attach(c, c.borrowed_passive, false)
			if c.puppet:
				# The event that grows it may have come before the loan did.
				c.belt.grow(a.belt_shards, a.belt_radius, a.duration, a.belt_attack_gap)
	if c.puppet:
		return
	match id:
		"cadence":
			c.broadcast_time = a.duration
			c.set_meta("broadcast_radius", a.ally_radius)
			c.kit.fast_forward(c.abilities.E)
		"epoch":
			for u in in_reach(c, a.radius):
				var once := AbilityData.new()
				once.clock_chimes = CLOCKS - 1
				c.clocks.mark(c, u, once)
				c.clocks.mark(c, u, once)
		"sable":
			for u in in_reach(c, a.radius):
				StackMarks.add(c, u, MARKS, c.borrowed_passive.count, c.borrowed_passive.duration)
		"goobler":
			_lend_pickler(c, share)
		"zerus":
			c.grant_shield(AbilityRunner.scaled_damage(c, a) * PHASE_SHIELD, PHASE_TIME, c)
			c.apply_haste(a.move_speed_pct, 0.0, PHASE_TIME, true)
			Game.emit_fx("cast", c, null, {"ability": a, "key": "R", "form": "shroud", "point": c.global_position})
			Game.emit_fx("passive", c, null, {"effect": "form_shroud"})


## Enemies Wiretap sees within `radius` that marks and clocks can sit on.
static func in_reach(c, radius: float) -> Array:
	return Game.visible_enemies_of(c.team).filter(func(u):
		return u.alive and u.targetable and u.is_proc_target() and Game.flat_dist(c.global_position, u.global_position) <= radius)


## A Pickler of Wiretap's own, for as long as it is grown.
static func _lend_pickler(c: Champion, share: float) -> void:
	var d: PetData = load("res://data/goobler.tres").pet.duplicate()
	d.ap_ratio += d.bonus_ad_ratio
	d.bonus_ad_ratio = 0.0
	for field in ["attack_damage", "ad_per_level", "ap_ratio"]:
		d.set(field, d.get(field) * share)
	c.pet = Pet.new()
	c.pet.setup(c, d)
	c.get_parent().add_child(c.pet)
	c.pet.global_position = Game.push_out_of_rocks(c.pet._heel_spot(), c.pet.radius)


static func tick(c: Champion, id: String, delta: float) -> void:
	match id:
		"torque":
			c.redline_time = maxf(0.0, c.redline_time - delta)
		"sharkbite":
			c.borrowed_shark.tick_ultimate(c, delta)
		"goobler":
			if is_instance_valid(c.pet) and c.pet._command_time <= 0.0:
				var foes := in_reach(c, PET_REACH).filter(func(u): return u.is_champion)
				foes.sort_custom(func(u, v): return Game.flat_dist(c.global_position, u.global_position) < Game.flat_dist(c.global_position, v.global_position))
				if not foes.is_empty():
					c.pet.command(foes[0], 1.0)


## Whether the ultimate still needs what was borrowed.
static func running(c: Champion, id: String) -> bool:
	match id:
		"airlock":
			return AirlockKit.doors.any(func(door): return door.caster == c and not door.is_queued_for_deletion())
		"coupler":
			return c.coupler.train != null or not c.coupler.links.is_empty()
		"epoch":
			return not c.clocks.midnights.is_empty() or not c.clocks.active.is_empty()
		"geyser":
			return not c.geyser.pending.is_empty()
		"sapper":
			return c.sapper.demo_active
		"goobler":
			return c.alive and is_instance_valid(c.pet) and c.pet.alive and (c.pet.grow_time > 0.0 or c.pet._grow_windup >= 0.0)
	# The rest end with Wiretap.
	if not c.alive:
		return false
	match id:
		"cadence":
			return c.broadcast_time > 0.0
		"flyby":
			return c.flyby.approach != null or c.flyby.loop_left > 0.0 or c.flyby.second_until > 0.0
		"gemini":
			return is_instance_valid(c.gemini.half) and c.gemini.half.alive
		"hawser":
			return c.hawser.windup > 0.0
		"klaxon":
			return c.alert_time > 0.0
		"launchpad":
			return is_instance_valid(c.launchpad.countdown) or Game.units.any(func(u): return u is Champion and not u.pad_flight.is_empty() and u.pad_flight.caster == c)
		"oort":
			return c.belt.is_big()
		"sharkbite":
			return c.borrowed_shark.trail_left > 0.0 or c.borrowed_shark.bite_left > 0.0
		"solstice":
			return c.dual_time > 0.0
		"stowaway":
			return c.dashing or c.stow_bursts_left > 0 and StowawayKit.mark_target(c) != null
		"strafe":
			return c.timed_stats.has("twin_overclock")
		"torque":
			return c.redline_time > 0.0
		"umbra":
			return c.eclipse_dome_until > Game.match_time or c.shield > 0.0 and c.eclipse_dome_until + c.borrowed_passive.fade_after > Game.match_time
		"vela":
			return VelaKit.solar_on(c)
	return false


static func stop(c: Champion, id: String) -> void:
	match id:
		"coupler":
			for link in c.coupler.links.duplicate():
				c.coupler.remove(c, link)
			c.coupler = null
		"epoch":
			c.clocks = null
		"flyby":
			c.flyby = null
		"gemini":
			if not c.puppet and is_instance_valid(c.gemini.half):
				c.gemini.half.end()
			c.gemini = null
		"geyser":
			c.geyser = null
		"goobler":
			if is_instance_valid(c.pet) and not c.puppet:
				c.pet.power_down()
				c.pet.queue_free()
				c.pet = null
		"hawser":
			c.hawser.cancel_windup()
			c.hawser = null
		"klaxon":
			if not c.puppet:
				KlaxonKit.cancel_alert(c)
		"launchpad":
			c.launchpad.cancel_countdown()
			c.launchpad = null
		"oort":
			c.belt.queue_free()
			c.belt = null
		"sapper":
			c.sapper = null
		"sharkbite":
			c.borrowed_shark = null
		"stowaway":
			c.stow_mark_target = null
			c.stow_bursts_left = 0
			c._recast_until.erase("R")
		"torque":
			c.redline_time = 0.0
		"umbra":
			c.eclipse_dome_until = 0.0
		"strafe", "vela":
			c.vela_solar_stacks = 0
			if c.timed_stats.erase("twin_overclock") or c.timed_stats.erase(VelaKit.SOLAR_KEY):
				c.recalculate_stats()
	c.borrowing = ""
	c.borrowed_passive = null
