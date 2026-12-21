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
## Glow budget (visual overhaul): effect particles are never wider than
## MAX_MOTE (a flash: MAX_FLASH) and never grow past MAX_GROW, so a cast reads
## by its shape, not as a blob of light. Columns of light wider than
## WIDE_PILLAR are dimmed to WIDE_PILLAR_GAIN.
const MAX_MOTE := 0.45
const MAX_FLASH := 1.0
const MAX_GROW := 1.6
const WIDE_PILLAR := 0.6
const WIDE_PILLAR_GAIN := 0.3
## Dashes that draw their own landing, so they leave no ground-pattern wake.
const OWN_LANDING_DASHES := ["bivouac:E", "summit:E"]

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
	# Q.U.I.N.N.: low rolling dust clouds.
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
	# Bivouac: soft cream foam puffs that swell and settle, orange tape specks.
	"foam": {"tex": "smoke", "tex2": "dot", "g": Vector3(0, -1.6, 0), "size": 0.26, "life": 0.9, "speed": 2.0, "grow": 1.8, "damping": 1.6},
	"doppler": {"tex": "chevron", "tex2": "spark", "g": Vector3.ZERO, "size": 0.14, "life": 0.35, "speed": 5.5, "damping": 3.0},
	# Summit: chunky scree that drops hard, with snow flakes drifting after it.
	"scree": {"tex": "square", "tex2": "flake", "g": Vector3(0, -9, 0), "size": 0.17, "life": 1.0, "speed": 3.4, "spin": true, "damping": 0.4},
	# Strafe: short muzzle streaks with brass casings tumbling out and down.
	# Payload: designator crosshair glints and red dots.
	"designator": {"tex": "cross", "tex2": "dot", "g": Vector3(0, -2, 0), "size": 0.12, "life": 0.6, "speed": 2.0, "grow": 1.6},
	# Stowaway: crate splinters tumbling out, magenta knife slashes.
	"cargo": {"tex": "square", "tex2": "slash", "g": Vector3(0, -7, 0), "size": 0.13, "life": 0.7, "speed": 3.2, "spin": true, "damping": 0.8},
	# Drogue: re-entry embers streaking down, scorched slashes.
	"reentry": {"tex": "spark", "tex2": "slash", "g": Vector3(0, -4, 0), "size": 0.1, "life": 0.5, "speed": 5.0, "damping": 1.2},
	"tracers": {"tex": "slash", "tex2": "square", "g": Vector3(0, -6, 0), "size": 0.09, "life": 0.4, "speed": 6.0, "spin": true, "damping": 1.5},
	# Epoch: ivory clock hands flung out spinning, slowing to a stop, with
	# small dial rings.
	"clockwork": {"tex": "hand", "tex2": "ring", "g": Vector3(0, -0.5, 0), "size": 0.2, "life": 0.8, "speed": 2.4, "spin": true, "damping": 3.5},
	# Zerus: violet Shroud dust that hangs and drifts back in, with dark
	# smoke behind it.
	"shroud": {"tex": "dot", "tex2": "smoke", "dark2": true, "g": Vector3(0, 0.15, 0), "size": 0.13, "life": 1.3, "speed": 1.2, "damping": 1.6, "radial": -1.5, "grow": 1.5},
	# Roche: moon-ring chips drawn inward like a tide, with silver dust.
	"moonchips": {"tex": "square", "tex2": "dot", "g": Vector3(0, -1.2, 0), "size": 0.11, "life": 1.0, "speed": 1.8, "spin": true, "radial": -2.2, "damping": 0.8},
	# Vela: pale foil sail scraps caught on the solar wind, gold glints, light
	# and floaty, streaming off rather than falling.
	# Hawser: braided cable links flicked off the line, steel-cyan sparks.
	"cable": {"tex": "link", "tex2": "slash", "g": Vector3(0, -3, 0), "size": 0.12, "life": 0.55, "speed": 3.6, "spin": true, "damping": 2.0},
	# Coupler: heavy chain links shaken loose, lime sparks and rust grit.
	"chain": {"tex": "link", "tex2": "spark", "g": Vector3(0, -6, 0), "size": 0.16, "life": 0.7, "speed": 3.0, "spin": true, "damping": 1.6},
	"bite": {"tex": "tri", "tex2": "dot", "g": Vector3(0, -4.5, 0), "size": 0.15, "life": 0.7, "speed": 2.9, "spin": true, "damping": 1.2},
	"sails": {"tex": "tri", "tex2": "spark", "g": Vector3(0, 0.6, 0), "size": 0.16, "life": 0.9, "speed": 2.6, "spin": true, "damping": 2.2, "grow": 1.2},
	# Geyser: white vent steam billows with ice-cyan frost shards thrown through them.
	"vent": {"tex": "smoke", "tex2": "shard", "g": Vector3(0, 0.8, 0), "size": 0.3, "life": 0.8, "speed": 2.4, "damping": 2.4, "grow": 1.8},
}

## Ground patterns (fx_ground.gdshader `pattern`).
const GROUNDS := {"rings": 0, "hex": 1, "spokes": 2, "spiral": 3, "sigil": 4, "cracks": 5, "grid": 6,
	"dots": 7, "petals": 8, "waves": 9, "reticle": 10, "vortex": 11, "chevrons": 12,
	"escort": 13, "capstan": 14, "bulwark": 15, "anchor": 16, "fleet": 17,
	"pilot_light": 18, "flare": 19, "plasma": 20, "jacket": 21, "meltdown": 22,
	"rimebud": 23, "ice_lance": 24, "floe": 25, "frost_shell": 26, "whiteout": 27}
## Cast flashes.
const FORMS := ["ring", "pillar", "nova", "spiral", "sigil", "implode", "burst", "wings", "crown", "crest", "seal"]
## Projectile heads.
const SHAPES := ["orb", "lance", "bolt", "knife", "spear", "wave", "claw", "swarm", "disc", "star", "front", "singularity", "plasmoid", "spindle"]

const SPRITES := ["ring", "frame", "square", "hex", "star", "petal", "flake", "bolt", "tri", "plus",
	"link", "cross", "chevron", "slash", "eye", "hand"]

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


## True when whoever is watching can see unit `u`: it is drawn (not hidden
## by fog or dead) and the viewer's team sees it (fog, static clouds,
## stealth, Oasis; online, while the server is sending it). Effects that
## follow or react to a unit check this so they never give it away.
static func viewer_sees(u) -> bool:
	if not _ok(u) or not u.is_visible_in_tree():
		return false
	var vt := Game.viewer_team()
	return vt < 0 or Game.can_see(vt, u)


## True when `team`'s effects are an enemy's to whoever is watching.
static func is_hostile(team: int) -> bool:
	var v := viewer_team
	if v < 0:
		v = Game.viewer_team()
		if v < 0:
			v = Game.TEAM_BLUE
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


## Online: gives a puppet zone's stand-in ability `a` the fields that make
## rim_for pick rim style `style` (1 hazard dashes, 2 slow dots, 0 solid).
## Visual only: puppet zones never apply them.
static func apply_rim(a, style: int) -> void:
	if a == null:
		return
	match style:
		1:
			a.stun_duration = maxf(a.stun_duration, 1.0)
		2:
			a.slow_pct = maxf(a.slow_pct, 0.1)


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
	# A hidden leaper can still warn a viewer who sees its destination.
	var team := Game.viewer_team()
	if team >= 0 and ev.get("st", "") in ["summit:Q", "summit:E", "summit:R", "bivouac:E"] and not Game.can_see(team, u):
		match ev.st:
			"summit:E":
				summit_cast(ev, u, rec)
			"bivouac:E":
				_bivouac_cast(ev, u, rec)
		return
	# A hidden Null's Event Void: no take-off flash where it can't be seen,
	# only the charge count (the shards hide with Null) and a landing it may
	# dash into sight with (visuals/null_fx.gd).
	if ev.get("st", "") == "null:R" and not viewer_sees(u):
		NullFx.cast_unseen(ev, u, rec)
		return
	# Epoch's Leap Second and Midnight draw their own (visuals/epoch_fx.gd).
	if EpochFx.cast(ev, u, rec):
		return
	# Hawser's Whipcrack, Belay and Hard Over draw their own (visuals/hawser_fx.gd).
	if HawserFx.is_hawser(u) and HawserFx.cast(ev, u, rec):
		return
	# Coupler's Buffer and Runaway Train draw their own (visuals/coupler_fx.gd).
	if CouplerFx.is_coupler(u) and CouplerFx.cast(ev, u, rec):
		return
	# Geyser's leg slams, Steam Mantle dome and Blowhole vent blast (visuals/geyser_fx.gd).
	if GeyserFx.is_geyser(u) and GeyserFx.cast(ev, u, rec):
		return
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
			if ak == "hook":
				# DEV rework: a line skillshot (dress_shot draws the head).
				gravity_hook_throw(root, rec, _scale(u))
			else:
				gravity_hook(root, rec, _ability_radius(u, "E", 4.0))
		"bivouac:Q", "bivouac:E", "bivouac:R":
			_bivouac_cast(ev, u, rec)
		"monolith:W":
			mass_shell(u, rec, _scale(u), float(ev.get("dur", 3.0)))
			var sd := _w_speed_duration(u, 2.5)
			if sd > 0.0:
				speed_trail(u, sd)
		"summit:Q", "summit:W", "summit:E", "summit:R":
			summit_cast(ev, u, rec)
		"zerus:CQ", "zerus:CW", "zerus:E", "zerus:R":
			# Zerus: Wick's thread, the Seep streak, Inversion's collapse
			# and the Phase Change ring (visuals/zerus_fx.gd).
			ZerusFx.cast(ev, u, rec, root)
		"null:R":
			# Event Void's charges, landing implosion and closing horizon
			# (visuals/null_fx.gd).
			NullFx.cast(ev, u, rec, root)
	if ev.get("dash", false) and not ak in ["dash", "engage_dash", "ally_dash"]:
		dash_trail(u, rec)
	match ak:
		"dash", "engage_dash", "ally_dash", "ram":
			dash_trail(u, rec)
		"target_shot":
			# Long Haul (DEV rework): the targeting computer locks on. A
			# reticle snaps shut on the enemy Voyager nearest the aim point
			# and a thin lock line joins it to the gun; the homing slug
			# itself is a SignalHop with the "lance" look.
			var aim := Vector3(ev.get("px", origin.x), 0.0, ev.get("pz", origin.z))
			var locked = lock_target(u, aim, float(ev.get("rng", 26.0)))
			flash(root, Vector3(0.45, 1.1, 0), rec.color, 1.0, 0.2)
			if locked != null:
				var lr := spawn_root(Vector3(locked.global_position.x, 0.0, locked.global_position.z), 0.8)
				if lr != null:
					shock_ring(lr, Vector3(0, 1.0, 0), Color.WHITE, 1.4, 0.35, 0.05)
					shock_ring(lr, Vector3(0, 0.06, 0), rec.accent, 1.1, 0.5, 0.08)
				beam(origin + Vector3(0, 1.2, 0), locked.global_position + Vector3(0, 1.0, 0), rec.accent, 0.3, 0.03)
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
		"homing_beacon":
			# A lock-on: a signal line to the tagged ally and a guide light
			# dropping onto them (FxDirector aims px/pz at the tagged unit; the
			# tag ring itself is the Construct).
			var aim := Vector3(ev.get("px", origin.x), 0.0, ev.get("pz", origin.z))
			var to := Vector3(aim.x - origin.x, 0.0, aim.z - origin.z).limit_length(ev.get("rng", 9.0))
			var spot := Vector3(origin.x, 0.0, origin.z) + to
			beam(origin + Vector3(0, 1.4, 0), spot + Vector3(0, 1.0, 0), rec.accent, 0.3, 0.04)
			var lock := spawn_root(spot, 1.2)
			if lock != null:
				pillar(lock, Vector3.ZERO, rec.color, 6.0, 0.25, 0.45)
				collapse_ring(lock, Vector3(0, 0.08, 0), rec.accent, 2.4, 0.4, 0.08)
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
		"slip", "mark_step", "rail_slide", "slide_step":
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
	var pe_key := str(ev.get("st", "")) + "/" + str(ev.get("pe", ""))
	if ev.get("e", "") == "buffed" and ev.has("pe") and FxCatalog.RECIPES.has(pe_key):
		# A buff with its own look (Breach Surge's stacking aura).
		surge_aura(u, FxCatalog.recipe(pe_key), int(ev.get("n", 1)), float(ev.get("sd", 5.0)))
		return
	if ev.get("e", "") in ["healed", "buffed"] and FxCatalog.RECIPES.has(str(ev.get("st", "")) + "/heal"):
		# An ability with its own heal cue (Cutting Torch Dash's pass heal,
		# sent as "healed" or "buffed").
		heal_cue(u, FxCatalog.recipe(str(ev.st) + "/heal"), ev.get("tgt"))
		return
	if ev.get("st", "") == "bivouac:W" and ev.get("e", "") in ["shielded", "buffed", ""]:
		# Patch: the hex panel flies to the ally and a hex shell holds.
		BivouacFx.patch_throw(ev.get("src"), u, FxCatalog.recipe("bivouac:W"), float(ev.get("dur", BivouacFx.W_SHIELD)))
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
	if ev.get("e", "") == "band_hit":
		flash(root, Vector3.ZERO, rec.accent, 0.65 * sc, 0.18)
		return
	flash(root, Vector3.ZERO, rec.color, 1.1 * sc, 0.25)
	burst(root, Vector3.ZERO, rec, 0.7 * sc)
	if ev.get("kin", false):
		var src = ev.get("src")
		var from: Vector3 = src.global_position if _ok(src) else u.global_position
		kinetic_streaks(root, Vector3.ZERO, u.global_position - from, sc)
	if ev.get("st", "") == "summit:Q" and float(ev.get("dur", 0.0)) > 0.0:
		# Rockfall's rim: snow crusts on the feet of the slowed.
		summit_snow_crust(u, rec, ev.dur)
	if ev.get("st", "") == "bivouac:Q":
		# Burst Seal: the foam sets on the slowed enemy's feet.
		BivouacFx.foam_crust(u, float(ev.get("dur", BivouacFx.Q_SLOW)))
	if ev.get("st", "") == "monolith:E" and ev.get("ak", "") == "hook" and u.get("is_champion") == true:
		# Gravity Hook caught a Voyager: the pull and Monolith's lunge.
		gravity_hook_pull(ev.get("src"), u)
	if ev.get("e", "") == "spell_hit":
		var src = ev.get("src")
		if _ok(src):
			beam(src.global_position + Vector3(0, 1.1, 0), root.global_position, rec.color, 0.4, 0.1)
		shock_ring(root, Vector3(0, -1.0 * sc, 0), rec.accent, 1.4 * sc, 0.45)


