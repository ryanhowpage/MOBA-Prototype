class_name ArtDirection
extends RefCounted
## The "Lit Hull" art direction (visual overhaul, Dec 2026): faction is paint,
## team is light. Voyager bodies wear matte paint from their faction's palette
## with a dark ink outline; team color only appears as light (the ground ring
## under each Voyager, one glowing strip, bars, beams and ability edges); glow
## is kept small on bodies so abilities read first. Presentation only.
##
## Value ladder, darkest to brightest: space and fog, walls and blocks, deck
## and jungle floor, lanes, Voyager bodies, team markers, ability effects.
##
## Factions are the 12 groups of the Faction Codex. Each has a paint (main
## body), a trim (joints, frames, undersuits) and an accent, plus how rounded
## its box parts are (0 sharp, 0.45 soft, 0.9 round). Large paint areas stay
## clear of the team hues, which is why Ouros is graphite and not blue.

## Faction id -> [paint, trim, accent, roundness].
const FACTIONS := {
	"home": [Color("D9D2C3"), Color("4A5160"), Color("F2B23A"), 0.45],       # The Star Command
	"celestial": [Color("C9A45C"), Color("2E2A3A"), Color("F6E3A1"), 0.45],  # The Scions of Time
	"fire": [Color("8C5A3C"), Color("2B2522"), Color("FFB347"), 0.45],       # The Solar Tribe
	"light": [Color("E6EEF2"), Color("7FA7B8"), Color("BFF3FF"), 0.45],      # Halcyon
	"officers": [Color("5E6B4E"), Color("2F3529"), Color("D8C48A"), 0.3],    # Castellan
	"industry": [Color("C98B1E"), Color("3B3835"), Color("E9E2D0"), 0.2],    # Kestrel
	"gravity": [Color("555D75"), Color("1C1F29"), Color("E8ECF4"), 0.45],    # Ouros
	"ice": [Color("CFE3EE"), Color("5B6B78"), Color("9FD9F5"), 0.9],         # Nivalis
	"signals": [Color("3F6359"), Color("1A2422"), Color("B6F0D8"), 0.45],    # The Lattice
	"pilots": [Color("C76A9A"), Color("2C2833"), Color("FFD166"), 0.45],     # Corsa
	"robes": [Color("7E8F4A"), Color("4A3B2C"), Color("E8D9A8"), 0.9],       # Aylum
	"nebula": [Color("5E4A82"), Color("1C1626"), Color("B48CFF"), 0.9],      # Vael
}

## Voyager model id (file name in data/ and entities/models/) -> faction id.
## Follows the Faction Codex member lists; Voyagers newer than the Codex use
## their data faction or their model's description.
const VOYAGERS := {
	"astronaut": "home", "capcom": "home", "summit": "home", "bivouac": "home", "rover": "home",
	"epoch": "celestial", "solstice": "celestial", "equinox": "celestial", "orrery": "celestial",
	"corona": "celestial", "umbra": "celestial", "tachyon": "celestial",
	"tardigrade": "home",
	"flashpoint": "fire", "perihelion": "fire", "cinder": "fire", "drogue": "fire", "crucible": "fire",
	"cordon": "light", "albedo": "light", "photon": "light", "lodestar": "light", "meridian": "light",
	"cadence": "light", "vela": "light", "coupler": "light", "hawser": "light",
	"keel": "officers", "vesper": "officers", "lagrange": "officers", "payload": "officers",
	"broadside": "officers",
	"rivet": "industry", "shear": "industry", "drydock": "industry", "regolith": "industry",
	"breach": "industry", "bulkhead": "industry", "ballast": "industry", "salvor": "industry",
	"truss": "industry", "klaxon": "industry", "torque": "industry",
	"magnetar": "gravity", "monolith": "gravity", "ferrite": "gravity", "accretor": "gravity",
	"coil": "gravity", "kessler": "gravity", "roche": "gravity", "quasar": "gravity",
	"oort": "ice", "comet": "ice", "rime": "ice", "gyre": "ice", "geyser": "ice",
	"chorus": "signals", "ansible": "signals", "lumen": "signals", "ion": "signals",
	"kite": "signals", "corvid": "signals",
	"beepis": "pilots", "redshift": "pilots", "strafe": "pilots", "parsec": "pilots",
	"goobler": "pilots", "pickler": "pilots", "sharkbite": "pilots", "stowaway": "pilots",
	"bloom": "robes", "drone_druid": "robes", "mirage": "robes",
	"wane": "nebula", "hush": "nebula", "null": "nebula", "glass": "nebula", "sable": "nebula",
	"vigil": "nebula", "spall": "nebula", "zerus": "nebula",
	"sapper": "pilots", "gemini": "home", "airlock": "industry", "launchpad": "home", "flyby": "light", "infall": "gravity",
	"compactor": "industry", "hoo_ahn": "light",
	"matriarch": "nebula",
	"wingman": "pilots",
	"torpor": "ice",
	"maser": "light",
	"retrograde": "celestial",
	"wiretap": "signals",
	"stoker": "fire",
	"knell": "robes",
}

