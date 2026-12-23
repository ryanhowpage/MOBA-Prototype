class_name ReactorPage
extends RefCounted
## The Reactor: each player's pre-match point page (data/reactor_page.tres,
## ReactorPageRules). Not the Delta Reactor objective (ReactorRules,
## CaptureReactor). A page is a Dictionary, the same in saves, the draft and
## the network:
##   {"nodes": {node_id: points}, "module": module_id, "strain": strain_id}
## Champion.reactor_page holds the page in use (always valid: set it with
## ReactorPage.assign). Plain node and Strain stats join recalculate_stats
## (stat_bonuses); effects run through the hooks at the bottom, which fan
## out to core/reactor_page_nodes.gd and core/reactor_page_modules_*.gd.

const STATE_META := "reactor_state"
## Only these timed bonuses belong to the Reactor snapshot. Other kits and
## camp buffs own their own entries in Champion.timed_stats.
const TIMED_KEYS := ["reactor_hot_barrel", "reactor_shortcut", "clean_exit",
	"belt_feed", "bulkhead_seal", "go_signal", "signal_boost"]


static func rules() -> ReactorPageRules:
	return ReactorPageRules.get_rules()


static func empty_page() -> Dictionary:
	return {"nodes": {}, "module": "", "strain": ""}


## The Recommended page for a champion class (a copy). Every bot uses it.
static func recommended(champion_class: String) -> Dictionary:
	var r := rules()
	var p = r.recommended.get(champion_class, null)
	if not (p is Dictionary):
		for k in r.recommended:
			p = r.recommended[k]
			break
	return normalized(p if p is Dictionary else empty_page())


## A clean copy with the expected keys and types (ids as String, points as
## int, zero-point nodes dropped). Does not check the rules; see problem().
static func normalized(page) -> Dictionary:
	var out := empty_page()
	if not (page is Dictionary):
		return out
	var nodes = page.get("nodes", {})
	if nodes is Dictionary:
		for k in nodes:
			if not (k is String or k is StringName) or not (nodes[k] is int or nodes[k] is float):
				continue
			var n := int(nodes[k])
			if n > 0:
				out.nodes[String(k)] = n
	if page.get("module") is String or page.get("module") is StringName:
		out.module = String(page.module)
	if page.get("strain") is String or page.get("strain") is StringName:
		out.strain = String(page.strain)
	return out


## Points one tree holds on `page`.
static func tree_points(page: Dictionary, tree: String) -> int:
	var r := rules()
	var total := 0
	for id in page.get("nodes", {}):
		var o := r.find(id)
		if o != null and o.is_node() and o.tree == tree:
			total += int(page.nodes[id])
	return total


## Points one row of one tree holds on `page`.
static func row_points(page: Dictionary, tree: String, row: int) -> int:
	var total := 0
	for o in rules().row_nodes(tree, row):
		total += int(page.get("nodes", {}).get(o.id, 0))
	return total


## Points the page spends (nodes plus the Module).
static func spent(page: Dictionary) -> int:
	var total := 0
	for id in page.get("nodes", {}):
		total += int(page.nodes[id])
	if String(page.get("module", "")) != "":
		total += rules().module_cost
	return total


## Points the page may spend (more with a Strain).
static func budget(page: Dictionary) -> int:
	var r := rules()
	return r.base_points + (r.strain_points if String(page.get("strain", "")) != "" else 0)


## True if `tree` has room for a Module (holds module_gate points).
static func module_open(page: Dictionary) -> bool:
	for t in ReactorPageRules.TREES:
		if tree_points(page, t) >= rules().module_gate:
			return true
	return false


## Row `row` of `tree` can take points: every row above it is full.
static func row_open(page: Dictionary, tree: String, row: int) -> bool:
	var caps := rules().row_caps
	for i in row:
		if row_points(page, tree, i) < caps[i]:
			return false
	return true