## Kinetic shape language: a spray of thin white-hot spark streaks, each
## stretched along its flight, thrown mostly along `push` (the way the hit
## travels; any direction when it is zero) and falling under gravity.
static func kinetic_streaks(root: Node3D, pos: Vector3, push: Vector3, sc := 1.0, n := 10) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.name = "KineticStreaks"
	if not _streak_cache.has("mesh"):
		var bm := BoxMesh.new()
		bm.size = Vector3(0.025, 0.26, 0.025)
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(1.0, 0.98, 0.92)
		m.emission_enabled = true
		m.emission = Color(1.0, 0.97, 0.88)
		m.emission_energy_multiplier = 1.6
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.vertex_color_use_as_albedo = true
		bm.material = m
		_streak_cache["mesh"] = bm
		var fade := Gradient.new()
		fade.set_color(0, Color(1, 1, 1, 1))
		fade.set_color(1, Color(1, 1, 1, 0))
		_streak_cache["fade"] = fade
	p.mesh = _streak_cache["mesh"]
	p.color_ramp = _streak_cache["fade"]
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = n
	p.lifetime = 0.35
	p.particle_flag_align_y = true
	var flat := Vector3(push.x, 0.0, push.z)
	if flat.length_squared() > 0.0001:
		p.direction = (flat.normalized() + Vector3(0, 0.45, 0)).normalized()
		p.spread = 50.0
	else:
		p.direction = Vector3.UP
		p.spread = 180.0
	p.initial_velocity_min = 4.5 * sc
	p.initial_velocity_max = 8.0 * sc
	p.gravity = Vector3(0, -14.0, 0)
	p.damping_min = 4.0
	p.damping_max = 7.0
	p.scale_amount_min = 0.7 * sc
	p.scale_amount_max = 1.2 * sc
	p.position = pos
	p.emitting = true
	root.add_child(p)
	return p


static var _streak_cache := {}


## A passive firing on `ev.unit` (and touching `ev.tgt`, if any).
static func passive(ev: Dictionary) -> void:
	if EpochFx.on_passive(ev, null):
		return
	var u = ev.get("unit")
	# Coupler's victim-side events draw on the victim, even with Coupler
	# unseen (online he may not exist on this client yet).
	if CouplerFx.is_target_passive(ev):
		var victim = ev.get("tgt")
		var vt := Game.viewer_team()
		if _ok(victim) and victim.alive and (vt < 0 or victim.team == vt or Game.can_see(vt, victim)):
			CouplerFx.on_passive(ev, u)
		return
	if ZerusFx.is_target_passive(ev):
		u = ev.get("tgt")
		var team := Game.viewer_team()
		if not _ok(u) or not u.alive:
			var pos := Vector2(ev.x, ev.z)
			# Online the server filters ground events for this viewer. Offline
			# (and when spectating a team), use its vision of the impact point.
			var own_team: bool = (_ok(u) and u.team == team) or int(ev.get("tt", -1)) == team
			if team >= 0 and not own_team and Game.vision != null and Game.vision.has_method("point_seen") and not Game.vision.point_seen(team, pos):
				return
			ZerusFx.ground_passive(ev, Vector3(pos.x, 0.0, pos.y), _scale(u))
			return
		if team >= 0 and u.team != team and not Game.can_see(team, u):
			return
	if not _ok(u):
		return
	# Hawser's Snag line, Yank/Reel, tip sparks and Hard Over landings.
	if HawserFx.on_passive(ev, u):
		return
	# Coupler's Slack pulses, Drawbar pulls and Runaway Train grabs/impacts.
	if CouplerFx.on_passive(ev, u):
		return
	# Geyser's cracks, Crackline, Blowhole and Cryovolcano rings.
	if GeyserFx.on_passive(ev, u):
		return
	var pe: String = ev.get("pe", "")
	if pe in ["tether", "tether_end"] and ev.get("st") == "passive:roche":
		var old = u.get_node_or_null("TidebindBeam")
		if old != null:
			u.remove_child(old)
			old.queue_free()
		var target = ev.get("tgt")
		if pe == "tether" and _ok(target):
			var beam_fx := Tether.new()
			beam_fx.name = "TidebindBeam"
			beam_fx.caster = u
			beam_fx.shot = target
			beam_fx.color = FxCatalog.recipe(FxCatalog.passive_key(ev.st, pe)).accent
			beam_fx.held = true
			beam_fx.remaining = float(ev.dur) if ev.has("dur") else u.abilities.E.duration
			u.add_child(beam_fx)
		return
	if pe.begins_with("horizon_tick_"):
		var aura = u.find_child("EventHorizon", true, false)
		var target = ev.get("tgt")
		if u.puppet and aura != null and is_instance_valid(target):
			aura._inside[target] = float(clampi(pe.get_slice("_", 2).to_int() - 1, 0, 3))
		return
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
	if pe == "second_wind":
		root.queue_free()
		summit_second_wind(u, rec, float(ev.get("dur", 4.0)))
		return
	# Zerus: Residue motes, Crystallize's shell and shatter, the execute
	# flash and the two Phase Change bursts (visuals/zerus_fx.gd).
	if ev.get("st", "") == "passive:zerus" and ZerusFx.passive(ev, u, pe, rec, sc, root):
		return
	if rec.form == "seal":
		_crest(root, rec, sc * 0.8)
	if _passive_variant(ev, u, pe, rec, sc, root):
		return
	match rec.form:
		"seal":
			pass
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


## Breach Surge on `u` (each Molten Breach cast stacks it, 5 s each): a
## flare up the body and heat streaks on each new stack, then an aura that
## lasts `secs`: one glowing ember pip per stack circling the waist, a heat
## shimmer of rising sparks at the feet that grows with the stacks, fading
## out over its last second. A new stack replaces the aura with the new count.
static func surge_aura(u, rec: Dictionary, stacks: int, secs := 5.0) -> void:
	if not _ok(u):
		return
	var sc := _scale(u)
	var hit := attach_root(u, 0.8)
	if hit != null:
		flash(hit, Vector3(0, 1.1 * sc, 0), rec.accent, 1.0 * sc, 0.25)
		shock_ring(hit, Vector3(0, 0.08, 0), rec.color, 1.4 * sc, 0.4, 0.1)
		var up := {"tex": "spark", "col": rec.color, "pos": Vector3(0, 0.3 * sc, 0), "amount": 16,
			"life": 0.5, "speed": 5.0, "dir": Vector3.UP, "spread": 12.0, "size": 0.12 * sc, "once": true,
			"sphere": 0.3 * sc}
		particles(hit, up)
	set_surge_aura(u, rec, stacks, secs)


static func set_surge_aura(u, rec: Dictionary, stacks: int, secs: float) -> void:
	var old = u.get_node_or_null("BreachSurge")
	if old != null:
		old.name = "BreachSurgeOld"
		old.queue_free()
	if not enabled() or stacks <= 0 or secs <= 0.0:
		return
	var aura := SurgeAura.new()
	aura.name = "BreachSurge"
	aura.setup(rec, stacks, secs, _scale(u))
	u.add_child(aura)


## A stun cue on the stunned unit, in recipe "<st>/stun" (Shear's Finishing
## Cut): a molten ring snapping shut on its feet, an X of white-hot cuts
## flashing across the body, and sparks bursting off. StatusFx draws the
## stun itself for as long as it lasts.
static func stun_cue(ev: Dictionary) -> void:
	var u = ev.get("unit")
	if not _ok(u):
		return
	var rec := FxCatalog.recipe(str(ev.get("st", "")) + "/stun")
	var sc := _scale(u)
	var root := attach_root(u, 0.8)
	if root == null:
		return
	collapse_ring(root, Vector3(0, 0.08, 0), rec.color, 1.3 * sc, 0.22, 0.12)
	var mid := Vector3(0, 1.0 * sc, 0)
	for side in [-1.0, 1.0]:
		var cut := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.05, 1.1 * sc, 0.05)
		cut.mesh = bm
		cut.material_override = DarkRelay.glow_mat(rec.accent, 4.0)
		cut.position = mid
		cut.rotation.z = side * 0.75
		root.add_child(cut)
		var tw := cut.create_tween()
		tw.tween_property(cut, "scale", Vector3(1.0, 1.0, 1.0), 0.06).from(Vector3(1.0, 0.1, 1.0))
		tw.tween_property(cut, "scale", Vector3(0.2, 1.1, 0.2), 0.25)
		tw.tween_callback(cut.queue_free)
	flash(root, mid, rec.color, 1.0 * sc, 0.2)
	burst(root, mid, rec, 0.7 * sc)


## A heal cue on `u` in recipe `rec`'s colors (Shear's Molten Edge and
## Cutting Torch Dash heals): if `from` is a unit (whoever the heal came
## off), a thin streak of molten drops runs from it into `u`; then a warm
## ring at the feet and pale "+" glints rising off the body. `size` scales
## the whole cue (small for heals that fire often).
static func heal_cue(u, rec: Dictionary, from = null, size := 1.0) -> void:
	if not _ok(u):
		return
	var sc := _scale(u) * size
	var root := attach_root(u, 1.2)
	if root == null:
		return
	if _ok(from) and from != u:
		var a: Vector3 = from.global_position + Vector3(0, 1.0 * _scale(from), 0)
		var b: Vector3 = u.global_position + Vector3(0, 1.0 * _scale(u), 0)
		beam(a, b, rec.color, 0.25, 0.05 * size + 0.02)
		var drops := spawn_root(a, 0.8)
		if drops != null:
			var to := b - a
			particles(drops, {"tex": "dot", "col": rec.color, "amount": int(6 + 6 * size), "life": 0.35,
				"speed": to.length() / 0.35, "dir": to.normalized(), "spread": 6.0, "size": 0.09 * size + 0.03,
				"once": true, "explosive": 0.6, "world": true})
	shock_ring(root, Vector3(0, 0.06, 0), rec.color, 1.1 * sc, 0.5, 0.06 + 0.05 * size)
	if size >= 1.0:
		# The bigger heals (a pass heal) also flare up the body.
		nova(root, Vector3(0, 1.0 * _scale(u), 0), rec.color, 0.8 * sc, 0.45)
	var s := {"tex": "plus", "col": rec.accent, "pos": Vector3(0, 0.6 * _scale(u), 0), "amount": int(4 + 8 * size),
		"life": 0.8, "speed": 1.2, "dir": Vector3.UP, "spread": 30.0, "size": 0.3 * sc, "once": true,
		"sphere": 0.35 * _scale(u)}
	particles(root, s)
	flash(root, Vector3(0, 1.0 * _scale(u), 0), rec.accent, 0.7 * sc, 0.25)


## The looks of reworked passives that do more than flash on the Voyager
## (BETA reworks): Chorus's two chords, Ballast's Second Haul cleave,
## Corvid's Flock Mark pop shield and Keel's Full Escort hand-off. `pe` is the
## effect that fired (FxDirector.describe). Returns false for any other
## passive, which keeps the plain flash.
static func _passive_variant(ev: Dictionary, u, pe: String, rec: Dictionary, sc: float, root: Node3D) -> bool:
	var p = u.data.passive if u.get("data") != null and u.data != null else null
	var t = ev.get("tgt")
	match pe:
		"molten_heal":
			# Shear's Molten Edge heal: molten drops drawn from the cut back
			# into Shear, and a small warm heal glint (fires on every hit,
			# so it stays small).
			root.queue_free()
			heal_cue(u, rec, t, 0.6)
			return true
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
		"double_shot":
			# Courier's Rhythm charges: the rail coils on the gun arm spin up
			# with a cyan flash at the muzzle (StatusFx "rhythm" holds it).
			spiral(root, rec, sc * 0.8)
			flash(root, Vector3(0.45 * sc, 1.0 * sc, 0), rec.accent, 0.6 * sc, 0.2)
			return true
		"double_shot_fire":
			# The second shot leaves: a muzzle flash and a thin rail streak to
			# the target (the round itself is the synced projectile).
			flash(root, Vector3(0.45 * sc, 1.0 * sc, 0), rec.color, 0.7 * sc, 0.15)
			if _ok(t):
				beam(u.global_position + Vector3(0, 1.1, 0), t.global_position + Vector3(0, 1.0, 0), rec.accent, 0.18, 0.035)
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