## Voyagers with their own hand-picked palette instead of the faction's
## (Ryan's Dec 19 redo list): [paint, trim, accent, roundness, second paint].
## The paint is used as is (no lean toward the spell hue); the second paint
## is for the model's own two-tone parts (see ChampionModel.paint2()).
const OWN := {
	# Corsa racing livery: bone-white suit, magenta armor, graphite, gold.
	"parsec": [Color("DCD6CC"), Color("2C2833"), Color("FFD166"), 0.45, Color("B8457E")],
	# Cryo survivor: frost-teal quilted suit, white pod shell, hazard orange.
	"rime": [Color("8DB3BC"), Color("3A4652"), Color("C8662C"), 0.9, Color("E6EEF0")],
	# Botanist: linen robe under a terracotta work coat, walnut leather, blossom.
	"bloom": [Color("D8C9A2"), Color("4E3A2A"), Color("F29BBE"), 0.9, Color("B0613F")],
	# Skimmer pilot: sun-worn khaki canvas suit, rust patches; violet dust.
	"zerus": [Color("A8916A"), Color("2A2530"), Color("B48CFF"), 0.9, Color("B8643A")],
	# Dec 19 touch-up batch (19 Voyagers).
	# Vael: each its own scheme instead of one shared flat purple.
	"glass": [Color("4A4858"), Color("1E1C26"), Color("C9A8FF"), 0.9, Color("6FC2B4")],    # smoked glass, iridescent teal
	"hush": [Color("6C6662"), Color("231F27"), Color("B48CFF"), 0.9, Color("D3CBBE")],     # warm-gray wraps, bone
	"null": [Color("34414A"), Color("16161F"), Color("B48CFF"), 0.9, Color("C9CEDF")],     # void slate, silver
	"sable": [Color("5A4A42"), Color("1E1A18"), Color("B48CFF"), 0.9, Color("BC9A62")],    # sable brown coat, brass
	"spall": [Color("8C7C68"), Color("2A2530"), Color("B48CFF"), 0.9, Color("9A7ACF")],    # stone ochre, lilac shards
	"vigil": [Color("3F6E78"), Color("1A2124"), Color("B48CFF"), 0.9, Color("E2DCCB")],    # deep teal, ivory
	"wane": [Color("B6B2CC"), Color("2E2C44"), Color("B48CFF"), 0.9, Color("3E3D63")],     # moon-silver robe, midnight
	# Flat single-color bodies.
	"beepis": [Color("E6E2DC"), Color("2C2833"), Color("FFD166"), 0.45, Color("3FA7A0")],  # white, teal panels
	"redshift": [Color("45404A"), Color("1E1B22"), Color("FFD166"), 0.45, Color("D9733B")], # charcoal, ember orange
	"kite": [Color("C4B596"), Color("2A2E2C"), Color("B6F0D8"), 0.45, Color("3F7A66")],    # sand, jade
	"kessler": [Color("5E5B55"), Color("1F2229"), Color("E8ECF4"), 0.45, Color("C46A2E")],  # gunmetal, debris orange
	"payload": [Color("ABA27D"), Color("2F3529"), Color("D8C48A"), 0.3, Color("4F5B3A")],  # khaki, olive drab
	"coil": [Color("57514B"), Color("1C1F29"), Color("E8ECF4"), 0.45, Color("B8733A")],     # bronze graphite, copper
	# Celestial beige: two tones with more contrast.
	"equinox": [Color("E4DCCB"), Color("2E2A3A"), Color("F6E3A1"), 0.45, Color("33395C")],  # day ivory, night blue-black
	"umbra": [Color("45414C"), Color("1E1B24"), Color("F6E3A1"), 0.45, Color("C9A45C")],    # eclipse charcoal, corona gold
	"tachyon": [Color("E2E4E8"), Color("2E2A3A"), Color("F6E3A1"), 0.45, Color("6D4BC8")],  # white, violet streaks
	"tardigrade": [Color("6F8C34"), Color("2B2420"), Color("E9DCB4"), 0.9, Color("C4561A")],  # moss hide, claw ivory, harness orange
	# Bodies that used to sit too close to a team color.
	"klaxon": [Color("43454C"), Color("1C1D21"), Color("FFB347"), 0.2, Color("E0A030")],    # graphite, amber hazard
	"hawser": [Color("B59B6E"), Color("2A2722"), Color("9FE6E0"), 0.45, Color("2F6B66")],   # rope tan, sea green
	"sharkbite": [Color("8A949C"), Color("24282C"), Color("FFD166"), 0.45, Color("E4E6E8")], # shark gray, white belly
	# Kestrel crew (Ryan 12/19): no longer all the same mustard yellow.
	"rivet": [Color("6D6B64"), Color("2A2826"), Color("F2C230"), 0.2, Color("D9A62A")],    # warm steel, hazard yellow
	"shear": [Color("6B4B35"), Color("2B2522"), Color("FFB347"), 0.2, Color("B79A6E")],    # leather apron, tan canvas
	"drydock": [Color("6A6B3E"), Color("24251A"), Color("E9E2D0"), 0.2, Color("D8CFB4")],  # olive drab, cream
	"regolith": [Color("8A5A3C"), Color("2E2420"), Color("E9E2D0"), 0.25, Color("8F8D86")], # rust ore, rock gray
	"breach": [Color("3C3C3F"), Color("1A1A1C"), Color("F2C230"), 0.2, Color("E0B030")],   # charcoal, hazard yellow
	"bulkhead": [Color("8E8C86"), Color("2C2B29"), Color("E9E2D0"), 0.15, Color("E07A2E")], # concrete, safety orange
	"ballast": [Color("8E7040"), Color("2E2A26"), Color("E9E2D0"), 0.25, Color("3C3A38")],  # bronze, cast iron
	"salvor": [Color("5E8C82"), Color("1F2A28"), Color("E9E2D0"), 0.3, Color("B8733A")],    # patina, copper
	"truss": [Color("E4E1D8"), Color("2A2C30"), Color("FFB000"), 0.35, Color("6E7782")],    # site white, steel
	# Comet: dark rock-ice nucleus under a frost crust, cyan coma.
	"comet": [Color("4A586C"), Color("2B3440"), Color("9FF0FF"), 0.9, Color("DDF2FA")],
	# The batch of five that follows the Delta Cup.
	"sapper": [Color("C8662C"), Color("231F1D"), Color("F2C230"), 0.45, Color("3B342F")],    # burnt orange, soot, warning tape
	"gemini": [Color("E2DFD6"), Color("2A2F3B"), Color("FFD166"), 0.45, Color("33497A")],    # capsule white, mission navy
	"airlock": [Color("E4EAED"), Color("20252B"), Color("A8E2F5"), 0.2, Color("66798A")],    # gloss white, door steel
	"launchpad": [Color("A9A69B"), Color("292825"), Color("F2C230"), 0.2, Color("5B5852")],  # concrete, safety yellow
	"infall": [Color("5A5D66"), Color("1C1E24"), Color("FFA24A"), 0.35, Color("3A3C45")],    # black diving suit, worn plate
	"flyby": [Color("413C80"), Color("1A192B"), Color("C8C4FF"), 0.45, Color("C6CCD8")],     # deep indigo, silver
	# Batch 12.
	"compactor": [Color("BDB024"), Color("34362E"), Color("E8E4D2"), 0.2, Color("9BA0A4")],   # worn yellow-green, press steel
	# Matriarch: elephant gray, violet glass, riding blanket red.
	"matriarch": [Color("8B8794"), Color("5D5968"), Color("A8432F"), 0.9, Color("C9A6FF")],
	# Batch 12.
	"wingman": [Color("F2DFB4"), Color("2B2E35"), Color("FFB866"), 0.45, Color("C4561C")],    # racing cream, burnt orange
	"torpor": [Color("E6E2D6"), Color("3E4A52"), Color("BFF5E2"), 0.9, Color("8FCDB9")],     # moth white, slate, mint
	"broadside": [Color("2B3860"), Color("17181C"), Color("D9A441"), 0.3, Color("8E2430")],  # navy greatcoat, red lining, gold
	"maser": [Color("E6E9EA"), Color("262B31"), Color("1CC487"), 0.45, Color("FAFBF9")],     # pale suit, white panels, green piping
	"hoo_ahn": [Color("EBE4D4"), Color("33363B"), Color("E8A93C"), 0.35, Color("B98A3A")],   # white enamel over old iron, brass bands
	# The batch of twelve (December 2026).
	"retrograde": [Color("6A379E"), Color("17142A"), Color("C39A4A"), 0.45, Color("E8DFCA")],  # dark violet, ivory, brass
	"wiretap": [Color("CDB48A"), Color("16181D"), Color("B4FF7A"), 0.9, Color("7C2432")],    # trench-coat tan, cable black, wine lining
	"stoker": [Color("4B443C"), Color("1B1816"), Color("C99A4A"), 0.45, Color("B4602F")],    # soot-black heat suit, copper
	"knell": [Color("7C9064"), Color("3C2C1E"), Color("FFE3A3"), 0.9, Color("52654A")],      # sage robe, moss over-robe
}

