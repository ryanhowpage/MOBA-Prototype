class_name AbilityFx
extends RefCounted
## The ability effect library: casts, projectiles, zones, impacts and buffs for
## every champion ability, passive, item active and utility spell. Presentation
## only: nothing here touches the simulation, and none of it is built on a
## headless dedicated server (see enabled()).
##
## What each ability looks like comes from its recipe (visuals/fx_catalog.gd):
## two colors, a particle motif, a ground pattern, a cast form and, for shots,
## a projectile shape. FxDirector turns cast, hit and buff events into calls
## here; Skillshot, AreaEffect and FieldEffect call dress_shot(), dress_area(),
## area_land() and dress_field() to draw themselves. Online clients get the
## same recipe keys from the server, so they draw exactly the same thing.
##
## Particles are CPUParticles3D (cheap at these counts, and they work in every
## renderer); zones, rings, shells and beams use the shaders in
## visuals/shaders/. Team color marks who owns a shot (its halo) and a lasting
## zone (its rim); damage zones keep their yellow (stuns) or orange rim so a
## telegraph always reads the same way.

const GROUND_SHADER := preload("res://visuals/shaders/fx_ground.gdshader")
const RING_SHADER := preload("res://visuals/shaders/fx_ring.gdshader")
const BUBBLE_SHADER := preload("res://visuals/shaders/fx_bubble.gdshader")
const BEAM_SHADER := preload("res://visuals/shaders/fx_beam.gdshader")

## Telegraph rims: what a zone does, whoever cast it (same as before effects).
const STUN_EDGE := Color(1.0, 0.85, 0.2)
const DAMAGE_EDGE := Color(1.0, 0.45, 0.2)
const SLOW_EDGE := Color("3FD6E8")
## Skillshot heads are drawn at least this wide, so thin shots stay visible.
const MIN_SHOT_WIDTH := 0.75

## Particle families. tex / tex2: main and accent sprite. g: gravity. size,
## life, speed: base values. spin: sprites turn. radial: pull in (<0) or push
## out. grow: end size as a multiple. dark / dark2: that sprite is drawn over
## the scene instead of added (smoke, void).
const MOTIFS := {
	"rivets": {"tex": "square", "tex2": "spark", "g": Vector3(0, -7, 0), "size": 0.12, "life": 0.8, "speed": 3.2, "spin": true},
	"petals": {"tex": "petal", "tex2": "dot", "g": Vector3(0, -0.6, 0), "size": 0.18, "life": 1.4, "speed": 1.3, "spin": true, "damping": 1.0},
	"blast": {"tex": "spark", "tex2": "smoke", "dark2": true, "g": Vector3(0, -5, 0), "size": 0.08, "life": 0.55, "speed": 5.5},
	"panels": {"tex": "frame", "tex2": "spark", "g": Vector3.ZERO, "size": 0.2, "life": 0.7, "speed": 1.6, "spin": true, "grow": 1.4},
	"notes": {"tex": "ring", "tex2": "dot", "g": Vector3(0, 0.4, 0), "size": 0.2, "life": 0.7, "speed": 0.8, "grow": 2.6},
	"magnet": {"tex": "ring", "tex2": "bolt", "g": Vector3.ZERO, "size": 0.14, "life": 0.6, "speed": 2.2, "radial": -5.0},
	"stars": {"tex": "star", "tex2": "dot", "g": Vector3(0, 0.3, 0), "size": 0.22, "life": 0.8, "speed": 1.8, "spin": true},
	"rails": {"tex": "spark", "tex2": "dot", "g": Vector3.ZERO, "size": 0.06, "life": 0.3, "speed": 7.0},
	"embers": {"tex": "dot", "tex2": "spark", "g": Vector3(0, 1.8, 0), "size": 0.1, "life": 0.9, "speed": 1.5},
	"shards": {"tex": "shard", "tex2": "spark", "g": Vector3(0, -8, 0), "size": 0.15, "life": 0.7, "speed": 3.6, "spin": true},
	"debris": {"tex": "shard", "tex2": "smoke", "dark2": true, "g": Vector3(0, -10, 0), "size": 0.2, "life": 0.9, "speed": 3.8, "spin": true},
	"arcs": {"tex": "bolt", "tex2": "spark", "g": Vector3.ZERO, "size": 0.32, "life": 0.16, "speed": 2.0, "spin": true},
	"hexes": {"tex": "hex", "tex2": "dot", "g": Vector3(0, 0.6, 0), "size": 0.22, "life": 0.7, "speed": 0.9, "grow": 1.6},
	"wake": {"tex": "dot", "tex2": "ring", "g": Vector3(0, 0.5, 0), "size": 0.12, "life": 0.9, "speed": 0.7, "damping": 0.8},
	"drones": {"tex": "tri", "tex2": "spark", "g": Vector3.ZERO, "size": 0.15, "life": 0.8, "speed": 2.2, "spin": true},
	"nanites": {"tex": "plus", "tex2": "dot", "g": Vector3(0, 1.0, 0), "size": 0.15, "life": 0.9, "speed": 0.9},
	"gravity": {"tex": "ring", "tex2": "dot", "g": Vector3.ZERO, "size": 0.26, "life": 0.9, "speed": 0.6, "radial": -3.0, "grow": 0.3},
	"void": {"tex": "dot", "tex2": "ring", "dark": true, "g": Vector3.ZERO, "size": 0.2, "life": 0.55, "speed": 1.6, "radial": -6.0},
	"frost": {"tex": "flake", "tex2": "dot", "g": Vector3(0, -1.2, 0), "size": 0.17, "life": 1.0, "speed": 1.1, "spin": true},
	"steam": {"tex": "smoke", "tex2": "spark", "dark": true, "g": Vector3(0, 1.4, 0), "size": 0.32, "life": 1.0, "speed": 1.0, "grow": 2.0},
	"scrap": {"tex": "link", "tex2": "spark", "g": Vector3(0, -5, 0), "size": 0.15, "life": 0.8, "speed": 2.6, "spin": true},
	"molten": {"tex": "spark", "tex2": "dot", "g": Vector3(0, -9, 0), "size": 0.09, "life": 0.7, "speed": 5.0},
	"scope": {"tex": "cross", "tex2": "dot", "g": Vector3.ZERO, "size": 0.24, "life": 0.5, "speed": 0.3, "grow": 0.5},
	"dusk": {"tex": "star", "tex2": "dot", "dark2": true, "g": Vector3(0, -0.4, 0), "size": 0.16, "life": 1.2, "speed": 0.9, "radial": -2.0},
	"crystal": {"tex": "shard", "tex2": "flake", "g": Vector3(0, -6, 0), "size": 0.18, "life": 0.8, "speed": 3.0, "spin": true},
	"static": {"tex": "square", "tex2": "bolt", "g": Vector3.ZERO, "size": 0.1, "life": 0.2, "speed": 2.4},
	"grit": {"tex": "shard", "tex2": "dot", "dark2": true, "g": Vector3(0, -4, 0), "size": 0.1, "life": 0.9, "speed": 2.8, "spin": true},
	"slag": {"tex": "hex", "tex2": "smoke", "dark2": true, "g": Vector3(0, -2, 0), "size": 0.2, "life": 1.0, "speed": 1.4, "grow": 1.2},
	"comet": {"tex": "flake", "tex2": "spark", "g": Vector3(0, -0.5, 0), "size": 0.15, "life": 0.7, "speed": 3.0, "spin": true, "damping": 2.0},
	"field": {"tex": "chevron", "tex2": "dot", "g": Vector3.ZERO, "size": 0.18, "life": 0.7, "speed": 1.6, "radial": -4.0, "spin": true},
	"survey": {"tex": "cross", "tex2": "dot", "g": Vector3(0, 0.2, 0), "size": 0.18, "life": 0.9, "speed": 0.8, "grow": 1.3},
	# Capcom: comm-link chevrons rising like a signal.
	"signal": {"tex": "chevron", "tex2": "dot", "g": Vector3(0, 1.2, 0), "size": 0.16, "life": 0.8, "speed": 1.2},
	# Rover: low rolling dust clouds.
	"dust": {"tex": "smoke", "tex2": "dot", "dark2": true, "g": Vector3(0, -1.0, 0), "size": 0.34, "life": 1.1, "speed": 1.7, "grow": 1.8, "damping": 1.2},
	# Accretor: hull fragments pulled inward.
	"accrete": {"tex": "shard", "tex2": "square", "g": Vector3.ZERO, "size": 0.15, "life": 0.8, "speed": 2.4, "spin": true, "radial": -4.0},
	# Oort: drifting ice shards and flakes that hang in the air.
	"icebelt": {"tex": "shard", "tex2": "flake", "g": Vector3(0, -0.4, 0), "size": 0.17, "life": 1.1, "speed": 1.3, "spin": true, "damping": 0.6},
	# Gyre: cloud rings flung outward in a spin.
	"storm": {"tex": "ring", "tex2": "smoke", "g": Vector3(0, 0.6, 0), "size": 0.22, "life": 0.9, "speed": 2.4, "radial": 2.5, "spin": true},
	# Cinder: hot streaks of slag that fall fast.
	"cinders": {"tex": "slash", "tex2": "spark", "g": Vector3(0, -3, 0), "size": 0.14, "life": 0.6, "speed": 4.2, "spin": true},
	# Photon: fast prism shards of light. Albedo: broad white glare frames.
	# Mirage: slow rising heat haze.
	"prism": {"tex": "shard", "tex2": "star", "g": Vector3(0, 0.2, 0), "size": 0.13, "life": 0.45, "speed": 4.2, "spin": true},
	"glare": {"tex": "frame", "tex2": "star", "g": Vector3.ZERO, "size": 0.26, "life": 0.5, "speed": 1.1, "grow": 2.2},
	"haze": {"tex": "smoke", "tex2": "petal", "g": Vector3(0, 0.9, 0), "size": 0.24, "life": 1.3, "speed": 0.6, "damping": 1.0, "grow": 1.8},
	# Tachyon: clock-tick frames and crosshairs that stall in the air.
	"chrono": {"tex": "frame", "tex2": "cross", "g": Vector3.ZERO, "size": 0.16, "life": 0.6, "speed": 2.6, "spin": true, "damping": 2.5},
	# Quasar: fast sparks jetting outward with bright star cores.
	"jets": {"tex": "spark", "tex2": "star", "g": Vector3.ZERO, "size": 0.12, "life": 0.45, "speed": 6.0, "radial": 4.0},
	# Solstice: slow-rising sun stars and frost-like moon flakes.
	"solar": {"tex": "star", "tex2": "flake", "g": Vector3(0, 0.8, 0), "size": 0.2, "life": 1.1, "speed": 1.2, "spin": true, "grow": 1.3},
	# Ansible: paired link glyphs drawn toward each other.
	"entangle": {"tex": "link", "tex2": "dot", "g": Vector3.ZERO, "size": 0.17, "life": 0.7, "speed": 1.4, "radial": -2.5, "spin": true},
	# Cadence: carrier chevrons riding out on rings.
	"carrier": {"tex": "chevron", "tex2": "ring", "g": Vector3(0, 0.3, 0), "size": 0.18, "life": 0.6, "speed": 1.6, "grow": 1.8},
	# Orrery: little worlds and orbit rings flung outward.
	"orbits": {"tex": "dot", "tex2": "ring", "g": Vector3.ZERO, "size": 0.16, "life": 0.9, "speed": 1.1, "radial": 2.0},
	# Roadmap Voyagers (BETA): Sable's night blades, Ferrite's iron filings,
	# Redshift's red-shifted streaks.
	"nightblade": {"tex": "slash", "tex2": "star", "g": Vector3(0, -0.3, 0), "size": 0.2, "life": 0.6, "speed": 2.4, "spin": true},
	"filings": {"tex": "square", "tex2": "ring", "g": Vector3.ZERO, "size": 0.08, "life": 0.7, "speed": 2.0, "radial": -4.0, "spin": true},
	# Lagrange: amber marker buoys that stop dead and hold station.
	"moorings": {"tex": "plus", "tex2": "ring", "g": Vector3.ZERO, "size": 0.2, "life": 1.2, "speed": 1.4, "damping": 3.0, "grow": 0.8},
	"doppler": {"tex": "chevron", "tex2": "spark", "g": Vector3.ZERO, "size": 0.14, "life": 0.35, "speed": 5.5, "damping": 3.0},
}

