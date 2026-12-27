class_name AttackFx
extends RefCounted
## Voyager basic attacks in the Voyager's own look (presentation only).
##
## Voyagers who throw their attack from a hand, a staff or a lantern have a
## bolt, a release and a hit of their own (HandShots). The rest is for the
## others.
##
## A ranged attack flies as a small shaped bolt built from the Voyager's
## passive recipe (visuals/fx_catalog.gd), with a thin team halo for whose
## shot it is and a short trail in its particle motif. A melee attack draws
## the path of its weapon in front of the attacker: a sideways slash, a chop
## from above, a thrust or a flat bash (STYLES). Either one lands with a small
## spark burst in the same motif. Shape language follows the damage it
## stands for: Kinetic users (and fighters, tanks, marksmen, assassins) get
## angular heads and a crisp thin swing; Energy users (mages, enchanters)
## get round heads and a wider soft swing. Kept small and dim so ability
## effects stay the brightest thing on screen.

## Bolt heads by shape language.
const KIN_SHAPES := ["knife", "bolt", "claw"]
const NRG_SHAPES := ["orb", "star", "disc", "swarm"]
## Classes whose attacks read as Energy.
const NRG_CLASSES := ["Mage", "Enchanter"]
## Head size (the `w` handed to AbilityFx._shape), in meters.
const HEAD_W := 0.42
## Swing arc: how long it sweeps and fades, and its spread.
const SWING_LIFE := 0.2
const SWING_DEG := 110.0
## How a melee Voyager's weapon travels in its attack animation. Anyone not
## listed slashes from side to side.
const STYLES := {
	"ballast": "chop", "bivouac": "chop", "compactor": "chop", "coupler": "chop", "meridian": "chop",
	"redshift": "chop", "rivet": "chop", "salvor": "chop", "sapper": "chop", "summit": "chop",
	"torque": "chop", "vigil": "chop",
	"breach": "thrust", "bulkhead": "thrust", "coil": "thrust", "drydock": "thrust", "hawser": "thrust",
	"hush": "thrust", "regolith": "thrust", "sharkbite": "thrust",
	"albedo": "bash", "comet": "bash", "cordon": "bash", "crucible": "bash",
	"ferrite": "bash", "geyser": "bash", "klaxon": "bash", "lagrange": "bash", "parsec": "bash", "perihelion": "bash",
	"rime": "bash", "rover": "bash", "umbra": "bash", "flyby": "bash", "launchpad": "bash",
}
## How high the weapon travels, in meters: sweeps cross the waist, thrusts and
## bashes go to the chest. HEIGHTS holds the ones that differ.
const SWEEP_Y := 0.95
const CHEST_Y := 1.2
const HEIGHTS := {"breach": 1.5, "comet": 0.95, "drydock": 1.5, "flyby": 1.0, "geyser": 0.6, "hoo_ahn": 1.35, "hush": 1.0, "launchpad": 0.5, "rover": 0.6, "torque": 1.1}
## How much bigger than they are drawn the hits of HandShots land.
const HIT_SIZE := 1.35
static var _arc_cache := {}


## The recipe a Voyager's attacks are drawn from: its passive's, with a
## head shape picked for its shape language. Empty for anything else.
static func look(src) -> Dictionary:
	if src == null or not is_instance_valid(src) or not (src.get("is_champion") or src is Decoy):
		return {}
	var id := FxCatalog.champion_id(src)
	if id == "":
		return {}
	var rec := FxCatalog.recipe("passive:" + id, "", src)
	var nrg := energy(src)
	var pool: Array = NRG_SHAPES if nrg else KIN_SHAPES
	rec["shape"] = pool[absi(hash(id)) % pool.size()]
	rec["nrg"] = nrg
	rec["style"] = str(STYLES.get(id, "slash"))
	rec["swing_y"] = float(HEIGHTS.get(id, CHEST_Y if rec.style in ["thrust", "bash"] else SWEEP_Y))
	rec["hand"] = HandShots.id_of(src) != ""
	return rec


## True when `src`'s attacks use the Energy shape language.
static func energy(src) -> bool:
	if src.get("attack_damage_type") == Unit.DMG_ENERGY:
		return true
	var d = src.get("data")
	return d != null and str(d.champion_class) in NRG_CLASSES


