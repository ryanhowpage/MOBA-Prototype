class_name Decoy
extends Unit
## A light-made copy of a Voyager (Mirage's Double and Shimmer). It wears the
## copied Voyager's model, health bar and name plate so enemies can't tell it
## apart at a glance and lives `life` seconds. On its own it does no damage.
## Shared so any later Voyager can make decoys:
##   Decoy.spawn(source, team, life, offset, mirror_moves)  makes one
##   Decoy.draw_attacks(source, decoy)  enemies attacking `source` switch to it
##   decoy.arm(maker, ability)  Mirage's decoys: taunts nearby enemy Voyagers,
##       attacks nearby enemies (Voyagers first) for a share of its source's
##       Kinetic, and hurts every enemy that hits it (Feedback). Its kills and
##       damage are credited to `maker`.
## With mirror_moves it walks exactly as its source walks (same step each
## frame, offset to the side). It can be hit and broken; breaking it gives no
## gold, XP or kill. Online clients build it as unit kind "decoy" (see
## DedicatedServer._describe and ClientWorld._make_unit).

## Every decoy in the match (the server looks for the ice on them).
const GROUP := &"decoys"

## The Voyager this copies.
var source = null
## The copied Voyager's data (its model, name and stats).
var data: ChampionData = null
var life := 3.0
var max_life := 3.0
## Walks as its source walks.
var mirror_moves := true
var model: ChampionModel = null
var _last_source_pos := Vector3.INF
var _model_last_pos := Vector3.INF
## Seconds it still moves with the weight of the Voyager it copies.
var _twin_left := 0.6
var mana_share := -1.0  # Negative means the copied Voyager has no mana bar.
var _level := 1
var _name := ""
var bond_badges := 0
## The Voyager whose ability made it (Mirage): credited with its kills.
var maker = null
## Feedback: energy damage dealt to each enemy that hits it, at most once
## per feedback_interval s per enemy.
var feedback := 0.0
var feedback_interval := 0.5
var _feedback_due := {}


## Makes a decoy of `src` (a Voyager) for `team`, `offset` meters from it.
static func spawn(src, t: int, seconds: float, offset := Vector3.ZERO, copies_moves := true) -> Decoy:
	if src == null or not is_instance_valid(src) or Game.world == null:
		return null
	var d := Decoy.new()
	d.setup(src, t, seconds, copies_moves)
	Game.world.add_child(d)
	var at: Vector3 = src.global_position + offset
	at = Game.clamp_to_map(Vector3(at.x, 0.0, at.z))
	d.global_position = at
	d.rotation.y = src.rotation.y
	d._last_source_pos = src.global_position
	return d


## Enemy units whose attack is on `src` switch it to `decoy`.
static func draw_attacks(src, decoy) -> void:
	if src == null or decoy == null or not is_instance_valid(decoy):
		return
	for e in Game.units:
		if not is_instance_valid(e) or not e.alive or e.team == decoy.team:
			continue
		if e.attack_target == src:
			e.attack_target = decoy
			if e.has_method("cancel_attack"):
				e.cancel_attack()


func setup(src, t: int, seconds: float, copies_moves := true) -> void:
	source = src
	add_to_group(GROUP)
	data = src.data
	# The copy wears the same skin, or it would give itself away.
	set_meta("skin", VoyagerSkins.worn(src))
	team = t
	life = seconds
	max_life = seconds
	mirror_moves = copies_moves
	max_hp = src.max_hp
	hp = src.hp
	radius = src.radius
	armor = src.armor
	energy_resist = src.energy_resist
	move_speed = src.move_speed
	attack_damage = 0.0
	sight_radius = 0.0
	gold_value = 0
	xp_value = 0
	unit_name = src.unit_name
	bar_width = src.bar_width
	voyager_bar = src.voyager_bar
	bar_height_offset = src.bar_height_offset
	bar_priority = src.bar_priority
	_level = src.level
	mana_share = src.mana_ratio() if src is Champion and src.uses_mana() else -1.0
	bond_badges = src.bond_badges if src is Champion else 0
	_name = src.overhead_name() if src.has_method("overhead_name") else src.unit_name


## Mirage's decoys (see the class comment). Call right after spawn().
func arm(by, a: AbilityData) -> void:
	if a == null or by == null or not is_instance_valid(by):
		return
	maker = by
	if a.feedback_damage > 0.0:
		feedback = a.feedback_damage + a.feedback_ap_ratio * float(by.get("ability_power") if by.get("ability_power") != null else 0.0)
		feedback_interval = maxf(a.feedback_interval, 0.1)
	if a.decoy_attack_share > 0.0 and source != null and is_instance_valid(source):
		attack_damage = source.attack_damage * a.decoy_attack_share
		attack_range = source.attack_range
		attack_speed = source.attack_speed
		windup_fraction = source.windup_fraction
		projectile_speed = source.projectile_speed
		attack_damage_type = source.attack_damage_type
		projectile_origin_height = source.projectile_origin_height
	if a.taunt_duration > 0.0 and a.taunt_radius > 0.0:
		for e in Game.enemies_of(team):
			if not is_instance_valid(e) or not e.alive or not e.counts_as_voyager() or not e.targetable:
				continue
			if Game.flat_dist(e.global_position, global_position) <= a.taunt_radius + e.radius:
				if e.can_parry_hit(by):
					e.take_damage_as(a, 0.0, by)
					continue
				e.apply_taunt(self, a.taunt_duration)
				if e.taunt_by == self:
					e.mark_cc(by, e.taunt_time, true)
				Game.emit_fx("ability_hit", e, null, {"ability": a, "source": by})