## Burst Seal's foam cone as (length, width). The cast event's reach and
## width come first: a remote puppet's abilities lack its talents (Wide Nozzle).
static func bivouac_q_size(ev: Dictionary, a) -> Vector2:
	var length := float(ev.get("rng", 0.0))
	if length <= 0.0:
		length = a.cast_range if a != null and float(a.cast_range) > 0.0 else BivouacFx.Q_LENGTH
	var width := float(ev.get("aw", 0.0))
	if width <= 0.0:
		width = a.width if a != null and float(a.width) > 0.0 else BivouacFx.Q_WIDTH
	return Vector2(length, width)


## Bivouac's casts (visuals/bivouac_fx.gd): Burst Seal's foam line, Bounce's
## puff, landing marker and landing shockwave, Inflate's ripcord and dome.
static func _bivouac_cast(ev: Dictionary, u, rec: Dictionary) -> void:
	var origin: Vector3 = u.global_position
	var aim := Vector3(ev.get("px", origin.x), 0.0, ev.get("pz", origin.z))
	var a = _ability_of(u, str(ev.get("st", "")).get_slice(":", 1))
	match ev.get("st", ""):
		"bivouac:Q":
			var size := bivouac_q_size(ev, a)
			var length: float = size.x
			var width: float = size.y
			if a != null and a.projectile_windup > 0.0:
				var dir := AbilityRunner.cast_direction(u, aim)
				var u_ref: WeakRef = weakref(u)
				var broken := AbilityRunner.watch_windup(u)
				u.get_tree().create_timer(a.projectile_windup, false).timeout.connect(func():
					var caster = u_ref.get_ref()
					if caster != null and caster.is_inside_tree() and caster.alive \
							and not broken[0] and not AbilityRunner.windup_broken(caster):
						BivouacFx.foam_stream(caster, caster.global_position + dir, rec, length, width))
			else:
				BivouacFx.foam_stream(u, aim, rec, length, width)
		"bivouac:E":
			var hop := float(ev.get("rng", BivouacFx.E_HOP))
			if hop <= 0.01:
				hop = BivouacFx.E_HOP
			var to := Vector3(aim.x - origin.x, 0.0, aim.z - origin.z).limit_length(hop)
			var air := float(ev.get("dur", 0.0))
			if air <= 0.01 or air > 1.5:
				air = BivouacFx.E_AIR
			var land_r: float = a.radius if a != null and float(a.radius) > 0.0 else BivouacFx.E_LAND
			BivouacFx.bounce(u, Vector3(origin.x, 0.0, origin.z) + to, rec, air, land_r, a)
		"bivouac:R":
			BivouacFx.ripcord(u, rec)
			var r := _ability_radius(u, "R", BivouacFx.R_RADIUS)
			var team: int = u.team
			var at := Vector3(origin.x, 0.0, origin.z)
			var life := float(ev.get("dur", 0.0))
			if life <= 0.01:
				life = BivouacFx.R_LIFE
			# The kit's dome entity adopts this one through
			# BivouacFx.dress_dome(); without one it stands its time and deflates.
			u.get_tree().create_timer(float(ev.get("dl", BivouacFx.R_DELAY)), false).timeout.connect(func() -> void:
				if a == null or a.dome_hp <= 0.0:
					BivouacFx.dome_at(at, team, r, life))


## The champion `u`'s ability in slot `key` ("Q"), or null.
static func _ability_of(u, key: String):
	var ab = u.get("abilities") if u != null else null
	if ab is Dictionary and ab.has(key):
		return ab[key]
	return null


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
	if key == "passive:bivouac":
		# Pressurized: seams glowing while it holds, ripples on hits.
		var sg := BivouacFx.SeamGlow.new()
		sg.champ = champ
		sg.rec = rec
		root.add_child(sg)
	if key == "passive:monolith" and champ.get("data") != null and champ.data.passive != null \
			and float(champ.data.passive.slow_aura_radius) > 0.0:
		# Event Horizon: the stacking slow aura (DEV rework).
		var eh := EventHorizon.new()
		eh.name = "EventHorizon"
		eh.champ = champ
		eh.radius = float(champ.data.passive.slow_aura_radius)
		eh.rec = FxCatalog.recipe("passive:monolith/event_horizon")
		eh.position = Vector3(0, 0.0, 0)
		root.add_child(eh)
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
	if shot.fx_style == "epoch:Q":
		EpochFx.second_hand_head(head, rec, w)
	else:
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
	if kind in ["hook", "grapple"] or rec.shape in ["claw", "singularity"]:
		var tether := Tether.new()
		tether.shot = shot
		tether.caster = shot.caster
		# Gravity Hook's line is violet, not its white-hot accent.
		tether.color = rec.color.lerp(rec.accent, 0.35) if rec.shape == "singularity" else rec.accent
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
	if cone.fx_style == "summit:W":
		# Axe Drop draws its own crack (summit_axe_strike), whatever shape
		# the simulation uses for its hit box.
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
	if cone.ability != null and cone.ability.band_width > 0.0:
		# Clip a second fan to the strip so it narrows at the caster's feet.
		var width: float = cone.ability.band_width * 0.5
		for i in segs:
			var a0 := -half + 2.0 * half * i / segs
			var a1 := -half + 2.0 * half * (i + 1) / segs
			var p0 := Vector3(clampf(sin(a0) * length, -width, width), 0.07, cos(a0) * length)
			var p1 := Vector3(clampf(sin(a1) * length, -width, width), 0.07, cos(a1) * length)
			st.set_color(Color(rec.accent, 0.95))
			st.add_vertex(Vector3(0, 0.07, 0))
			st.add_vertex(p1)
			st.add_vertex(p0)
		var shoulder_z := minf(length * cos(half), width / tan(half))
		for side in [-1.0, 1.0]:
			st.add_vertex(Vector3(0, 0.07, 0))
			st.add_vertex(Vector3(side * minf(width, sin(half) * length), 0.07, shoulder_z))
			st.add_vertex(Vector3(side * minf(width, sin(half) * length), 0.07, cos(half) * length))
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
	match area.fx_style:
		"summit:Q":
			summit_rockfall_mark(area)
			return
		"summit:R":
			summit_peak_mark(area)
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
	elif area.fx_style == "epoch:W":
		EpochFx.wind_up_dial(tel, area)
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
	if (area.fx_style in ["summit:Q", "summit:E", "summit:R", "bivouac:E", "monolith:Q"] or (area.follow_unit != null and not area.show_all)) and not Game.viewer_sees_landing(area.team, area.global_position):
		return
	match area.fx_style:
		"summit:Q":
			summit_rockfall_land(area)
			return
		"summit:E":
			summit_bound_land(area)
			return
		"summit:R":
			summit_peak_land(area)
			return
		"bivouac:E":
			# Bounce's own landing shockwave, only when the hop really lands.
			BivouacFx.landing_shock(area.global_position, FxCatalog.recipe("bivouac:E"), area.radius)
			return
	var rec := FxCatalog.recipe(area.fx_style, "area")
	var r: float = area.radius
	var root := spawn_root(area.global_position, 1.4)
	if root == null:
		return
	if rec.form != "crest":
		shock_ring(root, Vector3.ZERO, rec.color, r * 1.15, 0.45, 0.08)
	var gm := ground_flash(root, rec, r, rec.accent)
	mark_zone(gm, area.team, area.ability)
	if rec.form != "crest":
		gm.set_shader_parameter("edge_color", rec.accent)
	elif area.fx_style == "keel:E" and rim_for(area.ability)[1] == 0:
		# Anchor Drop's outer shockwave only slows.
		gm.set_shader_parameter("edge_color", SLOW_EDGE)
		gm.set_shader_parameter("rim_style", 2)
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
	if area.fx_style == "epoch:W":
		EpochFx.wind_up_land(area)


## Draws a FieldEffect: its ground pattern (in the recipe's colors, rimmed in
## the caster's team color) fading in over the delay, and its motif drifting
## inside for as long as it lasts.
static func dress_field(field) -> void:
	if field.fx_style == "monolith:Q/well":
		# Field position is assigned after add_child, both locally and on puppets.
		_dress_grav_well.call_deferred(field)
		return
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


# ------------------------------------------------------------------ Summit

## Summit's glacier white, rope red and rock gray, drawn beside the gold of
## its recipes.
const SUMMIT_SNOW := Color("E8F4FF")
const SUMMIT_ROPE := Color("D9933A")
const SUMMIT_ROCK := Color("6E655A")
## Rockfall's stun core when neither the zone nor the data says (DEV kit).
const SUMMIT_Q_CORE := 1.2
## Peak Drop's landing circle shows to everyone for the last this many seconds.
const SUMMIT_R_WARN := 0.75
## Second Wind's speed streaks and regen mist (DEV kit: 3 s and 5 s).
const SUMMIT_SPEED_SECS := 3.0
const SUMMIT_REGEN_SECS := 5.0
static var _summit_rock_mat: StandardMaterial3D


## Summit's casts, from the "cast" event (so online clients draw the same):
## Rockfall's charge lob, Axe Drop's glint, Bound's take-off and
## landing marker, Peak Drop's grapple and beacon. Zones and landings are
## drawn by the AreaEffects the kit makes (summit_rockfall_mark,
## summit_bound_land, summit_peak_mark and summit_peak_land).
static func summit_cast(ev: Dictionary, u, rec: Dictionary) -> void:
	var origin: Vector3 = u.global_position
	var flat := Vector3(origin.x, 0.0, origin.z)
	var aim := Vector3(float(ev.get("px", origin.x)), 0.0, float(ev.get("pz", origin.z)))
	var rng := float(ev.get("rng", 0.0))
	var dest := flat + (aim - flat).limit_length(rng) if rng > 0.0 else aim
	var dl := float(ev.get("dl", 0.0))
	match ev.get("st", ""):
		"summit:Q":
			if not Game.viewer_sees_landing(u.team, dest):
				return
			summit_lob(u, dest, rec, clampf(dl * 0.6, 0.15, 0.4) if dl > 0.0 else 0.3)
		"summit:W":
			summit_axe_glint(u, rec, dl if dl > 0.0 else 0.25)
		"summit:E":
			summit_bound_takeoff(u, dest, rec, 0.4)
		"summit:R":
			summit_peak_rise(u, rec, dl if dl > 0.0 else 1.5)


## Rockfall's throw: a glowing charge arcs from Summit's hand to `dest` in
## `secs`, fizzing sparks behind it.
static func summit_lob(u, dest: Vector3, rec: Dictionary, secs: float) -> void:
	var sc := _scale(u)
	var from: Vector3 = u.global_position + Vector3(0, 1.0 * sc, 0)
	var to := dest + Vector3(0, 0.3, 0)
	var f := Node3D.new()
	f.name = "SummitCharge"
	if not spawn_into_world(f, from):
		return
	f.add_child(sprite(rec.color, 0.55, "dot", Vector3.ZERO))
	f.add_child(sprite(SUMMIT_ROPE, 0.3, "star", Vector3.ZERO))
	particles(f, {"tex": "spark", "col": rec.accent, "amount": 16, "life": 0.3, "speed": 0.8,
		"spread": 180.0, "size": 0.07, "world": true})
	var peak := maxf(1.6, from.distance_to(to) * 0.35)
	var tw := f.create_tween()
	tw.tween_method(func(t: float) -> void:
		if is_instance_valid(f):
			f.global_position = from.lerp(to, t) + Vector3(0, 4.0 * peak * t * (1.0 - t), 0), 0.0, 1.0, secs)
	tw.tween_callback(f.queue_free)


## Rockfall's telegraph (an AreaEffect with fx_style "summit:Q", 0.5 s): the
## 3.5 m field rimmed with slow dots and a brighter 1.2 m stun core rimmed
## with hazard dashes, both filling toward landing, then boulders dropping
## into the core so they hit as it lands. The core size comes from
## summit_inner_radius (talents included).
static func summit_rockfall_mark(area) -> void:
	var rec := FxCatalog.recipe("summit:Q", "area")
	var r: float = area.radius
	var core := minf(summit_inner_radius(area), r)
	var mark := SummitMark.new()
	mark.area = area
	area.add_child(mark)
	var outer := ground_decal(mark, Vector3.ZERO, rec, r, SLOW_EDGE, "rings")
	_summit_rim(outer, area.team, SLOW_EDGE, 2)
	var inner := ground_decal(mark, Vector3(0, 0.01, 0), rec, core, STUN_EDGE, "spokes")
	_summit_rim(inner, area.team, STUN_EDGE, 1)
	inner.set_shader_parameter("color", rec.color.lightened(0.25))
	inner.set_shader_parameter("intensity", 1.4)
	mark.mats = [outer, inner]
	mark.rings.append(_still_ring(mark, Vector3(0, 0.03, 0), SUMMIT_SNOW, core, 0.12))
	var s := motif_spec(rec, "aura", 1.0, true)
	s["ring"] = [core, r]
	s["dir"] = Vector3.DOWN
	s["speed"] = 0.4
	s["gravity"] = Vector3(0, -1.0, 0)
	s["pos"] = Vector3(0, 2.2, 0)
	s["amount"] = clampi(int(r * 6.0), 12, 30)
	particles(mark, s)
	var tree := mark.get_tree()
	if tree == null:
		return
	var fall := 0.3
	var area_ref: WeakRef = weakref(area)
	tree.create_timer(maxf(area.delay - fall, 0.0), false).timeout.connect(func() -> void:
		var zone = area_ref.get_ref()
		if zone != null and zone.is_inside_tree() and Game.viewer_sees_landing(zone.team, zone.global_position):
			_summit_boulders(zone.global_position, core, minf(fall, zone.delay)))