## Builds the flying head of a Voyager's ranged attack under `shot` (a
## Projectile). Its trail comes from trail() on the shot's first frame.
## Returns the head (+Z is forward), or null when this attack keeps the
## plain look.
static func build_bolt(shot: Node3D, src, team: int) -> Node3D:
	if not AbilityFx.enabled():
		return null
	var rec := look(src)
	if rec.is_empty():
		return null
	var head := Node3D.new()
	head.name = "AttackHead"
	shot.add_child(head)
	if rec.hand:
		FxKit.for_rec(rec).bolt(head, rec, src)
	else:
		AbilityFx._shape(head, rec, HEAD_W)
	var tc := Game.team_color(team)
	var hostile := AbilityFx.is_hostile(team)
	# Fainter behind a bolt of the Voyager's own, so its shape shows.
	var faint := 0.6 if rec.hand else 1.0
	var halo := AbilityFx.sprite(Color(tc, (0.55 if hostile else 0.4) * faint), HEAD_W * (1.9 if hostile else 1.5), "dot", Vector3.ZERO)
	(halo.material_override as StandardMaterial3D).billboard_keep_scale = true  # it grows with the bolt
	head.add_child(halo)
	return head


## The trail behind a Voyager's ranged attack, in `rec`'s motif. Called once
## the shot has its launch position (its first frame), so the world-space
## trail doesn't start at the world origin.
static func trail(shot: Node3D, rec: Dictionary) -> void:
	if rec.is_empty() or rec.hand or not AbilityFx.enabled():
		return
	var f := AbilityFx.Follow.new()
	f.target = shot
	f.linger = 0.5
	if AbilityFx.spawn_into_world(f, shot.global_position):
		var t := AbilityFx.motif_spec(rec, "trail", 0.6)
		t["amount"] = 14
		t["life"] = minf(float(t["life"]), 0.45)
		AbilityFx.particles(f, t)


## `src`'s attack just left its hand (HandShots) and flies along `way`.
static func loosed(rec: Dictionary, src, way: Vector3) -> void:
	if not rec.get("hand", false) or not AbilityFx.enabled():
		return
	var from: Variant = HandShots.tip(src)
	if from == null:
		return
	var root := AbilityFx.spawn_root(from, 1.0)
	if root == null:
		return
	root.name = "AttackLoosed"
	root.basis = Basis(Vector3.UP, atan2(way.x, way.z))
	FxKit.for_rec(rec).loose(root, rec, src)


## Where an attack by `src` lands on `target`, having flown along `way`: its
## kit's own hit (HandShots), or a small burst in `rec`'s motif.
static func hit(target, rec: Dictionary, src = null, way := Vector3.ZERO) -> void:
	if rec.is_empty() or not AbilityFx.enabled() or not AbilityFx.viewer_sees(target):
		return
	var at: Vector3 = target.global_position + Vector3(0, 1.0, 0)
	var root := AbilityFx.spawn_root(at, 1.0)
	if root == null:
		return
	if rec.hand and way != Vector3.ZERO:
		# On the side it hit, not inside the body, and big enough to show round it.
		var dir := Vector3(way.x, 0, way.z).normalized()
		root.global_position -= dir * minf(float(target.get("radius")) * 0.6, 0.5)
		root.basis = Basis(Vector3.UP, atan2(way.x, way.z)) * Basis.from_scale(Vector3.ONE * HIT_SIZE)
		FxKit.for_rec(rec).landed(root, rec, src)
		return
	# A skin's own effects may draw this hit for guns and blades too.
	if rec.has("skin"):
		var own := FxKit.for_rec(rec)
		if own != null and own.shot_landed(root, rec, src):
			return
	for accent in [false, true]:
		var s := AbilityFx.motif_spec(rec, "burst", 1.0, accent)
		s["amount"] = 9 if accent else 20
		s["life"] = minf(float(s["life"]), 0.5)
		AbilityFx.particles(root, s)
	AbilityFx.flash(root, Vector3.ZERO, rec.accent, 0.95, 0.18)
	if not rec.get("nrg", false):
		# Kinetic shape language: a few white spark streaks.
		AbilityFx.kinetic_streaks(root, Vector3.ZERO, Vector3.ZERO, 0.6, 6)


