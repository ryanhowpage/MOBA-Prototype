class_name MomentFx
extends Node3D
## The Voyager's own moments in the Lit Hull look: level up, learning a
## rank, death, respawn, buying and selling, and using a consumable.
## Presentation only: it watches the champion's level, ranks, alive flag and
## item slots (all of which online clients already get from snapshots), so
## it draws the same offline and online without new messages.
##
## Style: solid pieces, soft light and matter that stand up off the deck
## (visuals/moment_kit.gd), with at most one small flash. Level up is gold for
## everyone, a learned rank takes its ability's recipe color, a respawn is the
## team's color and then the Voyager's own, and purchases are gold coins.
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

## Level up: gold rank chevrons climb around the body one after another, in
## step with the five notes of its sound, out of a crown of gold light; at the
## top they ring, and a few of the Voyager's own things are thrown clear.
static func level_up(c) -> void:
	if not _visible(c):
		return
	var sc := AbilityFx._scale(c)
	var root := AbilityFx.attach_root(c, 1.6)
	if root == null:
		return
	var gold := MomentKit.of("light", "arrow", LEVEL, LEVEL.lightened(0.4))
	MomentKit.pool(root, gold, 1.4 * sc, 0.9, 0.45)
	MomentKit.burst(root, gold, 0.85 * sc, 1.5 * sc, 0.7, 9)
	MomentKit.hoops(root, gold.glow, [[0.12, 1.6 * sc, 0.3, 0.0]], 0.5, {"swell": Vector2(0.25, 1.0)})
	MomentKit.hoops(root, gold.glow, [[0.15, 0.8 * sc, 0.22, 0.05], [0.15, 0.8 * sc, 0.22, 0.19]], 0.6, {"climb": 3.4 * sc})
	_chevrons(root, gold, 5, 0.07, 0.52 * sc, sc, 1.0)
	MomentKit.later(root, 0.36, func() -> void:
		var top := 2.0 * sc
		MomentKit.hoops(root, gold.glow, [[top, 1.25 * sc, 0.24, 0.0]], 0.5, {"swell": Vector2(0.3, 1.0)})
		MomentKit.sparks(root, gold, Vector3(0, top, 0), 14, 2.6 * sc, 2.2, 0.7, 0.0, 0.4 * sc)
		MomentKit.fling(root, MomentKit.paint(_recipe(c)), 5, Vector3(0, 1.3 * sc, 0), {"out": 2.2 * sc, "up": 3.6, "size": 0.24 * sc, "life": 0.8, "ring": 0.35 * sc}))


## A rank learned (your own Voyager): a smaller climb of chevrons in the
## ability's own colors, with a lick of what the Voyager is made of.
static func rank_learned(c, key: String) -> void:
	if not _visible(c):
		return
	var sc := AbilityFx._scale(c)
	var root := AbilityFx.attach_root(c, 1.2)
	if root == null:
		return
	var rec := FxCatalog.recipe(FxCatalog.champion_id(c) + ":" + key, "", c)
	var p := MomentKit.of(MomentKit.paint(_recipe(c)).matter, "arrow", rec.color, rec.accent)
	MomentKit.pool(root, p, 1.0 * sc, 0.6, 0.35)
	MomentKit.burst(root, p, 0.7 * sc, 0.6 * sc, 0.55, 6)
	MomentKit.hoops(root, p.glow, [[0.15, 0.75 * sc, 0.2, 0.0]], 0.55, {"climb": 2.6 * sc})
	_chevrons(root, p, 3, 0.05, 0.4 * sc, sc, 0.75)


## `count` solid chevrons that climb around the body, one every `step` seconds.
static func _chevrons(root: Node3D, p: MomentKit.Paint, count: int, step: float, size: float, sc: float, life: float) -> void:
	var pieces := []
	for i in count:
		pieces.append([0.95 * sc, 1.45 * sc, TAU * i / count, Vector3.ONE * size, step * i])
	OrbitFx.hang(root, MomentKit.mesh("arrow"), p.high, p.high.lightened(0.45), pieces, life,
		{"enter": 0.35, "from_y": -1.35 * sc, "leave": 0.4, "to_y": 1.0 * sc, "to_r": 0.55, "spin": 2.2, "bob": 0.0, "glow": 1.6, "metal": 0.0, "near": 0.85})