## Rockfall landing: boulders smash into the core in a gold flash with rock
## chunks bouncing out, while scree skitters and snow settles over the slow
## rim, and a shock ring rolls to the edge.
static func summit_rockfall_land(area) -> void:
	var rec := FxCatalog.recipe("summit:Q", "area")
	var r: float = area.radius
	var core := minf(summit_inner_radius(area), r)
	var root := spawn_root(area.global_position, 2.2)
	if root == null:
		return
	shock_ring(root, Vector3.ZERO, rec.color, r * 1.08, 0.45, 0.08)
	shock_ring(root, Vector3(0, 0.02, 0), SUMMIT_SNOW, core * 1.2, 0.3, 0.16)
	var gm := ground_flash(root, rec, r, SLOW_EDGE)
	_summit_rim(gm, area.team, SLOW_EDGE, 2)
	flash(root, Vector3(0, 0.4, 0), rec.accent, core * 2.2, 0.22)
	# The core: heavy rock chunks thrown up and dropping back.
	var c := motif_spec(rec, "burst", 1.4)
	c["col"] = SUMMIT_ROCK.lightened(0.15)
	c["add"] = false
	c["pos"] = Vector3(0, 0.3, 0)
	c["sphere"] = core * 0.5
	c["dir"] = Vector3.UP
	c["spread"] = 50.0
	c["amount"] = 18
	particles(root, c)
	particles(root, {"tex": "smoke", "col": Color(SUMMIT_SNOW, 0.55), "pos": Vector3(0, 0.3, 0), "amount": 10,
		"life": 0.9, "speed": 1.6, "spread": 90.0, "dir": Vector3.UP, "size": 0.6, "grow": 2.2, "once": true,
		"sphere": core * 0.6})
	# The rim: scree skittering out and snow drifting down.
	var scree := motif_spec(rec, "burst", 0.8)
	scree["ring"] = [core, r * 0.95]
	scree["pos"] = Vector3(0, 0.2, 0)
	scree["dir"] = Vector3.UP
	scree["spread"] = 70.0
	scree["speed"] = 2.0
	scree["amount"] = clampi(int(r * 9.0), 18, 40)
	particles(root, scree)
	var snow := motif_spec(rec, "aura", 1.0, true)
	snow["col"] = SUMMIT_SNOW
	snow["ring"] = [core, r]
	snow["pos"] = Vector3(0, 1.6, 0)
	snow["dir"] = Vector3.DOWN
	snow["gravity"] = Vector3(0, -0.8, 0)
	snow["speed"] = 0.3
	snow["life"] = 1.6
	snow["once"] = true
	snow["explosive"] = 0.5
	snow["amount"] = clampi(int(r * 10.0), 20, 44)
	particles(root, snow)


## Rocks dropping from the sky into a `core`-wide circle at `pos`, landing
## `secs` later (Rockfall's core).
static func _summit_boulders(pos: Vector3, core: float, secs: float) -> void:
	var root := spawn_root(pos, secs + 0.4)
	if root == null:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector2i(roundi(pos.x * 10.0), roundi(pos.z * 10.0)))
	for i in 4:
		var rock := MeshInstance3D.new()
		var sm := SphereMesh.new()
		var size := rng.randf_range(0.35, 0.6) * clampf(core / 1.2, 0.8, 1.4)
		sm.radius = size
		sm.height = size * 1.6
		sm.radial_segments = 6
		sm.rings = 3
		rock.mesh = sm
		rock.material_override = _summit_rock()
		rock.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var a := TAU * float(i) / 4.0 + rng.randf() * 0.8
		var land := Vector3(cos(a), 0.0, sin(a)) * (core * rng.randf_range(0.1, 0.65)) + Vector3(0, size * 0.6, 0)
		var start := land + Vector3(rng.randf_range(-0.5, 0.5), 7.0 + float(i) * 0.6, rng.randf_range(-0.5, 0.5))
		rock.position = start
		rock.rotation = Vector3(rng.randf() * TAU, rng.randf() * TAU, 0.0)
		root.add_child(rock)
		var tw := rock.create_tween()
		tw.tween_property(rock, "position", land, maxf(secs, 0.05)).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(rock, "scale", Vector3(1.2, 0.3, 1.2), 0.08)
		tw.tween_callback(rock.queue_free)


## The wind-up glint follows the axe head. Only the strike event draws the crack.
static func summit_axe_glint(u, rec: Dictionary, windup: float) -> void:
	if not _ok(u):
		return
	var sc := _scale(u)
	var axe = u.find_child("AxeHead", true, false)
	var glint_parent: Node3D = axe if axe is Node3D else attach_root(u, windup + 0.3)
	if glint_parent != null:
		var g := Node3D.new()
		g.name = "SummitGlint"
		g.add_to_group("ability_fx")
		glint_parent.add_child(g)
		if not axe is Node3D:
			g.position = Vector3(0, 2.1 * sc, 0) - u.global_transform.basis.z * 0.25
		var star := sprite(SUMMIT_SNOW, 0.2, "star", Vector3.ZERO)
		g.add_child(star)
		g.add_child(sprite(rec.color, 0.5, "dot", Vector3.ZERO))
		var gt := g.create_tween()
		gt.tween_property(star, "scale", Vector3.ONE * 4.0, maxf(windup, 0.05)).set_ease(Tween.EASE_OUT)
		gt.tween_callback(g.queue_free)


static func summit_axe_strike(ev: Dictionary) -> void:
	var origin := Vector3(ev.x, 0.0, ev.z)
	var dir := Vector3(ev.px, 0.0, ev.pz) - origin
	var root := spawn_root(origin, 1.2)
	if root != null:
		root.basis = Basis.looking_at(dir.normalized(), Vector3.UP)
		_summit_crack(root, FxCatalog.recipe("summit:W", "cone"), ev.rng, ev.width, _scale(ev.get("unit")))


## The Axe Drop crack under `root` (facing -Z): the hit area's faint fill, a
## jagged main line and forks drawn out over 0.15 s, shards and dust.
static func _summit_crack(root: Node3D, rec: Dictionary, length: float, width: float, sc: float) -> void:
	var fill := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2(width, length)
	fill.mesh = q
	var fm := StandardMaterial3D.new()
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	fm.albedo_color = Color(rec.color, 0.22)
	fill.material_override = fm
	fill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fill.position = Vector3(0, 0.05, -length * 0.5)
	root.add_child(fill)
	var ft := fill.create_tween()
	ft.tween_property(fill, "transparency", 1.0, 0.6).set_delay(0.15)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector2i(roundi(root.global_position.x * 10.0), roundi(root.global_position.z * 10.0)))
	# Main line: jagged steps down the middle; forks reach out to the sides.
	var steps := 6
	var prev := Vector3(0, 0.07, -0.4)
	for i in steps:
		var z := -0.4 - (length - 0.4) * float(i + 1) / float(steps)
		var p := Vector3(rng.randf_range(-0.25, 0.25), 0.07, z)
		_crack_seg(root, prev, p, rec.accent, 0.1, 0.025 * float(i))
		if i % 2 == 1 or i == steps - 1:
			for side in [-1.0, 1.0]:
				var tip := p + Vector3(side * width * rng.randf_range(0.35, 0.5), 0.0, rng.randf_range(0.2, 0.6))
				_crack_seg(root, p, tip, rec.color, 0.06, 0.025 * float(i) + 0.04)
		prev = p
	shock_ring(root, Vector3(0, 0, -0.5), SUMMIT_SNOW, 1.3 * sc, 0.3, 0.14)
	flash(root, Vector3(0, 0.3, -0.5), rec.accent, 1.4 * sc, 0.2)
	var shards := {"tex": "shard", "col": SUMMIT_SNOW, "pos": Vector3(0, 0.15, -length * 0.5), "amount": 26,
		"life": 0.7, "speed": 4.0, "dir": Vector3.UP, "spread": 25.0, "size": 0.16, "gravity": Vector3(0, -9, 0),
		"once": true, "box": Vector3(width * 0.45, 0.05, length * 0.45), "explosive": 0.8}
	particles(root, shards).angular_velocity_max = 300.0
	var dust := motif_spec(rec, "burst", 0.8)
	dust["pos"] = Vector3(0, 0.15, -length * 0.5)
	dust["sphere"] = 0.0
	dust["box"] = Vector3(width * 0.4, 0.05, length * 0.45)
	dust["dir"] = Vector3.UP
	dust["spread"] = 40.0
	particles(root, dust)


## One glowing crack segment from `a` to `b` on the ground, drawn out after
## `delay` and fading.
static func _crack_seg(root: Node3D, a: Vector3, b: Vector3, col: Color, w: float, delay: float) -> void:
	var d := b - a
	var seg := MeshInstance3D.new()
	seg.mesh = _box(Vector3(w, 0.02, maxf(d.length(), 0.05)))
	seg.material_override = DarkRelay.glow_mat(col, 4.0)
	seg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	seg.position = (a + b) * 0.5
	if d.length() > 0.01:
		seg.basis = Basis.looking_at(d.normalized(), Vector3.UP)
	seg.scale = Vector3(1, 1, 0.01)
	root.add_child(seg)
	var tw := seg.create_tween()
	tw.tween_property(seg, "scale", Vector3.ONE, 0.06).set_delay(delay)
	tw.tween_property(seg, "transparency", 1.0, 0.55).set_delay(0.2)


## Bound's take-off: a dust ring at Summit's feet, and a 1.8 m landing
## marker (hazard rim, both teams) at `dest` for the `air` time.
static func summit_bound_takeoff(u, dest: Vector3, rec: Dictionary, air := 0.4) -> void:
	var sc := _scale(u)
	var feet := Vector3(u.global_position.x, 0.0, u.global_position.z)
	var viewer := Game.viewer_team()
	var root := spawn_root(feet, 1.2) if viewer < 0 or Game.can_see(viewer, u) else null
	if root != null:
		shock_ring(root, Vector3.ZERO, rec.color, 1.5 * sc, 0.35, 0.12)
		particles(root, {"tex": "smoke", "col": Color(SUMMIT_ROCK.lightened(0.35), 0.6), "pos": Vector3(0, 0.15, 0),
			"amount": 14, "life": 0.6, "speed": 2.2, "dir": Vector3.UP, "spread": 80.0, "size": 0.4, "grow": 1.8,
			"once": true, "ring": [0.3 * sc, 0.6 * sc]})
	var r := _ability_radius(u, "E", 1.8)
	if r <= 0.0:
		r = 1.8
	summit_bound_marker(dest, u.team, rec, air, r)


static func summit_bound_marker(dest: Vector3, team: int, rec: Dictionary, air: float, r: float) -> void:
	if not Game.viewer_sees_landing(team, dest):
		return
	var mark := spawn_root(dest, air + 0.15)
	if mark == null:
		return
	var m := ground_decal(mark, Vector3.ZERO, rec, r, STUN_EDGE, rec.ground if rec.ground != "" else "chevrons")
	_summit_rim(m, team, STUN_EDGE, 1)
	var tw := mark.create_tween()
	tw.tween_method(func(v: float) -> void: m.set_shader_parameter("progress", v), 0.0, 1.0, maxf(air, 0.05))
	_still_ring(mark, Vector3(0, 0.03, 0), rec.accent, r, 0.06)


## Bound's landing (the AreaEffect its engage_dash lands with): a white
## shockwave the size of the stun, crampon marks and a puff of snow.
static func summit_bound_land(area) -> void:
	var rec := FxCatalog.recipe("summit:E", "area")
	var r: float = area.radius if area.radius > 0.0 else 1.8
	var root := spawn_root(area.global_position, 1.6)
	if root == null:
		return
	shock_ring(root, Vector3.ZERO, SUMMIT_SNOW, r * 1.1, 0.35, 0.16)
	shock_ring(root, Vector3(0, 0.02, 0), rec.color, r * 0.8, 0.45, 0.08)
	var gm := ground_flash(root, rec, r, STUN_EDGE)
	_summit_rim(gm, area.team, STUN_EDGE, 1)
	for side in [-1.0, 1.0]:
		for k in 3:
			var tooth := _mesh(root, _box(Vector3(0.05, 0.02, 0.14)), _summit_rock(),
				Vector3(side * 0.18 + float(k - 1) * 0.06, 0.04, float(k - 1) * 0.1 - 0.05), Vector3.ZERO)
			var tt := tooth.create_tween()
			tt.tween_property(tooth, "transparency", 1.0, 0.5).set_delay(0.8)
	var snow := motif_spec(rec, "burst", 0.9, true)
	snow["col"] = SUMMIT_SNOW
	snow["pos"] = Vector3(0, 0.2, 0)
	snow["dir"] = Vector3.UP
	snow["spread"] = 70.0
	particles(root, snow)
	flash(root, Vector3(0, 0.4, 0), rec.accent, r, 0.2)


