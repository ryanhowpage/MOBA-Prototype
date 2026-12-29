class_name TowerRuin
extends Node3D
## What a destroyed tower leaves behind on the 5v5 map. Either team can bring
## it back online: stand next to it, press G, and channel (damage cancels it).
## The cost comes out of the team pool first, then the player's own gold.
## Each ruin counts its own flips, whoever makes them, and every flip costs
## more and comes back stronger (data/team_rules.tres). Destroying a
## recaptured tower pays the destroyers a third of what it cost. Recaptured
## ruins are also base-teleport destinations for the team holding them.

var rules: TeamRules
## How many times this ruin has been brought back online (by either team).
var flips := 0
## The team whose recaptured tower stands here, or -1.
var holder := -1
## The live recaptured tower, if any.
var tower: Tower = null
## What the current tower cost (for its kill gold).
var paid := 0
## The team whose tower first stood here.
var origin_team := -1
## Index in that team's map_info "core_towers" if this was a core tower, or -1.
## When the team that lost a core tower recaptures it, the new tower guards
## the core again (it takes the old tower's place in the core's
## prerequisites). An enemy's tower here never does.
var core_tower_index := -1
## The tier of the tower that stood here (TowerRules.OUTER, INNER or CORE);
## a tower recaptured here starts from that tier's numbers.
var origin_tier := 0
## Original lane, or null for a core tower.
var lane: Lane
var _label: Label3D
var _ruin_model: Node3D
var _base_model: Node3D
var _base_team := -1
var remote_standing := false
var _was_standing := false
## StructureDebris.fallen when the rubble here was last seen settled.
var _settled_at := -1


func _ready() -> void:
	add_to_group("tower_ruins")
	if not Game.presentation:
		set_process(false)
		return
	# Broken stump while empty; a rebuilt base under a recaptured tower
	# (models in visuals/npc_models.gd).
	_ruin_model = NpcModels.tower_ruin("destroyed")
	add_child(_ruin_model)
	_label = Label3D.new()
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.font_size = 40
	_label.pixel_size = 0.01
	_label.outline_size = 8
	_label.position.y = 2.2
	_label.modulate = Color(0.85, 0.85, 0.9, 0.85)
	add_child(_label)
	_refresh()
	# The stump waits for the falling tower's dust (StructureDebris); the
	# next _refresh shows it, once the ruin has been moved to its place.
	_ruin_model.visible = false
	_settled_at = -1


func _process(_delta: float) -> void:
	_refresh()


## Gold the next flip costs.
func next_cost() -> int:
	var costs := rules.flip_costs
	if flips < costs.size():
		return costs[flips]
	var c := float(costs[costs.size() - 1])
	for i in flips - costs.size() + 1:
		c *= rules.flip_cost_growth
	return int(round(c))


func cost_for(champ) -> int:
	var cost := next_cost()
	if is_instance_valid(champ) and TrussKit.owns(champ):
		return roundi(cost * champ.passive_value("ruin_cost_mult"))
	return cost


## Strength (share of a fresh tower) the next flip comes back at. No cap.
func next_strength() -> float:
	var st := rules.flip_strengths
	if flips < st.size():
		return st[flips]
	return st[st.size() - 1] + rules.flip_strength_step * (flips - st.size() + 1)


func has_tower() -> bool:
	return tower != null and is_instance_valid(tower) and tower.alive


## Why `champ` can't start a recapture here, or "" if they can. `free` is a
## Power Cell recapture (no gold).
func why_cannot_recapture(champ, free := false) -> String:
	if has_tower():
		return "A tower already stands here"
	var reach := rules.cell_use_range if free else rules.recapture_range
	if Game.flat_dist(champ.global_position, global_position) > reach + champ.radius:
		return "Too far from the ruin"
	if free:
		return ""
	var cost := cost_for(champ)
	if Game.pool == null or not Game.pool.can_afford(champ, cost):
		return "Not enough gold (%d)" % cost
	return ""


## Starts the recapture channel for `champ`. Returns true if it started.
## `free`: a stored Power Cell pays, spent when the channel ends (`own_only`:
## only one `champ` earned, TeamPool.spend_cell).
func start_recapture(champ, free := false, own_only := false) -> bool:
	if why_cannot_recapture(champ, free) != "":
		return false
	var duration := rules.recapture_channel
	if not free and TrussKit.owns(champ):
		duration *= champ.passive_value("ruin_channel_mult")
	return champ.start_channel(duration, "Recapturing", _finish_recapture.bind(champ, free, own_only))