## Ground patterns (fx_ground.gdshader `pattern`).
const GROUNDS := {"rings": 0, "hex": 1, "spokes": 2, "spiral": 3, "sigil": 4, "cracks": 5, "grid": 6,
	"dots": 7, "petals": 8, "waves": 9, "reticle": 10, "vortex": 11, "chevrons": 12}
## Cast flashes.
const FORMS := ["ring", "pillar", "nova", "spiral", "sigil", "implode", "burst", "wings", "crown"]
## Projectile heads.
const SHAPES := ["orb", "lance", "bolt", "knife", "spear", "wave", "claw", "swarm", "disc", "star", "front"]

const SPRITES := ["ring", "frame", "square", "hex", "star", "petal", "flake", "bolt", "tri", "plus",
	"link", "cross", "chevron", "slash", "eye"]

## Builds effects even without a display (tests set this; a headless server
## never does).
static var force := false
## The team effects are judged against for "is this an enemy's?". -1 means the
## local player's team. The capture tool sets it to show enemy casts.
static var viewer_team := -1
static var _tex := {}


## True where effects should be built: anywhere with a display, or when forced.
static func enabled() -> bool:
	return force or DisplayServer.get_name() != "headless"


## True when `team`'s effects are an enemy's to whoever is watching.
static func is_hostile(team: int) -> bool:
	var v := viewer_team
	if v < 0:
		v = Game.player.team if Game.player != null and is_instance_valid(Game.player) else Game.TEAM_BLUE
	return team != v


## The rim that says what a zone does: [color, style]. Hard crowd control gets
## crawling hazard dashes, slows get dots, damage alone a solid rim.
static func rim_for(a) -> Array:
	if a != null:
		if a.stun_duration > 0.0 or a.silence_duration > 0.0 or a.pull_distance > 0.0 or a.knockback > 0.0 \
				or a.leash_stun > 0.0 or a.exit_pulse_stun > 0.0:
			return [STUN_EDGE, 1]
		if a.slow_pct > 0.0:
			return [SLOW_EDGE, 2]
	return [DAMAGE_EDGE, 0]


## Marks a ground decal with its caster's team band (pulsing with ticks when
## hostile) and the rim for what ability `a` does.
static func mark_zone(m: ShaderMaterial, team: int, a) -> void:
	var rim := rim_for(a)
	m.set_shader_parameter("edge_color", rim[0])
	m.set_shader_parameter("rim_style", rim[1])
	m.set_shader_parameter("team_color", Game.team_color(team))
	m.set_shader_parameter("hostile", 1.0 if is_hostile(team) else 0.0)


# ------------------------------------------------------------------ events

## A cast: the form flash at the caster plus what its kind adds (dash trails,
## blink arrival, self-buff auras...; Relay Transit's channel is RecallFx's). `ev` is an FxDirector
## event: {unit, st (recipe key), ak (ability kind), px/pz (aim), dur, rng, dl}.
static func cast(ev: Dictionary) -> void:
	var u = ev.get("unit")
	if not _ok(u):
		return
	var rec := FxCatalog.recipe(ev.get("st", ""), ev.get("ak", ""))
	var ak: String = ev.get("ak", "")
	var origin: Vector3 = u.global_position
	var root := spawn_root(Vector3(origin.x, 0.0, origin.z), 1.6)
	if root == null:
		return
	cast_form(root, rec, _scale(u))
	# Casts with a look of their own on top of the recipe's flash.
	match ev.get("st", ""):
		"coil:Q":
			whirl(root, rec, _scale(u))
		"coil:W":
			quake(root, rec, _scale(u), float(ev.get("dl", 0.25)))
		"monolith:E":
			gravity_hook(root, rec, _ability_radius(u, "E", 4.0))
		"monolith:W":
			mass_shell(u, rec, _scale(u), float(ev.get("dur", 3.0)))
	if ev.get("dash", false) and not ak in ["dash", "engage_dash", "ally_dash"]:
		dash_trail(u, rec)
	match ak:
		"dash", "engage_dash", "ally_dash", "ram":
			dash_trail(u, rec)
		"supply_drop":
			# A beacon flare where the crate is called, or (Resupply) three
			# columns of light around the caller.
			var aim := Vector3(ev.get("px", origin.x), 0.0, ev.get("pz", origin.z))
			var to := Vector3(aim.x - origin.x, 0.0, aim.z - origin.z).limit_length(ev.get("rng", 9.0))
			var spot := Vector3(origin.x, 0.0, origin.z) + to
			if ev.get("rng", 9.0) <= 0.01 or str(ev.get("st", "")).ends_with(":R"):
				spot = Vector3(origin.x, 0.0, origin.z)
			var drop := spawn_root(spot, 1.4)
			if drop != null:
				pillar(drop, Vector3.ZERO, rec.color, 9.0, 0.35, maxf(float(ev.get("dl", 0.75)), 0.5))
				shock_ring(drop, Vector3(0, 0.05, 0), rec.accent, 1.4, maxf(float(ev.get("dl", 0.75)), 0.5), 0.08)
		"sight_boost":
			# A radar sweep rolling out from the caller.
			shock_ring(root, Vector3(0, 0.08, 0), rec.color, 6.0, 0.9, 0.08)
			shock_ring(root, Vector3(0, 0.12, 0), rec.accent, 3.5, 0.6, 0.05)
		"fortify":
			aura(u, rec, clampf(ev.get("dur", 1.5), 0.8, 2.5), "shield")
		"gather":
			# Debris rushing in: a ring collapsing onto the caster.
			collapse_ring(root, Vector3(0, 0.1, 0), rec.color, maxf(float(ev.get("rng", 8.0)), 2.0), 0.45, 0.12)
		"anchor":
			# The drill bites: a column punching down and a crack ring.
			pillar(root, Vector3.ZERO, rec.accent, 3.0, 0.5, maxf(float(ev.get("dl", 0.5)), 0.4))
		"slip", "mark_step", "rail_slide":
			# Slip, Step and Rail Slide: dashes with their Voyager's trail.
			dash_trail(u, rec)
		"nightfall":
			# Dead of Night: a dark ring rolls out as far as it reaches.
			var r := _ability_radius(u, "R", 10.0)
			shock_ring(root, Vector3(0, 0.06, 0), rec.color, r, 0.6, 0.16)
			shock_ring(root, Vector3(0, 0.06, 0), rec.accent, r * 0.55, 0.45, 0.06)
			nova(root, Vector3(0, 1.0, 0), rec.accent, 1.4, 0.5)
		"light_delay":
			# Light Delay: a thin red line to the marked Voyager.
			var aim := Vector3(ev.get("px", origin.x), 0.0, ev.get("pz", origin.z))
			beam(origin + Vector3(0, 1.2, 0), aim + Vector3(0, 1.0, 0), rec.color, 0.4, 0.05)
		"blink":
			var aim := Vector3(ev.get("px", origin.x), 0.0, ev.get("pz", origin.z))
			var to := Vector3(aim.x - origin.x, 0.0, aim.z - origin.z)
			var dest := Vector3(origin.x, 0.0, origin.z) + to.limit_length(ev.get("rng", to.length()))
			var arrive := spawn_root(dest, 1.2)
			if arrive != null:
				nova(arrive, Vector3(0, 1.0, 0), rec.color, 1.3, 0.4)
				burst(arrive, Vector3(0, 1.0, 0), rec, 1.0)
				shock_ring(arrive, Vector3.ZERO, rec.accent, 1.8, 0.4)
		"shield", "empower", "haste", "stasis", "cleanse", "replay", "dual_stance":
			aura(u, rec, clampf(ev.get("dur", 1.5), 0.8, 2.5), ak)
		"reveal":
			var aim := Vector3(ev.get("px", origin.x), 0.0, ev.get("pz", origin.z))
			beam(origin + Vector3(0, 1.2, 0), aim + Vector3(0, 0.3, 0), rec.color, 0.35, 0.08)
			var land := spawn_root(aim, 1.0)
			if land != null:
				shock_ring(land, Vector3.ZERO, rec.color, 2.0, 0.5)
		"revive":
			pillar(root, Vector3.ZERO, rec.accent, 6.0, 1.0, 0.9)
		"flashover":
			# Online the trails are drawn copies: flare them here (offline the
			# simulation's own trails flared when it fired).
			for t in TrailZone.of(u):
				if t.visual_only:
					t.ignite()


## A buff landing on `ev.unit` from `ev.src` (shields, heals, haste, stasis,
## amplify, guard): a short aura on the ally and a beam from the caster.
static func buff(ev: Dictionary) -> void:
	var u = ev.get("unit")
	if not _ok(u):
		return
	var rec := FxCatalog.recipe(ev.get("st", ""), ev.get("ak", ""))
	var src = ev.get("src")
	var sc := _scale(u)
	var root := attach_root(u, 1.6)
	if root == null:
		return
	match ev.get("e", ""):
		"shielded", "guarded":
			nova(root, Vector3(0, 1.0 * sc, 0), rec.color, 1.0 * sc, 0.6, 1.0)
		"stasis":
			nova(root, Vector3(0, 1.0 * sc, 0), rec.color, 1.2 * sc, 0.7, 1.0)
			ground_flash(root, rec, 1.4 * sc, rec.accent)
		"amplified":
			crown(root, rec, sc)
		"healed":
			shock_ring(root, Vector3.ZERO, rec.color, 1.4 * sc, 0.5)
			if str(ev.get("st", "")).begins_with("passive:"):
				# A passive's heal (Pollinate): petals rise around the ally.
				var rise := motif_spec(rec, "aura", sc, true)
				rise["pos"] = Vector3(0, 0.2, 0)
				rise["once"] = true
				rise["amount"] = 14
				rise["dir"] = Vector3.UP
				particles(root, rise)
		_:
			match ev.get("ak", ""):
				"ally_shield", "shield":
					nova(root, Vector3(0, 1.0 * sc, 0), rec.color, 1.0 * sc, 0.6, 1.0)
				"haste":
					wings(root, rec, sc)
				_:
					shock_ring(root, Vector3.ZERO, rec.color, 1.4 * sc, 0.5)
	var s := motif_spec(rec, "aura", sc)
	s["pos"] = Vector3(0, 0.15, 0)
	s["once"] = true
	s["amount"] = 18
	particles(root, s)
	if ev.get("cl", false):
		# It cleansed too (Broadcast): white shards break off and a bright
		# column lifts the crowd control away.
		pillar(root, Vector3.ZERO, Color(1, 1, 1, 0.8), 2.6 * sc, 0.45 * sc, 0.5)
		shock_ring(root, Vector3(0, 1.2 * sc, 0), Color(1, 1, 1), 1.0 * sc, 0.35, 0.06)
		particles(root, {"tex": "flake", "col": Color(1, 1, 1, 0.9), "pos": Vector3(0, 1.1 * sc, 0), "amount": 14,
			"life": 0.6, "speed": 2.2, "spread": 180.0, "size": 0.16 * sc, "once": true})
	if ev.get("rb", false):
		# Bonus Kinetic Resist and Energy Resist (Halo Field, Last Line): hex
		# plates lock on around the body.
		nova(root, Vector3(0, 1.0 * sc, 0), rec.accent, 1.35 * sc, 0.8, 1.0)
		shock_ring(root, Vector3(0, 0.08, 0), rec.accent, 1.1 * sc, 0.6, 0.12)
	if _ok(src) and src != u:
		beam(src.global_position + Vector3(0, 1.1, 0), u.global_position + Vector3(0, 1.1, 0), rec.color, 0.35, 0.09)