## Peak Drop's rise: the grapple line zips straight up in rope red, wind
## streaks pull upward, and a small gold beacon stays where Summit left
## for `secs` (the time away).
static func summit_peak_rise(u, rec: Dictionary, secs := 1.5) -> void:
	var sc := _scale(u)
	var feet := Vector3(u.global_position.x, 0.0, u.global_position.z)
	var hand: Vector3 = u.global_position + Vector3(0, 1.4 * sc, 0)
	beam(hand, hand + Vector3(0, 16.0, 0), SUMMIT_ROPE, 0.45, 0.05)
	var root := spawn_root(feet, secs + 0.8)
	if root == null:
		return
	particles(root, {"tex": "slash", "col": SUMMIT_SNOW, "pos": Vector3(0, 1.0, 0), "amount": 22, "life": 0.45,
		"speed": 9.0, "dir": Vector3.UP, "spread": 6.0, "size": 0.3, "once": true, "sphere": 0.5 * sc})
	shock_ring(root, Vector3.ZERO, rec.color, 1.6 * sc, 0.4, 0.1)
	# The beacon: a gold light on a short post, pulsing until Summit lands.
	var beacon := Node3D.new()
	beacon.name = "SummitBeacon"
	root.add_child(beacon)
	_mesh(beacon, _cyl(0.04, 0.7), DarkRelay.glow_mat(SUMMIT_SNOW, 1.0), Vector3(0, 0.35, 0), Vector3.ZERO)
	var light := sprite(rec.color, 0.9, "star", Vector3(0, 0.8, 0))
	beacon.add_child(light)
	beacon.add_child(sprite(rec.color, 1.6, "dot", Vector3(0, 0.8, 0)))
	pillar(beacon, Vector3.ZERO, rec.color, 5.0, 0.12, secs)
	var tw := light.create_tween().set_loops(maxi(1, int(secs / 0.5)))
	tw.tween_property(light, "scale", Vector3.ONE * 1.5, 0.25)
	tw.tween_property(light, "scale", Vector3.ONE, 0.25)
	var fade := beacon.create_tween()
	fade.tween_interval(maxf(secs - 0.2, 0.0))
	fade.tween_property(beacon, "scale", Vector3.ZERO, 0.3)


## Peak Drop's landing zone (the AreaEffect for "summit:R"): hidden until
## the last SUMMIT_R_WARN seconds (the caster's team sees a faint target
## ring the whole time), then a gold 3 m beacon circle with hazard rim for
## everyone, and Summit's shadow growing in the middle as the fall nears.
static func summit_peak_mark(area) -> void:
	var rec := FxCatalog.recipe("summit:R", "area")
	var r: float = area.radius
	var mark := SummitMark.new()
	mark.area = area
	mark.warn = SUMMIT_R_WARN
	area.add_child(mark)
	var m := ground_decal(mark, Vector3.ZERO, rec, r, STUN_EDGE, rec.ground if rec.ground != "" else "reticle")
	_summit_rim(m, area.team, STUN_EDGE, 1)
	mark.mats = [m]
	mark.rings.append(_still_ring(mark, Vector3(0, 0.03, 0), rec.color, r, 0.08))
	var shadow := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(2, 2)
	shadow.mesh = pm
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.albedo_texture = tex("dot")
	sm.albedo_color = Color(0, 0, 0, 0.75)
	shadow.material_override = sm
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shadow.position = Vector3(0, 0.08, 0)
	mark.add_child(shadow)
	mark.shadow = shadow
	var own := _still_ring(mark, Vector3(0, 0.03, 0), Game.team_color(area.team), r, 0.03)
	mark.own_ring = own


## Peak Drop's landing: an axe-first impact in a heavy snow-and-rock burst,
## a white shock ring matching the knock-up circle, a gold ring and flash.
static func summit_peak_land(area) -> void:
	var rec := FxCatalog.recipe("summit:R", "area")
	var r: float = area.radius if area.radius > 0.0 else 3.0
	var root := spawn_root(area.global_position, 2.2)
	if root == null:
		return
	shock_ring(root, Vector3.ZERO, SUMMIT_SNOW, r * 1.05, 0.4, 0.2)
	shock_ring(root, Vector3(0, 0.02, 0), rec.color, r * 1.4, 0.6, 0.08)
	var gm := ground_flash(root, rec, r, STUN_EDGE)
	_summit_rim(gm, area.team, STUN_EDGE, 1)
	flash(root, Vector3(0, 0.6, 0), rec.color, r * 1.4, 0.25)
	pillar(root, Vector3.ZERO, SUMMIT_SNOW, 5.0, r * 0.35, 0.35)
	var rocks := motif_spec(rec, "burst", 1.8)
	rocks["col"] = SUMMIT_ROCK.lightened(0.15)
	rocks["add"] = false
	rocks["pos"] = Vector3(0, 0.3, 0)
	rocks["dir"] = Vector3.UP
	rocks["spread"] = 55.0
	rocks["amount"] = 30
	rocks["sphere"] = r * 0.3
	particles(root, rocks)
	var snow := motif_spec(rec, "burst", 1.6, true)
	snow["col"] = SUMMIT_SNOW
	snow["pos"] = Vector3(0, 0.4, 0)
	snow["amount"] = 34
	snow["ring"] = [r * 0.2, r * 0.8]
	particles(root, snow)
	particles(root, {"tex": "smoke", "col": Color(SUMMIT_SNOW, 0.5), "pos": Vector3(0, 0.3, 0), "amount": 14,
		"life": 1.1, "speed": 2.4, "spread": 85.0, "dir": Vector3.UP, "size": 0.8, "grow": 2.4, "once": true,
		"ring": [0.2, r * 0.7]})


## Second Wind on `u`: the outer pack shell drops off behind and fades, a
## gold shield shell holds for `shield_secs`, white speed streaks run at the
## feet for SUMMIT_SPEED_SECS and a green-white regen mist rises for
## SUMMIT_REGEN_SECS. The model's own smaller pack comes from the unit's
## `second_wind_active` flag (entities/models/summit.gd).
static func summit_second_wind(u, rec: Dictionary, shield_secs := 4.0) -> void:
	if not _ok(u):
		return
	var sc := _scale(u)
	var life := maxf(maxf(shield_secs, SUMMIT_REGEN_SECS), SUMMIT_SPEED_SECS)
	var root := attach_root(u, life + 1.0)
	if root == null:
		return
	root.name = "SummitSecondWind"
	crown(root, rec, sc)
	# Shield shell.
	var shell := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 1.0
	sph.height = 2.0
	shell.mesh = sph
	shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var bm := ShaderMaterial.new()
	bm.shader = BUBBLE_SHADER
	bm.set_shader_parameter("color", rec.color)
	bm.set_shader_parameter("hex", 0.7)
	shell.material_override = bm
	shell.position = Vector3(0, 1.0 * sc, 0)
	root.add_child(shell)
	var st := shell.create_tween()
	st.tween_property(shell, "scale", Vector3.ONE * 1.15 * sc, 0.2).from(Vector3.ONE * 0.3 * sc).set_ease(Tween.EASE_OUT)
	st.tween_interval(maxf(shield_secs - 0.6, 0.0))
	st.tween_method(func(v: float) -> void: bm.set_shader_parameter("alpha", v), 1.0, 0.0, 0.4)
	st.tween_callback(shell.queue_free)
	# Regen mist: soft green-white smoke and "+" motes rising for 5 s.
	var mist := Node3D.new()
	root.add_child(mist)
	particles(mist, {"tex": "smoke", "col": Color(rec.accent, 0.35), "pos": Vector3(0, 0.6 * sc, 0), "amount": 12,
		"life": 1.4, "speed": 0.5, "dir": Vector3.UP, "spread": 30.0, "size": 0.45 * sc, "grow": 1.8,
		"sphere": 0.4 * sc})
	particles(mist, {"tex": "plus", "col": rec.accent, "pos": Vector3(0, 0.4 * sc, 0), "amount": 8, "life": 1.0,
		"speed": 0.9, "dir": Vector3.UP, "spread": 20.0, "size": 0.18 * sc, "ring": [0.35 * sc, 0.55 * sc]})
	mist.add_child(StopAfter.new(SUMMIT_REGEN_SECS))
	# Speed streaks at the feet for 3 s.
	var f := FadeTrail.new()
	f.target = u
	f.offset = Vector3(0, 0.15 * sc, 0)
	f.duration = SUMMIT_SPEED_SECS
	if spawn_into_world(f, u.global_position + f.offset):
		f.parts.append(particles(f, {"tex": "slash", "col": SUMMIT_SNOW, "amount": 30, "life": 0.4, "speed": 0.2,
			"spread": 180.0, "size": 0.3 * sc, "world": true, "box": Vector3(0.35 * sc, 0.05, 0.2)}))
		f.parts.append(particles(f, {"tex": "dot", "col": rec.color, "amount": 16, "life": 0.5, "speed": 0.3,
			"spread": 180.0, "size": 0.1 * sc, "world": true, "sphere": 0.3 * sc}))
	# The dropped pack shell: falls off the back, bounces and fades.
	var drop := spawn_root(Vector3(u.global_position.x, 0.0, u.global_position.z), 1.6)
	if drop != null:
		var back: Vector3 = u.global_transform.basis.z.normalized() * 0.35 * sc
		var pack := _mesh(drop, _box(Vector3(0.42, 0.55, 0.22) * sc), _summit_pack(), back + Vector3(0, 1.2 * sc, 0), Vector3.ZERO)
		pack.basis = u.global_transform.basis.orthonormalized()
		var pt := pack.create_tween()
		pt.tween_property(pack, "position:y", 0.28 * sc, 0.3).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		pt.tween_property(pack, "position:y", 0.45 * sc, 0.12).set_ease(Tween.EASE_OUT)
		pt.tween_property(pack, "position:y", 0.28 * sc, 0.12).set_ease(Tween.EASE_IN)
		pt.tween_property(pack, "transparency", 1.0, 0.6).set_delay(0.3)
		shock_ring(drop, back, SUMMIT_SNOW, 0.6 * sc, 0.3, 0.1)


## Rockfall's snow crust on the feet of a slowed enemy for `secs`.
static func summit_snow_crust(u, rec: Dictionary, secs := 1.5) -> void:
	var sc := _scale(u)
	var root := attach_root(u, secs + 0.5)
	if root == null:
		return
	var crust := _still_ring(root, Vector3(0, 0.02, 0), SUMMIT_SNOW, 0.6 * sc, 0.4)
	var tw := crust.create_tween()
	tw.tween_interval(maxf(secs - 0.3, 0.0))
	tw.tween_property(crust, "transparency", 1.0, 0.3)
	var flakes := {"tex": "flake", "col": SUMMIT_SNOW, "pos": Vector3(0, 0.2, 0), "amount": 6, "life": 0.8,
		"speed": 0.3, "spread": 180.0, "size": 0.12 * sc, "ring": [0.3 * sc, 0.55 * sc], "gravity": Vector3(0, -0.3, 0)}
	particles(root, flakes)
	root.add_child(StopAfter.new(secs))
	shock_ring(root, Vector3.ZERO, rec.accent, 0.8 * sc, 0.3, 0.1)


## Rockfall's stun core for zone `area`: a server-sent "inner_radius" meta
## (online puppets, talents included), else its ability's inner_radius, else
## Summit's data, else SUMMIT_Q_CORE.
static func summit_inner_radius(area) -> float:
	if area.has_meta("inner_radius") and float(area.get_meta("inner_radius")) > 0.0:
		return float(area.get_meta("inner_radius"))
	var a = area.get("ability")
	if a != null and a.get("inner_radius") != null and float(a.inner_radius) > 0.0:
		return float(a.inner_radius)
	var c = area.get("caster")
	if _ok(c) and c.get("abilities") is Dictionary and c.abilities.has("Q"):
		var q = c.abilities["Q"]
		if q != null and q.get("inner_radius") != null and float(q.inner_radius) > 0.0:
			return float(q.inner_radius)
	return SUMMIT_Q_CORE


## Team band and rim on a Summit ground decal, with a fixed rim (Rockfall's
## core and field rims differ from what rim_for would pick for the ability).
static func _summit_rim(m: ShaderMaterial, team: int, edge: Color, style: int) -> void:
	m.set_shader_parameter("edge_color", edge)
	m.set_shader_parameter("rim_style", style)
	m.set_shader_parameter("team_color", Game.team_color(team))
	m.set_shader_parameter("hostile", 1.0 if is_hostile(team) else 0.0)


static func signal_mark(ev: Dictionary) -> void:
	var target = ev.get("unit")
	if not enabled() or not is_instance_valid(target) or not target.alive:
		return
	var color: Color = FxCatalog.recipe(ev.st).color
	var ring := _still_ring(target, Vector3.UP * 2.5, color, 0.48)
	ring.name = "DeadSignalRing"
	var animation := ring.create_tween()
	animation.tween_interval(ev.dur)
	animation.tween_callback(ring.queue_free)


