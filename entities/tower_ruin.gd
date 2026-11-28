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
var _label: Label3D
var _rim_mat: StandardMaterial3D


func _ready() -> void:
	var stump_mat := DarkRelay.hull_mat(DarkRelay.HULL_EDGE)
	for i in 3:
		var shard := MeshInstance3D.new()
		var box := BoxMesh.new()
		var h := 0.6 + 0.35 * i
		box.size = Vector3(0.5, h, 0.5)
		shard.mesh = box
		var a := TAU * i / 3.0
		shard.position = Vector3(cos(a) * 0.55, h * 0.5, sin(a) * 0.55)
		shard.rotation = Vector3(0.15 * (i - 1), a, 0.2)
		shard.material_override = stump_mat
		add_child(shard)
	var pad := MeshInstance3D.new()
	var hex := CylinderMesh.new()
	hex.radial_segments = 6
	hex.top_radius = 1.5
	hex.bottom_radius = 1.3
	hex.height = 0.2
	pad.mesh = hex
	pad.position.y = 0.1
	var pad_mat := DarkRelay.hull_mat(DarkRelay.HULL)
	pad.material_override = pad_mat
	add_child(pad)
	var rim := MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 1.45
	ring.outer_radius = 1.6
	rim.mesh = ring
	rim.scale.y = 0.3
	rim.position.y = 0.22
	_rim_mat = DarkRelay.glow_mat(Color(0.6, 0.6, 0.7), 1.2)
	rim.material_override = _rim_mat
	add_child(rim)
	_label = Label3D.new()
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.font_size = 40
	_label.pixel_size = 0.01
	_label.outline_size = 8
	_label.position.y = 2.2
	add_child(_label)
	_refresh()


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
	if Game.flat_dist(champ.global_position, global_position) > rules.recapture_range + champ.radius:
		return "Too far from the ruin"
	if free:
		return ""
	if Game.pool == null or not Game.pool.can_afford(champ, next_cost()):
		return "Not enough gold (%d)" % next_cost()
	return ""


## Starts the recapture channel for `champ`. Returns true if it started.
## `cell`: a Power Cell the champion carries; the recapture is free and
## uses the cell up.
func start_recapture(champ, cell = null) -> bool:
	if why_cannot_recapture(champ, cell != null) != "":
		return false
	return champ.start_channel(rules.recapture_channel, "Recapturing", _finish_recapture.bind(champ, cell))


func _finish_recapture(champ, cell = null) -> void:
	if not is_instance_valid(champ) or has_tower():
		return
	var cost := next_cost()
	if cell != null:
		# Power Cell: free at this flip's tier; the flip count still goes up.
		if not is_instance_valid(cell) or cell.carrier != champ:
			return
		cell.consume()
		cost = 0
	elif not Game.pool.pay(champ, cost):
		return
	var t := Tower.new()
	t.configure(champ.team)
	t.make_recaptured(self, next_strength())
	get_parent().add_child(t)
	t.global_position = global_position
	tower = t
	holder = champ.team
	paid = cost
	flips += 1


## Called when the recaptured tower here is destroyed: pays the destroying
## team its share of the cost and leaves the ruin empty again.
func on_tower_destroyed(destroyer_team: int) -> void:
	var share := int(round(paid * rules.recaptured_kill_share))
	var takers := []
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion and u.team == destroyer_team:
			takers.append(u)
	for c in takers:
		Game.award_gold(c, float(share) / takers.size())
	tower = null
	holder = -1
	paid = 0


func _refresh() -> void:
	if _label == null:
		return
	var standing := has_tower()
	for c in get_children():
		if c != _label:
			c.visible = not standing
	_label.visible = not standing
	_label.text = "RUIN  %d g  [G]" % next_cost()
	_label.modulate = Color(0.85, 0.85, 0.9, 0.85)