## An ability or spell hitting `ev.unit`: a burst in the ability's motif. A
## targeted spell (Thermite Tag, Jammer, Salvage Claw) also draws its beam.
static func impact(ev: Dictionary) -> void:
	var u = ev.get("unit")
	if not _ok(u):
		return
	var rec := FxCatalog.recipe(ev.get("st", ""), ev.get("ak", ""))
	var sc := _scale(u)
	var root := spawn_root(u.global_position + Vector3(0, 1.0 * sc, 0), 1.2)
	if root == null:
		return
	flash(root, Vector3.ZERO, rec.color, 1.1 * sc, 0.25)
	burst(root, Vector3.ZERO, rec, 0.7 * sc)
	if ev.get("e", "") == "spell_hit":
		var src = ev.get("src")
		if _ok(src):
			beam(src.global_position + Vector3(0, 1.1, 0), root.global_position, rec.color, 0.4, 0.1)
		shock_ring(root, Vector3(0, -1.0 * sc, 0), rec.accent, 1.4 * sc, 0.45)


## A passive firing on `ev.unit` (and touching `ev.tgt`, if any).
static func passive(ev: Dictionary) -> void:
	var u = ev.get("unit")
	if not _ok(u):
		return
	var pe: String = ev.get("pe", "")
	var rec := FxCatalog.recipe(FxCatalog.passive_key(ev.get("st", ""), pe))
	var sc := _scale(u)
	var root := attach_root(u, 1.4)
	if root == null:
		return
	if pe == "charged_off":
		root.queue_free()
		return
	# Roadmap Voyagers (visuals/beam_fx.gd): Tachyon's Pre-fire tracer,
	# Quasar's Feed charges and Solstice's stance changes.
	match pe:
		"prefire":
			BeamFx.prefire(u, ev.get("tgt"), rec)
			return
		"feed_core", "core_full", "core_spent":
			BeamFx.feed(u, pe, rec, root)
			return
		"day", "night", "dual":
			BeamFx.stance(u, pe, root)
			return
	if _passive_variant(ev, u, pe, rec, sc, root):
		return
	match rec.form:
		"crown":
			crown(root, rec, sc)
		"wings":
			wings(root, rec, sc)
		"spiral":
			spiral(root, rec, sc)
		"ring":
			shock_ring(root, Vector3.ZERO, rec.color, 1.6 * sc, 0.45)
		_:
			flash(root, Vector3(0, 1.1 * sc, 0), rec.color, 1.0 * sc, 0.3)
	var s := motif_spec(rec, "burst", 0.6 * sc, true)
	s["pos"] = Vector3(0, 1.1 * sc, 0)
	particles(root, s)
	var t = ev.get("tgt")
	if _ok(t) and t != u:
		var hit := spawn_root(t.global_position + Vector3(0, 1.0 * _scale(t), 0), 1.0)
		if hit != null:
			burst(hit, Vector3.ZERO, rec, 0.5)


## The looks of reworked passives that do more than flash on the Voyager
## (BETA reworks): Chorus's two chords, Ballast's Second Haul cleave,
## Corvid's Flock Mark pop shield and Keel's Full Escort hand-off. `pe` is the
## effect that fired (FxDirector.describe). Returns false for any other
## passive, which keeps the plain flash.
static func _passive_variant(ev: Dictionary, u, pe: String, rec: Dictionary, sc: float, root: Node3D) -> bool:
	var p = u.data.passive if u.get("data") != null and u.data != null else null
	var t = ev.get("tgt")
	match pe:
		"route_toll", "decoy_feedback":
			# Meridian's Toll and Mirage's Feedback tick on the enemy, not on
			# the Voyager (who may be far away): a small spark on whoever paid.
			root.queue_free()
			if _ok(t):
				var tsc := _scale(t)
				var hit := spawn_root(t.global_position + Vector3(0, 1.0 * tsc, 0), 0.8)
				if hit != null:
					flash(hit, Vector3.ZERO, rec.color, 0.7 * tsc, 0.2)
					burst(hit, Vector3.ZERO, rec, 0.4)
				if pe == "route_toll":
					var g := spawn_root(Vector3(t.global_position.x, 0.0, t.global_position.z), 0.6)
					if g != null:
						shock_ring(g, Vector3(0, 0.06, 0), rec.accent, 0.8 * tsc, 0.3, 0.06)
			return true
		"shield_allies":
			# Resonance: a consonant ring rolls out as far as it shields, and a
			# hex shell closes over Chorus.
			var r: float = p.radius if p != null and p.radius > 0.0 else 7.0
			var g := spawn_root(Vector3(u.global_position.x, 0.0, u.global_position.z), 1.2)
			if g != null:
				shock_ring(g, Vector3(0, 0.06, 0), rec.color, r, 0.7, 0.14)
				shock_ring(g, Vector3(0, 0.06, 0), rec.accent, r * 0.6, 0.55, 0.08)
			nova(root, Vector3(0, 1.0 * sc, 0), rec.color, 1.1 * sc, 0.6, 1.0)
			var s := motif_spec(rec, "burst", 0.7 * sc, true)
			s["pos"] = Vector3(0, 1.3 * sc, 0)
			particles(root, s)
			return true
		"damage_enemies":
			# Dissonance: a sour, jagged pulse out to its reach, sparks flung out.
			var r: float = p.alternate_radius if p != null and p.alternate_radius > 0.0 else 4.0
			var g := spawn_root(Vector3(u.global_position.x, 0.0, u.global_position.z), 1.0)
			if g != null:
				shock_ring(g, Vector3(0, 0.06, 0), rec.color, r, 0.35, 0.2)
				shock_ring(g, Vector3(0, 0.06, 0), rec.accent, r * 0.8, 0.45, 0.06)
				ground_flash(g, rec, r, DAMAGE_EDGE)
			flash(root, Vector3(0, 1.1 * sc, 0), rec.color, 1.3 * sc, 0.25)
			var s := motif_spec(rec, "burst", 1.2 * sc)
			s["pos"] = Vector3(0, 1.0 * sc, 0)
			particles(root, s)
			return true
		"cleave_heal":
			# Second Haul: the swing carries on around the target (a 1.5 m
			# cleave ring), and Ballast glows with the heal.
			var r: float = p.radius if p != null and p.radius > 0.0 else 1.5
			var cpos: Vector3 = t.global_position if _ok(t) else u.global_position
			var g := spawn_root(Vector3(cpos.x, 0.0, cpos.z), 0.9)
			if g != null:
				shock_ring(g, Vector3(0, 0.08, 0), rec.color, r + 0.4, 0.35, 0.22)
				ground_flash(g, rec, r + 0.3, DAMAGE_EDGE)
				burst(g, Vector3(0, 0.9, 0), rec, 0.8)
			shock_ring(root, Vector3.ZERO, rec.accent, 1.2 * sc, 0.45)
			var s := motif_spec(rec, "aura", sc, true)
			s["pos"] = Vector3(0, 0.15, 0)
			s["once"] = true
			s["amount"] = 14
			particles(root, s)
			return true
		"flock_pop":
			# Flock Mark pop: the drones burst on the target and their scrap
			# folds back over Corvid as a shield.
			if _ok(t):
				var hit := spawn_root(t.global_position + Vector3(0, 1.0 * _scale(t), 0), 1.0)
				if hit != null:
					flash(hit, Vector3.ZERO, rec.accent, 1.4, 0.25)
					burst(hit, Vector3.ZERO, rec, 1.0)
				beam(t.global_position + Vector3(0, 1.0, 0), u.global_position + Vector3(0, 1.1, 0), rec.accent, 0.3, 0.07)
			nova(root, Vector3(0, 1.0 * sc, 0), rec.color, 1.0 * sc, 0.6, 1.0)
			return true
		"marks":
			# Sable's Mark: a thin blade-flash on the enemy for each new mark
			# (StatusFx keeps the pips); nothing on Sable herself.
			if _ok(t) and int(ev.get("n", 0)) > 0:
				var hit := spawn_root(t.global_position + Vector3(0, 1.6 * _scale(t), 0), 0.5)
				if hit != null:
					flash(hit, Vector3.ZERO, rec.color, 0.45 + 0.15 * float(ev.get("n", 1)), 0.2)
			root.queue_free()
			return true
		"detonate":
			# A full set of marks detonates: a white-blue starburst on the target.
			if _ok(t):
				var hit := spawn_root(t.global_position + Vector3(0, 1.0 * _scale(t), 0), 1.0)
				if hit != null:
					nova(hit, Vector3.ZERO, rec.color, 1.3, 0.4)
					burst(hit, Vector3.ZERO, rec, 1.0)
			flash(root, Vector3(0.4 * sc, 1.0 * sc, 0), rec.accent, 0.6 * sc, 0.2)
			return true
		"magnetized":
			# Ferrite's magnetize: filings snap onto the enemy.
			if _ok(t):
				var hit := spawn_root(t.global_position + Vector3(0, 1.0 * _scale(t), 0), 0.7)
				if hit != null:
					var s := motif_spec(rec, "burst", 0.7, true)
					particles(hit, s)
					shock_ring(hit, Vector3.ZERO, rec.color, 0.9, 0.35, 0.06)
			root.queue_free()
			return true
		"repel":
			# Polarity Shield: a spark jumps from Ferrite to the magnetized attacker.
			if _ok(t):
				beam(u.global_position + Vector3(0, 1.1, 0), t.global_position + Vector3(0, 1.0, 0), rec.color, 0.25, 0.08)
			shock_ring(root, Vector3.ZERO, rec.accent, 1.0 * sc, 0.3)
			return true
		"afterimage", "image_swap":
			# Redshift's Lag: a pink streak from where her image stands to her.
			if _ok(t):
				beam(t.global_position + Vector3(0, 1.0, 0), u.global_position + Vector3(0, 1.0, 0), rec.color, 0.3, 0.06)
				var g := spawn_root(t.global_position + Vector3(0, 0.05, 0), 0.5)
				if g != null:
					shock_ring(g, Vector3.ZERO, rec.accent, 0.9, 0.35, 0.05)
			if pe == "image_swap":
				nova(root, Vector3(0, 1.0 * sc, 0), rec.color, 0.9 * sc, 0.35)
			return true
		"image_pop":
			# An attack wasted on the afterimage: it shatters into streaks.
			if _ok(t):
				var hit := spawn_root(t.global_position + Vector3(0, 1.0, 0), 0.8)
				if hit != null:
					flash(hit, Vector3.ZERO, rec.color, 1.2, 0.25)
					burst(hit, Vector3.ZERO, rec, 1.0)
			root.queue_free()
			return true
		"spellblade":
			# Fixation charges: violet glass crawls up the arm in a quick spiral
			# and flares at the hand (StatusFx "spellblade" holds the glow).
			spiral(root, rec, sc)
			flash(root, Vector3(0.45 * sc, 1.0 * sc, 0), rec.accent, 0.8 * sc, 0.25)
			return true
		"spellblade_hit":
			# The charged hit: a glass blade cracks across the target and
			# shatters into shards, true damage, and the heal flows back.
			if _ok(t):
				var tsc := _scale(t)
				var hit := spawn_root(t.global_position + Vector3(0, 1.0 * tsc, 0), 1.0)
				if hit != null:
					flash(hit, Vector3.ZERO, Color(1, 1, 1), 1.3 * tsc, 0.2)
					nova(hit, Vector3.ZERO, rec.color, 0.9 * tsc, 0.3, 1.0)
					burst(hit, Vector3.ZERO, rec, 1.1 * tsc)
				beam(t.global_position + Vector3(0, 1.0, 0), u.global_position + Vector3(0, 1.1, 0), rec.accent, 0.3, 0.06)
			shock_ring(root, Vector3.ZERO, rec.accent, 1.1 * sc, 0.35)
			return true
		"heal_near_target":
			# Pollinate: a pollen bloom bursts from whoever Bloom touched and
			# drifts out as far as it heals (each healed ally gets its own
			# rising petals from the "healed" event).
			var r: float = p.radius if p != null and p.radius > 0.0 else 5.0
			var cpos: Vector3 = t.global_position if _ok(t) else u.global_position
			var g := spawn_root(Vector3(cpos.x, 0.0, cpos.z), 1.4)
			if g != null:
				shock_ring(g, Vector3(0, 0.06, 0), rec.color, r, 0.8, 0.1)
				shock_ring(g, Vector3(0, 0.06, 0), rec.accent, r * 0.5, 0.6, 0.06)
				var ps := motif_spec(rec, "burst", 1.2)
				ps["pos"] = Vector3(0, 0.8, 0)
				particles(g, ps)
			crown(root, rec, sc)
			return true
		"charged_on":
			# Polarity reaches 5 charges: the coils flare and a spark ring
			# snaps around Coil (StatusFx "charged" holds the glow after).
			shock_ring(root, Vector3(0, 1.0 * sc, 0), rec.accent, 1.0 * sc, 0.3, 0.06)
			flash(root, Vector3(0, 1.1 * sc, 0), rec.color, 1.0 * sc, 0.25)
			return true
		"chain_shock":
			# Polarity at full charge: the punch discharges, a crackling ring
			# around the target as far as the shock reaches and an arc to
			# every enemy caught in it (looked up here, so puppets show it too).
			if not _ok(t):
				return true
			var r: float = p.radius if p != null and p.radius > 0.0 else 2.5
			var c: Vector3 = t.global_position
			var g := spawn_root(Vector3(c.x, 0.0, c.z), 0.8)
			if g != null:
				shock_ring(g, Vector3(0, 0.08, 0), rec.color, r, 0.3, 0.12)
				shock_ring(g, Vector3(0, 0.1, 0), rec.accent, r * 0.55, 0.25, 0.06)
				ground_flash(g, rec, r, DAMAGE_EDGE)
				flash(g, Vector3(0, 1.0, 0), rec.accent, 1.2, 0.2)
			var from := c + Vector3(0, 1.0, 0)
			for e in Game.units:
				if e == t or not _ok(e) or e.team == u.team or e.get("is_structure") == true or e.get("is_ward") == true:
					continue
				if Game.flat_dist(c, e.global_position) > r + float(e.get("radius") if e.get("radius") != null else 0.0):
					continue
				_zap(from, e.global_position + Vector3(0, 1.0, 0), rec)
			_zap(u.global_position + Vector3(0, 1.1 * sc, 0), from, rec)
			return true
		"escort_aura":
			# Full Escort: a wake line from Keel to the ally, who gets swept
			# wings and a shield shell.
			if _ok(t):
				beam(u.global_position + Vector3(0, 1.0, 0), t.global_position + Vector3(0, 1.0, 0), rec.color, 0.45, 0.1)
				var tr := attach_root(t, 1.4)
				if tr != null:
					var tsc := _scale(t)
					wings(tr, rec, tsc)
					nova(tr, Vector3(0, 1.0 * tsc, 0), rec.accent, 1.0 * tsc, 0.6, 1.0)
					var ts := motif_spec(rec, "aura", tsc)
					ts["pos"] = Vector3(0, 0.15, 0)
					ts["once"] = true
					ts["amount"] = 16
					particles(tr, ts)
			wings(root, rec, sc)
			return true
	return false


