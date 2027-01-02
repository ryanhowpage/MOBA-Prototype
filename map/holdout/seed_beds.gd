class_name SeedBeds
extends HoldoutTrick
## The Garden's own part: two Cores with the breach between them, a lift at
## each Core to the other one, and four seed beds, one beside each path. Every
## boss leaves a seed. The team plants it in the break window or at a bed (G):
## a tree that heals Voyagers near it, or thorns that slow and hurt enemies.
##
## Landings, lanes and beds share one order: left top, left bottom, right top,
## right bottom. Side 0 is the left Core's and side 1 the right one's.

const TREE := "tree"
const THORNS := "thorns"
const PLANTS := {"tree": "Healing Tree", "thorns": "Thorns"}
const SIDES: Array[String] = ["Left Core", "Right Core"]
const PATHS: Array[String] = ["Top", "Bottom"]

@export_group("Seed Beds")
## How far a plant reaches from the middle of its bed.
@export var reach := 7.5
## Share of their full health Voyagers near a tree get back per second.
@export var tree_heal := 0.015
@export var thorn_slow := 0.3
## Share of its full health an enemy in the thorns loses per second, and a boss.
@export var thorn_damage := 0.04
@export var thorn_damage_boss := 0.004
@export var pulse := 0.5
## How close to a bed G reaches, and how long before the wave a bot decides.
@export var plant_reach := 4.5
@export var bot_plants_at := 3.0
@export_group("Lifts")
@export var lift_seconds := 3.0
@export var lift_radius := 1.9
## Seconds without a hit before a lift takes anyone.
@export var calm := 2.0
## A bot takes the lift when it saves at least this many meters of walking.
@export var lift_saves := 12.0

## Seeds waiting to be planted, and what goes in next.
var seeds := 0
var choice := TREE
## Per bed: "", TREE or THORNS.
var planted: Array[String] = []
var beds: Array[Vector3] = []
var lifts: Array[Vector3] = []
var homes: Array[Vector3] = []
## The sides whose Core has fallen.
var lost: Array[bool] = [false, false]
var _pulse_left := 0.0
## Voyager -> true while it stands on a lift that already carried it.
var _rode := {}
## Bot -> true while it walks to a lift to take it.
var _bound := {}
## Voyager -> where it stands beside a Core's middle when it comes back.
var _beside := {}
var _look: GardenLook = null


func setup(layout: Dictionary, segs: PackedVector4Array, half: float) -> void:
	super(layout, segs, half)
	beds.assign(layout.beds.map(func(p): return HoldoutMap.v3(p)))
	lifts.assign(layout.lifts.map(func(p): return HoldoutMap.v3(p)))
	homes.assign(layout.homes.map(func(p): return HoldoutMap.v3(p)))
	planted.resize(beds.size())


func draw(parent: Node3D, root: Node3D, layout: Dictionary) -> void:
	GardenLook.draw(parent, root, layout)
	_look = GardenLook.new()
	_look.beds = self
	add_child(_look)


# ------------------------------------------------------------ the two Cores

## The other path to the same Core is `i` ^ 1, the same path to the other
## Core `i` ^ 2.
static func side_of(landing: int) -> int:
	return landing >> 1


func core_names() -> Array:
	return SIDES


## One Core a wave for one or two players, in turns. The boss comes with the
## first landing, and bosses take turns too. For larger teams the first side
## changes every four waves: the drones come on even ones, and would always have
## the same Core to themselves first.
func landings_used(w: int, at: Array) -> Array:
	var d: HoldoutDirector = Game.holdout
	var side := (w + 1) % 2
	if d.players > 2 and d.rules.boss(w) == "":
		side = (w / 4) % 2
	if lost[side]:
		side = 1 - side
	var first := at.filter(func(i): return side_of(i) == side)
	if lost[1 - side] or d.players <= 2:
		return first
	return first + at.filter(func(i): return side_of(i) != side)


func tick(delta: float) -> void:
	for side in 2:
		if not lost[side] and not _stands(side):
			_lose(side)
	for c in Game.voyagers:
		if is_instance_valid(c) and c.team == Game.TEAM_BLUE:
			_settle(c)
			if c.alive:
				_lift(c)
	_pulse_left -= delta
	if _pulse_left <= 0.0:
		_pulse_left += pulse
		_grow()
	var d: HoldoutDirector = Game.holdout
	if seeds > 0 and d.phase == "break" and d.break_left <= bot_plants_at:
		_plant_for_team()


func _stands(side: int) -> bool:
	var core = Game.map_info.cores[side]
	return is_instance_valid(core) and core.alive


## The side whose Core still stands, nearest to `p`.
func _side_near(p: Vector3) -> int:
	if lost[0] or lost[1]:
		return 1 if lost[0] else 0
	return 0 if Game.flat_dist(p, homes[0]) <= Game.flat_dist(p, homes[1]) else 1