## Surface pattern per Voyager (default "plates"); see detail_texture().
const SURFACE := {
	"parsec": "carbon", "rime": "quilt", "bloom": "linen", "zerus": "canvas", "comet": "frost",
	"glass": "hex", "hush": "linen", "null": "hex", "sable": "canvas", "spall": "brushed",
	"vigil": "brushed", "wane": "linen", "beepis": "carbon", "redshift": "carbon", "kite": "canvas",
	"kessler": "brushed", "payload": "canvas", "coil": "brushed", "equinox": "plates", "umbra": "hex",
	"tardigrade": "scale",
	"tachyon": "carbon", "klaxon": "brushed", "hawser": "canvas", "rivet": "brushed", "shear": "canvas", "drydock": "plates", "regolith": "canvas",
	"breach": "brushed", "bulkhead": "plates", "ballast": "brushed", "salvor": "brushed", "truss": "carbon",
	"sharkbite": "scale", "flashpoint": "canvas",
	"sapper": "quilt", "airlock": "plates", "launchpad": "brushed", "flyby": "carbon",
	"compactor": "brushed",
	"torpor": "frost",
	"broadside": "canvas",
	"maser": "linen",
	"hoo_ahn": "plates",
	"infall": "brushed",
	"wiretap": "canvas",
	"stoker": "canvas",
	"knell": "linen",
}
## One repeat of each pattern (m).
const SURFACE_TILE := {
	"plates": 0.72, "carbon": 0.36, "quilt": 0.42, "linen": 0.3, "canvas": 0.5, "frost": 0.6,
	"brushed": 0.6, "hex": 0.4, "scale": 0.3,
}

