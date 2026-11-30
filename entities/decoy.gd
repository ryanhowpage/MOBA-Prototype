class_name Decoy
extends Unit
## A light-made copy of a Voyager (Mirage's Double and Shimmer). It wears the
## copied Voyager's model, health bar and name plate so enemies can't tell it
## apart at a glance, lives `life` seconds, and does no damage. Shared so any
## later Voyager can make decoys:
##   Decoy.spawn(source, team, life, offset, mirror_moves)  makes one
##   Decoy.draw_attacks(source, decoy)  enemies attacking `source` switch to it
## With mirror_moves it walks exactly as its source walks (same step each
## frame, offset to the side). It can be hit and broken; breaking it gives no
## gold, XP or kill. Online clients build it as unit kind "decoy" (see
## DedicatedServer._describe and ClientWorld._make_unit).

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
var _label: Label3D
var _level := 1
var _name := ""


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
	data = src.data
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
	bar_height_offset = src.bar_height_offset
	bar_priority = src.bar_priority
	_level = src.level
	_name = src.overhead_name() if src.has_method("overhead_name") else src.unit_name


## Online client: built from a "decoy" spawn message.
func setup_puppet(t: int, d: ChampionData, hp_max: float, level := 1, label := "") -> void:
	team = t
	data = d
	max_hp = hp_max
	hp = hp_max
	radius = 0.5
	unit_name = d.display_name if d != null else "Voyager"
	bar_width = 1.4
	bar_height_offset = 2.7
	bar_priority = 10
	_level = level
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
		model.update_state(delta, speed, maxf(move_speed, 3.0), false, is_stunned())
	if _label != null:
		_label.text = "%s  Lv %d" % [_name, _level]


## Breaking it: gone at once, with a shimmer, and no reward (no unit_died).
func die(_killer) -> void:
	vanish()


## Fades out and goes. Never counts as a kill.
func vanish() -> void:
	if not alive:
		return
	alive = false
	targetable = false
	attack_target = null
	move_target = null
	for e in Game.units:
		if is_instance_valid(e) and e.attack_target == self:
			e.attack_target = null
	if AbilityFx.enabled() and is_inside_tree():
		var root := AbilityFx.spawn_root(global_position, 0.7)
		if root != null:
			var col := data.color_tint if data != null else Color.WHITE
			AbilityFx.nova(root, Vector3(0, 1.0, 0), col, 1.4, 0.4)
	queue_free()


func _build_visual() -> void:
	if data != null:
		model = ChampionModel.create(data, team_color)
	if model != null:
		add_child(model)
		# A faint shimmer only its own team can make out: allies see it is a
		# copy, enemies see the Voyager.
		if Game.player != null and is_instance_valid(Game.player) and Game.player.team == team:
			_tint_ghostly(model)
	else:
		super._build_visual()
	_label = Label3D.new()
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true
	_label.font_size = 40
	_label.pixel_size = 0.006
	_label.outline_size = 8
	_label.position = Vector3(0, bar_height_offset + 0.35, 0)
	_label.render_priority = bar_priority + 2
	add_child(_label)


## Makes every mesh under `n` see-through (how allies see their decoy).
func _tint_ghostly(n: Node) -> void:
	for c in n.get_children():
		if c is MeshInstance3D and c.material_override is BaseMaterial3D:
			var m: BaseMaterial3D = c.material_override.duplicate()
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.albedo_color.a = 0.45
			c.material_override = m
		_tint_ghostly(c)