## Why `page` breaks the rules ("" if it is legal). `data` (ChampionData,
## optional) also rules out mana-only Strains and Modules for Voyagers
## without mana.
static func problem(page, data = null) -> String:
	if not (page is Dictionary):
		return "Not a page."
	var raw = page.get("nodes", {})
	if not raw is Dictionary:
		return "Invalid nodes."
	for key in raw:
		if not (key is String or key is StringName) or not (raw[key] is int or raw[key] is float):
			return "Invalid node points."
	for key in ["module", "strain"]:
		if page.has(key) and not (page[key] is String or page[key] is StringName):
			return "Invalid selection."
	var p := normalized(page)
	var r := rules()
	for id in p.nodes:
		var o := r.find(id)
		if o == null or not o.is_node():
			return "Unknown node %s." % id
		if int(p.nodes[id]) > o.max_points:
			return "%s takes at most %d points." % [o.display_name, o.max_points]
	for t in ReactorPageRules.TREES:
		for row in r.row_caps.size():
			var pts := row_points(p, t, row)
			if pts > r.row_caps[row]:
				return "Too many points in one row."
			if r.row_caps[row] == 1:
				var picked := 0
				for o in r.row_nodes(t, row):
					if int(p.nodes.get(o.id, 0)) > 0:
						picked += 1
				if picked > 1:
					return "Pick one node per pick row."
			if pts > 0 and not row_open(p, t, row):
				return "Fill each row before the one under it."
	if p.module != "":
		var m := r.find(p.module)
		if m == null or not m.is_module():
			return "Unknown Module %s." % p.module
		if not module_open(p):
			return "A Module needs %d points in one tree." % r.module_gate
		if data != null and m.values.has("mana_per_charge") and not _uses_mana(data):
			return "%s needs a Voyager that uses mana." % m.display_name
	if p.strain != "":
		var s := r.find(p.strain)
		if s == null or not s.is_strain():
			return "Unknown Strain %s." % p.strain
		if data != null and s.values.has("mana_regen_cut") and not _uses_mana(data):
			return "%s needs a Voyager that uses mana." % s.display_name
	if spent(p) > budget(p):
		return "The page spends %d of %d points." % [spent(p), budget(p)]
	return ""


## `page` if legal for `data`, else that class's Recommended page.
static func legal_or_recommended(page, data) -> Dictionary:
	if page is Dictionary and not page.is_empty() and problem(page, data) == "":
		return normalized(page)
	return recommended(data.champion_class if data != null else "")


static func _uses_mana(data) -> bool:
	return data == null or String(data.get("resource_kind")) in ["", "mana"] and data.max_mana > 0.0


## Give `champ` its page (falls back to Recommended) and clear effect state.
static func assign(champ, page) -> void:
	champ.reactor_page = legal_or_recommended(page, champ.data)
	champ.set_meta(STATE_META, {})
	if champ.has_method("recalculate_stats"):
		champ.recalculate_stats()


## Whether the Reactor runs for `u`: a Voyager with a page.
static func active(u) -> bool:
	return u != null and is_instance_valid(u) and u.get("reactor_page") is Dictionary and not u.reactor_page.is_empty()


## Points `champ` holds in node `id` (1 for its Module or Strain, else 0).
static func points(champ, id: String) -> int:
	if not active(champ):
		return 0
	var p: Dictionary = champ.reactor_page
	if p.module == id or p.strain == id:
		return 1
	return int(p.nodes.get(id, 0))


static func has(champ, id: String) -> bool:
	return points(champ, id) > 0


## An effect number for `id` on `champ`: per point for tree nodes (times the
## points held), once for Modules and Strains. 0 if not held.
static func value(champ, id: String, key: String) -> float:
	var n := points(champ, id)
	if n <= 0:
		return 0.0
	var o := rules().find(id)
	if o == null:
		return 0.0
	var v := float(o.values.get(key, 0.0))
	return v * n if o.is_node() else v


