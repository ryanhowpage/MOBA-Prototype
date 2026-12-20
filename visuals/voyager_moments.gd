class_name VoyagerMoments
extends RefCounted
## Each Voyager's own recall and death: which channel it builds while it
## recalls, how it leaves when the recall finishes, and how it goes when it
## dies. Presentation only, like the rest of visuals/: RecallFx (the recall
## and teleport channel) and MomentFx (death) call in here, and nothing here
## touches the simulation or changes any timing.
##
## Every Voyager has a row in STYLES: [channel, departure, death]. On top of
## the form, each one draws in its own passive recipe (colors and particle
## motif, visuals/fx_catalog.gd) and its glyph (GLYPHS, or the motif's main
## sprite), so no two Voyagers recall or die alike:
## tests/voyager_moments_smoke.gd checks every Voyager has a row and no two
## share both a channel and a death.
##
## Shared on purpose, so the moment still reads at a glance: the recall pad,
## its pattern (recall, base teleport or Relay Transit) and the team progress
## ring stay in RecallFx; every death keeps a small team-colored ring
## collapsing at the feet.
##
## Online: everything here is picked from the champion's data file, which
## online puppets carry too, and it fires from the same alive flag, recall
## flag and recall events as before, so it looks the same online with no new
## messages.

## Recall channels (Rite.build).
const CHANNELS := ["beam", "helix", "orbit", "rain", "stack", "vortex", "pulse", "cage", "halo",
	"shell", "fountain", "arcs"]
## Recall departures (depart()).
const DEPARTS := ["pillar", "implode", "shatter", "sink", "launch", "bloom", "fold", "blink"]
## Deaths (death()). Each has two beats: one as the Voyager falls and one as
## its body vanishes.
const DEATHS := ["shatter", "implode", "burnout", "short", "ascend", "freeze", "scatter", "spiral",
	"crater", "detonate", "glitch", "dissolve", "eclipse", "beacon"]
## Seconds after death when the body has finished falling and hides
## (ChampionModel.DEATH_TIME is 1.6; the second beat covers the vanish).
const BODY_GONE := 1.35

## [channel, departure, death] per Voyager (its data file name).
const STYLES := {
	"accretor": ["vortex", "implode", "crater"],
	"albedo": ["halo", "blink", "eclipse"],
	"ansible": ["orbit", "fold", "glitch"],
	"astronaut": ["beam", "launch", "ascend"],
	"ballast": ["stack", "sink", "crater"],
	"beepis": ["arcs", "launch", "short"],
	"bivouac": ["shell", "sink", "dissolve"],
	"bloom": ["helix", "bloom", "scatter"],
	"breach": ["pulse", "shatter", "detonate"],
	"bulkhead": ["cage", "fold", "shatter"],
	"cadence": ["pulse", "blink", "spiral"],
	"capcom": ["stack", "launch", "beacon"],
	"chorus": ["helix", "bloom", "spiral"],
	"cinder": ["fountain", "shatter", "burnout"],
	"coil": ["arcs", "implode", "implode"],
	"comet": ["rain", "launch", "spiral"],
	"cordon": ["shell", "fold", "shatter"],
	"corona": ["halo", "bloom", "detonate"],
	"corvid": ["orbit", "blink", "scatter"],
	"coupler": ["cage", "implode", "crater"],
	"crucible": ["stack", "sink", "burnout"],
	"drogue": ["rain", "launch", "burnout"],
	"drone_druid": ["orbit", "bloom", "dissolve"],
	"drydock": ["cage", "sink", "detonate"],
	"epoch": ["halo", "implode", "glitch"],
	"equinox": ["orbit", "blink", "eclipse"],
	"ferrite": ["vortex", "implode", "scatter"],
	"flashpoint": ["fountain", "pillar", "detonate"],
	"geyser": ["fountain", "launch", "dissolve"],
	"glass": ["halo", "shatter", "shatter"],
	"goobler": ["fountain", "sink", "scatter"],
	"gyre": ["vortex", "bloom", "spiral"],
	"hawser": ["helix", "sink", "crater"],
	"hush": ["shell", "blink", "glitch"],
	"ion": ["arcs", "blink", "detonate"],
	"keel": ["pulse", "sink", "dissolve"],
	"kessler": ["orbit", "shatter", "detonate"],
	"kite": ["helix", "launch", "ascend"],
	"klaxon": ["pulse", "blink", "short"],
	"lagrange": ["orbit", "fold", "implode"],
	"lodestar": ["halo", "launch", "ascend"],
	"lumen": ["beam", "bloom", "dissolve"],
	"magnetar": ["vortex", "implode", "detonate"],
	"meridian": ["beam", "fold", "beacon"],
	"mirage": ["halo", "blink", "dissolve"],
	"monolith": ["vortex", "implode", "implode"],
	"null": ["shell", "implode", "eclipse"],
	"oort": ["orbit", "shatter", "freeze"],
	"orrery": ["orbit", "bloom", "spiral"],
	"parsec": ["beam", "launch", "scatter"],
	"payload": ["rain", "pillar", "detonate"],
	"perihelion": ["halo", "pillar", "burnout"],
	"photon": ["beam", "blink", "shatter"],
	"quasar": ["fountain", "launch", "beacon"],
	"redshift": ["rain", "blink", "dissolve"],
	"regolith": ["pulse", "sink", "crater"],
	"rime": ["shell", "shatter", "freeze"],
	"rivet": ["stack", "shatter", "short"],
	"roche": ["vortex", "bloom", "dissolve"],
	"rover": ["pulse", "sink", "scatter"],
	"sable": ["helix", "blink", "eclipse"],
	"salvor": ["cage", "sink", "scatter"],
	"sharkbite": ["vortex", "sink", "shatter"],
	"shear": ["arcs", "pillar", "burnout"],
	"solstice": ["fountain", "bloom", "eclipse"],
	"spall": ["rain", "shatter", "crater"],
	"stowaway": ["cage", "fold", "dissolve"],
	"strafe": ["pulse", "launch", "shatter"],
	"summit": ["rain", "launch", "freeze"],
	"tachyon": ["arcs", "blink", "glitch"],
	"torque": ["vortex", "pillar", "short"],
	"truss": ["stack", "fold", "shatter"],
	"umbra": ["cage", "sink", "eclipse"],
	"vela": ["helix", "launch", "dissolve"],
	"vesper": ["stack", "blink", "ascend"],
	"vigil": ["cage", "shatter", "freeze"],
	"wane": ["beam", "fold", "eclipse"],
	"zerus": ["shell", "implode", "spiral"],}

## The sprite a Voyager's channel and death are drawn with, where its
## motif's main sprite doesn't say enough (AbilityFx.SPRITES or NpcFx's
## dot/spark/smoke/shard).
const GLYPHS := {
	"epoch": "hand", "vesper": "cross", "tachyon": "frame", "lodestar": "star", "astronaut": "star",
	"hawser": "link", "coupler": "link", "equinox": "eye", "sable": "slash", "hush": "eye",
	"bloom": "petal", "mirage": "petal", "chorus": "ring", "cadence": "chevron", "capcom": "chevron",
	"meridian": "cross", "payload": "cross", "corvid": "tri", "kite": "tri", "rime": "flake",
	"oort": "flake", "summit": "flake", "vigil": "shard", "glass": "shard", "cordon": "hex",
	"bulkhead": "frame", "truss": "square", "ion": "bolt", "coil": "bolt", "beepis": "bolt",
	"solstice": "star", "corona": "star", "perihelion": "star", "drone_druid": "tri",
}