## A ring on the ground that stays put (for zones that hold their outline).
static func _still_ring(parent: Node3D, pos: Vector3, col: Color, radius: float, width := 0.08) -> MeshInstance3D:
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
	parent.add_child(mi)
	ring_cue(mi, col, radius, 0, 0.0)
	return mi


## The particle cue every ring carries, so no marker is a bare circle
## (Ryan, 12/18): `motion` 1 sparks ride out with an expanding ring, -1
## motes are drawn in with a collapsing one, 0 (a lasting marker) motes orbit
## the edge and four chevrons on it point in, turning slowly. Parented to the
## ring (counter-scaled), so hiding or freeing the ring takes the cue with it.
static func ring_cue(ring: MeshInstance3D, col: Color, radius: float, motion: int, life: float) -> void:
	if radius < 0.3:
		return
	var cue := Node3D.new()
	cue.name = "RingCue"
	cue.scale = Vector3(1.0 / radius, 1.0, 1.0 / radius)
	ring.add_child(cue)
	var c := Color(col.lightened(0.25), col.a)
	var s := {"tex": "spark", "col": c, "size": 0.12, "spin": false, "gravity": Vector3.ZERO, "dir": Vector3.UP, "spread": 10.0}
	match motion:
		1:
			s["once"] = true
			s["ring"] = [radius * 0.15, radius * 0.25]
			s["amount"] = clampi(int(radius * 6.0), 8, 24)
			s["speed"] = 0.4
			s["radial"] = radius * 2.0 / maxf(life * life, 0.04)
			s["damping"] = radius * 1.2 / maxf(life, 0.2)
			s["life"] = maxf(life, 0.25)
		-1:
			s["once"] = true
			s["ring"] = [radius * 0.9, radius]
			s["amount"] = clampi(int(radius * 6.0), 8, 24)
			s["speed"] = 0.2
			s["radial"] = -radius * 2.0 / maxf(life * life, 0.04)
			s["life"] = maxf(life, 0.25)
		_:
			s["tex"] = "dot"
			s["size"] = 0.1
			s["ring"] = [radius * 0.92, radius]
			s["amount"] = clampi(int(radius * 5.0), 6, 20)
			s["speed"] = 0.25
			s["life"] = 0.9
			s["world"] = false
			var spin := Node3D.new()
			cue.add_child(spin)
			for k in 4:
				var a := k * TAU / 4.0
				var tick := PrismMesh.new()
				tick.size = Vector3(0.22, 0.18, 0.03)
				var t := _mesh(spin, tick, DarkRelay.glow_mat(Color(c, 1.0), 1.4), Vector3(sin(a), 0.0, cos(a)) * (radius - 0.12) + Vector3(0, 0.02, 0), Vector3(-90, rad_to_deg(a), 0))
				t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			spin.create_tween().set_loops().tween_property(spin, "rotation:y", TAU, 6.0).from(0.0)
	particles(cue, s)


static func _summit_rock() -> StandardMaterial3D:
	if _summit_rock_mat == null:
		_summit_rock_mat = StandardMaterial3D.new()
		_summit_rock_mat.albedo_color = SUMMIT_ROCK
		_summit_rock_mat.roughness = 1.0
		_summit_rock_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
	return _summit_rock_mat


static func _summit_pack() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("f3e6c8")
	m.roughness = 0.9
	return m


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


