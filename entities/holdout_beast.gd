class_name HoldoutBeast
extends Monster
## An enemy in Holdout (co-op survival) that wears a jungle creature's or an
## objective's model and plays for red. What it does on its way to the Core:
##   scrap_scout    runs the road past everyone and goes for towers
##   raider         hunts the nearest Voyager; its pack gets faster as it falls
##   mite           attacks the nearest Voyager (let out by the Hull Crawler)
##   salvage_drone  flies straight at the Core, over the walls
##   sentinel, salvage_hauler, major   bosses: they walk the road and fight
##                  what stands in the way, each with its own move
## Numbers: data/holdout/foes/. The final boss is HoldoutLeviathan.

## The Hull Crawler lost another quarter of its health and lets out mites.
signal split(at: Vector3)

const MODEL_IDS := {"mite": "minor_a"}
## How far red's fog of war opens around it. It can only fight what it sees.
const SIGHT := 13.0
## How far it notices something to fight.
const NOTICE := 7.0
const RETARGET := 0.4

var foe := ""
var lane: Lane = null
var lane_off := 0.0
var is_boss := false
## Raiders: who it landed with.
var pack: HoldoutPack = null
var _retarget := 0.0
var _stall := HoldoutMarch.Stall.new()
var _rules := HoldoutRules.get_rules()
## The Hauler: who hurt it lately ([match time, who, damage]), when it crashes
## next and where the crash winding up will land (null: none).
var _hits: Array = []
var _next_crash := INF
var _crash_at = null
## The Crawler: quarters of its health already lost.
var _quarters := 0
var _aura_left := 0.0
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


static func make(id: String) -> HoldoutBeast:
	var b := HoldoutBeast.new()
	b.foe = id
	b.configure(load("res://data/holdout/foes/%s.tres" % id), false)
	b.team = Game.TEAM_RED
	b.unit_name = HoldoutRules.foe_name(id)
	b.is_boss = id in ["sentinel", "salvage_hauler", "major"]
	b.elite = b.is_boss or id == "raider"
	b.leash_radius = INF
	b.sight_radius = SIGHT
	match id:
		"salvage_drone":
			b.projectile_speed = 14.0
			b.projectile_origin_height = 1.6
			b.attack_damage_type = DMG_ENERGY
			b.bar_height_offset = 3.0
		"salvage_hauler":
			b.bar_height_offset = 4.0
	if b.is_boss:
		b.bar_width = 4.0
	return b


func prepare_model() -> void:
	match foe:
		"salvage_drone":
			_camp_model = NpcModels.salvage_drone()
			add_child(_camp_model)
		_:
			super()


func _build_visual() -> void:
	super()
	HoldoutMarch.ring(self, _camp_model)
	if foe == "salvage_drone":
		_camp_model.scale = Vector3.ONE
	elif foe == "sentinel":
		NpcCue.marker(self, _rules.overclock_radius, Color(team_color, 0.5), 0, 0.03, 0.05)


## Its effects and sounds go by the model it wears.
func model_id() -> String:
	return "salvage" if foe == "salvage_drone" else super()


func death_color() -> Color:
	return team_color


func flies() -> bool:
	return foe == "salvage_drone"


func _tick_status(delta: float) -> bool:
	if not super(delta):
		return false
	_debuffs.tick(self, delta)
	return alive


func _think(delta: float) -> void:
	velocity = (global_position - _was_at) / maxf(delta, 0.0001) if _was_at.is_finite() else Vector3.ZERO
	_was_at = global_position
	_retarget -= delta
	match foe:
		"scrap_scout":
			_run()
		"raider", "mite":
			if brain != null:
				brain.think(self, delta)
			_hunt()
		"salvage_drone":
			attack_target = HoldoutMarch.nearest_core(global_position)
			move_target = null
		_:
			_boss(delta)


func _run() -> void:
	home = global_position
	if _retarget <= 0.0:
		_retarget = RETARGET
		attack_target = HoldoutMarch.nearest_structure(global_position, NOTICE)
	if attack_target == null:
		move_target = HoldoutMarch.next_point(self, lane, lane_off)


func _hunt() -> void:
	if _retarget <= 0.0:
		_retarget = RETARGET
		attack_target = HoldoutMarch.nearest_voyager(global_position)
		if attack_target == null or not in_attack_range(attack_target):
			# In the way: a tower or gate it can already reach.
			var near = HoldoutMarch.nearest_structure(global_position, attack_range + radius)
			if near != null and (attack_target == null or near is CoreStructure):
				attack_target = near
	if attack_target == null:
		move_target = HoldoutMarch.next_point(self, lane, lane_off)