## A melee attack by `u` at `target`: the path of its weapon in front of `u`
## and the landing burst on the target. `charged` is the key of the ability that
## charged this blow, if one did.
static func swing(u, target, charged := "") -> void:
	if not AbilityFx.enabled() or not AbilityFx.viewer_sees(u):
		return
	var rec := look(u)
	if rec.is_empty():
		return
	var at: Vector3 = u.global_position
	var to: Vector3 = target.global_position if target != null and is_instance_valid(target) else at + u.global_basis.z
	var dir := Vector3(to.x - at.x, 0.0, to.z - at.z)
	if dir.length_squared() < 0.0001:
		dir = u.global_basis.z
	dir = dir.normalized()
	var root := Node3D.new()
	root.name = "AttackSwing"
	if not AbilityFx.spawn_into_world(root, at + Vector3(0, rec.swing_y, 0)):
		return
	root.basis = Basis.looking_at(-dir, Vector3.UP)
	var pivot := Node3D.new()
	root.add_child(pivot)
	var gap := Game.flat_dist(at, to)
	# A skin may draw a swing of its own, and so may a Voyager whose attacks
	# leave a gun or a hand even in reach (Hoo-Ahn's Tank form).
	var kit := FxKit.for_rec(rec) if rec.has("skin") or rec.hand else null
	if kit == null or not kit.swung(pivot, rec, gap):
		match rec.style:
			"thrust":
				_thrust(pivot, rec, gap)
			"bash":
				_bash(pivot, rec, gap)
			_:
				_sweep(pivot, rec, gap)
	root.get_tree().create_timer(SWING_LIFE + 0.6, false).timeout.connect(root.queue_free)
	if target != null and is_instance_valid(target):
		hit(target, rec)
		charged_hit(u, target, charged)


## The blow that `u`'s ability `key` ("empower") charged lands on `target`. It
## sends no ability hit of its own, so a skin with effects of its own draws it
## here.
static func charged_hit(u, target, key: String) -> void:
	if key == "" or not AbilityFx.enabled() or target == null or not is_instance_valid(target):
		return
	var fx := FxCatalog.recipe("%s:%s" % [FxCatalog.champion_id(u), key], "empower", u)
	if not fx.has("skin") or not ResourceLoader.exists(SkinKit.FX_DIR + fx.skin + ".gd"):
		return
	var root := AbilityFx.attach_root(target, 1.0) if AbilityFx.viewer_sees(target) else null
	if root != null:
		root.position.y = 1.0
		FxKit.for_rec(fx).hit(root, fx, AbilityFx._scale(target), target, u)


## A slash from side to side or a chop from above, as a crescent that sweeps
## along the blade's path.
static func _sweep(pivot: Node3D, rec: Dictionary, gap: float) -> void:
	var nrg: bool = rec.nrg
	var reach := clampf(gap - 0.2, 0.9, 1.8)
	var tilt := 0.0 if nrg else 22.0 * (1.0 if absi(hash(rec.key)) % 2 == 0 else -1.0)
	# A chop stands the crescent on edge; its bright end leads downward.
	pivot.rotation_degrees.z = 78.0 if rec.style == "chop" else tilt
	var mi := _streak(pivot, _arc(0.2 if nrg else 0.1), rec)
	mi.scale = Vector3(reach, 1.0, reach)
	var half := deg_to_rad(SWING_DEG * 0.5)
	# Set the start by hand too: a tween first moves on the next frame.
	mi.rotation.y = half * 0.5
	mi.create_tween().tween_property(mi, "rotation:y", -half * 0.5, SWING_LIFE * 0.6) \
			.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_motes(pivot, rec, reach * 0.8)


## A straight stab: a thin blade of light that shoots out to the target.
static func _thrust(pivot: Node3D, rec: Dictionary, gap: float) -> void:
	var reach := clampf(gap - 0.3, 0.9, 2.8)
	var mi := _streak(pivot, _lance(), rec)
	mi.scale = Vector3(0.8 if rec.nrg else 0.55, 1.0, reach * 0.45)
	mi.create_tween().tween_property(mi, "scale:z", reach, SWING_LIFE * 0.45) \
			.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_motes(pivot, rec, reach * 0.9)


## A flat blow (a fist, a shield, a ram): a broad front that is pushed into
## the target and spreads where it lands.
static func _bash(pivot: Node3D, rec: Dictionary, gap: float) -> void:
	var reach := clampf(gap - 0.45, 0.8, 1.8)
	var mi := _streak(pivot, _front(), rec)
	mi.position.z = reach * 0.5
	mi.scale = Vector3.ONE * 0.34
	var tw := mi.create_tween().set_parallel()
	tw.tween_property(mi, "position:z", reach, SWING_LIFE * 0.5) \
			.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(mi, "scale", Vector3.ONE * 0.62, SWING_LIFE).set_ease(Tween.EASE_OUT)
	_motes(pivot, rec, reach)