## Home is the nearest Core that stands: you heal and shop there, recall to it
## and come back to life at it.
func _settle(c) -> void:
	if not _beside.has(c):
		_beside[c] = c.spawn_point - homes[0]
		c.decision_order.connect(_by_lift.bind(c))
	var side := _side_near(c.global_position)
	var off: Vector3 = _beside[c]
	c.spawn_point = homes[side] + (off if side == 0 else Vector3(-off.x, off.y, off.z))


## A Core fell and the other one stands: its enemies turn round, those still to
## land come out on the other side, and the match goes on there.
func _lose(side: int) -> void:
	lost[side] = true
	if not _stands(1 - side):
		return
	var info: Dictionary = Game.map_info
	var left = info.cores[1 - side]
	info[Game.TEAM_BLUE].core = left
	info[Game.TEAM_BLUE].fountain = homes[1 - side]
	# The ending shows the last of the fallen Cores.
	var gone = info.cores[side]
	if is_instance_valid(gone) and gone.get_index() > left.get_index():
		left.get_parent().move_child(gone, left.get_index())
	var d: HoldoutDirector = Game.holdout
	for i in d.landings().size():
		if side_of(i) == side:
			d.waiting(i ^ 2).append_array(d.waiting(i))
			d.waiting(i).clear()
	for f in d.foes:
		if is_instance_valid(f) and f.alive:
			var i := Game.lanes.find(f.get("lane"))
			if i >= 0 and side_of(i) == side:
				f.set("lane", Game.lanes[i ^ 2])
				if not is_instance_valid(f.attack_target) or f.attack_target.is_structure:
					f.attack_target = null
	called.emit("%s Lost: Hold The %s" % [SIDES[side], SIDES[1 - side]], DarkRelay.BAD)
	changed.emit()


# ----------------------------------------------------------------- the lifts

## Where the lift at `side` goes, or -1: never to a fallen Core.
func lift_goal(side: int) -> int:
	return -1 if lost[1 - side] else 1 - side


## The lift `p` stands on, or -1.
func lift_at(p: Vector3) -> int:
	for side in 2:
		if Game.flat_dist(p, lifts[side]) <= lift_radius:
			return side
	return -1


## Standing still on a lift starts it. Walking, fighting or a hit stops it (a
## channel, as Base Teleport), and it takes you again once you have stepped off.
func _lift(c) -> void:
	var at := lift_at(c.global_position)
	if at < 0:
		_rode.erase(c)
		return
	var to := lift_goal(at)
	if to < 0 or _rode.has(c) or c.is_channeling() or c.attack_target != null or Game.match_time - c.last_hit_taken_at < calm:
		return
	if c != Game.player and not _bound.has(c) or c == Game.player and c.move_target != null:
		return
	c.start_channel(lift_seconds, "Lift To The " + SIDES[to], _arrive.bind(c, to), "base", lifts[to])


func _arrive(c, to: int) -> void:
	if not is_instance_valid(c) or not c.alive or lost[to]:
		return
	_rode[c] = true
	_bound.erase(c)
	Game.emit_fx("recall_depart", c)
	c.teleport_to(Vector3(lifts[to].x, c.global_position.y, lifts[to].z))
	c._last_pos = c.global_position
	c.move_target = null
	Game.emit_fx("recall_done", c)


## Meters of walking the lift saves on the way from `p` to `q` (its own seconds
## count as walking).
func _saved(p: Vector3, q: Vector3) -> float:
	var from := 0 if p.x < 0.0 else 1
	if (q.x < 0.0) == (p.x < 0.0) or lift_goal(from) < 0:
		return 0.0
	return Game.flat_dist(p, q) - Game.flat_dist(p, lifts[from]) - Game.flat_dist(lifts[1 - from], q) - lift_seconds * 3.75


## A bot sent to the other side walks to the lift when that is quicker.
func _by_lift(kind: StringName, goal, c) -> void:
	_bound.erase(c)
	if kind == &"move" and c != Game.player and not _rode.has(c) and _saved(c.global_position, goal) >= lift_saves:
		_bound[c] = true
		c.move_target = lifts[0 if c.global_position.x < 0.0 else 1]


# ------------------------------------------------------------- the seed beds

func boss_fell(wave: int) -> void:
	if wave >= Game.holdout.wave_count():
		return
	seeds += 1
	changed.emit()


func wave_started(_wave: int) -> void:
	while seeds > 0:
		_plant_for_team()


func bed_name(i: int) -> String:
	return "%s, %s" % [SIDES[side_of(i)], PATHS[i % 2]]


## Why `kind` can't go into bed `i`, or "".
func why_not(i: int, kind: String) -> String:
	if seeds <= 0:
		return "Every boss leaves one seed to plant"
	if planted[i] == kind:
		return "%s already %s here" % [PLANTS[kind], "grows" if kind == TREE else "grow"]
	return ""