# One cached strip mesh per cast. Each profile returns the center and
# half-width of a cross section. Twelve spans cost 24 triangles per strip.
static func _crest(root: Node3D, rec: Dictionary, sc: float) -> void:
	var family := int((int(GROUNDS[rec.ground]) - 13) / 5.0)
	var slot := (int(GROUNDS[rec.ground]) - 13) % 5
	var reach: float = [1.18, 1.35, 1.50, 1.42, 1.85][slot]
	var low := family == 0 and slot in [1, 2]
	var stamp := ground_flash(root, rec, reach * sc, rec.accent)
	# A cast stamp is decoration, never a second range indicator.
	stamp.set_shader_parameter("edge_width", 0.0)
	var enamel := DarkRelay.glow_mat(rec.color, 1.3).duplicate() as StandardMaterial3D
	enamel.cull_mode = BaseMaterial3D.CULL_DISABLED
	var band := _mesh(root, _crest_mesh(family, slot), enamel, Vector3.ZERO, Vector3.ZERO)
	var size := reach * sc
	band.scale = Vector3.ONE * size * 0.58
	var tw := band.create_tween().set_parallel()
	tw.tween_property(band, "scale", Vector3.ONE * size, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(band, "rotation:y", [0.0, 0.56, -0.22][family], 0.46)
	tw.tween_property(band, "position:y", sc * (0.05 if low else 0.48), 0.46)
	tw.chain().tween_property(band, "scale", Vector3.ONE * 0.01, 0.13)
	tw.chain().tween_callback(band.queue_free)


static var _crest_meshes := {}


static func _crest_mesh(family: int, slot: int) -> ArrayMesh:
	var key := family * 5 + slot
	if _crest_meshes.has(key):
		return _crest_meshes[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count: int = [2, 3, 6][family]
	for arc in count:
		var prev := Vector3.ZERO
		var rim := Vector3.ZERO
		for j in 13:
			var u := j / 12.0
			var section: Array[Vector3]
			match family:
				0: section = _cable_section(slot, arc, u)
				1: section = _flame_section(slot, arc, u)
				_: section = _ice_section(slot, arc, u)
			var v := section[0] - section[1]
			var w := section[0] + section[1]
			if j > 0:
				for vertex in [prev, rim, v, v, rim, w]:
					st.add_vertex(vertex)
			prev = v
			rim = w
	_crest_meshes[key] = st.commit()
	return _crest_meshes[key]


static func _cable_section(slot: int, arc: int, u: float) -> Array[Vector3]:
	var side := 1.0 if arc == 0 else -1.0
	var bow := sin(PI * u)
	var a := TAU * u
	var normal := Vector3(side * cos(a), 0, sin(a))
	match slot:
		1: # Two low oval links alongside the tow line.
			var eye := Vector3(side * (0.71 + 0.34*cos(a)), 0.13, 0.34 + 0.20*sin(a))
			return [eye, normal * 0.045]
		2: # Brace closes two broad hull plates at ankle height.
			var plate := Vector3(side * (0.49 + 0.36*bow), 0.14, 0.86*u + 0.05)
			return [plate, Vector3(side, 0.24, 0) * (0.018 + 0.105*bow)]
		3: # Anchor flukes turn back at their tips.
			var hook := 2.35*u
			var arm := Vector3(side * 0.88*sin(hook), 0.16 + u*u*0.48, 0.73*cos(hook))
			return [arm, Vector3(side*sin(hook), 0, cos(hook)) * (0.035 + 0.09*pow(u, 4))]
		4: # Two large, interlocking links span the escort.
			var link := Vector3(side * (0.43 + 0.63*cos(a)), 0.36 + side*0.12*sin(a), 0.42*sin(a))
			return [link, normal * 0.056]
	return [Vector3(side * (0.58 + 0.28*cos(a)), 0.22, 0.31*sin(a)), normal * 0.04]


static func _flame_section(slot: int, arc: int, u: float) -> Array[Vector3]:
	var bow := sin(PI*u)
	var a := TAU * arc / 3.0
	var radial := Vector3(cos(a), 0, sin(a))
	var tangent := Vector3(-sin(a), 0, cos(a))
	var flick := 0.12*sin(TAU*u)
	match slot:
		1: # Three vents fan out low across the deck.
			var jet := radial * (0.32 + 0.8*u) + tangent * (0.24*bow + flick)
			return [jet + Vector3.UP * (0.12 + 0.29*u), tangent * (0.015 + 0.15*bow)]
		2: # A compact triple helix squeezes down around the bolt.
			var angle := a + 2.9*u
			var coil := Vector3(cos(angle), 0, sin(angle))
			return [coil*(1.0 - 0.65*u) + Vector3.UP*(0.12 + 0.95*u), (coil + Vector3.UP)*0.054]
		3: # Broad overlapping ceramic heat shields with open vents.
			var angle := a + 1.82*u
			var wall := Vector3(cos(angle), 0, sin(angle))
			return [wall*0.86 + Vector3.UP*(0.38 + 0.16*bow), (wall*0.32 + Vector3.UP)*(0.05 + 0.22*bow)]
		4: # A tall, split plume rolls inward above each furnace port.
			var flame := radial*(0.68 + 0.34*bow - 0.22*u) + tangent*(2.0*flick + 0.22*u)
			return [flame + Vector3.UP*(0.1 + 1.28*u), (tangent + radial*0.4)*(0.015 + 0.21*bow*(1.4 - u))]
	return [radial*(0.42 + bow*0.22) + Vector3.UP*(0.2 + 0.64*u), tangent*(0.02 + 0.12*bow)]


static func _ice_section(slot: int, arc: int, u: float) -> Array[Vector3]:
	var bow := sin(PI*u)
	var a := TAU * arc / 6.0
	var radial := Vector3(cos(a), 0, sin(a))
	var tangent := Vector3(-sin(a), 0, cos(a))
	var long_ray := arc % 2 == 0
	match slot:
		1: # A pinched bundle of three swept quills on either side.
			var side := 1.0 if long_ray else -1.0
			var row := float(arc / 2)
			var quill := Vector3(side*(0.4 + 0.56*u + 0.09*bow), 0.22 + 0.38*u, 0.34*row - 0.54*u)
			return [quill, Vector3.BACK * (0.008 + 0.08*bow)]
		2: # A flat six-leaf snow lily opens under the field.
			var leaf := radial*(0.65 + 0.4*cos(TAU*u)) + tangent*0.19*sin(TAU*u)
			return [leaf + Vector3.UP*0.14, (radial*cos(TAU*u) + tangent*sin(TAU*u))*0.036]
		3: # Frost Shell bends ribs over the shoulders.
			var rib := radial*(0.56 + 0.36*bow - 0.35*u) + Vector3.UP*(0.1 + 1.12*u)
			return [rib, tangent*(0.018 + 0.12*bow)]
		4: # Alternating broad and narrow crystal spires.
			var height := 1.35 if long_ray else 0.78
			var spike := radial*(0.48 + 0.55*u + 0.09*bow) + Vector3.UP*(0.1 + height*u)
			return [spike, (tangent + radial*0.35)*(0.008 + 0.16*bow*(1.35 - u))]
	return [radial*(0.28 + 0.54*u) + Vector3.UP*(0.12 + 0.2*bow), tangent*(0.01 + 0.08*bow)]


## The cast flash of `rec.form` under `root` (at the caster's feet).
static func cast_form(root: Node3D, rec: Dictionary, sc := 1.0) -> void:
	var chest := Vector3(0, 1.0 * sc, 0)
	match rec.form:
		"crest":
			_crest(root, rec, sc)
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


## Gravity Hook: a violet ring contracts at the caught Voyager.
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


## Gravity Hook thrown (Monolith's E as a line skillshot, DEV rework): space
## dimples at his hand as the singularity head leaves it. The head, tether
## and ground streak are dress_shot's; the catch is gravity_hook_pull.
static func gravity_hook_throw(root: Node3D, rec: Dictionary, sc := 1.0) -> void:
	var hand := Vector3(0, 1.0 * sc, 0)
	var s := motif_spec(rec, "burst", sc, true)
	s.erase("sphere")
	s["ring"] = [0.7 * sc, 0.8 * sc]
	s["ring_axis"] = Vector3.UP
	s["pos"] = hand
	s["radial"] = -8.0
	s["speed"] = 0.0
	s["gravity"] = Vector3.ZERO
	s["life"] = 0.25
	s["amount"] = 16
	particles(root, s)
	flash(root, hand, rec.color.darkened(0.2), 0.9 * sc, 0.25)
	collapse_ring(root, Vector3(0, 0.06, 0), rec.accent, 1.2 * sc, 0.25, 0.08)


## Gravity Hook catching an enemy Voyager: the tether snaps taut, the target
## is dragged toward Monolith in a violet streak with space folding in around
## it, and Monolith lunges the other way with his own trail. Drawn from the
## hook's hit (impact), so it plays online for puppets too; Astra's code may
## also call it directly, but only once per catch.
static func gravity_hook_pull(caster, target) -> void:
	if not _ok(caster) or not _ok(target):
		return
	var rec := FxCatalog.recipe("monolith:E", "hook")
	var lunge := FxCatalog.recipe("monolith:E/lunge", "hook")
	var tsc := _scale(target)
	var csc := _scale(caster)
	# The taut line, a hard flash where it bit, and a ring folding in on them.
	beam(caster.global_position + Vector3(0, 1.0 * csc, 0), target.global_position + Vector3(0, 1.0 * tsc, 0), rec.accent, 0.3, 0.09)
	var bite := spawn_root(target.global_position + Vector3(0, 1.0 * tsc, 0), 0.8)
	if bite != null:
		flash(bite, Vector3.ZERO, rec.accent, 1.2 * tsc, 0.2)
		var fold := motif_spec(rec, "burst", tsc)
		fold.erase("sphere")
		fold["ring"] = [0.9 * tsc, 1.1 * tsc]
		fold["ring_axis"] = Vector3.UP
		fold["radial"] = -9.0
		fold["speed"] = 0.0
		fold["gravity"] = Vector3.ZERO
		fold["life"] = 0.3
		fold["amount"] = 22
		particles(bite, fold)
	var g := spawn_root(Vector3(target.global_position.x, 0.0, target.global_position.z), 0.6)
	if g != null:
		collapse_ring(g, Vector3(0, 0.06, 0), rec.color, 1.4 * tsc, 0.35, 0.12)
	# The pull: a streak riding the target while it is dragged in.
	var pull := Follow.new()
	pull.target = target
	pull.offset = Vector3(0, 0.8 * tsc, 0)
	pull.max_time = 0.45
	pull.linger = 0.6
	if spawn_into_world(pull, target.global_position + pull.offset):
		var t := motif_spec(rec, "trail", 1.1 * tsc)
		t["amount"] = 36
		t["radial"] = 0.0
		particles(pull, t)
		var t2 := motif_spec(rec, "trail", 0.9 * tsc, true)
		t2["amount"] = 18
		particles(pull, t2)
		pull.add_child(sprite(Color(rec.color, 0.8), 1.1 * tsc, "dot", Vector3.ZERO))
	# The lunge: Monolith's own trail for the short dive toward the target.
	var dive := Follow.new()
	dive.target = caster
	dive.offset = Vector3(0, 0.6 * csc, 0)
	dive.max_time = 0.45
	dive.linger = 0.7
	if spawn_into_world(dive, caster.global_position + dive.offset):
		var d := motif_spec(lunge, "trail", 1.3 * csc)
		d["amount"] = 40
		particles(dive, d)
		var d2 := motif_spec(lunge, "trail", 1.0 * csc, true)
		d2["amount"] = 20
		particles(dive, d2)
		dive.add_child(sprite(lunge.color, 1.2 * csc, "dot", Vector3.ZERO))
	var push := spawn_root(Vector3(caster.global_position.x, 0.0, caster.global_position.z), 0.6)
	if push != null:
		shock_ring(push, Vector3(0, 0.05, 0), lunge.accent, 1.3 * csc, 0.3, 0.1)


## Event Horizon tiers: the passive's slow on one enemy (0.10 to 0.25) as
## 0 (outside) to 4 (the 25% cap). Shared by the aura and the tests.
static func event_horizon_tier(slow_pct: float) -> int:
	if slow_pct <= 0.001:
		return 0
	return clampi(int(round((slow_pct - 0.10) / 0.05)) + 1, 1, 4)


## Grav Well's lingering well (Monolith's Q, DEV rework): after the slam, a
## vortex stays on the ground for `duration` seconds with a dotted slow rim
## (mark_zone), motes spiraling in, then fades. The replicated field owns its timing.
static func grav_well(pos: Vector3, team: int, ability, radius: float, duration := 1.5) -> GravWell:
	var rec := FxCatalog.recipe("monolith:Q/well", "area")
	var w := GravWell.new()
	w.duration = maxf(duration, 0.1)
	w.team = team
	w.visible = Game.viewer_sees_landing(team, pos)
	if not spawn_into_world(w, Vector3(pos.x, 0.0, pos.z)):
		return null
	w.mat = ground_decal(w, Vector3.ZERO, rec, radius, SLOW_EDGE, rec.ground)
	# The rim says "slow" whatever else the slam did (its pull and damage
	# are over by now): a stand-in ability with only the slow on it.
	var rim := AbilityData.new()
	rim.slow_pct = maxf(float(ability.slow_pct) if ability != null else 0.0, 0.01)
	mark_zone(w.mat, team, rim)
	w.mat.set_shader_parameter("spin", -2.2)
	w.mat.set_shader_parameter("fade", 0.0)
	for accent in [false, true]:
		var s := motif_spec(rec, "aura", 1.0, accent)
		s["ring"] = [radius * 0.75, radius * 0.95]
		s["ring_axis"] = Vector3.UP
		s["pos"] = Vector3(0, 0.15, 0)
		s["dir"] = Vector3.UP
		s["radial"] = -radius * 1.8
		s["speed"] = 0.1
		s["gravity"] = Vector3.ZERO
		s["life"] = 0.7
		s["amount"] = clampi(int(radius * (5.0 if accent else 9.0)), 8, 36)
		var p := particles(w, s)
		p.tangential_accel_min = -6.0 if accent else -4.0
		p.tangential_accel_max = -6.0 if accent else -4.0
	flash(w, Vector3(0, 0.2, 0), rec.color.darkened(0.3), radius * 0.8, 0.4)
	return w


static func _dress_grav_well(field) -> void:
	if is_instance_valid(field) and field.is_inside_tree() and not field.is_queued_for_deletion():
		var well := grav_well(field.global_position, field.team, field.ability, field.ability.radius, field.ability.duration)
		if well != null and field.ability.follow_caster:
			well.follow_unit = field.caster


## Mass Shell's speed burst (Monolith's W, DEV rework): a violet slipstream
## trails him and thins out as the bonus decays to nothing over `duration`.
static func speed_trail(u, duration := 2.5) -> Node3D:
	if not _ok(u):
		return null
	var rec := FxCatalog.recipe("monolith:W/speed", "haste")
	var sc := _scale(u)
	var f := FadeTrail.new()
	f.target = u
	f.offset = Vector3(0, 0.25 * sc, 0)
	f.duration = maxf(duration, 0.1)
	if not spawn_into_world(f, u.global_position + f.offset):
		return null
	var a := motif_spec(rec, "trail", 1.1 * sc)
	a["tex"] = "chevron"
	a["amount"] = 36
	a["box"] = Vector3(0.35 * sc, 0.2, 0.1)
	a["radial"] = 0.0
	f.parts.append(particles(f, a))
	var b := motif_spec(rec, "trail", 0.9 * sc, true)
	b["amount"] = 24
	b["sphere"] = 0.4 * sc
	b["radial"] = 0.0
	b["pos"] = Vector3(0, 0.6 * sc, 0)
	f.parts.append(particles(f, b))
	var glow := sprite(Color(rec.color, 0.7), 1.2 * sc, "dot", Vector3(0, -0.15, 0))
	f.add_child(glow)
	f.glow = glow
	var root := spawn_root(Vector3(u.global_position.x, 0.0, u.global_position.z), 0.6)
	if root != null:
		wings(root, rec, sc)
		shock_ring(root, Vector3(0, 0.05, 0), rec.accent, 1.6 * sc, 0.35, 0.08)
	return f


## How long `u`'s W speed bonus lasts (its buff_duration), or `fallback`.
static func _w_speed_duration(u, fallback: float) -> float:
	var ab = u.get("abilities")
	if ab is Dictionary and ab.has("W") and ab["W"] != null and float(ab["W"].move_speed_pct) > 0.0:
		return float(ab["W"].buff_duration) if float(ab["W"].buff_duration) > 0.0 else fallback
	return 0.0


## A two-fisted ground slam (Coil's Polar Slam): charge gathers at the fists
## while the slam winds up for `delay`, then the ground cracks, dust and
## sparks jump and a hard ring rolls out.
static func quake(root: Node3D, rec: Dictionary, sc := 1.0, delay := 0.25) -> void:
	flash(root, Vector3(0, 1.6 * sc, 0), rec.accent, 0.9 * sc, maxf(delay, 0.1))
	var tree := root.get_tree()
	if tree == null:
		return
	var root_ref: WeakRef = weakref(root)
	tree.create_timer(maxf(delay, 0.0), false).timeout.connect(func() -> void:
		var at = root_ref.get_ref()
		if at == null:
			return
		ground_flash(at, rec, 2.5, DAMAGE_EDGE)
		shock_ring(at, Vector3(0, 0.06, 0), rec.color, 2.6, 0.4, 0.2)
		shock_ring(at, Vector3(0, 0.06, 0), rec.accent, 1.4, 0.3, 0.1)
		nova(at, Vector3(0, 0.2, 0), rec.color, 1.2 * sc, 0.25)
		var d := motif_spec(rec, "burst", sc)
		d["pos"] = Vector3(0, 0.1, 0)
		d["dir"] = Vector3.UP
		d["spread"] = 60.0
		d["amount"] = 30
		particles(at, d))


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


## Motes spiraling up around the body.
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
		"size": size, "grow_out": true, "once": true, "flash": true})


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
	ring_cue(mi, col, radius, 1, life)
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
	if life <= 0.0: # A delayed strike drives this ring from its own clock.
		return mi
	var tw := mi.create_tween().set_parallel()
	tw.tween_method(func(v: float) -> void: m.set_shader_parameter("radius", v), 0.95, 0.08, life) \
		.set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_method(func(v: float) -> void: m.set_shader_parameter("alpha", v), 1.0, 0.2, life).set_ease(Tween.EASE_IN)
	ring_cue(mi, col, radius, -1, life)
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
	if radius > WIDE_PILLAR:
		m.set_shader_parameter("gain", WIDE_PILLAR_GAIN)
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
## The enemy Voyager a targeted shot locked onto, for looks only: the one
## nearest `aim` within `rng` of `u` (null if none is in reach).
static func lock_target(u, aim: Vector3, rng: float):
	return AbilityRunner.strike_target(u, aim, rng)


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
	# What the dash leads with: the recipe's shape, pointed where it goes (a
	# plain glow when the recipe names none), so two dashes in one hue still
	# read apart.
	if rec.shape != "" and rec.shape != "front":
		var head := Node3D.new()
		f.add_child(head)
		_shape(head, rec, 0.55)
		f.face_motion = true
	else:
		f.add_child(sprite(rec.color, 1.0, "dot", Vector3.ZERO))
	# Its footprint: small stamps of the recipe's ground pattern along the path
	# (not for leaps that draw their own landing).
	if rec.ground != "" and not rec.get("key", "") in OWN_LANDING_DASHES:
		var w := DashWake.new()
		w.target = u
		w.rec = rec
		spawn_into_world(w, Vector3(u.global_position.x, 0.0, u.global_position.z))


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
	s = s.duplicate()
	s["size"] = minf(float(s.get("size", 0.1)), MAX_FLASH if s.get("flash", false) else MAX_MOTE)
	if s.has("grow"):
		s["grow"] = minf(float(s["grow"]), MAX_GROW)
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
		"hand":
			# A clock hand: a long tapered blade from a small hub ring.
			var blade := maxf(absf(p.x) - (0.09 - 0.07 * clampf((-p.y + 0.15) / 0.9, 0.0, 1.0)), absf(p.y + 0.35) - 0.55)
			var hub := absf((p - Vector2(0, 0.28)).length() - 0.13) - 0.06
			return minf(blade, hub)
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
		"spindle":
			# Three arched ice vanes meet at a long needle of light.
			var ice := SphereMesh.new()
			ice.radius = w * 0.09
			ice.height = ice.radius * 2.0
			ice.radial_segments = 10
			ice.rings = 5
			var needle := _mesh(head, ice, core, Vector3.ZERO, Vector3.ZERO)
			needle.scale.z = 11.0
			for i in 3:
				var axis := Vector3.RIGHT.rotated(Vector3.BACK, TAU * i / 3.0)
				var vane := _mesh(head, ice, hot, axis * w * 0.19 - Vector3.BACK * w * 0.16, Vector3.ZERO)
				vane.scale.z = 7.5
				vane.rotate(axis.cross(Vector3.BACK), 0.29)
		"plasmoid":
			# A compressed sun with two off-axis magnetic confinement loops.
			var sun := SphereMesh.new()
			sun.radius = w * 0.30
			sun.height = sun.radius * 2.0
			sun.radial_segments = 16
			sun.rings = 8
			_mesh(head, sun, core, Vector3.ZERO, Vector3.ZERO)
			var orbit := TorusMesh.new()
			orbit.inner_radius = w * 0.37
			orbit.outer_radius = w * 0.47
			orbit.rings = 24
			orbit.ring_segments = 6
			for tilt in [-1.0, 1.0]:
				var loop := _mesh(head, orbit, hot, Vector3.ZERO, Vector3(0, 0, tilt * 38.0))
				loop.scale.z = 1.55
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
		"singularity":
			# Gravity Hook's head: a dark core with a spinning accretion
			# disc and a white-hot rim, space puckering in around it.
			var core_m := StandardMaterial3D.new()
			core_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			core_m.albedo_color = Color(0.05, 0.02, 0.1)
			var sph := SphereMesh.new()
			sph.radius = w * 0.3
			sph.height = w * 0.6
			_mesh(head, sph, core_m, Vector3.ZERO, Vector3.ZERO)
			var spin := Spin.new()
			spin.rate = 10.0
			head.add_child(spin)
			var disc := TorusMesh.new()
			disc.inner_radius = w * 0.38
			disc.outer_radius = w * 0.55
			_mesh(spin, disc, hot, Vector3.ZERO, Vector3(12, 0, 0))
			var rim := TorusMesh.new()
			rim.inner_radius = w * 0.31
			rim.outer_radius = w * 0.35
			_mesh(spin, rim, core, Vector3.ZERO, Vector3(12, 0, 0))
			var pull := {"tex": "dot", "col": rec.color, "amount": 12, "life": 0.25, "speed": 0.0,
				"size": w * 0.2, "radial": -6.0}
			pull["ring"] = [w * 0.9, w * 1.0]
			pull["ring_axis"] = Vector3.UP
			particles(head, pull)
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