## A Voyager's style: {chan, out, death, glyph}. Voyagers without a row (a
## brand-new one) get a stable pick from their name until they get one.
static func style(id: String, rec := {}) -> Dictionary:
	var row: Array = STYLES.get(id, [])
	if row.is_empty():
		var h := absi(hash(id))
		row = [CHANNELS[h % CHANNELS.size()], DEPARTS[(h >> 4) % DEPARTS.size()], DEATHS[(h >> 9) % DEATHS.size()]]
	var g: String = GLYPHS.get(id, "")
	if g == "":
		var m: Dictionary = AbilityFx.MOTIFS.get(rec.get("motif", ""), AbilityFx.MOTIFS["embers"])
		g = m["tex"]
	return {"chan": row[0], "out": row[1], "death": row[2], "glyph": g}


## The style of champion `c` (its passive recipe picks the glyph).
static func of(c) -> Dictionary:
	var id := FxCatalog.champion_id(c)
	return style(id, FxCatalog.recipe("passive:" + id))


# ------------------------------------------------------------------ helpers

## A billboard sprite of `kind` under `parent` that fades with its color's
## alpha (AbilityFx.sprite, kept under the mote size cap).
## With `ink`, a dark copy is drawn first just behind it (the Lit Hull ink
## edge), so the glow still reads on pale decks; set_alpha() fades both.
static func _spr(parent: Node3D, col: Color, size: float, kind: String, pos := Vector3.ZERO, ink := true) -> MeshInstance3D:
	var sz := minf(size, AbilityFx.MAX_MOTE)
	var mi := AbilityFx.sprite(col, sz, kind, pos)
	parent.add_child(mi)
	if ink:
		var back := AbilityFx.sprite(Color(ArtDirection.INK, 0.55), sz * 1.18, kind, Vector3.ZERO)
		var bm := back.material_override as StandardMaterial3D
		bm.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
		bm.albedo_color = Color(ArtDirection.INK, 0.55)
		bm.render_priority = -1
		back.name = "Ink"
		mi.add_child(back)
	return mi


## Sets sprite `mi`'s glow to `col` at alpha `a` (and its ink, if any).
static func set_alpha(mi: MeshInstance3D, col: Color, a: float) -> void:
	a = clampf(a, 0.0, 1.0)
	(mi.material_override as StandardMaterial3D).albedo_color = Color(col.r * 1.4, col.g * 1.4, col.b * 1.4, a * 0.9)
	var back := mi.get_node_or_null("Ink") as MeshInstance3D
	if back != null:
		(back.material_override as StandardMaterial3D).albedo_color = Color(ArtDirection.INK, a * 0.55)


