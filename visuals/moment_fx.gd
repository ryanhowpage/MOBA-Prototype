class_name MomentFx
extends Node3D
## The Voyager's own moments in the Lit Hull look: level up, learning a
## rank, death, respawn, buying and selling, and using a consumable.
## Presentation only: it watches the champion's level, ranks, alive flag and
## item slots (all of which online clients already get from snapshots), so
## it draws the same offline and online without new messages.
##
## Style (core/art_direction.gd, visuals/npc_cue.gd): no bare circles. Each
## moment is a short ground cue with ring motes, a few shaped sprites, and
## at most one small flash (under 1 m, under 0.3 s). Team color is light
## only (the death sparks and the respawn pad); level up is gold, a learned
## rank takes its ability's recipe color, and purchases are gold coins.
##
## FxDirector.dress_unit() gives every champion one. Level up, death and
## respawn show for every Voyager the viewer can see; rank, purchase, sale
## and consumable cues only for the player's own Voyager.

## Level up gold (hue 45, clear of the three team hues).
const LEVEL := Color("FFD54F")
## Coins on a purchase.
const COIN := Color("FFC94A")
## Seconds between item-slot checks on your own Voyager.
const SLOT_CHECK := 0.1

var champ
var _sc := 1.0
var _started := false
var _level := 0
var _alive := true
var _ranks := {}
var _items := {}
var _gold := 0.0
var _slot_left := 0.0
## Whether the viewer saw the Voyager last frame (a dead unit can read as
## unseen, so death checks this).
var _seen := false


## A MomentFx for champion `c`, ready to add as its child.
static func for_champion(c) -> MomentFx:
	var m := MomentFx.new()
	m.name = "MomentFx"
	m.champ = c
	return m


func _ready() -> void:
	_sc = AbilityFx._scale(champ)
	if not Game.fx.is_connected(_on_fx):
		Game.fx.connect(_on_fx)


func _process(delta: float) -> void:
	if champ == null or not is_instance_valid(champ):
		return
	if not _started:
		_started = true
		_level = champ.level
		_alive = champ.alive
		_ranks = _rank_copy()
		_items = _item_counts()
		_gold = float(champ.gold)
		return
	if champ.alive != _alive:
		_alive = champ.alive
		if _alive:
			respawn(champ)
		elif _seen:
			death(champ)
	_seen = champ.alive and AbilityFx.viewer_sees(champ)
	if champ.level > _level:
		if champ.alive:
			level_up(champ)
	_level = champ.level
	if champ != Game.player:
		return
	var now := _rank_copy()
	for k in now:
		if int(now[k]) > int(_ranks.get(k, 0)):
			rank_learned(champ, str(k))
	_ranks = now
	_slot_left -= delta
	if _slot_left > 0.0:
		return
	_slot_left = SLOT_CHECK
	var items := _item_counts()
	var gold := float(champ.gold)
	var bought := false
	var sold := false
	for id in items:
		if int(items[id]) > int(_items.get(id, 0)):
			bought = true
	for id in _items:
		if int(_items[id]) > int(items.get(id, 0)):
			sold = true
	# A bought item costs gold, a sold one refunds it; a used consumable or
	# a finished quest item changes slots without either.
	if bought and gold < _gold:
		purchase(champ)
	elif sold and gold > _gold:
		sale(champ)
	_items = items
	_gold = gold


func _on_fx(kind: String, unit, _pos: Vector3, info: Dictionary) -> void:
	if kind == "consumable_use" and unit == champ and champ == Game.player:
		consumable(champ, info.get("item"))


func _rank_copy() -> Dictionary:
	var r = champ.get("ranks")
	return r.duplicate() if r is Dictionary else {}


func _item_counts() -> Dictionary:
	var out := {}
	var inv = champ.get("inventory")
	if inv == null:
		return out
	for it in inv.slots:
		if it != null:
			out[it.id] = int(out.get(it.id, 0)) + 1
	return out


# --- The moments ---------------------------------------------------------