## Death: the Voyager's own death effect (visuals/voyager_moments.gd), with
## the team's ring collapsing and team sparks spilling at its feet.
static func death(c) -> void:
	VoyagerMoments.death(c)


## Respawn: the pod that carried it here opens around it. Its team-colored
## walls stand up out of the deck and drop, gas rolls off, rings of team light
## power the suit up from the feet, and as the bells ring (0.55 s) the
## Voyager's own matter bursts out around it.
static func respawn(c) -> void:
	if not _visible(c):
		return
	var sc := AbilityFx._scale(c)
	var root := AbilityFx.attach_root(c, 1.9)
	if root == null:
		return
	var tc := Game.team_color(c.team)
	var team := StrandFx.tint(tc)
	var p := MomentKit.paint(_recipe(c))
	# The pod stays where it landed, also when the Voyager walks off at once.
	var pod := AbilityFx.spawn_root(Vector3(c.global_position.x, 0.0, c.global_position.z), 1.7)
	if pod != null:
		pod.name = "RespawnPod"
		RiseFx.up(pod, RiseFx.plate(), Color(0.30, 0.33, 0.40).lerp(tc, 0.2), tc.lightened(0.15), RiseFx.ring(8, 1.25 * sc, Vector3(0.8, 0.8, 0.8) * sc, 0.28, 0.0, 0.0), 0.75, 0.5, 0.82)
		PuffFx.burst(pod, p.dust, p.haze, PuffFx.ring(12, 1.1 * sc, 0.8 * sc, 1.9, 0.5, 0.02), 1.0, 0.55, {"glow": 0.1})
		PaneFx.pool(pod, tc, 1.7 * sc, 1.2, 0.45)
		MomentKit.hoops(pod, team, [[0.1, 1.9 * sc, 0.32, 0.0]], 0.55, {"swell": Vector2(0.4, 1.0)})
	MomentKit.hoops(root, team, [[0.1, 0.8 * sc, 0.24, 0.1], [0.1, 0.8 * sc, 0.24, 0.26], [0.1, 0.8 * sc, 0.24, 0.42]], 0.7, {"climb": 3.0 * sc})
	MomentKit.circle(root, p, 6, 1.0 * sc, 1.0 * sc, 0.28 * sc, 0.55, {"enter": 0.45, "from_r": 1.9, "from_y": -0.7 * sc, "leave": 0.15, "to_r": 0.5, "to_y": 0.0, "spin": 3.4}, 0.05, 0.4)
	MomentKit.later(root, 0.55, func() -> void:
		MomentKit.burst(root, p, 0.9 * sc, 1.2 * sc, 0.8, 8)
		MomentKit.flash(root, p, Vector3(0, 1.0 * sc, 0), 0.4 * sc, 0.24)
		MomentKit.hoops(root, p.glow, [[1.0 * sc, 1.5 * sc, 0.26, 0.0]], 0.5, {"swell": Vector2(0.3, 1.0)})
		MomentKit.sparks(root, p, Vector3(0, 1.0 * sc, 0), 14, 3.0 * sc, 3.2, 0.7)
		MomentKit.fling(root, p, 7, Vector3(0, 0.9 * sc, 0), {"out": 2.6 * sc, "up": 3.8, "size": 0.26 * sc, "life": 0.9, "ring": 0.4 * sc}))


## A purchase (your own Voyager): solid gold coins jump up and spin away.
static func purchase(c) -> void:
	_coins(c, 9, 1.0, 4.4)


## A sale (your own Voyager): a few coins drop out at their feet.
static func sale(c) -> void:
	_coins(c, 5, 1.7, 2.0)