## Fallback for a Voyager with no faction yet.
const NEUTRAL := [Color("8A93A8"), Color("3A4152"), Color("E8ECF4"), 0.45]

## How far a Voyager's paint leans toward its own spell hue, so Voyagers of
## one faction still read apart.
const OWN_HUE := 0.22
## Ink outline width (m) and color.
const INK_WIDTH := 0.022
const INK := Color(0.03, 0.035, 0.05)
## Glow energies on bodies (they used to be 1.0 tint, 3.0 cores, 2.6 team).
const TINT_ENERGY := 0.6
const CORE_ENERGY := 2.0
const TEAM_ENERGY := 2.2
## Model-made glow parts above this energy are toned down to it (unless they
## are team strips, which stay as bright as the team edge).
const GLOW_CAP := 2.0


## Faction palette row for a Voyager model id.
static func palette(id: String) -> Array:
	if OWN.has(id):
		return OWN[id]
	var f: String = VOYAGERS.get(id, "")
	return FACTIONS.get(f, NEUTRAL)


static func faction_of(id: String) -> String:
	return VOYAGERS.get(id, "")


## Body paint for Voyager `id` whose own color is `tint`.
static func paint(id: String, tint: Color) -> Color:
	var p: Color = palette(id)[0]
	if OWN.has(id):
		return p
	return p.lerp(Color.from_hsv(tint.h, maxf(p.s, 0.25), p.v), OWN_HUE)


