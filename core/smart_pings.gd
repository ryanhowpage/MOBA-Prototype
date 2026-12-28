class_name SmartPings
extends RefCounted
## Smart pings: Alt + left-click a box on your HUD to tell your team about it
## in the feed, League-style. The words always come from the announcing
## Voyager's real state, worked out here:
##
##   ABILITY (index 0-3, Q/W/E/R)  "Riptide (Q) ready", "Riptide (Q) ready in 12s",
##                                 "Riptide (Q) ready, need 30 more mana"
##   SPELL (index 0-1, D/F)        "Jump Drive ready in 40s", "Transit unlocks at 3:00"
##   ITEM (index 0-5, 6 = ward)    "Charge Beacon ready in 20s", or "Has Charge Beacon" for an
##                                 item with no active
##   OBJECTIVE (row label)         "Relay Leviathan in 1:20", "Relay Leviathan is up"
##
## Offline the text is made and shown at once. Online the client sends only
## what was clicked (DedicatedServer.rpc_announce); the server makes the text
## from its own Champion, so nobody can announce a cooldown they don't have,
## and sends it to the whole team (the sender too). Announcements share the
## ping spam limit (Pings.take_token). They never change game state.

enum {ABILITY, SPELL, ITEM, OBJECTIVE}
## Feed color of an announcement line.
const COLOR := Color("8FE8FF")


static func valid_kind(kind: int) -> bool:
	return kind >= ABILITY and kind <= OBJECTIVE


## What `champ` announces for HUD box `kind`/`index` (`label`: the objective
## row's text), or "" when there is nothing to say (an unlearned ability, an
## empty slot, a timer the team doesn't know).
static func describe(champ, kind: int, index: int, label := "") -> String:
	if champ == null or not is_instance_valid(champ):
		return ""
	match kind:
		ABILITY:
			return _ability(champ, index)
		SPELL:
			return _spell(champ, index)
		ITEM:
			return _item(champ, index)
		OBJECTIVE:
			return _objective(champ, label)
	return ""


## Seconds as a short wait: "12s", or "1:20" past a minute.
static func wait_text(seconds: float) -> String:
	var t := maxi(1, ceili(seconds))
	return "%ds" % t if t < 60 else "%d:%02d" % [t / 60, t % 60]


static func _ability(champ, index: int) -> String:
	if index < 0 or index >= champ.ability_order.size():
		return ""
	var key: String = champ.ability_order[index]
	var a: AbilityData = champ.abilities.get(key)
	if a == null or (champ.ability_rank(key) <= 0 and a.kind != "brood_shift"):
		return ""
	var name := "%s (%s)" % [a.display_name, key]
	var left: float = champ.cooldowns.get(key, 0.0)
	if a.charges > 1:
		var ready: int = champ.charges_ready(key)
		if ready > 0:
			return "%s ready (%d %s)" % [name, ready, "charge" if ready == 1 else "charges"]
		return "%s ready in %s" % [name, wait_text(left)]
	if left > 0.0:
		return "%s ready in %s" % [name, wait_text(left)]
	var cost: float = champ.burst_mana_cost(key, a)
	if champ.mana < cost:
		return "%s ready, need %d more mana" % [name, ceili(cost - champ.mana)]
	return "%s ready" % name


static func _spell(champ, index: int) -> String:
	if index < 0 or index >= champ.spells.size():
		return ""
	var s: SpellData = champ.spells[index]
	if s == null:
		return ""
	var left: float = champ.spell_cooldown(index)
	if left > 0.0:
		return "%s ready in %s" % [s.display_name, wait_text(left)]
	if s.usable_from > Game.match_time:
		return "%s unlocks at %d:%02d" % [s.display_name, int(s.usable_from) / 60, int(s.usable_from) % 60]
	return "%s ready" % s.display_name


static func _item(champ, index: int) -> String:
	var inv: Inventory = champ.inventory
	if inv == null:
		return ""
	var it: ItemData = inv.get_slot(index)
	if it == null:
		return ""
	if it.active == null:
		return "Has %s" % it.display_name
	var left := inv.active_cooldown(it)
	if left > 0.0:
		return "%s ready in %s" % [it.display_name, wait_text(left)]
	return "%s ready" % it.display_name


## A camp is named for its side. Only the fallback color varies by client.
static func objective_request(champ, label: String) -> String:
	if not champ is NetChampion:
		return label
	for row in champ.objective_timers:
		if row.get("kind") == "camp" and ObjectiveTimers.label(row, champ.team) == label:
			return _classic_camp(row, champ.team, label)
	return label


static func _classic_camp(row: Dictionary, viewer: int, shown: String) -> String:
	var side := int(row.get("side", -1))
	if side == viewer or side < 0 or side >= Game.team_labels.size() or Game.team_labels[side] != "":
		return shown
	return str(Game.TEAM_NAMES[side]) + shown.trim_prefix(Game.side_name(side))


## Objective rows are matched by their shown text (ObjectiveTimers.label),
## among the timers `champ`'s team knows: the server's list on an online
## client (NetChampion.objective_timers, as the HUD panel reads it), else
## worked out here (offline, and on the server, which decides).
static func _objective(champ, label: String) -> String:
	if label == "":
		return ""
	var list: Array = champ.objective_timers if "objective_timers" in champ else ObjectiveTimers.known(champ.team)
	for e in list:
		var shown := ObjectiveTimers.label(e, champ.team)
		if shown != label and (e.get("kind") != "camp" or _classic_camp(e, champ.team, shown) != label):
			continue
		label = shown
		var left := float(e.get("at", 0.0)) - Game.match_time
		if left <= 0.0:
			return "%s is up" % label
		return "%s in %s" % [label, ObjectiveTimers.clock(left)]
	return ""


## The feed line for an announcement.
static func feed_text(sender: String, text: String) -> String:
	# Translate only a timer's leading side, never the sender or a custom team.
	if text.ends_with(" is up") or (text.contains(" in ") and not text.contains(" ready in ")):
		for name in Game.team_labels:
			if name != "" and text.begins_with(str(name) + " "):
				return "%s  %s" % [sender, text]
		for side in Game.team_labels.size():
			var classic := str(Game.TEAM_NAMES[side])
			if Game.team_labels[side] == "" and text.begins_with(classic + " "):
				text = Game.side_name(side) + text.substr(classic.length())
				break
	return "%s  %s" % [sender, text]
