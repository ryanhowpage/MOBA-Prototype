class_name HoldoutLeviathan
extends RelayBeast
## Holdout's last boss: the Relay Leviathan, walking the road to the Core with
## the moves it has on Relay Prime (Void Slam, Wing Gust and, at half health,
## the Abyssal Dive).

## Who its moves look at, in meters.
const REACH := 13.0

var lane: Lane = null
var lane_off := 0.0
var is_boss := true
var foe := "relay_beast"
var _retarget := 0.0
var _stall := HoldoutMarch.Stall.new()
## What bots and kits read of an enemy Voyager: how it moves, and the price on
## its head (none).
var velocity := Vector3.ZERO
var bounty := 0
var _was_at := Vector3.INF
## Starlight Censer's mark (Inventory, Champion._censer_heal).
var censer_by = null
var censer_until := 0.0
var censer_healed: Array = []
## When a Voyager last hurt it, and whether a hit it deals now is one of its
## named moves (items that answer an enemy Voyager's abilities answer those).
var last_hit_at := -INF
var move_landing := false
var _debuffs := HoldoutDebuffs.new()
var item_burn_time: float:
	get:
		return _debuffs.burn_left
var item_burn_source:
	get:
		return _debuffs.burn_by
var timed_stats: Dictionary:
	get:
		return _debuffs.on


static func make() -> HoldoutLeviathan:
	var b := HoldoutLeviathan.new()
	b.configure_beast(Game.rules)
	var d: CampData = load("res://data/holdout/foes/relay_beast.tres")
	b.team = Game.TEAM_RED
	b.max_hp = d.max_hp
	b.hp = d.max_hp
	b.armor = d.armor
	b.energy_resist = d.energy_resist
	b.attack_damage = d.attack_damage
	b.attack_speed = d.attack_speed
	b.move_speed = d.move_speed
	b.sight_radius = HoldoutBeast.SIGHT
	b.xp_value = 0
	b.elite = true
	return b


## Its slam, gust and dive have damage of their own, apart from its attacks.
func scale_moves(mult: float) -> void:
	rules = rules.duplicate()
	rules.beast_slam_damage *= mult
	rules.beast_gust_damage *= mult
	rules.beast_dive_damage *= mult


func _build_visual() -> void:
	super()
	var model := Node3D.new()
	model.scale = Vector3.ONE * radius
	add_child(model)
	HoldoutMarch.ring(self, model)


## The Voyagers its moves can be aimed at: near it, and not on another turn of
## the road, where a dive would take it past the towers.
func _fighters() -> Array:
	var at := lane.progress(global_position)
	return Game.voyagers.filter(func(c): return is_instance_valid(c) and c.alive and c.targetable and c.team != team and not HoldoutMarch.hidden(c) \
		and Game.flat_dist(c.global_position, global_position) <= REACH and absf(lane.progress(c.global_position) - at) <= REACH * 1.5)


func _tick_status(delta: float) -> bool:
	if not super(delta):
		return false
	_debuffs.tick(self, delta)
	return alive


func _think(delta: float) -> void:
	velocity = (global_position - _was_at) / maxf(delta, 0.0001) if _was_at.is_finite() else Vector3.ZERO
	_was_at = global_position
	home = global_position
	# Finishes the move that is winding up, and does nothing else until then.
	var busy := _move != "" or _slam_windup_left >= 0.0
	super(delta)
	if busy:
		return
	_retarget -= delta
	if _retarget <= 0.0:
		_retarget = HoldoutBeast.RETARGET
		attack_target = HoldoutMarch.boss_target(self, lane, HoldoutDebuffs.notice(self, HoldoutBeast.NOTICE), _stall)
	if attack_target == null:
		move_target = HoldoutMarch.next_point(self, lane, lane_off)
	_slam_left -= delta
	_gust_left -= delta
	var who = HoldoutMarch.nearest(global_position, _fighters(), HoldoutDebuffs.notice(self, REACH))
	# Like a Voyager's abilities, its moves wait while it is silenced.
	if who == null or is_silenced():
		return
	var d := Game.flat_dist(global_position, who.global_position)
	if not _dived and not is_grounded() and hp <= max_hp * rules.beast_dive_at:
		_start_dive()
	elif _slam_left <= 0.0 and d <= rules.beast_slam_radius + 2.0:
		_start_slam(who.global_position)
	elif _gust_left <= 0.0 and d <= rules.beast_gust_range * 0.75:
		_start_gust(who.global_position)


func _land_slam() -> void:
	move_landing = true
	super()
	move_landing = false


func _finish_move() -> void:
	move_landing = true
	super()
	move_landing = false


func _on_attack_landed(t, dealt: float) -> void:
	super(t, dealt)
	HoldoutDebuffs.attack_landed(self, t)


func _on_damaged(amount: float, source) -> void:
	super(amount, source)
	if amount > 0.0 and is_instance_valid(source) and source.team != team:
		last_hit_at = Game.match_time


func coming_move() -> Dictionary:
	match _move:
		"gust":
			return {"name": "Wing Gust", "left": _move_left}
		"dive_sink":
			return {"name": "Abyssal Dive", "left": _move_left + rules.beast_dive_windup}
		"dive":
			return {"name": "Abyssal Dive", "left": _move_left}
	return {"name": "Void Slam", "left": _slam_windup_left} if _slam_windup_left >= 0.0 else {}


func take_aggro(_u) -> void:
	pass

# ----------------------- what items and abilities put on an enemy Voyager

func add_timed_stats(key: String, stats: Dictionary, seconds: float) -> void:
	_debuffs.add(self, key, stats, seconds)


func apply_item_burn(dps: float, seconds: float, by) -> void:
	if alive and seconds > 0.0:
		_debuffs.burn(dps, seconds, by)


## Nothing here heals, so there is nothing to cut.
func apply_wounds(_strength: float, _duration: float) -> void:
	pass


func add_heal_cut(_key: String, _pct: float, _duration: float, _owner = null, _heals := true, _shields := true) -> void:
	pass