static func trim(id: String) -> Color:
	return palette(id)[1]


static func accent(id: String) -> Color:
	return palette(id)[2]


static func roundness(id: String) -> float:
	return palette(id)[3]


## The second paint of a Voyager with its own palette (its paint otherwise).
static func paint2(id: String, tint: Color) -> Color:
	var p := palette(id)
	return p[4] if p.size() > 4 else paint(id, tint)


static func surface(id: String) -> String:
	return SURFACE.get(id, "plates")


## Matte painted body material, with the surface detail (panel seams, plate
## shades, grime and chipped paint) so bodies are not flat color.
static func paint_mat(c: Color, kind := "plates") -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.5
	m.metallic = 0.15
	add_detail(m, kind)
	return m


## Size (m) of one repeat of the surface detail: two wide plates, one above
## the other.
const DETAIL_TILE := 0.72
## Average brightness of the detail texture; paint is raised by its inverse
## so a detailed body keeps the palette's value.
const DETAIL_MEAN := 0.9
static var _detail_tex := {}


## Lays the surface detail over a body material: a small grayscale texture
## projected on each part from its three axes (no UVs needed), which the
## paint color multiplies.
static func add_detail(m: StandardMaterial3D, kind := "plates") -> void:
	m.albedo_texture = detail_texture(kind)
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE / float(SURFACE_TILE.get(kind, DETAIL_TILE))
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var c := m.albedo_color
	m.albedo_color = Color(minf(c.r / DETAIL_MEAN, 1.0), minf(c.g / DETAIL_MEAN, 1.0), minf(c.b / DETAIL_MEAN, 1.0), c.a)


## The shared, tileable detail texture (built once): wide plates with
## their own shade, thin dark seams, soft grime and light chips along seams.
static func detail_texture(kind := "plates") -> ImageTexture:
	if not SURFACE_TILE.has(kind):
		kind = "plates"
	if _detail_tex.has(kind):
		return _detail_tex[kind]
	# Pre-drawn copies (tools/surface_art_bake) load instantly; drawing one
	# here takes a moment, so a missing file only costs a first-use hitch.
	var path := "res://art/surfaces/%s.png" % kind
	if kind != "plates" and ResourceLoader.exists(path):
		var tex: Texture2D = load(path)
		var im: Image = tex.get_image() if tex != null else null
		if im != null:
			if im.is_compressed():
				im.decompress()
			if not im.has_mipmaps():
				im.generate_mipmaps()
			_detail_tex[kind] = ImageTexture.create_from_image(im)
			return _detail_tex[kind]
	var img: Image
	match kind:
		"carbon":
			img = SurfaceArt.carbon()
		"quilt":
			img = SurfaceArt.quilt()
		"linen":
			img = SurfaceArt.linen()
		"canvas":
			img = SurfaceArt.canvas()
		"frost":
			img = SurfaceArt.frost()
		"brushed":
			img = SurfaceArt.brushed()
		"hex":
			img = SurfaceArt.hex()
		"scale":
			img = SurfaceArt.scale()
		_:
			img = _plates_image()
	img.generate_mipmaps()
	_detail_tex[kind] = ImageTexture.create_from_image(img)
	return _detail_tex[kind]


static var _plates_task := -1
static var _plates_ahead: Image


## Starts drawing the default surface on a worker thread (MatchPrefetch), so
## the first model that wears it doesn't stop to draw it.
static func prepare_plates() -> void:
	if _plates_task < 0 and _plates_ahead == null and not _detail_tex.has("plates"):
		_plates_task = WorkerThreadPool.add_task(func() -> void: _plates_ahead = _plates(), false, "Hull plates")