## Level up: a gold ring sweeps out from the feet, chevrons rise around the
## body and a ring of sparks circles over the head.
static func level_up(c) -> void:
	if not _visible(c):
		return
	var sc := AbilityFx._scale(c)
	var root := AbilityFx.attach_root(c, 1.6)
	if root == null:
		return
	AbilityFx.shock_ring(root, Vector3.ZERO, LEVEL, 1.5 * sc, 0.55, 0.12)
	# A band of streaks rising from the feet past the head (reads as a ring
	# of light climbing the body, without a column).
	AbilityFx.particles(root, {"tex": "spark", "col": LEVEL, "once": true, "amount": 30, "life": 0.6,
		"ring": [0.55 * sc, 0.6 * sc], "pos": Vector3(0, 0.1, 0), "dir": Vector3.UP, "spread": 0.0,
		"speed": 4.2 * sc, "damping": 3.0, "size": 0.1, "add": true})
	AbilityFx.particles(root, {"tex": "chevron", "col": LEVEL, "once": true, "amount": 12, "life": 0.85,
		"ring": [0.75 * sc, 0.85 * sc], "pos": Vector3(0, 0.15, 0), "dir": Vector3.UP, "spread": 4.0,
		"speed": 2.6 * sc, "damping": 2.0, "size": 0.36 * sc, "add": true})
	var halo := AbilityFx.particles(root, {"tex": "spark", "col": LEVEL.lightened(0.35), "once": true, "amount": 16,
		"life": 0.9, "ring": [0.42 * sc, 0.5 * sc], "pos": Vector3(0, 2.25 * sc, 0), "dir": Vector3.UP, "spread": 8.0,
		"speed": 0.2, "size": 0.12, "add": true})
	halo.tangential_accel_min = 3.5
	halo.tangential_accel_max = 3.5
	AbilityFx.flash(root, Vector3(0, 1.1 * sc, 0), LEVEL, 0.7 * sc, 0.22)


## A rank learned (your own Voyager): a small cue in the ability's own
## colors at the chest, with a single chevron rising.
static func rank_learned(c, key: String) -> void:
	if not _visible(c):
		return
	var sc := AbilityFx._scale(c)
	var root := AbilityFx.attach_root(c, 1.0)
	if root == null:
		return
	var rec := FxCatalog.recipe(FxCatalog.champion_id(c) + ":" + key)
	AbilityFx.shock_ring(root, Vector3.ZERO, rec.color, 0.9 * sc, 0.4, 0.1)
	AbilityFx.burst(root, Vector3(0, 1.1 * sc, 0), rec, 0.45 * sc)
	AbilityFx.particles(root, {"tex": "chevron", "col": rec.accent, "once": true, "amount": 3, "life": 0.6,
		"sphere": 0.1, "pos": Vector3(0, 1.5 * sc, 0), "dir": Vector3.UP, "spread": 6.0, "speed": 1.6, "damping": 2.0,
		"size": 0.26, "add": true})


## Death: team sparks spill and fall, dark hull shards scatter, a puff of
## ink smoke, and the lit ring under the Voyager collapses inward.
static func death(c) -> void:
	if c == null or not is_instance_valid(c) or not c.is_inside_tree() or not AbilityFx.enabled():
		return
	var sc := AbilityFx._scale(c)
	var pos: Vector3 = c.global_position
	var root := AbilityFx.spawn_root(pos, 2.0)
	if root == null:
		return
	var tc := Game.team_color(c.team)
	var id := FxCatalog.champion_id(c)
	var chest := Vector3(0, 1.0 * sc, 0)
	AbilityFx.collapse_ring(root, Vector3.ZERO, tc, 1.1 * sc, 0.4, 0.1)
	AbilityFx.particles(root, {"tex": "spark", "col": tc.lightened(0.15), "once": true, "amount": 22, "life": 0.65,
		"sphere": 0.25 * sc, "pos": chest, "dir": Vector3.UP, "spread": 70.0, "speed": 3.6 * sc,
		"gravity": Vector3(0, -7.0, 0), "size": 0.12, "add": true})
	AbilityFx.particles(root, {"tex": "shard", "col": ArtDirection.paint(id, tc).darkened(0.25), "once": true, "amount": 14,
		"life": 0.95, "sphere": 0.3 * sc, "pos": chest, "dir": Vector3.UP, "spread": 55.0, "speed": 3.0 * sc,
		"gravity": Vector3(0, -9.0, 0), "size": 0.3 * sc, "add": false})
	AbilityFx.particles(root, {"tex": "smoke", "col": Color(ArtDirection.INK, 0.55), "once": true, "amount": 6,
		"life": 1.3, "sphere": 0.35 * sc, "pos": Vector3(0, 0.5 * sc, 0), "dir": Vector3.UP, "spread": 30.0,
		"speed": 0.6, "grow": 1.6, "size": 0.45, "add": false})
	AbilityFx.flash(root, chest, tc, 0.6 * sc, 0.18)