## A jagged lightning arc from `a` to `b`: three kinked beam segments in
## the recipe's colors, with a spark at the far end (Coil's Polarity).
static func _zap(a: Vector3, b: Vector3, rec: Dictionary) -> void:
	var pts := [a]
	var side := (b - a).cross(Vector3.UP).normalized()
	for i in [1, 2]:
		var k := float(i) / 3.0
		pts.append(a.lerp(b, k) + side * randf_range(-0.25, 0.25) + Vector3(0, randf_range(-0.15, 0.2), 0))
	pts.append(b)
	for i in pts.size() - 1:
		beam(pts[i], pts[i + 1], rec.accent if i % 2 == 0 else rec.color, 0.22, 0.06)
	var hit := spawn_root(b, 0.6)
	if hit != null:
		burst(hit, Vector3.ZERO, rec, 0.4)


## A cooldown wiped clean (Corvid's Scatter on a takedown): the ability's
## colors spiral up the Voyager and flash, so everyone sees it's back.
static func reset(ev: Dictionary) -> void:
	var u = ev.get("unit")
	if not _ok(u):
		return
	var rec := FxCatalog.recipe(ev.get("st", ""), ev.get("ak", ""))
	var sc := _scale(u)
	var root := attach_root(u, 1.2)
	if root == null:
		return
	spiral(root, rec, sc)
	flash(root, Vector3(0, 1.4 * sc, 0), rec.accent, 1.2 * sc, 0.3)
	shock_ring(root, Vector3.ZERO, rec.accent, 1.5 * sc, 0.4)


## A hook latching onto terrain (Salvor's Tow Line): a claw flash and a
## spray of grit at the wall, a taut cable back to the caster, and the
## caster's dash trail as it's reeled in.
static func latch(ev: Dictionary) -> void:
	var u = ev.get("unit")
	if not _ok(u):
		return
	var rec := FxCatalog.recipe(ev.get("st", ""), ev.get("ak", ""))
	var at := Vector3(float(ev.get("x", u.global_position.x)), 0.0, float(ev.get("z", u.global_position.z)))
	var wall := spawn_root(at, 1.0)
	if wall != null:
		flash(wall, Vector3(0, 1.0, 0), rec.accent, 1.2, 0.25)
		burst(wall, Vector3(0, 1.0, 0), rec, 0.9)
		shock_ring(wall, Vector3(0, 1.0, 0), rec.color, 0.9, 0.35, 0.08)
	beam(u.global_position + Vector3(0, 1.0, 0), at + Vector3(0, 1.0, 0), rec.accent, 0.45, 0.07)
	dash_trail(u, rec)


## The always-on look of a passive that never "fires" (stat passives such as
## Keel's Full Escort): a faint idle shimmer on the champion, kept for life.
static func passive_idle(champ, key: String) -> Node3D:
	var rec := FxCatalog.recipe(key)
	var sc := _scale(champ)
	var root := Node3D.new()
	root.name = "PassiveIdle"
	champ.add_child(root)
	var s := motif_spec(rec, "aura", sc)
	s["amount"] = 6
	s["pos"] = Vector3(0, 0.1, 0)
	s["col"] = Color(rec.color, 0.55)
	particles(root, s)
	return root


# ------------------------------------------------------------ effect nodes

## Draws a Skillshot (or hook or grapple): its head in the recipe's shape, a
## team-colored halo, a world-space trail in its motif, a muzzle flash and,
## for hooks and grapples, the tether back to the caster.
static func dress_shot(shot) -> void:
	var rec := FxCatalog.recipe(shot.fx_style, shot.ability.kind if shot.ability != null else "skillshot")
	var w: float = maxf(shot.width, MIN_SHOT_WIDTH)
	var hostile := is_hostile(shot.team)
	var head := Node3D.new()
	head.name = "FxHead"
	shot.add_child(head)
	_shape(head, rec, w)
	var tc := Game.team_color(shot.team)
	var front: bool = rec.shape == "front"
	if front:
		# A wide wave front: the team halo is a glowing band along its foot
		# instead of one huge disc, so it reads as a wall, not a ball.
		_front_halo(head, tc, w, hostile)
	else:
		# Team halo behind the head: whose shot is this. Brighter for enemies.
		head.add_child(sprite(Color(tc, 0.8 if hostile else 0.55), w * (2.2 if hostile else 1.7), "dot", Vector3.ZERO))
		head.add_child(sprite(Color(1, 1, 1, 0.7), w * 0.7, "dot", Vector3.ZERO))
	# Its footprint on the ground: a streak as wide as what it hits.
	var streak := ShotStreak.new()
	streak.shot = shot
	streak.color = tc
	streak.hostile = hostile
	spawn_into_world(streak, Vector3(shot.global_position.x, 0.0, shot.global_position.z))
	# Trail, left in the world so it lingers after the shot ends.
	var f := Follow.new()
	f.target = shot
	f.linger = 0.9
	if spawn_into_world(f, shot.global_position) and front:
		# Static shed all along the front, not from one point.
		f.basis = Basis(Vector3.UP, atan2(shot.dir.x, shot.dir.z))
		var t := motif_spec(rec, "trail", 1.6)
		t["box"] = Vector3(w * 0.5, 0.5, 0.2)
		t["amount"] = clampi(int(w * 12.0), 24, 96)
		particles(f, t)
		var t2 := motif_spec(rec, "trail", 1.3, true)
		t2["box"] = Vector3(w * 0.5, 0.3, 0.2)
		t2["amount"] = clampi(int(w * 6.0), 12, 48)
		particles(f, t2)
	elif f.is_inside_tree():
		var t := motif_spec(rec, "trail", maxf(w, 0.6))
		particles(f, t)
		var t2 := motif_spec(rec, "trail", maxf(w, 0.6) * 0.8, true)
		t2["amount"] = 12
		particles(f, t2)
	var m := spawn_root(shot.global_position, 0.6)
	if m != null:
		flash(m, Vector3.ZERO, rec.accent, minf(w * 2.2, 3.0), 0.2)
	var kind: String = shot.ability.kind if shot.ability != null else ""
	if kind in ["hook", "grapple"] or rec.shape == "claw":
		var tether := Tether.new()
		tether.shot = shot
		tether.caster = shot.caster
		tether.color = rec.accent
		spawn_into_world(tether, shot.global_position)


## The team band under a wave front (see dress_shot): a flat glowing strip
## as wide as the wave, brighter and with a second strip for enemies.
static func _front_halo(head: Node3D, tc: Color, w: float, hostile: bool) -> void:
	var band := StandardMaterial3D.new()
	band.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	band.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	band.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	band.albedo_color = Color(tc, 0.85 if hostile else 0.5)
	band.albedo_texture = tex("dot")
	_mesh(head, _box(Vector3(w * 1.05, 0.02, 0.9 if hostile else 0.6)), band, Vector3(0, -0.55, 0), Vector3.ZERO)
	if hostile:
		_mesh(head, _box(Vector3(w * 1.05, 0.02, 0.2)), DarkRelay.glow_mat(tc, 2.4), Vector3(0, -0.55, 0.55), Vector3.ZERO)