## A number for `id` from the data, not multiplied by points.
static func raw(id: String, key: String) -> float:
	var o := rules().find(id)
	return float(o.values.get(key, 0.0)) if o != null else 0.0


## Effect bookkeeping for `champ` (stacks, cooldowns, marks), cleared by
## assign(). Only stat bonuses and the owner cooldown are replicated.
static func state(champ) -> Dictionary:
	if not champ.has_meta(STATE_META):
		champ.set_meta(STATE_META, {})
	return champ.get_meta(STATE_META)


## Practice resets timers without deleting permanent stats, marks or active effects.
static func reset_cooldowns(champ) -> void:
	var s := state(champ)
	for id in ["afterburner", "ablative_entry", "bulkhead_seal", "field_welder"]:
		s.erase(id)
	for row in s.get("overload", {}).values():
		row.ready = -INF


## Plain stats from the page's nodes and Strain, plus Module stacks that
## give stats (stored in state(champ)["stats"] by effect code). `lasting` is
## the Voyager's lasting bonus stats, which decide adaptive NRG or KIN.
static func stat_bonuses(champ, lasting: Dictionary) -> Dictionary:
	var out := {}
	if not active(champ):
		return out
	var r := rules()
	var p: Dictionary = champ.reactor_page
	var adaptive := 0.0
	var held: Dictionary = p.nodes.duplicate()
	if p.strain != "":
		held[p.strain] = 1
	for id in held:
		var o := r.find(id)
		if o == null:
			continue
		var n := float(held[id])
		for k in o.stats:
			if k == RelicData.ADAPTIVE:
				adaptive += float(o.stats[k]) * n
			else:
				out[k] = float(out.get(k, 0.0)) + float(o.stats[k]) * n
	var extra = state(champ).get("stats", {})
	if extra is Dictionary:
		for k in extra:
			if k == RelicData.ADAPTIVE:
				adaptive += float(extra[k])
			else:
				out[k] = float(out.get(k, 0.0)) + float(extra[k])
	if adaptive != 0.0:
		if champ.has_method("adaptive_is_energy") and not champ.adaptive_is_energy(lasting):
			out["attack_damage"] = float(out.get("attack_damage", 0.0)) + adaptive * RelicData.ADAPTIVE_KIN
		else:
			out["ability_power"] = float(out.get("ability_power", 0.0)) + adaptive
	return out


## The Module (ReactorPageOption) `champ` holds, or null.
static func module_of(champ) -> ReactorPageOption:
	if not active(champ) or champ.reactor_page.module == "":
		return null
	return rules().find(champ.reactor_page.module)


## Short line for tooltips and the loading screen: "Kite Jets · Weapons 10 · Hull 10".
static func summary(page: Dictionary) -> String:
	var r := rules()
	var parts := []
	var m := r.find(String(page.get("module", "")))
	parts.append(m.display_name if m != null else "No Module")
	for t in ReactorPageRules.TREES:
		var n := tree_points(page, t)
		if n > 0:
			parts.append("%s %d" % [t.capitalize(), n])
	var s := r.find(String(page.get("strain", "")))
	if s != null:
		parts.append("Strain: " + s.display_name)
	return " · ".join(parts)

# --- Hooks (called by the simulation; each fans out to the effect files) ---

## Optional smoke-test observer at the dispatch boundary. Never part of a page.
static var hook_observer: Callable


static func _dispatch(champ, hook: StringName) -> bool:
	if not active(champ) or (champ is Unit and champ.puppet):
		return false
	if hook_observer.is_valid():
		hook_observer.call(hook, champ)
	return true