static func _coins(c, count: int, out: float, up: float) -> void:
	if not _visible(c):
		return
	var sc := AbilityFx._scale(c)
	var root := AbilityFx.attach_root(c, 1.2)
	if root == null:
		return
	GearFx.tie(root)
	TossFx.fling(root, _coin(), COIN.darkened(0.12), COIN, count, Vector3(0, 1.1 * sc, 0), {"out": out, "up": up, "size": 0.24 * sc, "heat": 0.35, "life": 0.95, "metal": 0.6, "rough": 0.3})
	AbilityFx.particles(root, {"tex": "spark", "col": COIN * 1.6, "once": true, "amount": count, "life": 0.5, "sphere": 0.25 * sc,
		"pos": Vector3(0, 1.3 * sc, 0), "dir": Vector3.UP, "spread": 60.0, "speed": 1.6, "gravity": Vector3(0, -3.0, 0), "size": 0.08})
	PaneFx.pool(root, COIN, 0.9 * sc, 0.4, 0.3)


static var _coin_mesh: CylinderMesh


static func _coin() -> CylinderMesh:
	if _coin_mesh == null:
		_coin_mesh = CylinderMesh.new()
		_coin_mesh.top_radius = 0.5
		_coin_mesh.bottom_radius = 0.5
		_coin_mesh.height = 0.16
		_coin_mesh.radial_segments = 14
		_coin_mesh.rings = 1
	return _coin_mesh


## A consumable used (your own Voyager): its own light winds up the body, and
## drops of what was in it fly off. Plasma for the ampoule, gel for the rest.
static func consumable(c, item) -> void:
	if not _visible(c):
		return
	var sc := AbilityFx._scale(c)
	var root := AbilityFx.attach_root(c, 1.2)
	if root == null:
		return
	GearFx.tie(root)
	var plasma: bool = item != null and str(item.get("id")) == "plasma_ampoule"
	var col: Color = Color("5A9CFF") if plasma else DarkRelay.HEAL_TEXT
	var turns := [[Transform3D(Basis.from_scale(Vector3(0.62, 1.8, 0.62) * sc), Vector3.ZERO), 0.0, 0.24 * sc],
		[Transform3D(Basis(Vector3.UP, PI) * Basis.from_scale(Vector3(0.62, 1.8, 0.62) * sc), Vector3.ZERO), 0.06, 0.24 * sc]]
	StrandFx.up(root, StrandFx.helix(1.2, 0.8), StrandFx.tint(col), turns, 0.9, {"draw_time": 0.3, "spin": 2.4, "wisp": 0.3})
	SprayFx.burst(root, MoltenFx.drop(), 12, Vector3(0, 1.0 * sc, 0), 0.15, 1.5, 2.6, 0.08 * sc, 0.7, {"cold": col.darkened(0.35), "hot": col.lightened(0.4), "glow": 1.2, "cool": 0.5})
	if plasma:
		ArcFx.strike(root, [col.darkened(0.4), col, "FFFFFF"], ArcFx.cage(4, 0.6 * sc, 1.4 * sc, 0.28 * sc), 0.4, 0.35)
	else:
		AbilityFx.particles(root, {"tex": "plus", "col": col, "once": true, "amount": 6, "life": 0.85, "ring": [0.35 * sc, 0.55 * sc],
			"pos": Vector3(0, 0.6 * sc, 0), "dir": Vector3.UP, "spread": 6.0, "speed": 1.4, "damping": 1.0, "size": 0.22})
	PaneFx.pool(root, col, 1.1 * sc, 0.7, 0.35)


static func _visible(c) -> bool:
	return c != null and is_instance_valid(c) and c.is_inside_tree() and AbilityFx.enabled() and AbilityFx.viewer_sees(c)


## The recipe of the Voyager's passive: its own colors.
static func _recipe(c) -> Dictionary:
	return FxCatalog.recipe("passive:" + FxCatalog.champion_id(c), "", c)
