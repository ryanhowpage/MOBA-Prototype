class_name Afterimage
extends Unit
## A decoy left behind by a Voyager: it looks exactly like its owner (same
## model, same name and a health bar that copies the owner's), stands still,
## and can be targeted by enemies. It takes no damage: the first attack,
## shot or ability that lands on it is wasted and it breaks apart. Reusable
## for any Voyager that leaves decoys (Redshift's Lag first).
##
## It sees nothing, gives no gold or XP, and is never a champion, so it
## never counts for takedowns, assists or champion-only effects. Online the
## server describes it as kind "afterimage" (with its owner's data) and the
## client builds a puppet with the owner's model.

var owner_champ = null
var life := 1.5
var max_life := 1.5
var model: ChampionModel = null
var _data: ChampionData = null
var _flicker := 0.0
var _level := 1
var _name := ""
var mana_share := -1.0


## Server and offline: an afterimage of `owner` where it stands, for
## `duration` seconds.
func configure(owner, duration: float) -> void:
	owner_champ = owner
	_data = owner.data
	_level = owner.level
	_name = owner.overhead_name()
	mana_share = owner.mana_ratio() if owner.uses_mana() else -1.0
	set_meta("skin", VoyagerSkins.worn(owner))
	team = owner.team
	_copy_owner_look(owner.unit_name, owner.radius, owner.bar_width, owner.bar_height_offset)
	max_life = duration
	life = duration
	max_hp = owner.max_hp
	hp = owner.hp
	shield = 0.0


## Online client: a puppet with `data`'s look (the snapshot sets health).
func setup_puppet(t: int, data: ChampionData, owner_name: String, duration: float, level := 1, label := "", share := -1.0) -> void:
	team = t
	_data = data
	# Champion.apply_data's body and bar sizes.
	_copy_owner_look(owner_name if owner_name != "" else data.display_name, 0.6, VOYAGER_BAR_WIDTH, 2.7)
	_level = level
	_name = label if label != "" else unit_name
	mana_share = share
	max_life = duration
	life = duration


func _copy_owner_look(n: String, r: float, bw: float, bh: float) -> void:
	unit_name = n
	radius = r
	bar_width = bw
	bar_height_offset = bh
	bar_priority = 10
	voyager_bar = true
	sight_radius = 0.0
	targetable = true
	attack_damage = 0.0
	attack_range = 0.0
	move_speed = 0.0
	gold_value = 0
	xp_value = 0


## Leaves a new afterimage of `owner` where it stands (replacing its last
## one) for `duration` seconds. Server and offline only.
static func spawn(owner, duration: float) -> Afterimage:
	if owner == null or not is_instance_valid(owner) or not owner.alive or Game.world == null or owner.puppet:
		return null
	var old = live_of(owner)
	if old != null:
		old.die(null)
	var img := Afterimage.new()
	img.configure(owner, duration)
	Game.world.add_child(img)
	img.global_position = Vector3(owner.global_position.x, 0.0, owner.global_position.z)
	img.rotation.y = owner.rotation.y
	owner.set_meta("afterimage", img)
	Game.emit_fx("passive", owner, null, {"target": img, "effect": "afterimage"})
	return img


## `owner`'s standing afterimage, or null.
static func live_of(owner):
	if owner == null or not is_instance_valid(owner) or not owner.has_meta("afterimage"):
		return null
	var img = owner.get_meta("afterimage")
	if img == null or not is_instance_valid(img) or not img.alive or img.is_queued_for_deletion():
		return null
	return img


static func has_live(owner) -> bool:
	return live_of(owner) != null


## Recall Image: `owner` and its afterimage trade places, and the image
## stands its full time again where the owner was.
static func swap(owner) -> bool:
	var img = live_of(owner)
	if img == null:
		return false
	var here: Vector3 = owner.global_position
	var there: Vector3 = img.global_position
	Game.emit_fx("passive", owner, null, {"target": img, "effect": "image_swap"})
	owner.dashing = false
	ReactorPage.move_self(owner, Vector3(there.x, here.y, there.z))
	owner._last_pos = owner.global_position
	owner.move_target = null
	img.global_position = AirlockKit.clip(there, Vector3(here.x, 0.0, here.z))
	img.rotation.y = owner.rotation.y
	img.life = img.max_life
	return true


## Any hit pops it: the attack or shot is wasted.
func take_damage(_amount: float, source, _kind: int = DMG_KINETIC) -> float:
	if not alive or puppet:
		return 0.0
	# Sound only: Lag absorbs the hit without taking damage.
	Game.emit_fx("hit_champion", self)
	pop(source)
	return 0.0


## Breaks apart (hit, or replaced by a newer afterimage).
func pop(source = null) -> void:
	if not alive:
		return
	if owner_champ != null and is_instance_valid(owner_champ):
		Game.emit_fx("passive", owner_champ, null, {"target": self, "effect": "image_pop"})
	die(source if source != null and is_instance_valid(source) else null)


func _simulate(delta: float) -> void:
	if not alive:
		return
	if owner_champ != null and is_instance_valid(owner_champ):
		# The bar copies the owner's, so it can't be told apart by health.
		max_hp = owner_champ.max_hp
		hp = clampf(owner_champ.hp, 1.0, max_hp)
		if not owner_champ.alive:
			die(null)
			return
	life -= delta
	if life <= 0.0:
		die(null)


func _build_bar() -> void:
	super._build_bar()
	Decoy.build_copy_plate(self, _data, _name, _level, mana_share)


func _build_visual() -> void:
	if _data != null:
		model = ChampionModel.create(_data, team_color, VoyagerSkins.worn(self))
	if model != null:
		add_child(model)
		# Same lit team ring as the real Voyager, so the ring never gives a copy away.
		add_child(ArtDirection.team_ring(team, team_color, radius + 0.12))
	else:
		super._build_visual()


## Visual only: it idles like its owner, with a faint flicker as it fades.
func _process(delta: float) -> void:
	super._process(delta)
	if model == null or not is_instance_valid(model):
		return
	_flicker += delta
	SkinKit.match_form(self)
	model.update_state(delta, 0.0, 3.8, false, false)
	var fade := clampf(life / maxf(max_life, 0.01), 0.0, 1.0) if not puppet else 1.0
	var s := 1.0 + sin(_flicker * 37.0) * 0.01 * (1.0 - fade)
	model.scale = Vector3(s, 1.0, s)
	model.position.x = sin(_flicker * 53.0) * 0.03 * (1.0 - fade)