## A flat sprite lying on the ground plane (halos, glyph seals), not a
## billboard, so it can spin.
static func _flat(parent: Node3D, col: Color, size: float, kind: String, pos := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	q.orientation = PlaneMesh.FACE_Y
	mi.mesh = q
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_texture = AbilityFx.tex(kind)
	m.albedo_color = col
	mi.material_override = m
	mi.position = pos
	parent.add_child(mi)
	return mi


## A thin glowing rod from `a` to `b` (local to `parent`).
static func _rod(parent: Node3D, col: Color, width: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = width
	cyl.bottom_radius = width
	cyl.height = 1.0
	cyl.radial_segments = 6
	cyl.rings = 1
	cyl.cap_top = false
	cyl.cap_bottom = false
	mi.mesh = cyl
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = AbilityFx.BEAM_SHADER
	m.set_shader_parameter("color", col)
	m.set_shader_parameter("scroll", 6.0)
	mi.material_override = m
	parent.add_child(mi)
	return mi


## A bar of light: a solid colored core (mixed, so it reads on pale decks)
## inside a glowing sheath. Point it with _aim(); fade it with bar_alpha().
static func _bar(parent: Node3D, col: Color, width: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = width * 0.45
	cyl.bottom_radius = width * 0.45
	cyl.height = 1.0
	cyl.radial_segments = 6
	cyl.rings = 1
	cyl.cap_top = false
	cyl.cap_bottom = false
	mi.mesh = cyl
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = col.lightened(0.2)
	mi.material_override = m
	parent.add_child(mi)
	var glow := _rod(mi, col, width / 0.45 * 0.45)
	glow.name = "Glow"
	(glow.mesh as CylinderMesh).top_radius = width
	(glow.mesh as CylinderMesh).bottom_radius = width
	return mi


## Fades bar `mi` (from _bar()) to alpha `a`.
static func bar_alpha(mi: MeshInstance3D, a: float) -> void:
	var m := mi.material_override as StandardMaterial3D
	m.albedo_color.a = clampf(a, 0.0, 1.0)
	var glow := mi.get_node_or_null("Glow") as MeshInstance3D
	if glow != null:
		(glow.material_override as ShaderMaterial).set_shader_parameter("alpha", a)


## Points rod `mi` from `a` to `b`.
static func _aim(mi: MeshInstance3D, a: Vector3, b: Vector3) -> void:
	var d := b - a
	var len := maxf(d.length(), 0.01)
	mi.position = (a + b) * 0.5
	mi.basis = AbilityFx._basis_along(d) * Basis.from_scale(Vector3(1.0, len, 1.0))


## A horizontal ring (fx_ring shader) at `pos`, `radius` wide.
static func _ring(parent: Node3D, col: Color, radius: float, pos: Vector3, width := 0.08) -> ShaderMaterial:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(2, 2)
	mi.mesh = pm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = AbilityFx.RING_SHADER
	m.set_shader_parameter("color", col)
	m.set_shader_parameter("width", width)
	m.set_shader_parameter("radius", 0.9)
	m.set_shader_parameter("alpha", 0.0)
	mi.material_override = m
	mi.position = pos
	mi.scale = Vector3(radius, 1.0, radius)
	parent.add_child(mi)
	return m


## A fresnel shell (fx_bubble shader).
static func _shell(parent: Node3D, col: Color, radius: float, pos: Vector3, hex := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 1.0
	sph.height = 2.0
	sph.radial_segments = 20
	sph.rings = 10
	mi.mesh = sph
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = AbilityFx.BUBBLE_SHADER
	m.set_shader_parameter("color", col)
	m.set_shader_parameter("hex", hex)
	m.set_shader_parameter("alpha", 0.0)
	mi.material_override = m
	mi.position = pos
	mi.scale = Vector3.ONE * radius
	parent.add_child(mi)
	return mi


## Runs `f` after `secs` on `root`'s clock (nothing if `root` is gone).
static func _later(root: Node3D, secs: float, f: Callable) -> void:
	var tw := root.create_tween()
	tw.tween_interval(secs)
	tw.tween_callback(f)


## Fades a sprite's material alpha from its current value to 0 over `secs`.
static func _fade_out(mi: MeshInstance3D, secs: float, delay := 0.0) -> void:
	var m := mi.material_override as StandardMaterial3D
	var tw := mi.create_tween()
	if delay > 0.0:
		tw.tween_interval(delay)
	tw.tween_property(m, "albedo_color:a", 0.0, secs).set_ease(Tween.EASE_IN)
	var back := mi.get_node_or_null("Ink") as MeshInstance3D
	if back != null:
		tw.parallel().tween_property(back.material_override, "albedo_color:a", 0.0, secs).set_ease(Tween.EASE_IN)


## A motif spec (AbilityFx.motif_spec) drawn with sprite `glyph`.
static func _glyph_spec(rec: Dictionary, glyph: String, mode: String, sc: float, accent := false) -> Dictionary:
	var s := AbilityFx.motif_spec(rec, mode, sc, accent)
	if not accent:
		# Glyph pieces are drawn solid (mixed, not added) so they read on
		# pale decks as well as dark ones; the accent sprites still glow.
		s["tex"] = glyph
		s["add"] = false
		s["col"] = rec.color
	# Moments are a Voyager's signature: draw its glyphs a size up from its
	# ability motes so the shape reads at game zoom (still under the cap).
	s["size"] = clampf(float(s["size"]) * 1.8, 0.26 * sc, AbilityFx.MAX_MOTE)
	return s


# ------------------------------------------------------------ recall channel

## The Voyager's own layer of the recall channel, riding in its RecallFx
## between the shared pad and progress ring. draw() runs every frame while
## the channel shows; `level` is how strongly it shows now (0 to 1, tests
## read it).
class Rite extends Node3D:
	var form := "beam"
	var rec: Dictionary
	var team_col := Color.WHITE
	var sc := 1.0
	var glyph := "dot"
	var level := 0.0
	var _t := 0.0
	var _rng := RandomNumberGenerator.new()
	var _sprites: Array[MeshInstance3D] = []
	var _cols: Array[Color] = []
	var _mats: Array[ShaderMaterial] = []
	var _rods: Array[MeshInstance3D] = []
	var _emit: Array[CPUParticles3D] = []
	var _spin: Node3D
	var _crown: Node3D
	var _shell: MeshInstance3D
	var _beat := 0.0
	var _arc_left := 0.0
	## False once the channel ends: what's showing fades out, nothing new starts.
	var _running := false

	func build(f: String, r: Dictionary, tc: Color, s: float, g: String) -> void:
		form = f
		rec = r
		team_col = tc
		sc = s
		glyph = g
		name = "Rite"
		_rng.seed = hash(str(r.get("key", "")))
		match form:
			"helix":
				# Two strands of glyphs winding up the body.
				for i in 16:
					_add_sprite(rec.color if i % 2 == 0 else rec.accent, 0.4 * sc)
			"orbit":
				# Glyphs circling the chest, drawing in and speeding up.
				_spin = Node3D.new()
				add_child(_spin)
				for i in 5:
					var a := i * TAU / 5.0
					var mi := VoyagerMoments._spr(_spin, rec.color, 0.45 * sc, glyph, Vector3(sin(a), 0, cos(a)))
					_sprites.append(mi)
					_cols.append(rec.color)
			"rain":
				# The Voyager's particles falling onto the pad from above.
				var s1 := VoyagerMoments._glyph_spec(rec, glyph, "aura", sc)
				s1.merge({"ring": [0.2 * sc, 1.0 * sc], "pos": Vector3(0, 3.2 * sc, 0), "dir": Vector3.DOWN,
					"spread": 4.0, "speed": 2.6 * sc, "gravity": Vector3(0, -4.0, 0), "amount": 36, "life": 0.85,
					"size": AbilityFx.MAX_MOTE * 0.85}, true)
				_emit.append(AbilityFx.particles(self, s1))
				# Splashes where it lands.
				_emit.append(AbilityFx.particles(self, {"tex": "spark", "col": rec.accent, "amount": 18, "life": 0.35,
					"ring": [0.3 * sc, 1.0 * sc], "pos": Vector3(0, 0.1, 0), "dir": Vector3.UP, "spread": 50.0,
					"speed": 2.2, "gravity": Vector3(0, -9.0, 0), "size": 0.12, "add": true}))
			"stack":
				# Rings lighting one by one up the body, like a loading bar.
				for i in 4:
					_mats.append(VoyagerMoments._ring(self, rec.color if i % 2 == 0 else rec.accent,
						(0.95 - 0.1 * i) * sc, Vector3(0, (0.25 + 0.6 * i) * sc, 0), 0.16))
			"vortex":
				# A swirl drawn in from a wide ring.
				var s2 := VoyagerMoments._glyph_spec(rec, glyph, "aura", sc)
				s2.merge({"ring": [1.5 * sc, 1.7 * sc], "pos": Vector3(0, 0.3, 0), "dir": Vector3.UP, "spread": 5.0,
					"speed": 0.6, "gravity": Vector3.ZERO, "radial": -3.5, "amount": 34, "life": 0.9, "damping": 0.0}, true)
				var p := AbilityFx.particles(self, s2)
				p.tangential_accel_min = 6.0
				p.tangential_accel_max = 6.0
				_emit.append(p)
			"pulse":
				# Sonar rings sent out from the pad, faster as it charges.
				pass
			"cage":
				# Bars of light rising around the body and leaning in.
				for i in 6:
					_rods.append(VoyagerMoments._bar(self, rec.color if i % 2 == 0 else rec.accent, 0.09 * sc))
				_mats.append(VoyagerMoments._ring(self, rec.color, 0.95 * sc, Vector3(0, 0.05, 0), 0.12))
				_mats.append(VoyagerMoments._ring(self, rec.accent, 0.7 * sc, Vector3(0, 2.0 * sc, 0), 0.12))
				_crown = get_child(get_child_count() - 1)
			"halo":
				# A large glyph seal turning over the head, with motes around it.
				_spin = Node3D.new()
				add_child(_spin)
				_spin.position = Vector3(0, 2.45 * sc, 0)
				var seal := VoyagerMoments._flat(_spin, Color(rec.color, 0.0), 1.2 * sc, glyph)
				_sprites.append(seal)
				_cols.append(rec.color)
				var rim := VoyagerMoments._flat(_spin, Color(rec.accent, 0.0), 2.0 * sc, "ring")
				_sprites.append(rim)
				_cols.append(rec.accent)
				for i in 8:
					var a := i * TAU / 8.0
					var mi := VoyagerMoments._spr(_spin, rec.accent, 0.26 * sc, glyph, Vector3(sin(a), 0, cos(a)) * 1.0 * sc)
					_sprites.append(mi)
					_cols.append(rec.accent)
			"shell":
				# A shell closing around the body.
				_shell = VoyagerMoments._shell(self, rec.color, 1.15 * sc, Vector3(0, 1.0 * sc, 0), 1.0)
				# Two inked rings, one flat and one upright, turning on the shell.
				_spin = Node3D.new()
				add_child(_spin)
				_spin.position = Vector3(0, 1.0 * sc, 0)
				# Unit rings: _spin takes the shell's scale (sc included).
				_mats.append(VoyagerMoments._ring(_spin, rec.accent, 1.0, Vector3.ZERO, 0.1))
				_mats.append(VoyagerMoments._ring(_spin, rec.color, 1.0, Vector3.ZERO, 0.1))
				(_spin.get_child(1) as Node3D).rotation.x = PI * 0.5
			"fountain":
				# A jet of the Voyager's particles thrown up from the pad.
				var s3 := VoyagerMoments._glyph_spec(rec, glyph, "aura", sc)
				s3.merge({"sphere": 0.15 * sc, "pos": Vector3(0, 0.2, 0), "dir": Vector3.UP, "spread": 14.0,
					"speed": 5.2 * sc, "gravity": Vector3(0, -9.0, 0), "amount": 40, "life": 1.1, "damping": 0.0,
					"size": AbilityFx.MAX_MOTE * 0.8}, true)
				_emit.append(AbilityFx.particles(self, s3))
				_rods.append(VoyagerMoments._bar(self, rec.accent, 0.12 * sc))
			"arcs":
				# Arcs jumping from the pad's edge to the body.
				for i in 5:
					_rods.append(VoyagerMoments._bar(self, rec.accent if i % 2 == 0 else rec.color, 0.08 * sc))
				_emit.append(AbilityFx.particles(self, {"tex": "spark", "col": rec.accent, "amount": 16, "life": 0.25,
					"sphere": 0.5 * sc, "pos": Vector3(0, 1.0 * sc, 0), "dir": Vector3.UP, "spread": 180.0,
					"speed": 3.0, "size": 0.12, "add": true}))
		draw(0.0, 0.0, 0.0)

	func _add_sprite(col: Color, size: float) -> void:
		_sprites.append(VoyagerMoments._spr(self, col, size, glyph))
		_cols.append(col)

	## Starts or stops what keeps emitting.
	func set_running(on: bool) -> void:
		_running = on
		for e in _emit:
			e.emitting = on
		if on:
			_beat = 0.0

	func draw(p: float, fade: float, delta: float) -> void:
		visible = fade > 0.0
		level = fade * (0.25 + 0.75 * p)
		if not visible:
			return
		_t += delta
		var k := level
		match form:
			"helix":
				var h := 2.3 * sc
				var n := _sprites.size() >> 1
				for i in _sprites.size():
					var strand := i % 2
					var j := i >> 1
					var y := fmod(float(j) / n * h + _t * (0.8 + 1.6 * p) * sc, h)
					var a := y * 3.2 / sc + strand * PI + _t * 1.5
					var r := (0.7 - 0.2 * y / h) * sc
					_sprites[i].position = Vector3(sin(a) * r, y + 0.1, cos(a) * r)
					_alpha(i, k * clampf(minf(y, h - y) * 3.0, 0.0, 1.0))
			"orbit":
				_spin.position = Vector3(0, (1.0 + 0.15 * sin(_t * 2.0)) * sc, 0)
				_spin.rotation.y += delta * (2.0 + 6.0 * p)
				var r := (1.0 - 0.45 * p) * sc
				for i in _sprites.size():
					var a := i * TAU / _sprites.size()
					_sprites[i].position = Vector3(sin(a) * r, 0.18 * sin(_t * 3.0 + a) * sc, cos(a) * r)
					_alpha(i, k)
			"rain", "vortex", "fountain":
				for e in _emit:
					e.speed_scale = 0.8 + 1.4 * p
				for r in _rods:
					# The fountain's jet, pulsing taller as it charges.
					var top := (0.8 + 1.6 * p + 0.2 * sin(_t * 11.0)) * sc
					VoyagerMoments._aim(r, Vector3(0, 0.05, 0), Vector3(0, top, 0))
					VoyagerMoments.bar_alpha(r, k)
			"stack":
				for i in _mats.size():
					var on := clampf((p - i / 4.0) * 4.0 + 0.35, 0.0, 1.0)
					_mats[i].set_shader_parameter("alpha", fade * (0.15 + 0.85 * on))
					_mats[i].set_shader_parameter("radius", 0.9 - 0.06 * sin(_t * 5.0 + i))
			"pulse":
				_beat -= delta
				if _running and _beat <= 0.0:
					_beat = lerpf(0.9, 0.3, p)
					_send_pulse()
			"cage":
				var hgt := (0.3 + 2.1 * p) * sc
				for i in _rods.size():
					var a := i * TAU / _rods.size() + _t * 0.6
					var foot := Vector3(sin(a), 0.05, cos(a)) * 0.95 * sc
					var top := Vector3(sin(a), 0.0, cos(a)) * (0.95 - 0.35 * p) * sc + Vector3(0, hgt, 0)
					VoyagerMoments._aim(_rods[i], foot, top)
					VoyagerMoments.bar_alpha(_rods[i], k)
				_mats[0].set_shader_parameter("alpha", fade * 0.9)
				# A crown ring rides the tops of the bars.
				var crown := _mats[1]
				crown.set_shader_parameter("alpha", k)
				var rr := (0.95 - 0.35 * p) * sc
				_crown.position.y = hgt
				_crown.scale = Vector3(rr, 1.0, rr)
			"halo":
				_spin.rotation.y += delta * (1.0 + 3.0 * p)
				_spin.scale = Vector3.ONE * (0.6 + 0.4 * p)
				for i in _sprites.size():
					_alpha(i, k)
			"shell":
				var m := _shell.material_override as ShaderMaterial
				m.set_shader_parameter("alpha", fade * (0.35 + 0.65 * p) * (1.0 + 0.15 * sin(_t * 9.0)))
				_shell.scale = Vector3.ONE * (1.15 - 0.3 * p) * sc
				_spin.scale = _shell.scale
				_spin.rotation.y += delta * (1.5 + 3.0 * p)
				for rm in _mats:
					rm.set_shader_parameter("alpha", k)
			"arcs":
				_arc_left -= delta
				if _arc_left <= 0.0:
					_arc_left = 0.07
					for i in _rods.size():
						var lit := _rng.randf() < 0.35 + 0.6 * p
						_rods[i].visible = lit
						if lit:
							var a := _rng.randf() * TAU
							var b := a + _rng.randf_range(-0.8, 0.8)
							var from := Vector3(sin(a), 0.08, cos(a)) * 1.05 * sc
							var to := Vector3(sin(b) * 0.25 * sc, _rng.randf_range(0.5, 1.8) * sc, cos(b) * 0.25 * sc)
							VoyagerMoments._aim(_rods[i], from, to)
				for r in _rods:
					VoyagerMoments.bar_alpha(r, k)

	func _alpha(i: int, a: float) -> void:
		VoyagerMoments.set_alpha(_sprites[i], _cols[i], a)

	func _send_pulse() -> void:
		var n := Node3D.new()
		add_child(n)
		AbilityFx.shock_ring(n, Vector3.ZERO, rec.color, 1.9 * sc, 0.65, 0.08)
		get_tree().create_timer(0.7, false).timeout.connect(n.queue_free)


# ---------------------------------------------------------- recall leaving

## The Voyager's own departure where it stood when its recall finished,
## under `root` (a world effect root at its feet). RecallFx.depart() adds
## the team ring and sound.
static func depart(root: Node3D, out: String, rec: Dictionary, team_col: Color, sc: float, glyph: String) -> void:
	var chest := Vector3(0, 1.0 * sc, 0)
	var light: Color = rec.color.lerp(team_col, 0.35).lightened(0.3)
	match out:
		"pillar":
			# A column of light shooting up, streaks flying up it.
			AbilityFx.pillar(root, Vector3.ZERO, light, RecallFx.BEAM_HEIGHT + 2.0, 0.9 * sc, 0.55)
			AbilityFx.flash(root, chest, rec.accent, 0.95, 0.3)
			AbilityFx.particles(root, {"tex": "spark", "col": rec.accent, "amount": 24, "life": 0.6, "speed": 11.0,
				"size": 0.12 * sc, "once": true, "ring": [0.2 * sc, 0.6 * sc], "dir": Vector3.UP, "spread": 4.0,
				"pos": Vector3(0, 0.2, 0)})
		"implode":
			# Everything drawn into the chest, then a pop.
			AbilityFx.collapse_ring(root, Vector3.ZERO, rec.color, 2.2 * sc, 0.35)
			var s := _glyph_spec(rec, glyph, "burst", sc)
			s.merge({"sphere": 1.3 * sc, "pos": chest, "speed": 0.2, "radial": -14.0, "amount": 22, "life": 0.35,
				"gravity": Vector3.ZERO, "spread": 180.0}, true)
			AbilityFx.particles(root, s)
			_later(root, 0.33, func() -> void:
				AbilityFx.flash(root, chest, rec.accent, 0.8, 0.25)
				AbilityFx.pillar(root, Vector3.ZERO, light, 4.0, 0.25 * sc, 0.3))
		"shatter":
			# The silhouette breaking into its glyphs, flung outward.
			AbilityFx.flash(root, chest, rec.accent, 0.9, 0.22)
			var s := _glyph_spec(rec, glyph, "burst", sc)
			s.merge({"sphere": 0.4 * sc, "pos": chest, "speed": 6.0 * sc, "amount": 26, "life": 0.6,
				"gravity": Vector3(0, -6.0, 0), "spread": 180.0, "spin": true}, true)
			AbilityFx.particles(root, s)
			AbilityFx.nova(root, chest, rec.color, 1.2 * sc, 0.3, 1.0)
		"sink":
			# Down through the deck: the pad flares and everything drops in.
			AbilityFx.ground_flash(root, rec, 1.8 * sc, team_col)
			var s := _glyph_spec(rec, glyph, "burst", sc)
			s.merge({"ring": [0.3 * sc, 0.7 * sc], "pos": Vector3(0, 2.0 * sc, 0), "dir": Vector3.DOWN, "spread": 6.0,
				"speed": 7.0 * sc, "gravity": Vector3(0, -10.0, 0), "amount": 22, "life": 0.4}, true)
			s.erase("sphere")
			AbilityFx.particles(root, s)
			AbilityFx.collapse_ring(root, Vector3.ZERO, rec.accent, 1.4 * sc, 0.45)
		"launch":
			# A bright glyph rocketing into the sky with a trail.
			var head := Node3D.new()
			root.add_child(head)
			head.position = chest
			_spr(head, rec.accent, 0.45, glyph)
			var t := _glyph_spec(rec, glyph, "trail", sc, true)
			t.merge({"amount": 30, "life": 0.45}, true)
			AbilityFx.particles(head, t)
			var tw := head.create_tween()
			tw.tween_property(head, "position:y", 14.0, 0.5).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
			AbilityFx.flash(root, chest, rec.color, 0.8, 0.2)
			AbilityFx.burst(root, Vector3(0, 0.2, 0), rec, 0.6 * sc)
		"bloom":
			# A flat ring of glyphs opening out across the ground.
			var s := _glyph_spec(rec, glyph, "burst", sc)
			s.merge({"ring": [0.3 * sc, 0.35 * sc], "pos": Vector3(0, 0.5 * sc, 0), "dir": Vector3.UP, "spread": 2.0,
				"speed": 0.3, "radial": 18.0, "damping": 9.0, "gravity": Vector3.ZERO, "amount": 24, "life": 0.7}, true)
			s.erase("sphere")
			AbilityFx.particles(root, s)
			AbilityFx.wings(root, rec, sc)
			AbilityFx.shock_ring(root, Vector3.ZERO, rec.color, 2.4 * sc, 0.5)
		"fold":
			# A shell folds flat into a seal on the ground, which fades.
			var sh := _shell(root, rec.color, 0.9 * sc, chest, 1.0)
			var m := sh.material_override as ShaderMaterial
			m.set_shader_parameter("alpha", 0.9)
			var tw := sh.create_tween().set_parallel()
			tw.tween_property(sh, "scale", Vector3(1.6 * sc, 0.02, 1.6 * sc), 0.3).set_ease(Tween.EASE_IN)
			tw.tween_property(sh, "position:y", 0.1, 0.3).set_ease(Tween.EASE_IN)
			var seal := _flat(root, Color(rec.accent, 0.0), 2.0 * sc, glyph, Vector3(0, 0.1, 0))
			var sm := seal.material_override as StandardMaterial3D
			var tw2 := seal.create_tween()
			tw2.tween_interval(0.25)
			tw2.tween_property(sm, "albedo_color:a", 0.9, 0.08)
			tw2.tween_property(sm, "albedo_color:a", 0.0, 0.7)
			_later(root, 0.3, func() -> void: sh.visible = false)
		_:
			# "blink": gone in a flash, a crown of glyphs left hanging.
			AbilityFx.flash(root, chest, rec.accent, 1.0, 0.18)
			AbilityFx.nova(root, chest, rec.color, 1.0 * sc, 0.25, 1.0)
			var s := _glyph_spec(rec, glyph, "aura", sc)
			s.merge({"ring": [0.5 * sc, 0.55 * sc], "pos": Vector3(0, 2.0 * sc, 0), "speed": 0.2, "once": true,
				"amount": 12, "life": 0.8, "gravity": Vector3.ZERO}, true)
			var p := AbilityFx.particles(root, s)
			p.tangential_accel_min = 4.0
			p.tangential_accel_max = 4.0


# -------------------------------------------------------------------- death

## Champion `c` died where the viewer could see it: its own death effect.
## Beat one plays as it falls, beat two as its body vanishes (BODY_GONE).
static func death(c) -> void:
	if c == null or not is_instance_valid(c) or not c.is_inside_tree() or not AbilityFx.enabled():
		return
	var st := of(c)
	var id := FxCatalog.champion_id(c)
	var rec := FxCatalog.recipe("passive:" + id)
	var sc := AbilityFx._scale(c)
	var root := AbilityFx.spawn_root(c.global_position, BODY_GONE + 1.6)
	if root == null:
		return
	root.name = "VoyagerDeath"
	root.set_meta("death", st.death)
	var tc := Game.team_color(c.team)
	# Shared: the team's lit ring collapsing at the feet and a spill of team
	# sparks, so whose Voyager fell reads at once.
	AbilityFx.collapse_ring(root, Vector3.ZERO, tc, 1.1 * sc, 0.4, 0.1)
	AbilityFx.particles(root, {"tex": "spark", "col": tc.lightened(0.15), "once": true, "amount": 12, "life": 0.55,
		"sphere": 0.25 * sc, "pos": Vector3(0, 1.0 * sc, 0), "dir": Vector3.UP, "spread": 70.0, "speed": 3.0 * sc,
		"gravity": Vector3(0, -7.0, 0), "size": 0.1, "add": true})
	death_beats(root, st.death, rec, tc, sc, st.glyph, ArtDirection.paint(id, tc))


## The two beats of death `form` under `root` (at the Voyager's feet).
## `hull` is the Voyager's paint, for falling body pieces.
static func death_beats(root: Node3D, form: String, rec: Dictionary, tc: Color, sc: float, glyph: String, hull: Color) -> void:
	var chest := Vector3(0, 1.0 * sc, 0)
	var g := _glyph_spec(rec, glyph, "burst", sc)
	match form:
		"shatter":
			AbilityFx.particles(root, {"tex": "spark", "col": rec.accent, "once": true, "amount": 12, "life": 0.5,
				"sphere": 0.25 * sc, "pos": chest, "dir": Vector3.UP, "spread": 70.0, "speed": 3.0 * sc,
				"gravity": Vector3(0, -7.0, 0), "size": 0.1, "add": true})
			_later(root, BODY_GONE, func() -> void:
				g.merge({"sphere": 0.45 * sc, "pos": Vector3(0, 0.5 * sc, 0), "speed": 5.0 * sc, "amount": 22,
					"gravity": Vector3(0, -9.0, 0), "life": 0.8, "spin": true}, true)
				AbilityFx.particles(root, g)
				AbilityFx.particles(root, {"tex": "shard", "col": hull.darkened(0.25), "once": true, "amount": 12, "life": 0.9,
					"sphere": 0.4 * sc, "pos": Vector3(0, 0.4 * sc, 0), "dir": Vector3.UP, "spread": 60.0, "speed": 3.5 * sc,
					"gravity": Vector3(0, -10.0, 0), "size": 0.28 * sc, "add": false, "spin": true})
				AbilityFx.flash(root, Vector3(0, 0.5 * sc, 0), rec.accent, 0.7, 0.2))
		"implode":
			AbilityFx.collapse_ring(root, Vector3.ZERO, rec.color, 1.8 * sc, 0.6, 0.08)
			_later(root, BODY_GONE, func() -> void:
				g.merge({"sphere": 1.4 * sc, "pos": Vector3(0, 0.5 * sc, 0), "speed": 0.2, "radial": -12.0,
					"amount": 24, "life": 0.4, "gravity": Vector3.ZERO}, true)
				AbilityFx.particles(root, g)
				var sh := _shell(root, Color(rec.color.darkened(0.5)), 1.2 * sc, Vector3(0, 0.5 * sc, 0), 0.0)
				var m := sh.material_override as ShaderMaterial
				m.set_shader_parameter("alpha", 0.8)
				sh.create_tween().tween_property(sh, "scale", Vector3.ONE * 0.05, 0.4).set_ease(Tween.EASE_IN)
				_later(root, 0.4, func() -> void:
					sh.visible = false
					AbilityFx.flash(root, Vector3(0, 0.5 * sc, 0), rec.accent, 0.6, 0.2)))
		"burnout":
			AbilityFx.particles(root, {"tex": "dot", "col": rec.accent, "once": true, "amount": 16, "life": 1.0,
				"sphere": 0.3 * sc, "pos": chest, "dir": Vector3.UP, "spread": 30.0, "speed": 2.4 * sc,
				"gravity": Vector3(0, 1.2, 0), "size": 0.09, "add": true})
			_later(root, BODY_GONE, func() -> void:
				AbilityFx.particles(root, {"tex": "smoke", "col": Color(ArtDirection.INK, 0.6), "once": true, "amount": 8,
					"life": 1.4, "box": Vector3(0.4, 0.1, 0.4) * sc, "pos": Vector3(0, 0.3, 0), "dir": Vector3.UP,
					"spread": 12.0, "speed": 1.4, "grow": 1.6, "size": 0.45, "add": false})
				g.merge({"box": Vector3(0.5, 0.2, 0.5) * sc, "pos": Vector3(0, 0.3, 0), "dir": Vector3.UP, "spread": 20.0,
					"speed": 2.2 * sc, "gravity": Vector3(0, 1.5, 0), "amount": 20, "life": 1.1}, true)
				AbilityFx.particles(root, g)
				AbilityFx.particles(root, {"tex": "dot", "col": Color(hull.darkened(0.5), 0.8), "once": true, "amount": 14,
					"life": 1.2, "box": Vector3(0.5, 0.1, 0.5) * sc, "pos": Vector3(0, 1.6 * sc, 0), "dir": Vector3.DOWN,
					"spread": 30.0, "speed": 0.4, "gravity": Vector3(0, -1.2, 0), "size": 0.06, "add": false}))
		"short":
			Jitter.make(root, "arcs", rec, sc, glyph, BODY_GONE)
			var sputter := AbilityFx.particles(root, {"tex": "spark", "col": rec.accent, "amount": 8, "life": 0.3,
				"sphere": 0.35 * sc, "pos": chest, "dir": Vector3.UP, "spread": 120.0, "speed": 2.5,
				"gravity": Vector3(0, -8.0, 0), "size": 0.07, "add": true})
			_later(root, BODY_GONE, func() -> void:
				sputter.emitting = false
				AbilityFx.particles(root, {"tex": "spark", "col": rec.accent, "once": true, "amount": 24, "life": 0.45,
					"sphere": 0.3 * sc, "pos": Vector3(0, 0.5 * sc, 0), "dir": Vector3.UP, "spread": 90.0,
					"speed": 6.0 * sc, "gravity": Vector3(0, -9.0, 0), "size": 0.1, "add": true})
				AbilityFx.particles(root, {"tex": "smoke", "col": Color(ArtDirection.INK, 0.55), "once": true, "amount": 5,
					"life": 1.0, "sphere": 0.3 * sc, "pos": Vector3(0, 0.4 * sc, 0), "dir": Vector3.UP, "spread": 25.0,
					"speed": 0.7, "grow": 1.5, "size": 0.4, "add": false})
				AbilityFx.flash(root, Vector3(0, 0.5 * sc, 0), rec.color, 0.6, 0.15))
		"ascend":
			var m := _glyph_spec(rec, glyph, "aura", sc, true)
			m.merge({"once": true, "amount": 10, "pos": Vector3(0, 0.3, 0)}, true)
			AbilityFx.particles(root, m)
			_later(root, BODY_GONE, func() -> void:
				var soul := Node3D.new()
				root.add_child(soul)
				soul.position = Vector3(0, 0.6 * sc, 0)
				var core := _spr(soul, rec.accent, 0.45, glyph)
				var t := _glyph_spec(rec, glyph, "trail", sc)
				t.merge({"amount": 20, "life": 0.6}, true)
				AbilityFx.particles(soul, t)
				soul.create_tween().tween_property(soul, "position:y", 4.8 * sc, 1.2).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
				_fade_out(core, 0.6, 0.6)
				AbilityFx.shock_ring(root, Vector3.ZERO, rec.color, 1.4 * sc, 0.5))
		"freeze":
			var frost := AbilityFx.ground_decal(root, Vector3.ZERO, rec, 1.5 * sc, rec.accent, "cracks")
			frost.set_shader_parameter("fade", 0.0)
			var tw := root.create_tween()
			tw.tween_method(func(v: float) -> void: frost.set_shader_parameter("fade", v), 0.0, 0.9, 0.4)
			tw.tween_interval(BODY_GONE - 0.2)
			tw.tween_method(func(v: float) -> void: frost.set_shader_parameter("fade", v), 0.9, 0.0, 1.2)
			_later(root, BODY_GONE, func() -> void:
				g.merge({"sphere": 0.4 * sc, "pos": Vector3(0, 0.6 * sc, 0), "speed": 4.0 * sc, "amount": 20,
					"gravity": Vector3(0, -9.0, 0), "life": 0.8, "spin": true}, true)
				AbilityFx.particles(root, g)
				AbilityFx.particles(root, {"tex": "flake", "col": rec.accent, "once": true, "amount": 14, "life": 1.2,
					"sphere": 0.6 * sc, "pos": Vector3(0, 0.8 * sc, 0), "dir": Vector3.UP, "spread": 180.0, "speed": 0.6,
					"gravity": Vector3(0, -0.8, 0), "size": 0.14, "add": true, "spin": true})
				AbilityFx.shock_ring(root, Vector3.ZERO, rec.accent, 1.6 * sc, 0.4))
		"scatter":
			var loose := g.duplicate()
			loose.merge({"amount": 6, "speed": 2.0 * sc, "life": 0.6, "pos": chest}, true)
			AbilityFx.particles(root, loose)
			_later(root, BODY_GONE, func() -> void:
				for side in [-1.0, 1.0]:
					var s := g.duplicate()
					s.erase("sphere")
					s.merge({"pos": Vector3(0.3 * side * sc, 0.6 * sc, 0), "dir": Vector3(side, 0.6, 0), "spread": 28.0,
						"amount": 14, "speed": 4.0 * sc, "life": 0.8}, true)
					AbilityFx.particles(root, s)
				AbilityFx.burst(root, Vector3(0, 0.5 * sc, 0), rec, 0.6 * sc))
		"spiral":
			var gather := _glyph_spec(rec, glyph, "aura", sc, true)
			gather.merge({"ring": [0.6 * sc, 0.7 * sc], "pos": chest, "speed": 0.2, "once": true, "amount": 10,
				"life": 1.0, "gravity": Vector3.ZERO}, true)
			var gp := AbilityFx.particles(root, gather)
			gp.tangential_accel_min = 3.0
			gp.tangential_accel_max = 3.0
			_later(root, BODY_GONE, func() -> void:
				var s := _glyph_spec(rec, glyph, "aura", sc)
				s.merge({"ring": [0.55 * sc, 0.65 * sc], "pos": Vector3(0, 0.1, 0), "speed": 2.4 * sc, "spread": 3.0,
					"gravity": Vector3.ZERO, "once": true, "amount": 26, "life": 0.9}, true)
				var p := AbilityFx.particles(root, s)
				p.tangential_accel_min = 8.0
				p.tangential_accel_max = 8.0
				_later(root, 0.75, func() -> void: AbilityFx.crown(root, rec, sc)))
		"crater":
			AbilityFx.shock_ring(root, Vector3.ZERO, rec.color, 1.8 * sc, 0.45)
			AbilityFx.particles(root, {"tex": "shard", "col": hull.darkened(0.3), "once": true, "amount": 12, "life": 0.8,
				"ring": [0.3 * sc, 0.6 * sc], "pos": Vector3(0, 0.15, 0), "dir": Vector3.UP, "spread": 35.0,
				"speed": 4.0 * sc, "gravity": Vector3(0, -12.0, 0), "size": 0.24 * sc, "add": false, "spin": true})
			_later(root, BODY_GONE, func() -> void:
				var scorch := AbilityFx.ground_decal(root, Vector3.ZERO, rec, 1.3 * sc, Color(ArtDirection.INK, 0.8), "cracks")
				var tw := root.create_tween()
				tw.tween_method(func(v: float) -> void: scorch.set_shader_parameter("fade", v), 0.8, 0.0, 1.5).set_ease(Tween.EASE_IN)
				AbilityFx.particles(root, {"tex": "smoke", "col": Color(ArtDirection.INK, 0.5), "once": true, "amount": 8,
					"life": 1.0, "ring": [0.4 * sc, 0.5 * sc], "pos": Vector3(0, 0.15, 0), "dir": Vector3.UP, "spread": 10.0,
					"speed": 0.3, "radial": 3.0, "grow": 1.6, "size": 0.4, "add": false})
				g.merge({"sphere": 0.3 * sc, "pos": Vector3(0, 0.3, 0), "amount": 14, "life": 0.6}, true)
				AbilityFx.particles(root, g))
		"detonate":
			AbilityFx.particles(root, {"tex": "spark", "col": rec.accent, "once": false, "amount": 10, "life": 0.3,
				"sphere": 0.3 * sc, "pos": chest, "dir": Vector3.UP, "spread": 180.0, "speed": 1.5, "size": 0.08, "add": true})
			_later(root, BODY_GONE, func() -> void:
				for p in root.get_children():
					if p is CPUParticles3D and not p.one_shot:
						p.emitting = false
				AbilityFx.nova(root, Vector3(0, 0.6 * sc, 0), rec.color, 1.6 * sc, 0.35)
				AbilityFx.flash(root, Vector3(0, 0.6 * sc, 0), rec.accent, 1.0, 0.25)
				AbilityFx.shock_ring(root, Vector3.ZERO, rec.accent, 2.4 * sc, 0.45)
				AbilityFx.pillar(root, Vector3.ZERO, rec.color, 3.0 * sc, 0.5 * sc, 0.35)
				AbilityFx.particles(root, {"tex": "shard", "col": hull.darkened(0.25), "once": true, "amount": 14, "life": 0.9,
					"sphere": 0.4 * sc, "pos": Vector3(0, 0.5 * sc, 0), "dir": Vector3.UP, "spread": 70.0, "speed": 5.5 * sc,
					"gravity": Vector3(0, -11.0, 0), "size": 0.26 * sc, "add": false, "spin": true}))
		"glitch":
			Jitter.make(root, "glitch", rec, sc, glyph, BODY_GONE)
			AbilityFx.particles(root, {"tex": "square", "col": rec.accent, "once": true, "amount": 8, "life": 0.25,
				"box": Vector3(0.4, 0.7, 0.4) * sc, "pos": chest, "speed": 0.0, "size": 0.1, "add": true})
			_later(root, BODY_GONE, func() -> void:
				AbilityFx.particles(root, {"tex": "square", "col": rec.color, "once": true, "amount": 22, "life": 0.35,
					"box": Vector3(0.45, 0.9, 0.45) * sc, "pos": Vector3(0, 0.9 * sc, 0), "dir": Vector3.UP, "spread": 180.0,
					"speed": 0.6, "size": 0.12, "add": true})
				AbilityFx.particles(root, {"tex": "frame", "col": rec.accent, "once": true, "amount": 6, "life": 0.3,
					"box": Vector3(0.4, 0.8, 0.4) * sc, "pos": Vector3(0, 0.9 * sc, 0), "speed": 0.0, "size": 0.3, "add": true}))
		"dissolve":
			# The body streams away on a wind, the whole time it falls.
			var s := _glyph_spec(rec, glyph, "trail", sc)
			s.merge({"world": true, "box": Vector3(0.35, 0.6, 0.35) * sc, "pos": Vector3(0, 0.7 * sc, 0),
				"dir": Vector3(1, 0.5, 0.3), "spread": 20.0, "speed": 1.8 * sc, "gravity": Vector3(0, 0.4, 0),
				"amount": 26, "life": 1.0, "damping": 0.3}, true)
			var stream := AbilityFx.particles(root, s)
			_later(root, BODY_GONE, func() -> void:
				stream.emitting = false
				var puff := g.duplicate()
				puff.merge({"box": Vector3(0.3, 0.3, 0.3) * sc, "pos": Vector3(0, 0.4 * sc, 0), "dir": Vector3(1, 0.4, 0.3),
					"spread": 35.0, "speed": 2.6 * sc, "amount": 18, "life": 0.8, "gravity": Vector3(0, 0.4, 0)}, true)
				puff.erase("sphere")
				AbilityFx.particles(root, puff))
		"eclipse":
			# The light draining in toward the body before it goes dark.
			var drain := _glyph_spec(rec, glyph, "burst", sc, true)
			drain.merge({"sphere": 1.0 * sc, "pos": chest, "speed": 0.1, "radial": -4.0, "amount": 10, "life": 0.7,
				"gravity": Vector3.ZERO}, true)
			AbilityFx.particles(root, drain)
			_later(root, BODY_GONE - 0.35, func() -> void:
				var disc := Node3D.new()
				root.add_child(disc)
				disc.position = Vector3(0, 0.7 * sc, 0)
				var dark := AbilityFx.particles(disc, {"tex": "dot", "col": Color(ArtDirection.INK, 0.9), "once": true,
					"amount": 1, "life": 0.6, "speed": 0.0, "size": 0.45, "grow": 1.6, "add": false})
				dark.name = "EclipseDisc"
				AbilityFx.particles(disc, {"tex": "ring", "col": rec.accent, "once": true, "amount": 1, "life": 0.6,
					"speed": 0.0, "size": 0.45, "grow": 1.6, "add": true})
				_later(root, 0.35, func() -> void:
					AbilityFx.shock_ring(root, Vector3.ZERO, rec.accent, 1.8 * sc, 0.4)
					var s := g.duplicate()
					s.merge({"ring": [0.5 * sc, 0.6 * sc], "pos": Vector3(0, 0.7 * sc, 0), "ring_axis": Vector3.FORWARD,
						"radial": 6.0, "speed": 0.5, "amount": 16, "life": 0.5, "gravity": Vector3.ZERO}, true)
					s.erase("sphere")
					AbilityFx.particles(root, s)))
		"beacon":
			AbilityFx.particles(root, {"tex": "dot", "col": rec.accent, "once": true, "amount": 8, "life": 0.7,
				"sphere": 0.2 * sc, "pos": chest, "dir": Vector3.UP, "spread": 20.0, "speed": 1.6, "size": 0.08, "add": true})
			_later(root, BODY_GONE, func() -> void:
				AbilityFx.pillar(root, Vector3.ZERO, rec.color.lerp(tc, 0.3), 8.0, 0.3 * sc, 0.7)
				AbilityFx.particles(root, {"tex": glyph, "col": rec.accent, "once": true, "amount": 10, "life": 0.7,
					"ring": [0.1 * sc, 0.3 * sc], "pos": Vector3(0, 0.3, 0), "dir": Vector3.UP, "spread": 3.0,
					"speed": 9.0, "size": 0.18, "add": true})
				AbilityFx.flash(root, Vector3(0, 0.4 * sc, 0), rec.accent, 0.6, 0.2))
		_:
			death_beats(root, "shatter", rec, tc, sc, glyph, hull)


## A short-lived node that keeps moving its children at random: arcs
## crackling over a shorting body, or glitch frames jumping around it.
class Jitter extends Node3D:
	var kind := "arcs"
	var sc := 1.0
	var left := 1.0
	var _every := 0.06
	var _next := 0.0
	var _rng := RandomNumberGenerator.new()
	var _parts: Array[MeshInstance3D] = []

	static func make(root: Node3D, k: String, rec: Dictionary, s: float, glyph: String, secs: float) -> Jitter:
		var j := Jitter.new()
		j.name = "Jitter"
		j.kind = k
		j.sc = s
		j.left = secs
		j._rng.randomize()
		root.add_child(j)
		var count := 3 if k == "arcs" else 5
		for i in count:
			var col: Color = rec.accent if i % 2 == 0 else rec.color
			if k == "arcs":
				j._parts.append(VoyagerMoments._bar(j, col, 0.06 * s))
			else:
				j._parts.append(VoyagerMoments._spr(j, Color(col, 0.9), 0.42 * s, "frame" if i % 2 == 0 else glyph))
		return j

	func _process(delta: float) -> void:
		left -= delta
		if left <= 0.0:
			queue_free()
			return
		_next -= delta
		if _next > 0.0:
			return
		_next = _every
		# The body sinks as it falls, so the jitter drifts down with it.
		var top := (1.7 - 1.1 * clampf(1.0 - left / VoyagerMoments.BODY_GONE, 0.0, 1.0)) * sc
		for p in _parts:
			p.visible = _rng.randf() < 0.7
			if not p.visible:
				continue
			if kind == "arcs":
				var a := Vector3(_rng.randf_range(-0.4, 0.4), _rng.randf_range(0.2, top), _rng.randf_range(-0.4, 0.4)) * Vector3(sc, 1, sc)
				var b := a + Vector3(_rng.randf_range(-0.5, 0.5), _rng.randf_range(-0.4, 0.4), _rng.randf_range(-0.5, 0.5)) * sc
				VoyagerMoments._aim(p, a, b)
			else:
				p.position = Vector3(_rng.randf_range(-0.5, 0.5) * sc, _rng.randf_range(0.2, top), _rng.randf_range(-0.5, 0.5) * sc)