## Draws a ConeEffect: a wedge of the recipe's color flashing out from the
## caster, edged in the caster's team color (thick and bright for enemies),
## with the motif bursting across it and a cast flash at its tip.
static func dress_cone(cone) -> void:
	if not is_instance_valid(cone) or not cone.is_inside_tree():
		return
	var rec := FxCatalog.recipe(cone.fx_style, "cone")
	var hostile := is_hostile(cone.team)
	var tc := Game.team_color(cone.team)
	var length: float = cone.length
	var half := deg_to_rad(float(cone.angle) * 0.5)
	var root := spawn_root(cone.global_position, 0.9)
	if root == null:
		return
	root.rotation.y = cone.rotation.y
	# The wedge: a triangle fan on the ground, local +Z forward.
	var segs := clampi(int(cone.angle / 6.0), 6, 24)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in segs:
		var a0 := -half + 2.0 * half * float(i) / float(segs)
		var a1 := -half + 2.0 * half * float(i + 1) / float(segs)
		st.set_color(Color(rec.accent, 0.9))
		st.add_vertex(Vector3(0, 0.06, 0))
		st.set_color(Color(rec.color, 0.35))
		st.add_vertex(Vector3(sin(a1), 0.0, cos(a1)) * length + Vector3(0, 0.06, 0))
		st.add_vertex(Vector3(sin(a0), 0.0, cos(a0)) * length + Vector3(0, 0.06, 0))
	var fill := StandardMaterial3D.new()
	fill.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fill.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fill.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	fill.vertex_color_use_as_albedo = true
	fill.cull_mode = BaseMaterial3D.CULL_DISABLED
	var wedge := _mesh(root, st.commit(), fill, Vector3.ZERO, Vector3.ZERO)
	# Team band on both straight edges and along the arc; a dotted slow rim
	# just inside the arc when it slows.
	var edge := DarkRelay.glow_mat(tc, 2.6 if hostile else 1.6)
	var ew := 0.16 if hostile else 0.08
	for side in [-1.0, 1.0]:
		var a: float = side * half
		var mid := Vector3(sin(a), 0.0, cos(a)) * length * 0.5 + Vector3(0, 0.08, 0)
		_mesh(root, _box(Vector3(ew, 0.03, length)), edge, mid, Vector3(0, rad_to_deg(a), 0))
	var arc_n := clampi(segs, 6, 24)
	var rim := rim_for(cone.ability)
	for i in arc_n:
		var a := -half + 2.0 * half * (float(i) + 0.5) / float(arc_n)
		var seg_len := 2.0 * half * length / float(arc_n)
		_mesh(root, _box(Vector3(seg_len, 0.03, ew)), edge, Vector3(sin(a), 0.0, cos(a)) * length + Vector3(0, 0.08, 0), Vector3(0, rad_to_deg(a), 0))
		if rim[1] == 2 and i % 2 == 0:
			_mesh(root, _box(Vector3(0.18, 0.03, 0.18)), DarkRelay.glow_mat(rim[0], 2.0), Vector3(sin(a), 0.0, cos(a)) * (length - 0.35) + Vector3(0, 0.09, 0), Vector3.ZERO)
	# Arcs bursting out across the wedge.
	for k in 3:
		var d := length * (0.3 + 0.3 * k)
		var b := motif_spec(rec, "burst", 1.0 + 0.3 * k, k == 1)
		b["pos"] = Vector3(0, 0.4, d)
		b["sphere"] = 0.0
		b["box"] = Vector3(sin(half) * d, 0.3, 0.4)
		b["amount"] = 10 + 6 * k
		b["dir"] = Vector3(0, 0.4, 1)
		b["spread"] = rad_to_deg(half)
		particles(root, b)
	flash(root, Vector3(0, 0.8, 0.8), rec.accent, 1.6, 0.18)
	var tw := wedge.create_tween()
	tw.tween_method(func(v: float) -> void: fill.albedo_color = Color(1, 1, 1, v), 1.0, 0.0, 0.5).set_delay(0.12)


## Draws an AreaEffect while it waits: its ground pattern filling toward the
## edge, with motes gathering inward. Repulse rings and dash landings have no
## delay and only get area_land().
static func dress_area(area) -> void:
	if area.delay <= 0.0:
		return
	var rec := FxCatalog.recipe(area.fx_style, "area")
	var stuns: bool = area.ability != null and area.ability.stun_duration > 0.0
	var tel := Telegraph.new()
	tel.area = area
	area.add_child(tel)
	tel.mat = ground_decal(tel, Vector3.ZERO, rec, area.radius, STUN_EDGE if stuns else DAMAGE_EDGE, rec.ground if rec.ground != "" else "rings")
	mark_zone(tel.mat, area.team, area.ability)
	tel.mat.set_shader_parameter("progress", 0.0)
	if area.fx_style == "monolith:R":
		singularity_drag(tel, rec, area.radius, area.delay)
	var s := motif_spec(rec, "aura", 1.0, true)
	s["ring"] = [area.radius * 0.85, area.radius]
	s["radial"] = -area.radius * 2.2
	s["speed"] = 0.2
	s["amount"] = clampi(int(area.radius * 8.0), 10, 32)
	s["pos"] = Vector3(0, 0.2, 0)
	particles(tel, s)


## An AreaEffect landing (also repulse rings and engage-dash landings): a
## shockwave, the ground pattern flashing, the motif bursting up and, for
## pillar-form recipes, a column of light.
static func area_land(area) -> void:
	var rec := FxCatalog.recipe(area.fx_style, "area")
	var r: float = area.radius
	var root := spawn_root(area.global_position, 1.4)
	if root == null:
		return
	shock_ring(root, Vector3.ZERO, rec.color, r * 1.15, 0.45, 0.08)
	var gm := ground_flash(root, rec, r, rec.accent)
	mark_zone(gm, area.team, area.ability)
	gm.set_shader_parameter("edge_color", rec.accent)
	var b := motif_spec(rec, "burst", clampf(r / 1.6, 0.6, 2.2))
	b["pos"] = Vector3(0, 0.4, 0)
	b["amount"] = clampi(int(r * 14.0), 16, 48)
	b["dir"] = Vector3.UP
	b["spread"] = 60.0
	particles(root, b)
	var b2 := motif_spec(rec, "burst", clampf(r / 1.6, 0.6, 2.2), true)
	b2["pos"] = Vector3(0, 0.3, 0)
	b2["ring"] = [r * 0.2, r * 0.9]
	particles(root, b2)
	if rec.form == "pillar":
		pillar(root, Vector3.ZERO, rec.accent, 4.0, r * 0.45, 0.5)
	elif rec.form == "nova":
		nova(root, Vector3(0, 0.3, 0), rec.color, r, 0.4)
	flash(root, Vector3(0, 0.5, 0), rec.accent, r * 1.2, 0.25)


## Draws a FieldEffect: its ground pattern (in the recipe's colors, rimmed in
## the caster's team color) fading in over the delay, and its motif drifting
## inside for as long as it lasts.
static func dress_field(field) -> void:
	var rec := FxCatalog.recipe(field.fx_style, "field")
	var r: float = field.ability.radius
	var z := FieldGlow.new()
	z.field = field
	field.add_child(z)
	z.mat = ground_decal(z, Vector3.ZERO, rec, r, Game.team_color(field.team), rec.ground if rec.ground != "" else "dots")
	mark_zone(z.mat, field.team, field.ability)
	z.mat.set_shader_parameter("intensity", 0.8)
	var s := motif_spec(rec, "aura", 1.0)
	s.erase("ring")
	s["ring"] = [0.0, r * 0.95]
	s["amount"] = clampi(int(r * r * 5.0), 10, 48)
	s["pos"] = Vector3(0, 0.1, 0)
	s["world"] = false
	z.motes = particles(z, s)
	z.motes.emitting = field.ability.delay <= 0.0


# ------------------------------------------------------------- primitives

## A self-freeing effect root at `pos` in the world, or null with no world.
static func spawn_root(pos: Vector3, life: float) -> Node3D:
	var n := Node3D.new()
	n.name = "Fx"
	if not spawn_into_world(n, pos):
		return null
	n.get_tree().create_timer(life, false).timeout.connect(n.queue_free)
	return n


## Adds `n` to the world at `pos`. False (and frees it) without a world.
static func spawn_into_world(n: Node3D, pos: Vector3) -> bool:
	var w = Game.world
	if w == null or not is_instance_valid(w) or not w.is_inside_tree():
		n.free()
		return false
	n.add_to_group("ability_fx")
	w.add_child(n)
	n.global_position = pos
	return true


## A self-freeing effect root riding on unit `u` (auras, buffs).
static func attach_root(u, life: float) -> Node3D:
	if not _ok(u):
		return null
	var n := Node3D.new()
	n.name = "FxOn"
	n.add_to_group("ability_fx")
	u.add_child(n)
	n.get_tree().create_timer(life, false).timeout.connect(n.queue_free)
	return n


## The cast flash of `rec.form` under `root` (at the caster's feet).
static func cast_form(root: Node3D, rec: Dictionary, sc := 1.0) -> void:
	var chest := Vector3(0, 1.0 * sc, 0)
	match rec.form:
		"ring":
			shock_ring(root, Vector3.ZERO, rec.color, 2.4 * sc, 0.45)
			burst(root, chest, rec, 0.7 * sc)
		"pillar":
			pillar(root, Vector3.ZERO, rec.color, 3.2 * sc, 0.55 * sc, 0.5)
			burst(root, Vector3(0, 0.3, 0), rec, 0.8 * sc)
		"nova":
			nova(root, chest, rec.color, 1.5 * sc, 0.45)
			burst(root, chest, rec, 0.8 * sc)
		"spiral":
			spiral(root, rec, sc)
		"sigil":
			ground_flash(root, rec, 1.7 * sc, rec.accent)
			burst(root, chest, rec, 0.6 * sc)
		"implode":
			var s := motif_spec(rec, "burst", sc)
			s.erase("sphere")
			s["ring"] = [1.4 * sc, 1.6 * sc]
			s["ring_axis"] = Vector3.UP
			s["pos"] = chest
			s["radial"] = -10.0
			s["speed"] = 0.0
			s["gravity"] = Vector3.ZERO
			s["life"] = 0.45
			s["amount"] = 26
			particles(root, s)
			flash(root, chest, rec.accent, 1.2 * sc, 0.45)
		"wings":
			wings(root, rec, sc)
		"crown":
			crown(root, rec, sc)
		_:
			burst(root, chest, rec, 1.3 * sc)
			flash(root, chest, rec.color, 1.4 * sc, 0.3)


## A spin that hits all around (Coil's Magnet Spin): two arcs of light sweep
## a full turn at waist height out to the spin's reach, sparks flung off
## their tips, with a magnetic ring snapping out on the ground.
static func whirl(root: Node3D, rec: Dictionary, sc := 1.0) -> void:
	var waist := Vector3(0, 0.9 * sc, 0)
	var s := motif_spec(rec, "burst", sc)
	s.erase("sphere")
	s["ring"] = [2.0, 2.3]
	s["ring_axis"] = Vector3.UP
	s["pos"] = waist
	s["speed"] = 0.4
	s["gravity"] = Vector3.ZERO
	s["life"] = 0.4
	s["amount"] = 40
	var p := particles(root, s)
	p.tangential_accel_min = 40.0
	p.tangential_accel_max = 40.0
	var inner := motif_spec(rec, "aura", sc, true)
	inner["ring"] = [1.0, 1.2]
	inner["ring_axis"] = Vector3.UP
	inner["pos"] = waist
	inner["speed"] = 0.2
	inner["gravity"] = Vector3.ZERO
	inner["once"] = true
	inner["life"] = 0.35
	inner["amount"] = 24
	var q := particles(root, inner)
	q.tangential_accel_min = -30.0
	q.tangential_accel_max = -30.0
	shock_ring(root, Vector3(0, 0.08, 0), rec.color, 2.5, 0.35, 0.14)
	shock_ring(root, waist, rec.accent, 2.2, 0.3, 0.06)


## `key`'s radius for Voyager `u` (its learned rank, talents included),
## or `fallback` when it can't be read (a puppet without abilities).
static func _ability_radius(u, key: String, fallback: float) -> float:
	var ab = u.get("abilities")
	if ab is Dictionary and ab.has(key) and ab[key] != null:
		return float(ab[key].radius)
	return fallback