func _boss(delta: float) -> void:
	if _retarget <= 0.0:
		_retarget = RETARGET
		attack_target = HoldoutMarch.boss_target(self, lane, HoldoutDebuffs.notice(self, NOTICE), _stall)
	if attack_target == null:
		move_target = HoldoutMarch.next_point(self, lane, lane_off)
	match foe:
		"sentinel":
			_aura_left -= delta
			if _aura_left <= 0.0:
				_aura_left = 0.5
				for u in Game.units:
					if is_instance_valid(u) and u.alive and u != self and u.team == team and Game.flat_dist(u.global_position, global_position) <= _rules.overclock_radius:
						u.apply_haste(0.0, _rules.overclock_attack, 0.8)
		"salvage_hauler":
			_think_crash()


## The Hauler's crash: on whoever hurt it most in the last five seconds, with a
## warning ring first (SalvageHauler.slam).
func _think_crash() -> void:
	if _crash_at != null:
		attack_target = null
		move_target = null
		if Game.match_time >= _next_crash:
			var at: Vector3 = _crash_at
			_crash_at = null
			_next_crash = Game.match_time + _rules.hauler_every
			move_landing = true
			SalvageHauler.slam(self, at)
			move_landing = false
		return
	while not _hits.is_empty() and _hits[0][0] < Game.match_time - 5.0:
		_hits.pop_front()
	if Game.match_time < _next_crash - SalvageHauler.WINDUP or _hits.is_empty() or is_silenced():
		return
	var totals := {}
	var target = null
	for hit in _hits:
		var u = hit[1].get_ref()
		if u == null or not u.alive or not u.targetable:
			continue
		totals[u] = totals.get(u, 0.0) + hit[2]
		if target == null or totals[u] > totals[target]:
			target = u
	if target != null:
		_crash_at = Vector3(target.global_position.x, 0.0, target.global_position.z)
		_next_crash = Game.match_time + SalvageHauler.WINDUP
		cancel_attack()
		face_point(_crash_at)
		Game.emit_fx("npc_move", self, _crash_at, {"mv": "hauler_slam", "dur": SalvageHauler.WINDUP, "r": SalvageHauler.SLAM_RADIUS})


## A silenced Sentinel doesn't ready its Overclock Slam.
func _on_attack_landed(t, dealt: float) -> void:
	HoldoutDebuffs.attack_landed(self, t)
	if alive and not is_silenced():
		super(t, dealt)


func _tick_pulse(delta: float) -> void:
	move_landing = true
	super(delta)
	move_landing = false


func is_winding_up() -> bool:
	return _crash_at != null or super()


## The name of the move coming next and seconds until it lands, for the boss
## bar; empty when none is winding up.
func coming_move() -> Dictionary:
	if _crash_at != null:
		return {"name": "Crash", "left": maxf(0.0, _next_crash - Game.match_time)}
	if _pulse_left >= 0.0:
		return {"name": "Overclock Slam", "left": _pulse_left}
	return {}


## The warning ring on the floor, for bots to step out of (like RelayBeast's).
func telegraph() -> Dictionary:
	if _crash_at != null:
		return {"kind": "slam", "center": _crash_at, "radius": SalvageHauler.SLAM_RADIUS, "left": maxf(0.0, _next_crash - Game.match_time)}
	if _pulse_left >= 0.0:
		return {"kind": "slam", "center": _pulse_at, "radius": camp_data.pulse_radius, "left": _pulse_left}
	return {}


func _on_damaged(amount: float, source) -> void:
	if amount <= 0.0:
		return
	if foe == "major":
		var lost := floori((1.0 - hp / max_hp) * 4.0)
		while _quarters < mini(lost, 3):
			_quarters += 1
			split.emit(global_position)
	if source == null or not is_instance_valid(source) or source.team == team:
		return
	last_hit_at = Game.match_time
	if brain is ScrapScoutBrain:
		brain.damaged(self, amount, source)
	elif foe == "salvage_hauler" and source.is_champion:
		_hits.append([Game.match_time, weakref(source), amount])
		if _next_crash == INF:
			_next_crash = Game.match_time + _rules.hauler_every


## Nobody's camp: it never goes home.
func take_aggro(_u) -> void:
	pass


# ------------------------------------------------------------------ moving

func _move_toward(target: Vector3, delta: float) -> void:
	if not flies():
		super(target, delta)
		return
	var to := Vector3(target.x - global_position.x, 0.0, target.z - global_position.z)
	if to.length() > 0.001:
		global_position += to.limit_length(current_move_speed() * delta)
		face_point(target)


func _push_out_of_rocks() -> void:
	if not flies():
		super()


func _stop_at_doors() -> void:
	if not flies():
		super()


## They keep clear of each other and of the minions, so a pack doesn't stand in
## one spot.
func _collide_with_units(delta: float) -> void:
	var push := Vector2.ZERO
	for u in Game.units:
		if u is Monster and u != self and is_instance_valid(u) and u.alive and u.team == team:
			push += Minion._pair_push(self, u, 0.5)
	if not flies():
		push += Minion.crowd_push(self)
	Minion.apply_crowd_push(self, push, delta)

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

## Team minions stay out of its way (Minion.crowd_push).
func can_bump_enemy_wave(_wave_team: int) -> bool:
	return false