## Respawn: a lit team pad with a crawling dashed edge and inward ticks
## under the Voyager, sparks spiraling up the body, and a small flash.
static func respawn(c) -> void:
	if not _visible(c):
		return
	var sc := AbilityFx._scale(c)
	var root := AbilityFx.attach_root(c, 1.4)
	if root == null:
		return
	var tc := Game.team_color(c.team)
	var pad := NpcCue.marker(root, 1.2 * sc, tc, 0, 0.04, 0.3)
	var mat := pad.material_override as ShaderMaterial
	var tw := pad.create_tween()
	tw.tween_method(func(v: float) -> void: mat.set_shader_parameter("col", Color(tc, v)), 1.0, 0.0, 1.3).set_ease(Tween.EASE_IN)
	var up := AbilityFx.particles(root, {"tex": "spark", "col": tc.lightened(0.35), "once": true, "amount": 26, "life": 0.8,
		"ring": [0.55 * sc, 0.65 * sc], "pos": Vector3(0, 0.1, 0), "dir": Vector3.UP, "spread": 4.0,
		"speed": 2.6 * sc, "damping": 1.5, "size": 0.12, "add": true})
	up.tangential_accel_min = 6.0
	up.tangential_accel_max = 6.0
	AbilityFx.particles(root, {"tex": "chevron", "col": DarkRelay.SIGNAL, "once": true, "amount": 4, "life": 0.5,
		"ring": [1.05 * sc, 1.15 * sc], "pos": Vector3(0, 0.12, 0), "radial": -4.0, "speed": 0.0, "size": 0.22, "add": true})
	AbilityFx.flash(root, Vector3(0, 1.0 * sc, 0), tc, 0.65 * sc, 0.22)


## A purchase (your own Voyager): gold coins pop up and spin, with a small
## ring sweep at the feet.
static func purchase(c) -> void:
	if not _visible(c):
		return
	var sc := AbilityFx._scale(c)
	var root := AbilityFx.attach_root(c, 1.2)
	if root == null:
		return
	AbilityFx.shock_ring(root, Vector3.ZERO, COIN, 0.9 * sc, 0.35, 0.1)
	AbilityFx.particles(root, {"tex": "square", "col": COIN, "once": true, "amount": 8, "life": 0.7,
		"sphere": 0.15, "pos": Vector3(0, 1.3 * sc, 0), "dir": Vector3.UP, "spread": 35.0, "speed": 2.4,
		"gravity": Vector3(0, -5.0, 0), "size": 0.16, "spin": true, "add": true})


## A sale (your own Voyager): a few coins drop out and fall.
static func sale(c) -> void:
	if not _visible(c):
		return
	var sc := AbilityFx._scale(c)
	var root := AbilityFx.attach_root(c, 1.0)
	if root == null:
		return
	AbilityFx.particles(root, {"tex": "square", "col": COIN.darkened(0.15), "once": true, "amount": 5, "life": 0.6,
		"sphere": 0.15, "pos": Vector3(0, 1.0 * sc, 0), "dir": Vector3.DOWN, "spread": 50.0, "speed": 1.2,
		"gravity": Vector3(0, -6.0, 0), "size": 0.14, "spin": true, "add": true})


## A consumable used (your own Voyager): its item recipe if it has one,
## otherwise healing plus signs rising.
static func consumable(c, item) -> void:
	if not _visible(c):
		return
	var sc := AbilityFx._scale(c)
	var root := AbilityFx.attach_root(c, 1.0)
	if root == null:
		return
	var key := "item:" + str(item.id) if item != null and item.get("id") != null else ""
	if key != "" and FxCatalog.RECIPES.has(key):
		var rec := FxCatalog.recipe(key)
		AbilityFx.burst(root, Vector3(0, 1.0 * sc, 0), rec, 0.5 * sc)
		return
	AbilityFx.particles(root, {"tex": "plus", "col": DarkRelay.HEAL_TEXT, "once": true, "amount": 6, "life": 0.8,
		"ring": [0.3 * sc, 0.45 * sc], "pos": Vector3(0, 0.6 * sc, 0), "dir": Vector3.UP, "spread": 6.0,
		"speed": 1.4, "damping": 1.0, "size": 0.2, "add": true})


static func _visible(c) -> bool:
	return c != null and is_instance_valid(c) and c.is_inside_tree() and AbilityFx.enabled() and AbilityFx.viewer_sees(c)