## Gravity Hook (Monolith's E): space folds in. A violet ring snaps in from
## the hook's reach to Monolith, motes rush inward along it, and a dark core
## flares at his feet as the caught enemies arrive.
static func gravity_hook(root: Node3D, rec: Dictionary, r: float) -> void:
	var s := motif_spec(rec, "aura", 1.0)
	s["ring"] = [r * 0.9, r]
	s["ring_axis"] = Vector3.UP
	s["pos"] = Vector3(0, 0.5, 0)
	s["radial"] = -r * 9.0
	s["speed"] = 0.0
	s["gravity"] = Vector3.ZERO
	s["life"] = 0.3
	s["once"] = true
	s["amount"] = clampi(int(r * 12.0), 24, 64)
	var p := particles(root, s)
	p.tangential_accel_min = 18.0
	p.tangential_accel_max = 18.0
	collapse_ring(root, Vector3(0, 0.08, 0), rec.accent, r, 0.3, 0.12)
	flash(root, Vector3(0, 0.9, 0), rec.color.darkened(0.3), 1.1, 0.35)


## Mass Shell (Monolith's W): hexagonal plates lock around him for the
## shield's length; the burst when it runs out is shell_burst below.
static func mass_shell(u, rec: Dictionary, sc: float, _dur: float) -> void:
	var root := spawn_root(u.global_position, 0.6)
	if root == null:
		return
	nova(root, Vector3(0, 1.0 * sc, 0), rec.accent, 1.3 * sc, 0.4, 1.0)
	var s := motif_spec(rec, "aura", sc, true)
	s["ring"] = [1.1 * sc, 1.25 * sc]
	s["radial"] = -2.0
	s["speed"] = 0.3
	s["life"] = 0.35
	s["once"] = true
	s["amount"] = 18
	particles(root, s)


## Mass Shell bursting as it runs out: the plates blow outward in a hard
## hexagonal shockwave out to the burst's reach.
static func shell_burst(ev: Dictionary) -> void:
	var u = ev.get("unit")
	if not _ok(u):
		return
	var rec := FxCatalog.recipe(ev.get("st", ""), ev.get("ak", ""))
	var sc := _scale(u)
	var root := spawn_root(Vector3(u.global_position.x, 0.0, u.global_position.z), 0.9)
	if root == null:
		return
	nova(root, Vector3(0, 1.0 * sc, 0), rec.accent, 2.0 * sc, 0.3, 1.0)
	shock_ring(root, Vector3(0, 0.1, 0), rec.color, 3.0, 0.35, 0.18)
	var b := motif_spec(rec, "burst", sc, true)
	b["pos"] = Vector3(0, 1.0 * sc, 0)
	b["tex"] = "shard"
	b["amount"] = 26
	b["speed"] = 6.0
	particles(root, b)


## Singularity charging (Monolith's R): two spiral arms of motes wind in
## from the rim to the center for the whole charge, showing the drag pull.
static func singularity_drag(parent: Node3D, rec: Dictionary, r: float, delay: float) -> void:
	for accent in [false, true]:
		var s := motif_spec(rec, "aura", 1.0, accent)
		s["ring"] = [r * 0.8, r]
		s["ring_axis"] = Vector3.UP
		s["pos"] = Vector3(0, 0.25, 0)
		s["radial"] = -r * 2.4
		s["speed"] = 0.0
		s["gravity"] = Vector3.ZERO
		s["life"] = clampf(delay, 0.4, 1.0)
		s["amount"] = clampi(int(r * 10.0), 16, 48)
		var p := particles(parent, s)
		var turn := 9.0 if accent else -9.0
		p.tangential_accel_min = turn
		p.tangential_accel_max = turn


## A two-fisted ground slam (Coil's Polar Slam): charge gathers at the fists
## while the slam winds up for `delay`, then the ground cracks, dust and
## sparks jump and a hard ring rolls out.
static func quake(root: Node3D, rec: Dictionary, sc := 1.0, delay := 0.25) -> void:
	flash(root, Vector3(0, 1.6 * sc, 0), rec.accent, 0.9 * sc, maxf(delay, 0.1))
	var tree := root.get_tree()
	if tree == null:
		return
	tree.create_timer(maxf(delay, 0.0), false).timeout.connect(func() -> void:
		if not is_instance_valid(root):
			return
		ground_flash(root, rec, 2.5, DAMAGE_EDGE)
		shock_ring(root, Vector3(0, 0.06, 0), rec.color, 2.6, 0.4, 0.2)
		shock_ring(root, Vector3(0, 0.06, 0), rec.accent, 1.4, 0.3, 0.1)
		nova(root, Vector3(0, 0.2, 0), rec.color, 1.2 * sc, 0.25)
		var d := motif_spec(rec, "burst", sc)
		d["pos"] = Vector3(0, 0.1, 0)
		d["dir"] = Vector3.UP
		d["spread"] = 60.0
		d["amount"] = 30
		particles(root, d))


## Two fans of motif particles thrown out sideways.
static func wings(root: Node3D, rec: Dictionary, sc := 1.0) -> void:
	for side in [-1.0, 1.0]:
		var s := motif_spec(rec, "burst", sc)
		s.erase("sphere")
		s["pos"] = Vector3(0.35 * side * sc, 1.2 * sc, 0)
		s["dir"] = Vector3(side, 0.5, 0)
		s["spread"] = 25.0
		s["amount"] = 16
		particles(root, s)
	flash(root, Vector3(0, 1.1 * sc, 0), rec.accent, 0.9 * sc, 0.25)


## A ring of motes circling over the head.
static func crown(root: Node3D, rec: Dictionary, sc := 1.0) -> void:
	var s := motif_spec(rec, "aura", sc, true)
	s["ring"] = [0.5 * sc, 0.55 * sc]
	s["pos"] = Vector3(0, 2.2 * sc, 0)
	s["speed"] = 0.25
	s["once"] = true
	s["amount"] = 16
	s["life"] = 0.9
	var p := particles(root, s)
	p.tangential_accel_min = 3.0
	p.tangential_accel_max = 3.0
	flash(root, Vector3(0, 2.2 * sc, 0), rec.color, 0.8 * sc, 0.3)


## Motes spiralling up around the body.
static func spiral(root: Node3D, rec: Dictionary, sc := 1.0) -> void:
	var s := motif_spec(rec, "aura", sc)
	s["ring"] = [0.7 * sc, 0.8 * sc]
	s["pos"] = Vector3(0, 0.1, 0)
	s["speed"] = 2.2 * sc
	s["gravity"] = Vector3.ZERO
	s["once"] = true
	s["amount"] = 28
	s["life"] = 0.75
	var p := particles(root, s)
	p.tangential_accel_min = 7.0
	p.tangential_accel_max = 7.0
	burst(root, Vector3(0, 1.0 * sc, 0), rec, 0.5 * sc)


## The recipe's motif bursting outward at `pos` (main and accent sprites).
static func burst(root: Node3D, pos: Vector3, rec: Dictionary, sc := 1.0) -> void:
	var a := motif_spec(rec, "burst", sc)
	a["pos"] = pos
	particles(root, a)
	var b := motif_spec(rec, "burst", sc, true)
	b["pos"] = pos
	particles(root, b)


## A bright billboard flash that swells and fades.
static func flash(root: Node3D, pos: Vector3, col: Color, size: float, life := 0.3) -> void:
	particles(root, {"pos": pos, "col": col.lightened(0.3), "amount": 1, "life": life, "speed": 0.0,
		"size": size, "grow_out": true, "once": true})


## An expanding shockwave ring on the ground.
static func shock_ring(root: Node3D, pos: Vector3, col: Color, radius: float, life := 0.45, width := 0.1) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(2, 2)
	mi.mesh = pm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = RING_SHADER
	m.set_shader_parameter("color", col)
	m.set_shader_parameter("width", width)
	mi.material_override = m
	mi.position = pos + Vector3(0, 0.07, 0)
	mi.scale = Vector3(radius, 1.0, radius)
	root.add_child(mi)
	var tw := mi.create_tween().set_parallel()
	tw.tween_method(func(v: float) -> void: m.set_shader_parameter("radius", v), 0.15, 0.95, life) \
		.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_method(func(v: float) -> void: m.set_shader_parameter("alpha", v), 1.0, 0.0, life).set_ease(Tween.EASE_IN)
	return mi


## shock_ring in reverse: a ring that starts `radius` wide and collapses
## onto its center (Monolith's Gravity Hook).
static func collapse_ring(root: Node3D, pos: Vector3, col: Color, radius: float, life := 0.3, width := 0.1) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(2, 2)
	mi.mesh = pm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = RING_SHADER
	m.set_shader_parameter("color", col)
	m.set_shader_parameter("width", width)
	m.set_shader_parameter("radius", 0.95)
	m.set_shader_parameter("alpha", 1.0)
	mi.material_override = m
	mi.position = pos + Vector3(0, 0.07, 0)
	mi.scale = Vector3(radius, 1.0, radius)
	root.add_child(mi)
	var tw := mi.create_tween().set_parallel()
	tw.tween_method(func(v: float) -> void: m.set_shader_parameter("radius", v), 0.95, 0.08, life) \
		.set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_method(func(v: float) -> void: m.set_shader_parameter("alpha", v), 1.0, 0.2, life).set_ease(Tween.EASE_IN)
	return mi


## A decal of the recipe's ground pattern, `radius` wide, rimmed in `edge`.
static func ground_decal(root: Node3D, pos: Vector3, rec: Dictionary, radius: float, edge: Color, pattern: String) -> ShaderMaterial:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(2, 2)
	mi.mesh = pm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = GROUND_SHADER
	m.set_shader_parameter("color", rec.color)
	m.set_shader_parameter("edge_color", edge)
	m.set_shader_parameter("pattern", GROUNDS.get(pattern, 0))
	mi.material_override = m
	mi.position = pos + Vector3(0, 0.06, 0)
	mi.scale = Vector3(radius, 1.0, radius)
	root.add_child(mi)
	return m


## The ground pattern flashing and fading under a cast or landing.
static func ground_flash(root: Node3D, rec: Dictionary, radius: float, edge: Color) -> ShaderMaterial:
	var m := ground_decal(root, Vector3.ZERO, rec, radius, edge, rec.ground if rec.ground != "" else "sigil")
	m.set_shader_parameter("spin", 3.0)
	var tw := root.create_tween()
	tw.tween_method(func(v: float) -> void: m.set_shader_parameter("fade", v), 1.0, 0.0, 0.7).set_ease(Tween.EASE_IN)
	return m


## A column of light that narrows and fades.
static func pillar(root: Node3D, pos: Vector3, col: Color, height: float, radius: float, life := 0.5) -> void:
	var mi := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius * 0.6
	cyl.bottom_radius = radius
	cyl.height = height
	cyl.radial_segments = 16
	cyl.cap_top = false
	cyl.cap_bottom = false
	mi.mesh = cyl
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = BEAM_SHADER
	m.set_shader_parameter("color", col)
	mi.material_override = m
	mi.position = pos + Vector3(0, height * 0.5, 0)
	root.add_child(mi)
	var tw := mi.create_tween().set_parallel()
	tw.tween_property(mi, "scale", Vector3(0.25, 1.0, 0.25), life).set_ease(Tween.EASE_IN)
	tw.tween_method(func(v: float) -> void: m.set_shader_parameter("alpha", v), 1.0, 0.0, life)