## Picks what to hit: an enemy in range, Voyagers first. Never chases: it
## keeps mirroring its source, so a target out of range is dropped.
func _think(_delta: float) -> void:
	if attack_damage <= 0.0:
		attack_target = null
		return
	if attack_target != null and is_instance_valid(attack_target) and attack_target.alive \
			and attack_target.targetable and in_attack_range(attack_target) and (attack_target.counts_as_voyager() or _no_voyager_in_range()):
		return
	attack_target = _pick_target()


func _pick_target():
	var best = null
	var best_d := INF
	var best_champ := false
	for e in Game.enemies_of(team):
		if not is_instance_valid(e) or not e.alive or not e.targetable or e.is_structure or e.is_ward:
			continue
		if not in_attack_range(e) or not Game.can_see(team, e):
			continue
		var d := Game.flat_dist(global_position, e.global_position)
		var champ: bool = e.counts_as_voyager()
		if (champ and not best_champ) or (champ == best_champ and d < best_d):
			best = e
			best_d = d
			best_champ = champ
	return best


func _no_voyager_in_range() -> bool:
	for e in Game.enemies_of(team):
		if is_instance_valid(e) and e.alive and e.counts_as_voyager() and e.targetable and in_attack_range(e) and Game.can_see(team, e):
			return false
	return true


## Feedback: whoever hits it takes energy damage back, from its maker.
func take_damage(amount: float, src, kind: int = DMG_KINETIC) -> float:
	var dealt := super.take_damage(amount, src, kind)
	if feedback > 0.0 and src != null and is_instance_valid(src) and src.team != team and src.alive \
			and not src.is_structure and maker != null and is_instance_valid(maker):
		var t = src.owner_champ if (src.is_pet and src.get("owner_champ") != null) else src
		if Game.match_time >= float(_feedback_due.get(t, -1.0)) and is_instance_valid(t) and t.alive:
			_feedback_due[t] = Game.match_time + feedback_interval
			# Feedback is the maker's own hit, not part of the attacker's
			# attack or ability: don't let it inherit their source or crit.
			var was_source = Unit.pending_source
			var was_crit := Unit.pending_crit
			Unit.pending_source = "reflect"
			Unit.pending_crit = Crits.NONE
			t.take_damage(feedback, maker, DMG_ENERGY)
			Unit.pending_source = was_source
			Unit.pending_crit = was_crit
			Game.emit_fx("passive", maker, null, {"target": t, "effect": "decoy_feedback"})
	return dealt


## Online client: built from a "decoy" spawn message.
func setup_puppet(t: int, d: ChampionData, hp_max: float, level := 1, label := "", share := -1.0) -> void:
	team = t
	data = d
	max_hp = hp_max
	hp = hp_max
	# Same size as a real Voyager (Champion.apply_data), so its team ring and
	# bar don't give the copy away online.
	radius = 0.6
	unit_name = d.display_name if d != null else "Voyager"
	bar_width = VOYAGER_BAR_WIDTH
	voyager_bar = true
	bar_height_offset = 2.7
	bar_priority = 10
	_level = level
	mana_share = share
	_name = label if label != "" else unit_name
	life = INF
	max_life = INF


func _simulate(delta: float) -> void:
	if not alive:
		return
	super._simulate(delta)
	life -= delta
	if life <= 0.0:
		vanish()
		return
	if mirror_moves and source != null and is_instance_valid(source) and source.alive:
		var step: Vector3 = source.global_position - _last_source_pos
		step.y = 0.0
		if _last_source_pos != Vector3.INF and step.length() < 3.0:
			var next: Vector3 = Game.slide_past_rocks(global_position, global_position + step, radius)
			global_position = Game.clamp_to_map(next)
		rotation.y = source.rotation.y
		_last_source_pos = source.global_position


## The Voyager in sight that this is a copy of, while both face the same way;
## null when there is none. Clients aren't told whose copy it is.
func _twin() -> Champion:
	for c in Game.voyagers:
		if is_instance_valid(c) and c.alive and c.team == team and c.data == data and c.is_visible_in_tree() \
				and c.model != null and c.model.weight != null and absf(angle_difference(c.rotation.y, rotation.y)) < 0.05:
			return c
	return null