## Plants a seed: into an empty bed, or in place of the other plant.
func plant(i: int, kind: String) -> bool:
	if why_not(i, kind) != "":
		return false
	seeds -= 1
	planted[i] = kind
	if _look != null:
		_look.grow(i, kind)
	called.emit("%s Planted: %s" % [PLANTS[kind], bed_name(i)], DarkRelay.GOOD)
	changed.emit()
	return true


## Nobody chose: the first free bed of the Core that needs it most, a tree if
## that side has none yet.
func _plant_for_team() -> void:
	var cores: Array = Game.map_info.cores
	var side := 0 if not lost[0] and (lost[1] or cores[0].hp <= cores[1].hp) else 1
	for s in [side, 1 - side]:
		if lost[s]:
			continue
		var mine: Array = [planted[s * 2], planted[s * 2 + 1]]
		if mine.has(""):
			plant(s * 2 + mine.find(""), THORNS if mine.has(TREE) else TREE)
			return
	plant(side * 2, THORNS if planted[side * 2] == TREE else TREE)


## The bed within reach of `p`, or -1.
func bed_at(p: Vector3) -> int:
	for i in beds.size():
		if Game.flat_dist(p, beds[i]) <= plant_reach:
			return i
	return -1


func interact(champ):
	var i := bed_at(champ.global_position)
	if i < 0 or seeds <= 0:
		return null
	var why := why_not(i, choice)
	if why == "":
		plant(i, choice)
	return why


func _grow() -> void:
	for i in beds.size():
		match planted[i]:
			TREE:
				for c in Game.voyagers:
					if is_instance_valid(c) and c.alive and c.team == Game.TEAM_BLUE and Game.flat_dist(c.global_position, beds[i]) <= reach:
						c.heal(c.max_hp * tree_heal * pulse)
			THORNS:
				for u in Game.holdout.foes.duplicate():
					if not is_instance_valid(u) or not u.alive or Game.flat_dist(u.global_position, beds[i]) > reach + u.radius \
							or (u is HoldoutBeast and u.flies()):
						continue
					u.apply_slow(thorn_slow, pulse + 0.2)
					u.take_damage(u.max_hp * (thorn_damage_boss if u == Game.holdout.boss else thorn_damage) * pulse, null, Unit.DMG_TRUE)


# --------------------------------------------------------------- the screens

func side_row() -> Array:
	if seeds > 0:
		return ["Seed Beds", "%d To Plant" % seeds]
	return ["Seed Beds", "%d Of %d Planted" % [planted.size() - planted.count(""), planted.size()]]


func minimap_marks() -> Array:
	var out := []
	for i in beds.size():
		out.append([beds[i], GardenLook.THORN if planted[i] == THORNS else GardenLook.LEAF, planted[i] != ""])
	for side in 2:
		if lift_goal(side) >= 0:
			out.append([lifts[side], Game.team_color(Game.TEAM_BLUE), false])
	return out


## The plants to choose from, and a button per bed.
func break_panel(_w: int) -> Control:
	if seeds <= 0:
		return null
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", DarkRelay.inset_style())
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	box.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	col.add_child(head)
	var title := DarkRelay.title_label("Plant A Seed", 18)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	for kind: String in PLANTS:
		var b := _button(PLANTS[kind])
		b.toggle_mode = true
		b.custom_minimum_size.x = 150
		b.set_pressed_no_signal(kind == choice)
		b.pressed.connect(func() -> void:
			choice = kind
			changed.emit())
		head.add_child(b)
	var said := "Heals Voyagers near it by %s%% of their health per second." % _percent(tree_heal) if choice == TREE \
		else "Slow enemies near them by %s%% and deal %s%% of their health per second, %s%% to a boss." % [_percent(thorn_slow), _percent(thorn_damage), _percent(thorn_damage_boss)]
	var about := DarkRelay.label(said, 14, DarkRelay.TEXT_2)
	about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(about)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	col.add_child(row)
	for i in beds.size():
		var spot := VBoxContainer.new()
		spot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(spot)
		var b := _button(bed_name(i))
		b.name = "Bed%d" % i
		b.disabled = why_not(i, choice) != "" or lost[side_of(i)]
		b.pressed.connect(plant.bind(i, choice))
		spot.add_child(b)
		var now := DarkRelay.label("Core Lost" if lost[side_of(i)] else "Empty" if planted[i] == "" else PLANTS[planted[i]], 13, DarkRelay.TEXT_2)
		now.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		spot.add_child(now)
	return box


static func _button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size.y = DarkRelay.H_SM
	return b


static func _percent(share: float) -> String:
	return String.num(share * 100.0, 1).trim_suffix(".0")