## A fresnel shell that swells to `radius` and fades (hex lines with `hex`).
static func nova(root: Node3D, pos: Vector3, col: Color, radius: float, life := 0.45, hex := 0.0) -> void:
	var mi := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 1.0
	sph.height = 2.0
	sph.radial_segments = 24
	sph.rings = 12
	mi.mesh = sph
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = BUBBLE_SHADER
	m.set_shader_parameter("color", col)
	m.set_shader_parameter("hex", hex)
	mi.material_override = m
	mi.position = pos
	mi.scale = Vector3.ONE * radius * 0.35
	root.add_child(mi)
	var tw := mi.create_tween().set_parallel()
	tw.tween_property(mi, "scale", Vector3.ONE * radius, life).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_method(func(v: float) -> void: m.set_shader_parameter("alpha", v), 1.0, 0.0, life).set_ease(Tween.EASE_IN)


## A glowing beam from `a` to `b` (world positions) that fades.
static func beam(a: Vector3, b: Vector3, col: Color, life := 0.35, width := 0.1) -> void:
	var len := a.distance_to(b)
	if len < 0.05:
		return
	var root := spawn_root((a + b) * 0.5, life + 0.1)
	if root == null:
		return
	var mi := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = width
	cyl.bottom_radius = width
	cyl.height = 1.0
	cyl.radial_segments = 8
	cyl.cap_top = false
	cyl.cap_bottom = false
	mi.mesh = cyl
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = BEAM_SHADER
	m.set_shader_parameter("color", col)
	m.set_shader_parameter("scroll", 4.0)
	mi.material_override = m
	root.add_child(mi)
	mi.global_basis = _basis_along(b - a) * Basis.from_scale(Vector3(1.0, len, 1.0))
	var tw := mi.create_tween()
	tw.tween_method(func(v: float) -> void: m.set_shader_parameter("alpha", v), 1.0, 0.0, life).set_ease(Tween.EASE_IN)