## Your ability hit `target` for `dealt` (after resists).
static func on_ability_hit(caster, target, a: AbilityData, dealt: float) -> void:
	if not _dispatch(caster, &"on_ability_hit"):
		return
	ReactorPageNodes.on_ability_hit(caster, target, a, dealt)
	ReactorPageModulesA.on_ability_hit(caster, target, a, dealt)
	ReactorPageModulesB.on_ability_hit(caster, target, a, dealt)
	ReactorPageModulesC.on_ability_hit(caster, target, a, dealt)


## An attack of yours landed on `target` for `dealt`.
static func on_attack_landed(champ, target, dealt: float) -> void:
	if not _dispatch(champ, &"on_attack_landed"):
		return
	ReactorPageNodes.on_attack_landed(champ, target, dealt)
	ReactorPageModulesA.on_attack_landed(champ, target, dealt)
	ReactorPageModulesB.on_attack_landed(champ, target, dealt)
	ReactorPageModulesC.on_attack_landed(champ, target, dealt)


## You took `amount` damage (after resists) from `source`.
static func on_damaged(champ, amount: float, source) -> void:
	if not _dispatch(champ, &"on_damaged"):
		return
	ReactorPageNodes.on_damaged(champ, amount, source)
	ReactorPageModulesA.on_damaged(champ, amount, source)
	ReactorPageModulesB.on_damaged(champ, amount, source)
	ReactorPageModulesC.on_damaged(champ, amount, source)


## You killed (assist false) or helped kill (assist true) enemy Voyager `victim`.
static func on_takedown(champ, victim, assist: bool) -> void:
	if not _dispatch(champ, &"on_takedown"):
		return
	ReactorPageNodes.on_takedown(champ, victim, assist)
	ReactorPageModulesA.on_takedown(champ, victim, assist)
	ReactorPageModulesB.on_takedown(champ, victim, assist)
	ReactorPageModulesC.on_takedown(champ, victim, assist)


## Allied Voyager `ally` killed enemy Voyager `victim` (called for every other living ally of the killer).
static func on_ally_takedown(champ, ally, victim) -> void:
	if not _dispatch(champ, &"on_ally_takedown"):
		return
	ReactorPageNodes.on_ally_takedown(champ, ally, victim)
	ReactorPageModulesA.on_ally_takedown(champ, ally, victim)
	ReactorPageModulesB.on_ally_takedown(champ, ally, victim)
	ReactorPageModulesC.on_ally_takedown(champ, ally, victim)


## Your team killed an epic monster and you took part (relic-gate rules for credit).
static func on_epic_kill(champ, monster) -> void:
	if not _dispatch(champ, &"on_epic_kill"):
		return
	ReactorPageNodes.on_epic_kill(champ, monster)
	ReactorPageModulesA.on_epic_kill(champ, monster)
	ReactorPageModulesB.on_epic_kill(champ, monster)
	ReactorPageModulesC.on_epic_kill(champ, monster)


## One of your own abilities or spells moved you `distance` meters (dash, blink, jump; called once when the move ends).
static func on_self_moved(champ, distance: float, from_spell := false) -> void:
	if not _dispatch(champ, &"on_self_moved"):
		return
	ReactorPageNodes.on_self_moved(champ, distance)
	ReactorPageModulesA.on_self_moved(champ, distance)
	ReactorPageModulesB.on_self_moved(champ, distance, from_spell)
	ReactorPageModulesC.on_self_moved(champ, distance)


## You cast ability `a`.
static func on_ability_cast(champ, a: AbilityData) -> void:
	if not _dispatch(champ, &"on_ability_cast"):
		return
	ReactorPageNodes.on_ability_cast(champ, a)
	ReactorPageModulesA.on_ability_cast(champ, a)
	ReactorPageModulesB.on_ability_cast(champ, a)
	ReactorPageModulesC.on_ability_cast(champ, a)


## You used utility spell `spell` (SpellData).
static func on_spell_cast(champ, spell) -> void:
	if not _dispatch(champ, &"on_spell_cast"):
		return
	ReactorPageNodes.on_spell_cast(champ, spell)
	ReactorPageModulesA.on_spell_cast(champ, spell)
	ReactorPageModulesB.on_spell_cast(champ, spell)
	ReactorPageModulesC.on_spell_cast(champ, spell)


