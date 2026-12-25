class_name TeamCells
extends RefCounted
## Power Cells and Signal Cells (Relay Prime and The Delta). Clearing a major
## jungle camp stores its cell for the team that cleared it, up to
## TeamRules.cell_store_max of each kind (the store is TeamPool.cells). Any
## teammate spends one with G where they stand:
##   Power Cell: rebuilds an empty ruin for free at its current flip tier,
##     overloads an allied tower, or pays team pool gold in the fountain.
##   Signal Cell: plants a beacon (entities/signal_beacon.gd).
## action_at() is shared by the simulation (core/team_systems.gd) and the HUD,
## online clients included, so the prompt always says what G will do.

const COL_POWER := Color(1.0, 0.72, 0.25)
const COL_SIGNAL := Color(0.35, 0.95, 0.85)
const KINDS := ["power", "signal"]


static func color(kind: String) -> Color:
	return COL_POWER if kind == "power" else COL_SIGNAL


static func display_name(kind: String) -> String:
	return "Power Cell" if kind == "power" else "Signal Cell"


## Cells of `kind` that `team` has stored.
static func stored(team: int, kind: String) -> int:
	return Game.pool.stored(team, kind) if Game.pool != null else 0


## What G does with a stored cell where `champ` stands: {"kind", "action",
## "target"}, or {} for nothing. Actions: "rebuild" (an empty ruin),
## "overload" (an allied tower), "cash" (the fountain) and "plant".
static func action_at(champ) -> Dictionary:
	if Game.pool == null or Game.rules == null:
		return {}
	var home: bool = champ.at_fountain()
	var ruin = ruin_near(champ, Game.rules.recapture_range)
	if stored(champ.team, "power") > 0:
		if home:
			return {"kind": "power", "action": "cash", "target": null}
		var free_ruin = ruin_near(champ, Game.rules.cell_use_range)
		if free_ruin != null:
			return {"kind": "power", "action": "rebuild", "target": free_ruin}
		var tower = tower_near(champ)
		if tower != null:
			return {"kind": "power", "action": "overload", "target": tower}
	# G at a ruin pays gold for it, so a beacon goes down a step away.
	if not home and ruin == null and stored(champ.team, "signal") > 0:
		return {"kind": "signal", "action": "plant", "target": null}
	return {}


## The HUD line for action_at(), "" for none.
static func prompt(action: Dictionary) -> String:
	if action.get("kind") == "power" and Game.team_systems != null:
		var marked = Game.team_systems.lesson_ruin
		if is_instance_valid(marked) and action.get("target") != marked:
			return ""
	match action.get("action", ""):
		"rebuild":
			return "Power Cell: rebuild this tower for free"
		"overload":
			return "Power Cell: overload this tower"
		"cash":
			return "Power Cell: cash in for %d team gold" % Game.rules.cell_cash_pool
		"plant":
			return "Signal Cell: plant a beacon here"
	return ""


## The closest ruin with no tower on it within `reach` of `champ`, or null.
static func ruin_near(champ, reach: float):
	var best = null
	var best_d: float = reach + champ.radius
	for r in champ.get_tree().get_nodes_in_group("tower_ruins"):
		if r.remote_standing or r.has_tower():
			continue
		var d := Game.flat_dist(champ.global_position, r.global_position)
		if d <= best_d:
			best_d = d
			best = r
	return best


## An allied tower next to `champ` that isn't overloaded already, or null.
static func tower_near(champ):
	for u in Game.units:
		if is_instance_valid(u) and u.alive and u is Tower and u.team == champ.team and u.overload_time <= 0.0 \
				and Game.flat_dist(u.global_position, champ.global_position) <= Game.rules.cell_use_range + u.radius + champ.radius:
			return u
	return null


## What a team reads when it clears a major camp.
static func stored_notice(kind: String, count: int, kept: bool) -> String:
	var most: int = Game.rules.cell_store_max
	if not kept:
		return "%s lost: your team already stores %d" % [display_name(kind), most]
	return "Your team stored a %s (%d / %d)" % [display_name(kind), count, most]


## What a player reads when their channel ends with no cell left to spend.
static func missed_notice(kind: String) -> String:
	return "A teammate used the last %s" % display_name(kind)


## What a team reads when `champ` spends a cell.
static func spent_notice(champ, action: String) -> String:
	var did: String = {"rebuild": "rebuilt a tower with a Power Cell", "overload": "overloaded a tower with a Power Cell",
		"cash": "cashed in a Power Cell for %d team gold" % Game.rules.cell_cash_pool, "plant": "planted a Signal Cell beacon"}[action]
	return "%s %s" % [champ.unit_name, did]