## A billboard sprite (halos, status icons) that stays until its parent goes.
static func sprite(col: Color, size: float, tex_kind: String, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	mi.mesh = q
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.no_depth_test = false
	m.albedo_texture = tex(tex_kind)
	m.albedo_color = Color(col.r * 1.4, col.g * 1.4, col.b * 1.4, col.a * 0.8)
	mi.material_override = m
	mi.position = pos
	return mi


## A trail that follows `u` while it dashes, in the recipe's motif.
static func dash_trail(u, rec: Dictionary) -> void:
	var f := Follow.new()
	f.target = u
	f.offset = Vector3(0, 0.6, 0)
	f.until_not_dashing = true
	f.max_time = 1.5
	f.linger = 0.8
	if not spawn_into_world(f, u.global_position + f.offset):
		return
	var t := motif_spec(rec, "trail", 1.2)
	t["amount"] = 40
	particles(f, t)
	var t2 := motif_spec(rec, "trail", 1.0, true)
	t2["amount"] = 20
	particles(f, t2)
	f.add_child(sprite(rec.color, 1.0, "dot", Vector3.ZERO))


## A self-buff aura on `u` for `life` seconds: motes rising in its motif.
static func aura(u, rec: Dictionary, life: float, ak := "") -> void:
	var sc := _scale(u)
	var root := attach_root(u, life + 1.0)
	if root == null:
		return
	var s := motif_spec(rec, "aura", sc)
	s["pos"] = Vector3(0, 0.15, 0)
	particles(root, s)
	var s2 := motif_spec(rec, "aura", sc, true)
	s2["ring"] = [0.6 * sc, 0.65 * sc]
	s2["pos"] = Vector3(0, 1.0 * sc, 0)
	s2["speed"] = 0.1
	s2["amount"] = 10
	var p2 := particles(root, s2)
	p2.tangential_accel_min = 5.0
	p2.tangential_accel_max = 5.0
	if ak == "shield" or ak == "stasis":
		nova(root, Vector3(0, 1.0 * sc, 0), rec.color, 1.0 * sc, 0.5, 1.0)
	root.add_child(StopAfter.new(life))


## A particle spec in the recipe's motif for `mode`: "burst" (one shot,
## outward), "trail" (world-space, slow), "aura" (rising around a body).
## `accent` picks the accent sprite and color.
static func motif_spec(rec: Dictionary, mode: String, sc := 1.0, accent := false) -> Dictionary:
	var m: Dictionary = MOTIFS.get(rec.get("motif", ""), MOTIFS["embers"])
	var tex_kind: String = m["tex2"] if accent else m["tex"]
	var dark: bool = m.get("dark2" if accent else "dark", false)
	var col: Color = rec.accent if accent else rec.color
	if dark:
		col = Color(col.darkened(0.55), 0.7)
	var s := {"tex": tex_kind, "col": col, "add": not dark, "size": m["size"] * (0.75 if accent else 1.0) * sc,
		"gravity": m["g"], "life": m["life"], "speed": m["speed"] * sc, "damping": m.get("damping", 0.0),
		"radial": m.get("radial", 0.0), "spin": m.get("spin", false)}
	if m.get("grow", 1.0) > 1.0:
		s["grow"] = m["grow"]
	match mode:
		"burst":
			s["once"] = true
			s["amount"] = 10 if accent else 20
			s["sphere"] = 0.2 * sc
			s["spread"] = 180.0
		"trail":
			s["world"] = true
			s["amount"] = 24
			s["sphere"] = 0.1 * sc
			s["speed"] = m["speed"] * 0.2
			s["spread"] = 180.0
			s["life"] = m["life"] * 0.9
		"aura":
			s["amount"] = 14
			s["ring"] = [0.35 * sc, 0.55 * sc]
			s["dir"] = Vector3.UP
			s["speed"] = maxf(0.3, m["speed"] * 0.35)
			s["spread"] = 25.0
	return s


## Builds a CPUParticles3D from a spec (NpcFx._emit keys, plus the sprite
## kinds in SPRITES and "spin") under `parent`.
static func particles(parent: Node3D, s: Dictionary) -> CPUParticles3D:
	var kind: String = s.get("tex", "dot")
	var p := NpcFx._emit(null, s)
	if kind in SPRITES:
		var q := p.mesh as QuadMesh
		q.material.albedo_texture = tex(kind)
	if s.get("spin", false):
		p.angle_min = 0.0
		p.angle_max = 360.0
		p.angular_velocity_min = -240.0
		p.angular_velocity_max = 240.0
	if parent != null:
		parent.add_child(p)
	return p


## A sprite texture: NpcFx's dot, spark, smoke and shard, or one of SPRITES
## drawn once at 64 x 64 from a distance function.
static func tex(kind: String) -> Texture2D:
	if kind == "streak":
		return _streak_tex()
	if not kind in SPRITES:
		return NpcFx._texture(kind)
	if _tex.has(kind):
		return _tex[kind]
	var n := 64
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var p := Vector2((x + 0.5) / n * 2.0 - 1.0, (y + 0.5) / n * 2.0 - 1.0)
			var d := _sdf(kind, p)
			var core := clampf(0.5 - d / 0.05, 0.0, 1.0)
			var glow := 0.4 * exp(-maxf(d, 0.0) * 9.0)
			img.set_pixel(x, y, Color(1, 1, 1, clampf(maxf(core, glow), 0.0, 1.0)))
	var t := ImageTexture.create_from_image(img)
	_tex[kind] = t
	return t


## A skillshot ground streak: bright side edges and a soft fill, fading
## toward the tail (v = 1) and rounded at the head (v = 0).
static func _streak_tex() -> Texture2D:
	if _tex.has("streak"):
		return _tex["streak"]
	var n := 64
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var u := absf((x + 0.5) / n * 2.0 - 1.0)
			var v := (y + 0.5) / n
			var edge := exp(-pow((u - 0.9) / 0.06, 2.0))
			var fill := 0.28 * (1.0 - smoothstep(0.85, 1.0, u))
			var along := (1.0 - v) * smoothstep(0.0, 0.08, v)
			img.set_pixel(x, y, Color(1, 1, 1, clampf((edge + fill) * along, 0.0, 1.0)))
	var t := ImageTexture.create_from_image(img)
	_tex["streak"] = t
	return t


## Signed distance (roughly; negative inside) to sprite `kind` at `p` in [-1, 1]^2.
static func _sdf(kind: String, p: Vector2) -> float:
	var r := p.length()
	var ang := atan2(p.y, p.x)
	match kind:
		"ring":
			return absf(r - 0.68) - 0.11
		"frame":
			return absf(maxf(absf(p.x), absf(p.y)) - 0.6) - 0.1
		"square":
			return maxf(absf(p.x), absf(p.y)) - 0.5
		"hex":
			return absf(maxf(absf(p.x) * 0.866 + absf(p.y) * 0.5, absf(p.y)) - 0.66) - 0.1
		"star":
			return r - (0.22 + 0.62 * pow(0.5 + 0.5 * cos(5.0 * ang + PI / 2.0), 4.0))
		"petal":
			return (Vector2(p.x / 0.42, p.y / 0.88).length() - 1.0) * 0.4
		"flake":
			var arm := 9.0
			for k in 3:
				var a := k * PI / 3.0
				arm = minf(arm, absf(p.x * sin(a) - p.y * cos(a)))
			return maxf(arm - 0.07, r - 0.88)
		"bolt":
			var pts := [Vector2(-0.1, -0.95), Vector2(0.25, -0.2), Vector2(-0.25, 0.15), Vector2(0.1, 0.95)]
			var best := 9.0
			for i in 3:
				best = minf(best, _seg(p, pts[i], pts[i + 1]))
			return best - 0.08
		"tri":
			return maxf(absf(p.x) * 0.866 - p.y * 0.5, p.y) - 0.42
		"plus":
			return minf(maxf(absf(p.x) - 0.17, absf(p.y) - 0.66), maxf(absf(p.y) - 0.17, absf(p.x) - 0.66))
		"link":
			return absf(Vector2(p.x / 0.5, p.y / 0.85).length() - 1.0) * 0.45 - 0.07
		"cross":
			var ring := absf(r - 0.55) - 0.06
			var v := maxf(absf(p.x) - 0.05, absf(absf(p.y) - 0.62) - 0.28)
			var h := maxf(absf(p.y) - 0.05, absf(absf(p.x) - 0.62) - 0.28)
			return minf(ring, minf(v, h))
		"chevron":
			# A "^" pointing up the sprite (screen up is -y in the image).
			var line := absf(-p.y - (0.45 - 0.9 * absf(p.x))) * 0.74
			return maxf(line - 0.11, absf(p.x) - 0.7)
		"slash":
			var ring := absf(r - 0.62) - 0.08
			var cut := maxf(absf(p.x - p.y) * 0.707 - 0.07, r - 0.62)
			return minf(ring, cut)
		"eye":
			var lens := maxf((p - Vector2(0, 0.6)).length() - 0.95, (p + Vector2(0, 0.6)).length() - 0.95)
			return minf(absf(lens) - 0.06, r - 0.2)
	return r - 0.5


static func _seg(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
	return (p - (a + ab * t)).length()


## The projectile head for `rec.shape`, built under `head` (local +Z forward).
static func _shape(head: Node3D, rec: Dictionary, w: float) -> void:
	var c: Color = rec.color
	var hot := DarkRelay.glow_mat(c, 2.2)
	var core := DarkRelay.glow_mat(rec.accent.lerp(Color.WHITE, 0.3), 2.6)
	match rec.shape:
		"lance", "spear":
			var len := 2.0 if rec.shape == "spear" else 1.4
			_mesh(head, _cyl(w * (0.1 if rec.shape == "spear" else 0.16), len), hot, Vector3.ZERO, Vector3(90, 0, 0))
			_mesh(head, _cyl(w * 0.04, len * 1.05), core, Vector3.ZERO, Vector3(90, 0, 0))
			var tip := PrismMesh.new()
			tip.size = Vector3(w * 0.35, w * 0.6, w * 0.35)
			_mesh(head, tip, core, Vector3(0, 0, len * 0.5 + w * 0.25), Vector3(90, 0, 0))
		"bolt":
			var cap := CapsuleMesh.new()
			cap.radius = w * 0.35
			cap.height = w * 2.2
			_mesh(head, cap, hot, Vector3.ZERO, Vector3(90, 0, 0))
			var s := {"tex": "bolt", "col": rec.accent, "amount": 6, "life": 0.12, "sphere": w * 0.5,
				"speed": 0.0, "size": w * 0.9, "spin": true}
			particles(head, s)
		"knife":
			var blade := PrismMesh.new()
			blade.size = Vector3(w * 0.5, w * 1.6, w * 0.08)
			_mesh(head, blade, hot, Vector3.ZERO, Vector3(90, 0, 0))
			_mesh(head, _box(Vector3(w * 0.06, w * 0.06, w * 1.4)), core, Vector3.ZERO, Vector3.ZERO)
		"wave":
			var sph := SphereMesh.new()
			sph.radius = 0.5
			sph.height = 1.0
			_mesh(head, sph, hot, Vector3.ZERO, Vector3.ZERO).scale = Vector3(w * 2.6, w * 0.25, w * 0.5)
			_mesh(head, sph, core, Vector3(0, 0, w * 0.1), Vector3.ZERO).scale = Vector3(w * 1.8, w * 0.12, w * 0.25)
		"front":
			# A crackling wall `w` wide that bows forward in the middle: glowing
			# slats with a white-hot core line and arcs jumping along it.
			var n := clampi(int(w / 0.5), 4, 24)
			for i in n:
				var t := (float(i) + 0.5) / float(n) * 2.0 - 1.0
				var x := t * w * 0.5
				var z := (1.0 - t * t) * w * 0.08
				var hgt := 1.1 + 0.35 * (1.0 - absf(t))
				_mesh(head, _box(Vector3(w / float(n) * 0.8, hgt, 0.12)), hot, Vector3(x, hgt * 0.5 - 0.6, z), Vector3(0, -t * 18.0, 0))
				_mesh(head, _box(Vector3(w / float(n) * 0.85, 0.08, 0.16)), core, Vector3(x, hgt - 0.6, z + 0.02), Vector3(0, -t * 18.0, 0))
			var arcs := {"tex": "bolt", "col": rec.accent, "amount": clampi(int(w * 4.0), 12, 48), "life": 0.14,
				"box": Vector3(w * 0.5, 0.5, 0.1), "speed": 0.0, "size": 0.7, "spin": true}
			particles(head, arcs)
		"claw":
			var tip := PrismMesh.new()
			tip.size = Vector3(w * 0.5, w * 0.7, w * 0.3)
			_mesh(head, tip, hot, Vector3(0, 0, w * 0.2), Vector3(90, 0, 0))
			for side in [-1.0, 1.0]:
				_mesh(head, _box(Vector3(w * 0.08, w * 0.08, w * 0.6)), core, Vector3(side * w * 0.3, 0, 0), Vector3(0, side * 25.0, 0))
		"swarm":
			var spin := Spin.new()
			spin.axis = Vector3(0, 0, 1)
			spin.rate = 9.0
			head.add_child(spin)
			for i in 3:
				var a := i * TAU / 3.0
				var sph := SphereMesh.new()
				sph.radius = w * 0.18
				sph.height = w * 0.36
				_mesh(spin, sph, hot if i > 0 else core, Vector3(cos(a), sin(a), 0) * w * 0.45, Vector3.ZERO)
		"disc":
			var spin := Spin.new()
			spin.rate = 12.0
			head.add_child(spin)
			var cyl := CylinderMesh.new()
			cyl.top_radius = w * 0.55
			cyl.bottom_radius = w * 0.55
			cyl.height = w * 0.08
			_mesh(spin, cyl, hot, Vector3.ZERO, Vector3.ZERO)
			_mesh(spin, _box(Vector3(w * 1.2, w * 0.1, w * 0.12)), core, Vector3.ZERO, Vector3.ZERO)
		"star":
			var spin := Spin.new()
			spin.axis = Vector3(0, 0, 1)
			spin.rate = 6.0
			head.add_child(spin)
			var sph := SphereMesh.new()
			sph.radius = w * 0.25
			sph.height = w * 0.5
			_mesh(spin, sph, core, Vector3.ZERO, Vector3.ZERO)
			for k in 4:
				_mesh(spin, _box(Vector3(w * 0.08, w * 1.1, w * 0.08)), hot, Vector3.ZERO, Vector3(0, 0, k * 45.0))
		_:  # orb
			var sph := SphereMesh.new()
			sph.radius = w * 0.45
			sph.height = w * 0.9
			_mesh(head, sph, hot, Vector3.ZERO, Vector3.ZERO)
			var inner := SphereMesh.new()
			inner.radius = w * 0.22
			inner.height = w * 0.44
			_mesh(head, inner, core, Vector3.ZERO, Vector3.ZERO)


static func _mesh(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, rot_deg: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi


static func _cyl(radius: float, height: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = radius
	c.bottom_radius = radius
	c.height = height
	c.radial_segments = 8
	return c


static func _box(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b


## A basis whose Y axis points along `dir` (for cylinders drawn as beams).
static func _basis_along(dir: Vector3) -> Basis:
	var y := dir.normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.dot(Vector3.FORWARD)) < 0.95 else Vector3.RIGHT).normalized()
	var z := x.cross(y).normalized()
	return Basis(x, y, z)


## How big effects on unit `u` should be (1 for a typical champion).
static func _scale(u) -> float:
	if not _ok(u):
		return 1.0
	return clampf(u.radius / 0.55, 0.6, 2.5)


static func _ok(u) -> bool:
	return u != null and is_instance_valid(u) and u.is_inside_tree()


# ------------------------------------------------------------ helper nodes

## Keeps its particles on a moving target (a shot or a dashing champion);
## when the target is gone, or stops dashing, it stops emitting and frees
## itself once the last particles fade.
class Follow extends Node3D:
	var target: Node3D
	var offset := Vector3.ZERO
	var linger := 0.8
	var until_not_dashing := false
	var max_time := 0.0
	var _t := 0.0
	var _done := false

	func _process(delta: float) -> void:
		if _done:
			return
		_t += delta
		var on := target != null and is_instance_valid(target) and target.is_inside_tree()
		if on and until_not_dashing and _t > 0.1 and target.get("dashing") != true:
			on = false
		if on and max_time > 0.0 and _t > max_time:
			on = false
		if on:
			global_position = target.global_position + offset
			return
		_done = true
		for c in get_children():
			if c is CPUParticles3D:
				c.emitting = false
			elif c is MeshInstance3D:
				c.visible = false
		get_tree().create_timer(linger, false).timeout.connect(queue_free)


## Stops its sibling particles after `seconds` (auras, channels) and hides
## its sibling meshes, so they fade out while the root lives on a moment.
class StopAfter extends Node:
	var left := 1.0

	func _init(seconds: float) -> void:
		left = seconds

	func _process(delta: float) -> void:
		left -= delta
		if left > 0.0:
			return
		for c in get_parent().get_children():
			if c is CPUParticles3D:
				c.emitting = false
			elif c is MeshInstance3D:
				c.visible = false
		queue_free()


## Spins its children (swarm, disc and star projectile heads).
class Spin extends Node3D:
	var axis := Vector3.UP
	var rate := 8.0

	func _process(delta: float) -> void:
		rotate_object_local(axis, rate * delta)


## A skillshot's footprint on the ground: a team-colored streak as wide as
## the shot's hitbox trailing behind it, so its lane and width read at a
## glance. Fades out after the shot ends.
class ShotStreak extends MeshInstance3D:
	const LENGTH := 2.6
	var shot: Node3D
	var color := Color.WHITE
	var hostile := false
	var _mat: StandardMaterial3D
	var _gone := 0.0

	func _ready() -> void:
		var q := QuadMesh.new()
		q.size = Vector2(1, 1)
		q.orientation = PlaneMesh.FACE_Y
		mesh = q
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_mat = StandardMaterial3D.new()
		_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_mat.no_depth_test = false
		_mat.albedo_texture = AbilityFx.tex("streak")
		_mat.albedo_color = Color(color, 0.85 if hostile else 0.55)
		material_override = _mat
		_follow()

	func _follow() -> void:
		var w: float = maxf(float(shot.width), 0.5)
		var d: Vector3 = shot.dir
		d.y = 0.0
		d = d.normalized() if d.length() > 0.01 else Vector3.FORWARD
		var gp := shot.global_position
		var len := clampf(float(shot._traveled), 0.3, LENGTH)
		global_position = Vector3(gp.x, 0.05, gp.z) - d * len * 0.5
		basis = Basis(d.cross(Vector3.UP).normalized(), Vector3.UP, -d) * Basis.from_scale(Vector3(w, 1, len))

	func _process(delta: float) -> void:
		if shot != null and is_instance_valid(shot) and shot.is_inside_tree():
			_follow()
			return
		_gone += delta
		_mat.albedo_color.a = maxf(0.0, (0.85 if hostile else 0.55) * (1.0 - _gone / 0.25))
		if _gone >= 0.25:
			queue_free()


## Fills an AreaEffect's telegraph as its delay runs out.
class Telegraph extends Node3D:
	var area: Node
	var mat: ShaderMaterial

	func _process(_delta: float) -> void:
		if mat == null or area == null or not is_instance_valid(area):
			return
		mat.set_shader_parameter("progress", clampf(area._time / maxf(area.delay, 0.01), 0.0, 1.0))
		if area._fired:
			visible = false


## Fades a FieldEffect's zone in over its delay and starts its motes.
class FieldGlow extends Node3D:
	var field: Node
	var mat: ShaderMaterial
	var motes: CPUParticles3D

	func _process(_delta: float) -> void:
		if mat == null or field == null or not is_instance_valid(field) or field.ability == null:
			return
		var d: float = field.ability.delay
		var t: float = field._time
		var on := t >= d
		mat.set_shader_parameter("progress", 1.0 if on else clampf(t / maxf(d, 0.01), 0.0, 1.0))
		mat.set_shader_parameter("fade", 1.0 if on else 0.5)
		var left: float = d + field.ability.duration - t
		if left < 0.4:
			mat.set_shader_parameter("fade", clampf(left / 0.4, 0.0, 1.0))
		if motes != null and on and not motes.emitting and left > 0.3:
			motes.emitting = true


## The line from a hook's or grapple's head back to the caster's hand.
class Tether extends MeshInstance3D:
	var shot: Node3D
	var caster: Node3D
	var color := Color.WHITE
	var _mat: ShaderMaterial

	func _ready() -> void:
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.04
		cyl.bottom_radius = 0.04
		cyl.height = 1.0
		cyl.radial_segments = 6
		cyl.cap_top = false
		cyl.cap_bottom = false
		mesh = cyl
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_mat = ShaderMaterial.new()
		_mat.shader = AbilityFx.BEAM_SHADER
		_mat.set_shader_parameter("color", color)
		_mat.set_shader_parameter("scroll", -3.0)
		material_override = _mat

	func _process(_delta: float) -> void:
		if shot == null or not is_instance_valid(shot) or caster == null or not is_instance_valid(caster):
			queue_free()
			return
		var a: Vector3 = caster.global_position + Vector3(0, 1.0, 0)
		var b: Vector3 = shot.global_position
		var len := a.distance_to(b)
		visible = len > 0.1
		if not visible:
			return
		global_position = (a + b) * 0.5
		global_basis = AbilityFx._basis_along(b - a) * Basis.from_scale(Vector3(1.0, len, 1.0))