## `mesh` in the Voyager's attack color, glowing and gone after SWING_LIFE.
static func _streak(parent: Node3D, mesh: Mesh, rec: Dictionary) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	var c: Color = rec.color.lerp(rec.accent, 0.25)
	m.albedo_color = Color(c.r * 1.6, c.g * 1.6, c.b * 1.6, 1.0)
	mi.material_override = m
	parent.add_child(mi)
	mi.create_tween().tween_property(m, "albedo_color:a", 0.0, SWING_LIFE).from(1.0).set_ease(Tween.EASE_IN)
	return mi


## Energy attacks also shed a few motes `z` meters ahead.
static func _motes(pivot: Node3D, rec: Dictionary, z: float) -> void:
	if not rec.nrg:
		return
	var s := AbilityFx.motif_spec(rec, "burst", 0.35, true)
	s["amount"] = 6
	s["pos"] = Vector3(0, 0, z)
	AbilityFx.particles(pivot, s)


## A flat crescent of `width` (fraction of the radius) in the XZ plane,
## centered on +Z, bright at its leading (-X) edge and fading behind it.
static func _arc(width: float) -> ArrayMesh:
	var key := "arc:%.2f" % width
	if _arc_cache.has(key):
		return _arc_cache[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 14
	var half := deg_to_rad(SWING_DEG * 0.5)
	for i in n:
		var t0 := float(i) / float(n)
		var t1 := float(i + 1) / float(n)
		var a0 := lerpf(-half, half, t0)
		var a1 := lerpf(-half, half, t1)
		# Thickest mid-swing, tapering to points at both ends.
		var w0 := width * sin(PI * t0)
		var w1 := width * sin(PI * t1)
		var c0 := Color(1, 1, 1, pow(1.0 - t0, 1.5))
		var c1 := Color(1, 1, 1, pow(1.0 - t1, 1.5))
		var o0 := Vector3(sin(a0), 0, cos(a0))
		var o1 := Vector3(sin(a1), 0, cos(a1))
		var i0 := o0 * (1.0 - w0)
		var i1 := o1 * (1.0 - w1)
		for v in [[o0, c0], [i0, c0], [o1, c1], [o1, c1], [i0, c0], [i1, c1]]:
			st.set_color(v[1])
			st.add_vertex(v[0])
	var mesh := st.commit()
	_arc_cache[key] = mesh
	return mesh


## A thin blade from the origin to z = 1, as two crossed strips so it shows
## from any side: bright and pointed at the tip, fading toward the attacker.
static func _lance() -> ArrayMesh:
	if _arc_cache.has("lance"):
		return _arc_cache["lance"]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [Vector3(0.16, 0, 0), Vector3(0, 0.09, 0)]:
		var tail := Vector3(0, 0, 0.12)
		var wide := Vector3(0, 0, 0.74)
		var tip := Vector3(0, 0, 1.0)
		for v in [[tail, 0.0], [wide + side, 0.0], [wide, 0.9], [tail, 0.0], [wide, 0.9], [wide - side, 0.0],
				[tip, 1.0], [wide, 0.9], [wide + side, 0.0], [tip, 1.0], [wide - side, 0.0], [wide, 0.9]]:
			st.set_color(Color(1, 1, 1, v[1]))
			st.add_vertex(v[0])
	var mesh := st.commit()
	_arc_cache["lance"] = mesh
	return mesh


## A shallow round shell of radius 1 bulging toward +Z, clear in the middle
## and bright at the rim: the front that a bash pushes ahead of it.
static func _front() -> ArrayMesh:
	if _arc_cache.has("front"):
		return _arc_cache["front"]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 24
	# Radius, depth and opacity of each ring from the middle out.
	var rings := [[0.0, 0.3, 0.1], [0.55, 0.22, 0.22], [0.88, 0.06, 0.85], [1.0, -0.04, 0.0]]
	for r in rings.size() - 1:
		for i in n:
			var quad := []
			for c in [[r, i], [r + 1, i], [r + 1, i + 1], [r, i], [r + 1, i + 1], [r, i + 1]]:
				var a := TAU * float(c[1]) / float(n)
				var ring: Array = rings[c[0]]
				quad.append([Vector3(cos(a) * ring[0], sin(a) * ring[0], ring[1]), ring[2]])
			for v in quad:
				st.set_color(Color(1, 1, 1, v[1]))
				st.add_vertex(v[0])
	var mesh := st.commit()
	_arc_cache["front"] = mesh
	return mesh