## You spent `amount` mana.
static func on_mana_spent(champ, amount: float) -> void:
	if not _dispatch(champ, &"on_mana_spent"):
		return
	ReactorPageNodes.on_mana_spent(champ, amount)
	ReactorPageModulesA.on_mana_spent(champ, amount)
	ReactorPageModulesB.on_mana_spent(champ, amount)
	ReactorPageModulesC.on_mana_spent(champ, amount)


## Your recall finished.
static func on_recall_done(champ) -> void:
	if not _dispatch(champ, &"on_recall_done"):
		return
	ReactorPageNodes.on_recall_done(champ)
	ReactorPageModulesA.on_recall_done(champ)
	ReactorPageModulesB.on_recall_done(champ)
	ReactorPageModulesC.on_recall_done(champ)


## You took the last hit on a jungle camp or Salvage drone.
static func on_camp_cleared(champ, camp) -> void:
	if not _dispatch(champ, &"on_camp_cleared"):
		return
	ReactorPageNodes.on_camp_cleared(champ, camp)
	ReactorPageModulesA.on_camp_cleared(champ, camp)
	ReactorPageModulesB.on_camp_cleared(champ, camp)
	ReactorPageModulesC.on_camp_cleared(champ, camp)


## You respawned.
static func on_respawn(champ) -> void:
	if not _dispatch(champ, &"on_respawn"):
		return
	ReactorPageNodes.on_respawn(champ)
	ReactorPageModulesA.on_respawn(champ)
	ReactorPageModulesB.on_respawn(champ)
	ReactorPageModulesC.on_respawn(champ)


## Server sim, every 0.25 s for each living Voyager with a page.
static func tick(champ, delta: float) -> void:
	if not _dispatch(champ, &"tick"):
		return
	ReactorPageNodes.tick(champ, delta)
	ReactorPageModulesA.tick(champ, delta)
	ReactorPageModulesB.tick(champ, delta)
	ReactorPageModulesC.tick(champ, delta)


## Multiplier on damage `src` deals to `target` (before resists).
static func damage_dealt_mult(src, target, amount: float, kind: int, from_ability: bool, basic_attack := false) -> float:
	if not _dispatch(src, &"damage_dealt_mult"):
		return 1.0
	return ReactorPageNodes.damage_dealt_mult(src, target, amount, kind, from_ability) * ReactorPageModulesA.damage_dealt_mult(src, target, amount, kind, from_ability) * ReactorPageModulesB.damage_dealt_mult(src, target, amount, kind, basic_attack) * ReactorPageModulesC.damage_dealt_mult(src, target, amount, kind, from_ability)


## Multiplier on damage `champ` takes from `source` (before resists).
static func damage_taken_mult(champ, source, amount: float, kind: int) -> float:
	if not _dispatch(champ, &"damage_taken_mult"):
		return 1.0
	# Bodyguard splits the amount left after the protected unit's Reactor reductions.
	var reduced := ReactorPageNodes.damage_taken_mult(champ, source, amount, kind) * ReactorPageModulesA.damage_taken_mult(champ, source, amount, kind) * ReactorPageModulesB.damage_taken_mult(champ, source, amount, kind)
	return reduced * ReactorPageModulesC.damage_taken_mult(champ, source, amount * reduced, kind)


## Multiplier on heals and shields `champ` receives.
static func heal_received_mult(champ, source) -> float:
	if not _dispatch(champ, &"heal_received_mult"):
		return 1.0
	return ReactorPageNodes.heal_received_mult(champ, source) * ReactorPageModulesA.heal_received_mult(champ, source) * ReactorPageModulesB.heal_received_mult(champ, source) * ReactorPageModulesC.heal_received_mult(champ, source)