func _finish_recapture(champ, free := false, own_only := false) -> void:
	if not is_instance_valid(champ) or not champ.alive or why_cannot_recapture(champ, free) != "":
		return
	var cost := cost_for(champ)
	if free:
		# Power Cell: free at this flip's tier; the flip count still goes up.
		# A teammate may have spent the last one meanwhile.
		if not Game.pool.spend_cell(champ, "power", own_only):
			if Game.team_systems != null:
				Game.team_systems.cell_missed.emit(champ, "power")
			return
		cost = 0
	elif not Game.pool.pay(champ, cost):
		return
	place_recaptured(champ, cost)
	if free and Game.team_systems != null:
		Game.team_systems.cell_spent.emit(champ, "rebuild")


## The Delta lesson can also complete this placement when the step is skipped.
func place_recaptured(champ, cost: int) -> void:
	var t := Tower.new()
	t.configure(champ.team, origin_tier)
	var strength := next_strength()
	t.make_recaptured(self, strength)
	t.position = position
	get_parent().add_child(t)
	# The empty pad was walkable. Units that already took their turn this
	# frame must be clear as soon as the new tower becomes solid.
	for unit in Game.units:
		if not is_instance_valid(unit) or not unit.alive or unit.is_structure or unit.move_speed <= 0.0 or unit.puppet:
			continue
		if unit.knocked or (unit is Champion and (unit.dashing or unit.jump_time > 0.0)):
			continue
		if Game.flat_dist(unit.global_position, t.global_position) < unit.radius + Tower.WALK_RADIUS:
			unit._push_out_of_rocks()
	tower = t
	holder = champ.team
	_guard_core(t)
	paid = cost
	flips += 1
	Game.story.on_rebuilt(Game.match_time, champ.team, cost, strength, next_cost())
	Game.emit_fx("ruin_recapture", champ, global_position, {"team": champ.team})


## A core tower its own team recaptured shields the core again.
func _guard_core(t: Tower) -> void:
	if core_tower_index < 0 or t.team != origin_team:
		return
	var info = Game.map_info.get(origin_team)
	if not (info is Dictionary and info.has("core_towers")):
		return
	var cts: Array = info["core_towers"]
	if core_tower_index < cts.size():
		# The core's prerequisite is this same array, so the core is gated again.
		cts[core_tower_index] = t
	var core = info.get("core")
	if core != null and is_instance_valid(core) and core.alive and core.prerequisite is Array and core.prerequisite != cts \
			and core_tower_index < core.prerequisite.size():
		core.prerequisite[core_tower_index] = t


## Called when the recaptured tower here is destroyed: pays the destroying
## team its share of the cost and leaves the ruin empty again.
func on_tower_destroyed(destroyer_team: int) -> void:
	var share := int(round(paid * rules.recaptured_kill_share))
	var takers := []
	for u in Game.voyagers:
		if is_instance_valid(u) and u.team == destroyer_team:
			takers.append(u)
	for c in takers:
		Game.award_gold(c, float(share) / takers.size(), true, "ruin")
	tower = null
	holder = -1
	paid = 0


func _refresh() -> void:
	var standing := remote_standing or has_tower()
	_ruin_model.visible = not standing and not _crumbling()
	if standing != _was_standing:
		# A recaptured tower hides the old tower's rubble; losing it again
		# brings the rubble back (or new rubble replaces it).
		_was_standing = standing
		StructureDebris.show_near(get_tree(), global_position, not standing)
	if standing and _base_team != holder:
		if _base_model != null:
			_base_model.queue_free()
		_base_model = NpcModels.tower_ruin("recaptured", Game.team_color(holder))
		add_child(_base_model)
		_base_team = holder
	if _base_model != null:
		_base_model.visible = standing
	_label.visible = not standing
	if standing:
		return
	var free := is_instance_valid(Game.player) and TeamCells.stored(Game.player.team, "power") > 0
	var price := "Power Cell" if free else "%d g" % cost_for(Game.player)
	var text := "RUIN  %s  [%s]" % [price, Keybinds.labels("interact")]
	if _label.text != text:
		_label.text = text


## True while the tower that fell here is still crumbling. Settled rubble stays
## settled, so it looks again only once another structure falls.
func _crumbling() -> bool:
	if _settled_at == StructureDebris.fallen:
		return false
	if StructureDebris.busy_near(get_tree(), global_position):
		return true
	_settled_at = StructureDebris.fallen
	return false