static func _plates_image() -> Image:
	if _plates_task >= 0:
		WorkerThreadPool.wait_for_task_completion(_plates_task)
		_plates_task = -1
	var img := _plates_ahead if _plates_ahead != null else _plates()
	_plates_ahead = null
	return img


## The default surface: wide plates with their own shade, thin dark seams,
## soft grime and light chips along seams.
static func _plates() -> Image:
	const N := 256
	const P := 128  # One plate's height.
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var tone := PackedFloat32Array()
	for k in 2:
		tone.append(rng.randf_range(-0.05, 0.05))
	var lat := PackedFloat32Array()
	for k in 16 * 16:
		lat.append(rng.randf())
	var img := Image.create(N, N, true, Image.FORMAT_L8)
	for y in N:
		var row := y / P
		for x in N:
			# Distance (px) to the nearest seam of this plate.
			var sx := mini(x, N - x)
			var sy := mini(y % P, P - y % P)
			var seam := mini(sx, sy)
			var g := wrap_noise(lat, 16, x * 16.0 / N, y * 16.0 / N) * 0.6 \
				+ wrap_noise(lat, 16, x * 4.0 / N + 3.0, y * 4.0 / N + 5.0) * 0.4
			var v := DETAIL_MEAN + tone[row] + (g - 0.5) * 0.1
			if seam < 2:
				v *= 0.5
			elif seam < 3:
				v *= 0.75
			elif seam < 9 and g > 0.68:
				v = 1.0
			img.set_pixel(x, y, Color(v, v, v))
	return img


## Value noise on an n x n lattice that wraps, so the texture tiles.
static func wrap_noise(lat: PackedFloat32Array, n: int, x: float, y: float) -> float:
	var ix := int(floor(x))
	var iy := int(floor(y))
	var fx := x - ix
	var fy := y - iy
	fx = fx * fx * (3.0 - 2.0 * fx)
	fy = fy * fy * (3.0 - 2.0 * fy)
	var x0 := posmod(ix, n)
	var x1 := posmod(ix + 1, n)
	var y0 := posmod(iy, n)
	var y1 := posmod(iy + 1, n)
	var a := lerpf(lat[y0 * n + x0], lat[y0 * n + x1], fx)
	var b := lerpf(lat[y1 * n + x0], lat[y1 * n + x1], fx)
	return lerpf(a, b, fy)


## Satin metal trim material.
static func trim_mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.4
	m.metallic = 0.5
	return m


## Adds the dark ink outline (an inverted-hull pass) to `body`.
static func add_ink(body: StandardMaterial3D, width := INK_WIDTH) -> StandardMaterial3D:
	var ink := StandardMaterial3D.new()
	ink.cull_mode = BaseMaterial3D.CULL_FRONT
	ink.grow = true
	ink.grow_amount = width
	ink.albedo_color = INK
	ink.roughness = 1.0
	body.next_pass = ink
	return ink


## Turns an existing glowing team edge (DarkRelay.add_rim) into ink.
static func ink_rim(rim: StandardMaterial3D) -> void:
	rim.emission_enabled = false
	rim.albedo_color = INK
	rim.grow_amount = minf(rim.grow_amount, INK_WIDTH)


## After a model is built: rounds its box parts, repaints bodies the model
## made itself (a dark material with a glowing team edge is a body) in the
## faction paint, turns those team edges into ink and caps bright glow parts.
## `keep` lists the shared materials setup() already styled; team-colored glow
## stays as bright as the team strips.
static func finish(model: Node3D, id: String, team: Color, tint: Color, keep: Array = []) -> void:
	var frac := roundness(id)
	var done := {}
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		if frac > 0.0 and not mi.has_meta("sharp"):
			_soften(mi, frac)
		var mat = mi.material_override
		if not (mat is StandardMaterial3D) or mat in keep or done.has(mat):
			continue
		done[mat] = true
		var sm: StandardMaterial3D = mat
		var nxt = sm.next_pass
		if nxt is StandardMaterial3D and nxt.grow and nxt.emission_enabled:
			ink_rim(nxt)
			if not sm.emission_enabled and sm.albedo_color.v < BODY_DARK:
				# The old style's dark body: give it the faction paint, keeping
				# a little of the model's own color.
				sm.albedo_color = paint(id, tint).lerp(sm.albedo_color.lightened(0.5), 0.2)
				sm.roughness = 0.5
				sm.metallic = 0.15
		if not sm.emission_enabled and sm.albedo_texture == null and sm.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED \
				and sm.shading_mode == BaseMaterial3D.SHADING_MODE_PER_PIXEL and sm.albedo_color.v >= BODY_DARK:
			add_detail(sm, surface(id))
		if sm.emission_enabled and sm.emission_energy_multiplier > GLOW_CAP and not _near(sm.emission, team):
			sm.emission_energy_multiplier = GLOW_CAP