## Multiplier on gold from `source_kind` ("camp", "drone", "minion", "champion", ...).
static func gold_mult(champ, source_kind: String) -> float:
	if not _dispatch(champ, &"gold_mult"):
		return 1.0
	return ReactorPageNodes.gold_mult(champ, source_kind) * ReactorPageModulesA.gold_mult(champ, source_kind) * ReactorPageModulesB.gold_mult(champ, source_kind) * ReactorPageModulesC.gold_mult(champ, source_kind)


## Flat gold added to a reward (e.g. "assist").
static func bonus_gold(champ, source_kind: String, victim) -> float:
	if not _dispatch(champ, &"bonus_gold"):
		return 0.0
	return ReactorPageNodes.bonus_gold(champ, source_kind, victim) + ReactorPageModulesA.bonus_gold(champ, source_kind, victim) + ReactorPageModulesB.bonus_gold(champ, source_kind, victim) + ReactorPageModulesC.bonus_gold(champ, source_kind, victim)


## Multiplier on utility spell cooldowns.
static func spell_cooldown_mult(champ) -> float:
	if not _dispatch(champ, &"spell_cooldown_mult"):
		return 1.0
	return ReactorPageNodes.spell_cooldown_mult(champ) * ReactorPageModulesA.spell_cooldown_mult(champ) * ReactorPageModulesB.spell_cooldown_mult(champ) * ReactorPageModulesC.spell_cooldown_mult(champ)


## Seconds added to the recall channel (negative = faster).
static func recall_time_delta(champ) -> float:
	if not _dispatch(champ, &"recall_time_delta"):
		return 0.0
	return ReactorPageNodes.recall_time_delta(champ) + ReactorPageModulesA.recall_time_delta(champ) + ReactorPageModulesB.recall_time_delta(champ) + ReactorPageModulesC.recall_time_delta(champ)


## Multiplier on the respawn timer.
static func respawn_mult(champ) -> float:
	if not _dispatch(champ, &"respawn_mult"):
		return 1.0
	return ReactorPageNodes.respawn_mult(champ) * ReactorPageModulesA.respawn_mult(champ) * ReactorPageModulesB.respawn_mult(champ) * ReactorPageModulesC.respawn_mult(champ)


## Seconds added to wards this Voyager places.
static func ward_life_bonus(champ) -> float:
	if not _dispatch(champ, &"ward_life_bonus"):
		return 0.0
	return ReactorPageNodes.ward_life_bonus(champ) + ReactorPageModulesA.ward_life_bonus(champ) + ReactorPageModulesB.ward_life_bonus(champ) + ReactorPageModulesC.ward_life_bonus(champ)


## Multiplier on knock-up and knockback distance on this Voyager.
static func displacement_mult(champ) -> float:
	if not _dispatch(champ, &"displacement_mult"):
		return 1.0
	return ReactorPageNodes.displacement_mult(champ) * ReactorPageModulesA.displacement_mult(champ) * ReactorPageModulesB.displacement_mult(champ) * ReactorPageModulesC.displacement_mult(champ)


## Flat move speed added right now (conditional speed: off-lane, chasing, fading boosts).
static func move_speed_bonus(champ) -> float:
	if not _dispatch(champ, &"move_speed_bonus"):
		return 0.0
	return ReactorPageNodes.move_speed_bonus(champ) + ReactorPageModulesA.move_speed_bonus(champ) + ReactorPageModulesB.move_speed_bonus(champ) + ReactorPageModulesC.move_speed_bonus(champ)


## Only for teleports chosen by the caster. Forced swaps, recalls and
## respawns use Unit.teleport_to directly.
static func move_self(caster, destination: Vector3, from_spell := false) -> void:
	var start: Vector3 = caster.global_position
	caster.teleport_to(destination)
	if not caster.puppet:
		on_self_moved(caster, Game.flat_dist(start, caster.global_position), from_spell)