func _process(delta: float) -> void:
	super._process(delta)
	if model != null and alive:
		var pos := global_position
		var speed := 0.0
		if _model_last_pos != Vector3.INF:
			speed = Vector2(pos.x - _model_last_pos.x, pos.z - _model_last_pos.z).length() / maxf(delta, 0.0001)
			if speed > 30.0:
				speed = 0.0
		_model_last_pos = pos
		if SkinKit.match_form(self):
			_show_as_copy()
		# A body UltImpact holds catches up after; the walk goes by real time.
		var paced := model.paced(delta)
		model.watch_hits(self, paced)
		_twin_left -= delta
		# It may stand for a moment first: online its first step comes late.
		var twin := _twin() if _twin_left > 0.45 or (_twin_left > 0.0 and speed > MoveWeight.GOING) else null
		if twin != null:
			if model.weight == null:
				model.weight = MoveWeight.new()
			model.weight.take_after(twin.model.weight, global_position, rotation.y)
			if model.loose != null:
				model.loose.take_after(twin.model.loose)
		else:
			model.watch_walk(self, delta, not knocked and not is_stunned())
		model.update_state(paced, speed, maxf(move_speed, 3.0), false, is_stunned())


## Breaking it: gone at once, with a shimmer, and no reward (no unit_died).
func die(_killer) -> void:
	vanish()


## Fades out and goes. Never counts as a kill.
func vanish() -> void:
	if not alive:
		return
	var seen := AbilityFx.enabled() and AbilityFx.viewer_sees(self)
	alive = false
	targetable = false
	attack_target = null
	move_target = null
	for e in Game.units:
		if is_instance_valid(e) and e.attack_target == self:
			e.attack_target = null
	if seen:
		var root := AbilityFx.spawn_root(global_position, 0.7)
		if root != null:
			FxKit.script_for(FxCatalog.recipe("mirage:W", "", self)).vanish(root)
			SkinKit.painting = null
	queue_free()


func _build_bar() -> void:
	super._build_bar()
	Champion.BOND_ICONS.sync_plates(self, {}, bond_badges)
	build_copy_plate(self, data, _name, _level, mana_share)


## Both types of copy keep the name, level and resource shown at spawn.
static func build_copy_plate(unit: Unit, copied: ChampionData, label: String, level: int, share: float) -> void:
	var plate := Champion.make_plate_label(unit, Vector3(0, unit.bar_height_offset + Champion.NAME_RISE, 0), 40)
	plate.text = "%s  Lv %d" % [label, level]
	unit.set_meta("plate", plate)
	unit.add_to_group(Champion.COPIES)
	# A Voyager that was just hurt still has the lost health on its bar: without
	# it the copy next to them would stand out.
	for c in Game.voyagers:
		if c.team == unit.team and c.data == copied and c._bar_drain != null and unit._bar_drain != null \
				and c.alive and Engine.get_process_frames() - c._drain_frame <= 2:
			unit._bar_drain.copy_from(c._bar_drain)
			unit._drain_frame = Engine.get_process_frames()
			break
	if share < 0.0:
		return
	var root := Node3D.new()
	root.position.y = Champion.MANA_DROP
	unit._bar_root.add_child(root)
	var color := SharkbiteKit.BAR_COLOR if copied != null and copied.resource_kind == "shark_bar" else DarkRelay.MANA
	var fill := Champion.build_mana_fill(root, unit.bar_width, unit.bar_priority, color)
	Champion.set_mana_fill(fill, unit.bar_width, clampf(share, 0.0, 1.0))


func _build_visual() -> void:
	if data != null:
		model = ChampionModel.create(data, team_color, VoyagerSkins.worn(self))
	if model != null:
		add_child(model)
		# Same lit team ring as the real Voyager, so the ring never gives a copy away.
		add_child(ArtDirection.team_ring(team, team_color, radius + 0.12))
		_show_as_copy()
		MergedBody.wear(model)
	else:
		super._build_visual()


## A faint shimmer only its own team can make out: allies see it is a copy,
## enemies see the Voyager.
func _show_as_copy() -> void:
	if Game.player != null and is_instance_valid(Game.player) and Game.player.team == team:
		_tint_ghostly(model)


static func _ghostly(mat: BaseMaterial3D) -> BaseMaterial3D:
	var m: BaseMaterial3D = mat.duplicate()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color.a = 0.45
	if m.next_pass is BaseMaterial3D:
		m.next_pass = _ghostly(m.next_pass)
	return m


## Makes every mesh under `n` see-through (how allies see their decoy).
func _tint_ghostly(n: Node) -> void:
	for c in n.get_children():
		if c is MeshInstance3D and c.layers != 0 and c.material_override is BaseMaterial3D:
			c.material_override = _ghostly(c.material_override)
		elif c is MeshInstance3D and c.layers != 0 and c.mesh != null:
			# A sculpted Voyager mesh (SculptedBody): one material per surface.
			for s in c.mesh.get_surface_count():
				var sm = c.get_surface_override_material(s)
				if sm is BaseMaterial3D:
					c.set_surface_override_material(s, _ghostly(sm))
		_tint_ghostly(c)