## Bodies darker than this (HSV value) are the old near-black hulls.
const BODY_DARK := 0.32


static func _near(a: Color, b: Color) -> bool:
	return absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) < 0.25


# --- Rounded parts -------------------------------------------------------

## Rounded box meshes by size and roundness, shared by every model.
static var _round_cache := {}
## Segments along each box edge; the curve gets most of them.
const ROUND_SUBDIV := 4


static func _soften(mi: MeshInstance3D, frac: float) -> void:
	var mesh = mi.mesh
	if mesh is BoxMesh:
		var bm: BoxMesh = mesh
		var surf_mat: Material = bm.material
		mi.mesh = rounded_box(bm.size, frac)
		if surf_mat != null and mi.material_override == null:
			mi.material_override = surf_mat
	elif mesh is CylinderMesh and mesh.radial_segments < 20:
		var c: CylinderMesh = mesh.duplicate()
		c.radial_segments = 20
		mi.mesh = c
	elif mesh is SphereMesh and mesh.radial_segments < 24:
		var s: SphereMesh = mesh.duplicate()
		s.radial_segments = 24
		s.rings = maxi(s.rings, 12)
		mi.mesh = s


## A box of `size` whose edges are rounded by `frac` of half its thinnest side
## (0 sharp, 1 fully round like a capsule).
static func rounded_box(size: Vector3, frac: float) -> Mesh:
	var key := "%.3f,%.3f,%.3f|%.2f" % [size.x, size.y, size.z, frac]
	if _round_cache.has(key):
		return _round_cache[key]
	var r: float = minf(size.x, minf(size.y, size.z)) * 0.5 * clampf(frac, 0.0, 0.98)
	var bm := BoxMesh.new()
	bm.size = size
	bm.subdivide_width = ROUND_SUBDIV
	bm.subdivide_height = ROUND_SUBDIV
	bm.subdivide_depth = ROUND_SUBDIV
	var arr := bm.get_mesh_arrays()
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var norms: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var half := size * 0.5
	var inner := half - Vector3(r, r, r)
	for i in verts.size():
		var p := verts[i]
		p = Vector3(_bunch(p.x / half.x), _bunch(p.y / half.y), _bunch(p.z / half.z)) * half
		var q := p.clamp(-inner, inner)
		var d := p - q
		if d.length() > 0.00001:
			var n := d.normalized()
			verts[i] = q + n * r
			norms[i] = n
		else:
			verts[i] = p
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_TANGENT] = null
	var am := lod_mesh(arr)
	am.set_meta("box_size", size)  # Read by the blended-body bake.
	_round_cache[key] = am
	return am


## An ArrayMesh of one triangle surface with distance LODs: the game camera
## sees most parts only a few pixels wide, so far and small parts draw with a
## fraction of their triangles (the renderer picks the level by screen size).
## Headless runs (server, tests) skip the LODs: nothing is drawn there;
## `always` makes them anyway (the blended-body bake, which saves the mesh).
static func lod_mesh(arrays: Array, always := false) -> ArrayMesh:
	if not always and DisplayServer.get_name() == "headless" and not lods_when_headless:
		var plain := ArrayMesh.new()
		plain.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		return plain
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays)
	if _lods_later and not always:
		# The mesh draws at full detail until finish_lods() swaps the levels in.
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		_late_lods.append([mesh, im, WorkerThreadPool.add_task(im.generate_lods.bind(25.0, 60.0, []), false, "Mesh LODs")])
		return mesh
	im.generate_lods(25.0, 60.0, [])
	return im.get_mesh()