static func aim_dir(ev: Dictionary, u) -> Vector3:
	var o: Vector3 = u.global_position
	var d := Vector3(float(ev.get("px", o.x)) - o.x, 0.0, float(ev.get("pz", o.z)) - o.z)
	if d.length() < 0.05:
		d = -u.global_basis.z
		d.y = 0.0
	return d.normalized() if d.length() > 0.001 else Vector3.FORWARD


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
## A dash's ground signature: small stamps of its recipe's ground pattern
## left every STEP meters while the target dashes, each fading out.
class DashWake extends Node3D:
	const STEP := 0.8
	const RADIUS := 0.55
	var target: Node3D
	var rec: Dictionary
	var _last := Vector3.INF
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		var on: bool = target != null and is_instance_valid(target) and target.is_inside_tree() and _t < 1.5 \
			and (_t < 0.1 or target.get("dashing") == true)
		if not on:
			queue_free()
			return
		var p := Vector3(target.global_position.x, 0.0, target.global_position.z)
		if _last != Vector3.INF and Game.flat_dist(p, _last) < STEP:
			return
		_last = p
		# Never stamp the wake where the viewer can't see (fog, stealth).
		if not AbilityFx.viewer_sees(target) or not Game.viewer_sees_landing(int(target.get("team")), p):
			return
		var root := AbilityFx.spawn_root(p, 0.9)
		if root == null:
			return
		var m := AbilityFx.ground_decal(root, Vector3.ZERO, rec, RADIUS, rec.accent, rec.ground)
		m.set_shader_parameter("spin", 0.0)
		root.create_tween().tween_method(func(v: float) -> void: m.set_shader_parameter("fade", v), 0.9, 0.0, 0.8)


class Follow extends Node3D:
	var target: Node3D
	var offset := Vector3.ZERO
	var linger := 0.8
	var until_not_dashing := false
	var max_time := 0.0
	## Turn so +Z points the way the target moves (dash heads).
	var face_motion := false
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
			var to: Vector3 = target.global_position + offset
			var step := Vector3(to.x - global_position.x, 0.0, to.z - global_position.z)
			if face_motion and step.length() > 0.01:
				basis = Basis.looking_at(-step.normalized(), Vector3.UP)
			global_position = to
			return
		_done = true
		for c in get_children():
			if c is CPUParticles3D:
				c.emitting = false
			elif c is Node3D:
				# Meshes and built heads (a dash's 3D shape) vanish at once
				# instead of hanging in mid-air while the trail fades.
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
		visible = not area._fired and (area.show_all or Game.viewer_sees_landing(area.team, area.global_position))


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
	var held := false
	var remaining := 0.0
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

	func _process(delta: float) -> void:
		if not is_instance_valid(shot) or not is_instance_valid(caster):
			queue_free()
			return
		if held:
			if not Game.paused:
				remaining -= delta
			if remaining <= 0.0 or not caster.get("alive") or not shot.get("alive"):
				queue_free()
				return
			if not AbilityFx.viewer_sees(caster) or not AbilityFx.viewer_sees(shot):
				visible = false
				return
		var a: Vector3 = caster.global_position + Vector3(0, 1.0, 0)
		var b: Vector3 = shot.global_position + (Vector3.UP if held else Vector3.ZERO)
		var len := a.distance_to(b)
		visible = len > 0.1
		if not visible:
			return
		global_position = (a + b) * 0.5
		global_basis = AbilityFx._basis_along(b - a) * Basis.from_scale(Vector3(1.0, len, 1.0))


## Grav Well's lingering well (grav_well): fades in, spins for its
## duration, then fades out and frees itself.
class GravWell extends Node3D:
	var team := 0
	var follow_unit: Node3D
	var duration := 1.5
	var mat: ShaderMaterial
	var _t := 0.0
	var _stopped := false

	func _process(delta: float) -> void:
		if _t < duration and is_instance_valid(follow_unit):
			global_position = Vector3(follow_unit.global_position.x, 0.0, follow_unit.global_position.z)
		visible = Game.viewer_sees_landing(team, global_position)
		_t += delta
		if mat != null:
			var f := clampf(_t / 0.15, 0.0, 1.0) * clampf((duration - _t) / 0.3, 0.0, 1.0)
			mat.set_shader_parameter("fade", f)
		if _t >= duration and not _stopped:
			_stopped = true
			for c in get_children():
				if c is CPUParticles3D:
					c.emitting = false
		if _t >= duration + 0.7:
			queue_free()


## Mass Shell's slipstream (speed_trail): follows its Voyager and thins out
## linearly over `duration`, as the speed bonus decays, then frees itself.
class FadeTrail extends Node3D:
	var target: Node3D
	var offset := Vector3.ZERO
	var duration := 2.5
	var parts: Array = []
	var glow: MeshInstance3D
	var _t := 0.0
	var _done := false

	func _process(delta: float) -> void:
		_t += delta
		if _done:
			return
		var on: bool = target != null and is_instance_valid(target) and target.is_inside_tree() \
				and target.get("alive") != false and _t < duration
		if not on:
			_done = true
			for p in parts:
				if is_instance_valid(p):
					p.emitting = false
			if glow != null:
				glow.visible = false
			get_tree().create_timer(1.0, false).timeout.connect(queue_free)
			return
		global_position = target.global_position + offset
		var k := 1.0 - _t / duration
		for p in parts:
			if is_instance_valid(p):
				p.color = Color(1, 1, 1, k)
				p.scale_amount_min = 0.4 + 0.3 * k
				p.scale_amount_max = 0.5 + 0.5 * k
		if glow != null:
			glow.scale = Vector3.ONE * (0.4 + 0.6 * k)
			glow.transparency = 1.0 - k


## Event Horizon (Monolith's passive, DEV rework): a vortex ring on the
## ground as far as the slow reaches, and a ring under each enemy Voyager
## inside it that thickens, brightens and gains a pip at every step of the
## slow (10%, 15%, 20%, 25%). The ring under Monolith grows with the
## strongest slow it is applying. Offline reads this caster's actual slow.
## Puppets time exposure between replicated tier events.
class EventHorizon extends Node3D:
	const SCAN := 0.1
	var champ: Node3D
	var radius := 2.5
	var rec: Dictionary
	var mat: ShaderMaterial
	var motes: CPUParticles3D
	## The strongest tier on any enemy inside (0 to 4).
	var level := 0
	var _inside := {}
	var _marks := {}
	var _scan := 0.0

	func _ready() -> void:
		mat = AbilityFx.ground_decal(self, Vector3.ZERO, rec, radius, rec.accent, rec.ground)
		var rim := AbilityData.new()
		rim.slow_pct = 0.1
		AbilityFx.mark_zone(mat, champ.team, rim)
		var s := AbilityFx.motif_spec(rec, "aura", 1.0, true)
		s["ring"] = [radius * 0.85, radius]
		s["ring_axis"] = Vector3.UP
		s["pos"] = Vector3(0, 0.12, 0)
		s["radial"] = -radius * 1.6
		s["speed"] = 0.05
		s["gravity"] = Vector3.ZERO
		s["life"] = 0.8
		s["amount"] = 6
		s["world"] = false
		motes = AbilityFx.particles(self, s)
		motes.tangential_accel_min = 3.0
		motes.tangential_accel_max = 3.0
		_apply_level()

	## The slow `e` is under from Event Horizon (0 when outside).
	func slow_on(e) -> float:
		if not champ.puppet:
			return float(e.proximity_slows.get(champ, 0.0))
		if not _inside.has(e):
			return 0.0
		return minf(0.10 + 0.05 * floorf(_inside[e]), 0.25)

	func _process(delta: float) -> void:
		if champ == null or not is_instance_valid(champ):
			_clear()
			queue_free()
			return
		for e in _inside:
			_inside[e] += delta
		_scan -= delta
		if _scan > 0.0:
			return
		_scan = SCAN
		var shown: bool = champ.get("alive") != false and champ.is_visible_in_tree()
		visible = shown
		var c: Vector3 = champ.global_position
		var still := {}
		if shown:
			for e in Game.units:
				if not AbilityFx._ok(e) or e.team == champ.team or e.get("is_champion") != true or e.get("alive") == false:
					continue
				# Only enemies the viewer can see: the ring must not find
				# one hiding in fog, a cloud or stealth.
				if not AbilityFx.viewer_sees(e):
					continue
				if Game.flat_dist(c, e.global_position) <= radius:
					still[e] = _inside.get(e, 0.0)
		_inside = still
		var top := 0
		for e in _marks.keys():
			if not _inside.has(e) or not is_instance_valid(e):
				if is_instance_valid(_marks[e]):
					_marks[e].queue_free()
				_marks.erase(e)
		for e in _inside:
			var tier := AbilityFx.event_horizon_tier(slow_on(e))
			top = maxi(top, tier)
			if not _marks.has(e):
				var m := HorizonMark.new()
				m.unit = e
				m.rec = rec
				if not AbilityFx.spawn_into_world(m, e.global_position):
					continue
				_marks[e] = m
			_marks[e].set_tier(tier)
		if top != level:
			level = top
			_apply_level()

	func _apply_level() -> void:
		var k := float(level) / 4.0
		mat.set_shader_parameter("intensity", 0.35 + 0.65 * k)
		mat.set_shader_parameter("spin", -0.5 - 2.0 * k)
		mat.set_shader_parameter("edge_width", 0.04 + 0.05 * k)
		mat.set_shader_parameter("color", rec.color.lerp(rec.accent, k * 0.5))
		motes.amount = 6 + 6 * level

	func _clear() -> void:
		for e in _marks:
			if is_instance_valid(_marks[e]):
				_marks[e].queue_free()
		_marks.clear()

	func _exit_tree() -> void:
		_clear()


## The ring under an enemy Voyager inside Event Horizon: follows it, and
## shows the slow's tier (1 to 4) as width, brightness and orbiting pips.
## A step up snaps a small ring in on the enemy.
class HorizonMark extends Node3D:
	var unit: Node3D
	var rec: Dictionary
	var tier := 0
	var _ring: ShaderMaterial
	var _pips: Node3D
	var _sc := 1.0

	func _ready() -> void:
		_sc = AbilityFx._scale(unit)
		var mi := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(2, 2)
		mi.mesh = pm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_ring = ShaderMaterial.new()
		_ring.shader = AbilityFx.RING_SHADER
		_ring.set_shader_parameter("radius", 0.85)
		mi.material_override = _ring
		mi.position = Vector3(0, 0.09, 0)
		mi.scale = Vector3(0.95 * _sc, 1.0, 0.95 * _sc)
		add_child(mi)
		var spin := AbilityFx.Spin.new()
		spin.rate = 2.5
		spin.position = Vector3(0, 0.15, 0)
		add_child(spin)
		_pips = spin

	func set_tier(t: int) -> void:
		if t == tier:
			return
		var up := t > tier
		tier = t
		var k := float(t) / 4.0
		_ring.set_shader_parameter("color", rec.color.lerp(rec.accent, k))
		_ring.set_shader_parameter("width", 0.06 + 0.05 * float(t))
		_ring.set_shader_parameter("alpha", 0.45 + 0.55 * k)
		for c in _pips.get_children():
			c.queue_free()
		for i in t:
			var a := float(i) * TAU / 4.0
			var pip := AbilityFx.sprite(rec.accent, 0.22 * _sc, "hex", Vector3(cos(a), 0.0, sin(a)) * 0.8 * _sc)
			_pips.add_child(pip)
		_pips.rate = 1.5 + 1.0 * float(t)
		if up and t > 1:
			var root := AbilityFx.spawn_root(Vector3(global_position.x, 0.0, global_position.z), 0.5)
			if root != null:
				AbilityFx.collapse_ring(root, Vector3(0, 0.05, 0), rec.accent, 1.3 * _sc, 0.25, 0.06 + 0.02 * float(t))

	func _process(_delta: float) -> void:
		if unit == null or not is_instance_valid(unit) or not unit.is_inside_tree():
			queue_free()
			return
		global_position = Vector3(unit.global_position.x, 0.0, unit.global_position.z)
		visible = unit.is_visible_in_tree()


## A Summit zone's look while it waits (Rockfall's rings, Peak Drop's
## beacon circle): its decals fill toward landing and it hides once landed.
## With `warn` > 0 everything but `own_ring` (the caster's team only) stays
## hidden until the last `warn` seconds, and `shadow` grows as the fall nears.
class SummitMark extends Node3D:
	var area: Node
	var mats: Array = []
	var rings: Array = []
	var warn := 0.0
	var shadow: MeshInstance3D
	var own_ring: MeshInstance3D

	func _process(_delta: float) -> void:
		if area == null or not is_instance_valid(area):
			return
		visible = not area._fired and Game.viewer_sees_landing(area.team, area.global_position)
		if not visible:
			return
		var d: float = maxf(area.delay, 0.01)
		var left: float = area.delay - area._time
		var shown := warn <= 0.0 or left <= warn
		var p := clampf(area._time / d, 0.0, 1.0)
		if warn > 0.0:
			p = clampf(1.0 - left / warn, 0.0, 1.0)
		for m in mats:
			m.set_shader_parameter("progress", p)
			m.set_shader_parameter("fade", 1.0 if shown else 0.0)
		for r in rings:
			if is_instance_valid(r):
				r.visible = shown
		if own_ring != null:
			own_ring.visible = not shown and not AbilityFx.is_hostile(area.team)
		if shadow != null:
			shadow.visible = shown
			var k := 0.25 + 0.6 * p
			shadow.scale = Vector3(area.radius * k, 1.0, area.radius * k)