## Tests only: a headless run makes the distance LODs too.
static var lods_when_headless := false
static var _lods_later := false
## [mesh, its ImporterMesh, the task making its LODs] still to be finished.
static var _late_lods := []


## From now on lod_mesh() hands out its mesh at once and makes the LODs on
## worker threads, until finish_lods(). Building a match makes hundreds; the
## loading screen (MatchLoading) wraps them in this.
static func lods_later() -> void:
	_lods_later = true


## Waits for the LODs asked for since lods_later() and puts them on their
## meshes. The same ArrayMesh stays in use, so everything drawing it is updated.
static func finish_lods() -> void:
	_lods_later = false
	for late in _late_lods:
		var mesh: ArrayMesh = late[0]
		WorkerThreadPool.wait_for_task_completion(late[2])
		var mat := mesh.surface_get_material(0)
		mesh.clear_surfaces()
		(late[1] as ImporterMesh).get_mesh(mesh)
		if mat != null:
			mesh.surface_set_material(0, mat)
	_late_lods.clear()


## A cached ArrayMesh copy of a round primitive (sphere, cylinder) with
## distance LODs, for parts whose segments were raised so they look smooth.
## The copy has no material (it is shared by shape): the caller keeps the
## primitive's material on the MeshInstance3D.
static var _primitive_cache := {}
static func lod_primitive(mesh: PrimitiveMesh) -> Mesh:
	var key := mesh.get_class() + str(mesh.get_aabb()) + "|%s" % mesh.flip_faces
	if mesh is SphereMesh:
		key += "|%d,%d,%s" % [mesh.radial_segments, mesh.rings, mesh.is_hemisphere]
	elif mesh is CylinderMesh:
		key += "|%d,%d,%.3f,%.3f,%s,%s" % [mesh.radial_segments, mesh.rings, mesh.top_radius, mesh.bottom_radius, mesh.cap_top, mesh.cap_bottom]
	else:
		return mesh
	if _primitive_cache.has(key):
		return _primitive_cache[key]
	var arr := mesh.get_mesh_arrays()
	arr[Mesh.ARRAY_TANGENT] = null
	var am := lod_mesh(arr)
	_primitive_cache[key] = am
	return am


## Keeps -1, 0 and 1 in place and pulls points toward the ends, so the
## rounded edges get most of the segments.
static func _bunch(t: float) -> float:
	return signf(t) * (1.0 - pow(1.0 - minf(absf(t), 1.0), 1.8))


# --- Team ring -----------------------------------------------------------

## Ring meshes by team (blue solid, red notched, green dashed, so the teams
## read apart without relying on hue).
static var _ring_cache := {}


## The lit team ring that sits on the ground under a Voyager.
static func team_ring(team: int, col: Color, radius: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "TeamRing"
	var key := "%d|%.2f" % [team, radius]
	if not _ring_cache.has(key):
		_ring_cache[key] = _ring_mesh(team, radius)
	mi.mesh = _ring_cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = 1.5
	m.roughness = 1.0
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.position.y = 0.03
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


static func _ring_mesh(team: int, radius: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var inner := radius
	var outer := radius + 0.1
	var segs := 64
	for i in segs:
		var a0 := TAU * i / segs
		var a1 := TAU * (i + 1) / segs
		# Green (third team): dashed, every other pair of segments left out.
		if team == 2 and (i / 2) % 2 == 1:
			continue
		var o0 := outer
		var o1 := outer
		# Red: six short teeth pointing outward.
		if team == 1 and i % (segs / 6) == 0:
			o0 = outer + 0.12
			o1 = outer + 0.12
		_quad(st, a0, a1, inner, o0, o1)
	return st.commit()


static func _quad(st: SurfaceTool, a0: float, a1: float, r_in: float, o0: float, o1: float) -> void:
	var p0 := Vector3(sin(a0) * r_in, 0, cos(a0) * r_in)
	var p1 := Vector3(sin(a1) * r_in, 0, cos(a1) * r_in)
	var p2 := Vector3(sin(a1) * o1, 0, cos(a1) * o1)
	var p3 := Vector3(sin(a0) * o0, 0, cos(a0) * o0)
	for p in [p0, p2, p1, p0, p3, p2]:
		st.set_normal(Vector3.UP)
		st.add_vertex(p)
