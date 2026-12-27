class_name VoyagerMoments
extends RefCounted
## Each Voyager's own recall and death: which channel it builds while it
## recalls, how it leaves when the recall finishes, and how it goes when it
## dies. Presentation only, like the rest of visuals/: RecallFx (the recall
## and teleport channel) and MomentFx (death) call in here, and nothing here
## touches the simulation or changes any timing.
##
## Every Voyager has a row in STYLES: [channel, departure, death]. The form is
## built out of the Voyager's own matter and thing (visuals/moment_kit.gd: fire
## and casings, ice and crystals, steel and rivets...) in its passive recipe's
## colors, all of it real 3D that stands up off the deck, so no two Voyagers
## recall or die alike:
## tests/voyager_moments_smoke.gd checks every Voyager has a row and no two
## share both a channel and a death.
##
## Shared on purpose, so the moment still reads at a glance: the recall pad,
## its pattern (recall, base teleport or Relay Transit) and the team progress
## ring stay in RecallFx; every death keeps a team-colored hoop closing on the
## body.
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
	"airlock": ["vortex", "implode", "freeze"],
	"albedo": ["halo", "blink", "eclipse"],
	"ansible": ["orbit", "fold", "glitch"],
	"astronaut": ["beam", "launch", "ascend"],
	"ballast": ["stack", "sink", "crater"],
	"beepis": ["arcs", "launch", "short"],
	"bivouac": ["shell", "sink", "dissolve"],
	"bloom": ["helix", "bloom", "scatter"],
	"breach": ["pulse", "shatter", "detonate"],
	"hoo_ahn": ["shell", "sink", "beacon"],
	"broadside": ["cage", "launch", "burnout"],
	"bulkhead": ["cage", "fold", "shatter"],
	"cadence": ["pulse", "blink", "spiral"],
	"capcom": ["stack", "launch", "beacon"],
	"chorus": ["helix", "bloom", "spiral"],
	"cinder": ["fountain", "shatter", "burnout"],
	"coil": ["arcs", "implode", "implode"],
	"comet": ["rain", "launch", "spiral"],
	"compactor": ["stack", "implode", "implode"],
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
	"flyby": ["halo", "launch", "spiral"],
	"gemini": ["orbit", "fold", "ascend"],
	"geyser": ["fountain", "launch", "dissolve"],
	"glass": ["halo", "shatter", "shatter"],
	"goobler": ["fountain", "sink", "scatter"],
	"gyre": ["vortex", "bloom", "spiral"],
	"hawser": ["helix", "sink", "crater"],
	"hush": ["shell", "blink", "glitch"],
	"infall": ["halo", "sink", "implode"],
	"ion": ["arcs", "blink", "detonate"],
	"keel": ["pulse", "sink", "dissolve"],
	"kessler": ["orbit", "shatter", "detonate"],
	"kite": ["helix", "launch", "ascend"],
	"klaxon": ["pulse", "blink", "short"],
	"knell": ["pulse", "bloom", "freeze"],
	"lagrange": ["orbit", "fold", "implode"],
	"launchpad": ["beam", "launch", "burnout"],
	"lodestar": ["halo", "launch", "ascend"],
	"lumen": ["beam", "bloom", "dissolve"],
	"magnetar": ["vortex", "implode", "detonate"],
	"matriarch": ["orbit", "bloom", "crater"],
	"maser": ["pulse", "fold", "glitch"],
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
	"retrograde": ["arcs", "implode", "freeze"],
	"rime": ["shell", "shatter", "freeze"],
	"rivet": ["stack", "shatter", "short"],
	"roche": ["vortex", "bloom", "dissolve"],
	"rover": ["pulse", "sink", "scatter"],
	"sable": ["helix", "blink", "eclipse"],
	"salvor": ["cage", "sink", "scatter"],
	"sapper": ["stack", "pillar", "detonate"],
	"sharkbite": ["vortex", "sink", "shatter"],
	"shear": ["arcs", "pillar", "burnout"],
	"solstice": ["fountain", "bloom", "eclipse"],
	"spall": ["rain", "shatter", "crater"],
	"stowaway": ["cage", "fold", "dissolve"],
	"stoker": ["shell", "pillar", "burnout"],
	"strafe": ["pulse", "launch", "shatter"],
	"summit": ["rain", "launch", "freeze"],
	"tachyon": ["arcs", "blink", "glitch"],
	"tardigrade": ["shell", "launch", "scatter"],
	"torpor": ["helix", "bloom", "freeze"],
	"torque": ["vortex", "pillar", "short"],
	"truss": ["stack", "fold", "shatter"],
	"umbra": ["cage", "sink", "eclipse"],
	"vela": ["helix", "launch", "dissolve"],
	"vesper": ["stack", "blink", "ascend"],
	"vigil": ["cage", "shatter", "freeze"],
	"wane": ["beam", "fold", "eclipse"],
	"wingman": ["beam", "launch", "spiral"],
	"wiretap": ["cage", "blink", "glitch"],
	"zerus": ["shell", "implode", "spiral"],}

## A Voyager's style: {chan, out, death}. Voyagers without a row (a brand-new
## one) get a stable pick from their name until they get one.
static func style(id: String) -> Dictionary:
	var row: Array = STYLES.get(id, [])
	if row.is_empty():
		var h := absi(hash(id))
		row = [CHANNELS[h % CHANNELS.size()], DEPARTS[(h >> 4) % DEPARTS.size()], DEATHS[(h >> 9) % DEATHS.size()]]
	return {"chan": row[0], "out": row[1], "death": row[2]}


## The style of champion `c`.
static func of(c) -> Dictionary:
	var kit := SkinKit.of(VoyagerSkins.worn(c))
	if kit != null and kit.moments.size() == 3:
		return {"chan": kit.moments[0], "out": kit.moments[1], "death": kit.moments[2]}
	return style(FxCatalog.champion_id(c))


# ------------------------------------------------------------ recall channel

## The Voyager's own layer of the recall channel, riding in its RecallFx
## between the shared pad and progress ring. draw() runs every frame while
## the channel shows; `level` is how strongly it shows now (0 to 1, tests
## read it). It is built when a channel starts and taken apart when it has
## faded, so a Voyager that isn't recalling costs nothing. The beats (rings
## locking, pulses, bars ratcheting) are timed to tools/sfx_gen/kits/recall.py.
class Rite extends Node3D:
	## When each of a stack's hoops locks on, in seconds.
	const LOCKS := [0.25, 2.25, 4.25, 6.25]
	## The recall those times are cut for.
	const FULL := 8.0

	var form := "beam"
	var rec: Dictionary
	var sc := 1.0
	var level := 0.0
	var paint: MomentKit.Paint
	var _t := 0.0
	## Where its turning parts are, and its falling or climbing ones.
	var _turn := 0.0
	var _flow := 0.0
	var _beat := 0.0
	var _hop := 0.0
	var _step := 0.0
	var _feet: MomentKit.Held
	var _things: RiseFx.Pieces
	var _lines: StrandFx.Strands
	var _main: Node3D
	var _more: Node3D
	## False once the channel ends: what's showing fades out, nothing new starts.
	var _running := false

	func build(f: String, r: Dictionary, s: float) -> void:
		form = f
		rec = r
		sc = s
		paint = MomentKit.paint(r)
		name = "Rite"

	## Starts or stops the channel.
	func set_running(on: bool) -> void:
		_running = on
		if on:
			_clear()
			_make()

	func _clear() -> void:
		for c in get_children():
			remove_child(c)
			c.queue_free()
		_feet = null
		_things = null
		_lines = null
		_main = null
		_more = null
		_t = 0.0
		_turn = 0.0
		_flow = 0.0
		_beat = 0.0
		_hop = 0.0
		_step = 0.0

	func _make() -> void:
		var p := paint
		_beat = 0.12
		# What it is made of comes up around the feet, whatever the form.
		var low := 0.55 if form in ["cage", "shell", "vortex"] else 0.85
		_feet = MomentKit.hold(self, p, 1.02 * sc, low * sc)
		match form:
			"beam":
				# A thick column of light bearing down, hoops riding down it.
				_main = RayFx.light(self, p.glow, [RayFx.column(Vector3.ZERO, 1.9 * sc, 9.0)], MomentKit.HELD, {"flow": -5.0, "tip": 0.3, "floor": 1.0 * sc})
				_lines = _hoops(4)
				_things = MomentKit.props(self, p, 5)
			"helix":
				# Two cords of light winding up the body with its things on them.
				var one := Transform3D(Basis.from_scale(Vector3(0.82, 2.3, 0.82) * sc), Vector3(0, 0.1, 0))
				_main = Node3D.new()
				add_child(_main)
				_lines = StrandFx.up(_main, StrandFx.helix(1.6, 0.7), p.glow, [[one, 0.0, 0.26 * sc],
					[Transform3D(Basis(Vector3.UP, PI) * one.basis, one.origin), 0.0, 0.26 * sc]], MomentKit.HELD, {"beads": 3.0, "bead_speed": 0.7})
				_things = MomentKit.props(self, p, 10)
			"orbit":
				# Heavy things circling the chest on trails of light.
				_things = MomentKit.props(self, p, 5)
				_main = Node3D.new()
				add_child(_main)
				var arcs := []
				for i in 5:
					arcs.append([Transform3D(Basis(Vector3.UP, TAU * i / 5.0 - 0.62), Vector3.ZERO), 0.0, 0.22 * sc])
				_lines = StrandFx.up(_main, StrandFx.arc(1.1), p.glow, arcs, MomentKit.HELD)
			"rain":
				# Its things falling out of the sky onto the pad, each on a streak.
				_things = MomentKit.props(self, p, 12)
				var drops := []
				for i in 12:
					drops.append([Vector3.ZERO, Vector3.UP * 1.1, 0.26 * sc, 0.0])
				_main = RayFx.light(self, p.glow, drops, MomentKit.HELD, {"flow": 0.0, "tip": 0.85, "taper": 0.8, "foot": 0.02})
				(_main as RayFx.Rays).custom_aabb = AABB(Vector3(-2, 0, -2), Vector3(4, 7, 4))
			"stack":
				# Four hoops that drop from above and lock on, one at a time.
				_lines = _hoops(4)
				_things = MomentKit.props(self, p, 16)
			"vortex":
				# A whirl of air dragging its things in from a wide ring.
				_main = VeilFx.raise(self, [p.dust, p.haze, p.glow[2]], 1.0, 1.7 * sc, MomentKit.HELD, {"cover": 0.42, "spin": 3.4, "climb": 1.1, "flare": 0.35, "thick": 0.0})
				_things = MomentKit.props(self, p, 12)
			"pulse":
				# Sonar: waves of light thrown out from the pad, closer and closer.
				_things = MomentKit.props(self, p, 8)
			"cage":
				# Steel ribs that ratchet up around the body and close over it, open
				# toward the camera.
				_main = Node3D.new()
				add_child(_main)
				var ribs := []
				for i in range(1, 6):
					var a := TAU * i / 6.0
					ribs.append([Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(Vector3(0.8, 1.0, 0.95) * sc), Vector3(sin(a), 0, cos(a)) * 0.92 * sc), 0.0])
				RiseFx.up(_main, GearFx.jaw(), p.low, p.high, ribs, MomentKit.HELD, 0.75, 0.93)
				_lines = _hoops(2)
				_things = MomentKit.props(self, p, 6)
			"halo":
				# A small sun over the head inside a turning seal, light falling from it.
				_main = OrbFx.hang(self, OrbFx.SUN, p.glow, [[Vector3.ZERO, 0.24 * sc]], MomentKit.HELD, {"reach": 2.4})
				_lines = _hoops(2)
				_things = MomentKit.props(self, p, 7)
				# None between the Voyager and the camera.
				var rays := []
				for i in 6:
					var a := TAU * (0.17 + 0.66 * i / 5.0)
					var way := Vector3(sin(a), 0, cos(a)) * sc
					rays.append([way * 0.95 + Vector3(0, 0.05, 0), way * -0.12 + Vector3(0, 2.35 * sc, 0), 0.34 * sc, 0.0])
				_more = RayFx.light(self, p.glow, rays, MomentKit.HELD, {"flow": -2.0, "tip": 0.15, "boil": 0.6})
			"shell":
				# A dome of hard tiles closing row by row from the deck up.
				var dome := PaneFx.up(self, PaneFx.hex(), p.glow, PaneFx.dome(1.28 * sc, 0.92 * sc, Vector3(0, 0.05, 0), 6.6, 0.1, 1.45), MomentKit.HELD, {"glass": 0.10, "unfold": 1.0, "gather": 0.9, "snap": 0.35, "spin": 0.35})
				_main = dome
				dome.set_process(false)
				_lines = _hoops(1)
			"fountain":
				# A jet of its matter from the pad, pulsing taller.
				_lines = _hoops(1)
			"arcs":
				# Lightning jumping from the pad's edge to the body, more and more.
				_main = ArcFx.strike(self, p.glow, ArcFx.cage(5, 1.3 * sc, 1.7 * sc, 0.6, 0.18), MomentKit.HELD, 0.5)
				_more = ArcFx.strike(self, p.glow2, ArcFx.cage(5, 1.25 * sc, 2.1 * sc, 0.7, 0.12), MomentKit.HELD, 0.35)
				_things = MomentKit.props(self, p, 5)
		draw(0.0, 0.01, 0.0)

	## `n` hoops of light the form moves itself.
	func _hoops(n: int) -> StrandFx.Strands:
		var rows := []
		for i in n:
			rows.append([0.1, 1.0, 0.24 * sc, 0.0])
		var out := MomentKit.hoops(self, paint.glow, rows, MomentKit.HELD, {"beads": 5.0, "bead_speed": 0.8})
		out.custom_aabb = AABB(Vector3(-2, -0.5, -2) * sc, Vector3(4, 7, 4) * sc)
		return out

	func _hoop(i: int, y: float, r: float, tip := 0.0, turn := 0.0) -> void:
		_lines.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, tip) * Basis.from_scale(Vector3(maxf(r, 0.001), 1.0, maxf(r, 0.001)) * sc), Vector3(0, y * sc, 0)))

	func _put(i: int, at: Vector3, size: float, turn: Vector3) -> void:
		MomentKit.put(_things, paint, i, at * sc, size * sc, turn)

	func draw(p: float, fade: float, delta: float) -> void:
		visible = fade > 0.0
		level = fade * (0.25 + 0.75 * p)
		if not visible:
			if not _running and get_child_count() > 0:
				_clear()
			return
		if _feet == null:
			return
		# It faces the camera whichever way the Voyager does.
		global_basis = Basis.IDENTITY
		_t += delta
		_turn += delta * (1.0 + 3.2 * p)
		_flow += delta * (0.35 + 0.75 * p)
		var k := level
		_feet.set_power(k)
		if _lines != null:
			_lines.mat.set_shader_parameter("strength", minf(k * 1.3, 1.0))
		match form:
			"beam":
				# Quivers in the last stretch.
				(_main as RayFx.Rays).power = k * (0.85 + 0.12 * sin(_t * 23.0) * smoothstep(0.75, 1.0, p))
				_main.scale = Vector3(1.0 - 0.35 * p, 1.0, 1.0 - 0.35 * p)
				for i in 4:
					var u := fposmod(_flow + i / 4.0, 1.0)
					_hoop(i, 4.4 * (1.0 - u) + 0.1, (0.62 + 0.45 * u) * smoothstep(0.0, 0.12, u) * (1.0 - smoothstep(0.92, 1.0, u)))
				for i in 5:
					var a := TAU * i / 5.0 + _turn
					var y := 0.5 + 1.3 * p + 0.12 * sin(_t * 2.0 + i)
					_put(i, Vector3(sin(a) * 0.95, y, cos(a) * 0.95), 0.34 * k, Vector3(_t, a, 0))
			"helix":
				_main.rotation.y = -_turn * 1.5
				for i in 10:
					# Rides its cord, so it climbs as the cord turns.
					var u := fposmod(_flow * 0.55 + (i >> 1) / 5.0, 1.0)
					var a := TAU * 1.6 * u + (PI if i % 2 else 0.0) + _turn * 1.5
					var r := 0.82 * lerpf(1.0, 0.7, u)
					_put(i, Vector3(cos(a) * r, 0.1 + 2.3 * u, sin(a) * r), 0.30 * fade * smoothstep(0.0, 0.1, u) * (1.0 - smoothstep(0.88, 1.0, u)), Vector3(_t * 1.3, a, 0.4))
			"orbit":
				var r := 1.35 - 0.5 * p
				_main.rotation.y = _turn * 1.5
				_main.position.y = (1.0 + 0.12 * sin(_t * 2.0)) * sc
				_main.scale = Vector3(r, 1.0, r) * sc
				for i in 5:
					var a := TAU * i / 5.0 + _turn * 1.5
					_put(i, Vector3(sin(a) * r, 1.0 + 0.12 * sin(_t * 2.0), cos(a) * r), (0.42 + 0.10 * p) * minf(fade * 1.5, 1.0), Vector3(_t * 0.9 + i, a, 0.3))
			"rain":
				(_main as RayFx.Rays).power = k
				for i in 12:
					var fall := fposmod(_flow * 0.9 + RiseFx.odd(i * 3 + 1), 1.0)
					var lap := floorf(_flow * 0.9 + RiseFx.odd(i * 3 + 1))
					var a := TAU * RiseFx.odd(i * 7 + int(lap) * 5)
					var out := (0.55 + 0.55 * RiseFx.odd(i * 11 + int(lap))) * sc
					var y := 4.6 * (1.0 - minf(fall / 0.7, 1.0) ** 1.6) * sc + 0.08
					# Hits the pad, hops and is gone.
					var hop := clampf((fall - 0.7) / 0.3, 0.0, 1.0)
					var on := 1.0 if i < 5 + int(8.0 * p) else 0.0
					var at := Vector3(sin(a) * out, y + 0.9 * hop * (1.0 - hop) * sc, cos(a) * out)
					MomentKit.put(_things, paint, i, at, 0.36 * sc * on * fade * (1.0 - hop), Vector3(_t * 3.0 + i, a, 1.0))
					var streak := 0.001 if hop > 0.0 else on * smoothstep(0.0, 0.2, fall)
					(_main as RayFx.Rays).multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(0.28 * sc * maxf(streak, 0.001), 1.7 * sc * maxf(streak, 0.001), 0.28)), at))
			"stack":
				for i in 4:
					# Each clanks on at its moment, by the clock or by the charge.
					var due: float = maxf(_t - LOCKS[i], (p - LOCKS[i] / FULL) * FULL) + 0.22
					var on := clampf(due / 0.22, 0.0, 1.0)
					var y := 0.35 + 0.55 * i
					var r := 1.02 - 0.07 * i
					var bump := exp(-maxf(due - 0.22, 0.0) * 7.0) if due >= 0.22 else 0.0
					_hoop(i, y + 2.2 * (1.0 - on * on), (r + 0.16 * bump) * smoothstep(0.0, 0.3, on), 0.0, _turn * (0.4 if i % 2 else -0.4))
					for j in 4:
						var a := TAU * (j + 0.5 * (i % 2)) / 4.0 + _turn * (0.4 if i % 2 else -0.4)
						_put(i * 4 + j, Vector3(sin(a) * r, y + 2.2 * (1.0 - on * on), cos(a) * r), (0.30 + 0.12 * bump) * on * fade, Vector3(0, a, 0))
			"vortex":
				var wide := (1.5 - 0.45 * p) * sc
				_main.scale = Vector3(wide, 1.7 * sc, wide)
				(_main as VeilFx.Veil).mat.set_shader_parameter("thick", k * 0.85)
				for i in 12:
					var u := fposmod(_flow * 0.6 + i / 12.0, 1.0)
					var a := i * 2.4 + _turn * 1.4 + 5.0 * u * u
					var r := lerpf(1.9 - 0.4 * p, 0.35, u ** 1.4)
					_put(i, Vector3(sin(a) * r, 0.15 + 1.5 * u * u, cos(a) * r), 0.34 * fade * smoothstep(0.0, 0.15, u) * (1.0 - smoothstep(0.85, 1.0, u)), Vector3(_t * 2.0 + i, a, i))
			"pulse":
				_beat -= delta
				_hop += delta
				if _running and _beat <= 0.0:
					_beat += 0.9 - 0.6 * minf(_t / 8.6, 1.0)
					_hop = 0.0
					_send_pulse(p)
				var up := maxf(sin(minf(_hop / 0.42, 1.0) * PI), 0.0) * (0.30 + 0.35 * p)
				for i in 8:
					var a := TAU * i / 8.0 + _turn * 0.25
					_put(i, Vector3(sin(a) * 1.12, 0.22 + up, cos(a) * 1.12), (0.26 + 0.12 * p) * minf(fade * 1.5, 1.0), Vector3(up * 3.0, a, 0))
			"cage":
				_beat -= delta
				if _running and _beat <= 0.0:
					# One click of the ratchet.
					_beat += 0.5 - 0.26 * minf(_t / 8.6, 1.0)
					_step = p
				_hop = lerpf(_hop, _step, 1.0 - exp(-delta * 22.0))
				var tall := 0.45 + 1.85 * _hop
				_main.scale = Vector3(1.0, tall * sc * fade, 1.0)
				_hoop(0, 0.12, 1.02)
				_hoop(1, tall, 0.62)
				for i in 6:
					var a := TAU * i / 6.0 - _turn * 0.5
					_put(i, Vector3(sin(a) * 0.62, tall, cos(a) * 0.62), 0.26 * k, Vector3(_t, a, 0))
			"halo":
				var y := (2.5 + 0.06 * sin(_t * 2.0)) * sc
				_main.position.y = y
				_main.scale = Vector3.ONE * (0.55 + 0.45 * p)
				(_main as OrbFx.Orbs).power = minf(k * 1.1, 1.0)
				(_more as RayFx.Rays).power = k * k * 0.5
				_more.rotation.y = 0.16 * sin(_t * 0.9)
				_hoop(0, y / sc, 0.95, 0.10 * sin(_t * 1.3), _turn)
				_hoop(1, y / sc, 0.66, 0.42, -_turn * 1.3)
				for i in 7:
					var a := TAU * i / 7.0 + _turn * 0.6
					_put(i, Vector3(sin(a) * 0.95, y / sc, cos(a) * 0.95), 0.32 * minf(k * 1.6, 1.0), Vector3(0, a, 0))
			"shell":
				# It is as far shut as the recall is charged.
				var dome := _main as PaneFx.Panes
				dome.age = 0.3 + 7.1 * p
				dome.mat.set_shader_parameter("age", dome.age)
				dome.rotation.y = _turn * 0.25
				dome.strength = fade * (0.75 + 0.25 * p)
				_hoop(0, 0.1, 1.3)
			"fountain":
				_beat -= delta
				if _running and _beat <= 0.0:
					_beat += 0.62 - 0.2 * p
					_spout(p)
				_hoop(0, 0.12, 0.9)
			"arcs":
				(_main as ArcFx.Bolts).mat.set_shader_parameter("power", k * 1.1)
				(_more as ArcFx.Bolts).mat.set_shader_parameter("power", fade * smoothstep(0.35, 0.95, p))
				_main.rotation.y = _turn * 0.3
				_more.rotation.y = -_turn * 0.4
				for i in 5:
					var a := TAU * i / 5.0 + _turn * 0.3
					_put(i, Vector3(sin(a) * 1.3, 0.35 + 0.08 * sin(_t * 5.0 + i * 2.0), cos(a) * 1.3), 0.30 * minf(fade * 1.5, 1.0), Vector3(_t, a, 0))

	## One wave: a dome of three hoops running out over the pad.
	func _send_pulse(p: float) -> void:
		var n := Node3D.new()
		n.name = "Wave"
		add_child(n)
		MomentKit.hoops(n, paint.glow, [[0.12, 1.75 * sc, 0.34, 0.0], [0.42 * sc, 1.45 * sc, 0.26, 0.02], [0.75 * sc, 1.05 * sc, 0.2, 0.04]], 0.62,
			{"swell": Vector2(0.22, 1.0), "strength": 0.55 + 0.45 * p})
		_end(n, 0.75)

	## One gush of the fountain: its matter and its things thrown up around it.
	func _spout(p: float) -> void:
		var n := Node3D.new()
		n.name = "Gush"
		add_child(n)
		MomentKit.burst(n, paint, 0.92 * sc, (0.9 + 1.3 * p) * sc, 0.85, 6)
		MomentKit.fling(n, paint, 4, Vector3(0, 0.3, 0), {"out": 1.6 * sc, "up": (4.0 + 2.5 * p) * sc, "ring": 0.6 * sc, "size": 0.3 * sc, "life": 0.95})
		_end(n, 1.15)

	func _end(n: Node3D, secs: float) -> void:
		var tw := n.create_tween()
		tw.tween_interval(secs)
		tw.tween_callback(n.queue_free)


# ---------------------------------------------------------- recall leaving

## The Voyager's own departure where it stood when its recall finished,
## under `root` (a world effect root at its feet). RecallFx.depart() adds
## the team ring and sound.
static func depart(root: Node3D, out: String, rec: Dictionary, sc: float) -> void:
	var kit := FxKit.for_rec(rec)
	if kit != null and kit.leaves(root, rec, sc):
		return
	var p := MomentKit.paint(rec)
	var chest := Vector3(0, 1.0 * sc, 0)
	match out:
		"pillar":
			# A column of light goes straight up and takes everything with it.
			RayFx.light(root, p.glow, [RayFx.column(Vector3.ZERO, 2.5 * sc, 12.0)], 0.75, {"flow": -9.0, "floor": 1.5 * sc})
			MomentKit.burst(root, p, 1.0 * sc, 1.5 * sc, 0.8)
			MomentKit.fling(root, p, 9, Vector3(0, 0.4, 0), {"out": 0.7, "up": 11.0, "ring": 0.6 * sc, "size": 0.32 * sc, "life": 0.8, "gravity": 4.0})
			MomentKit.puff(root, p, 1.0 * sc, 0.9, 2.4, 0.9)
		"implode":
			# Drawn into the chest, then a pop at 0.33 s.
			HoleFx.open(root, chest, 0.34 * sc, p.glow, 0.40, {"open": 0.12, "shut": 0.09})
			MomentKit.circle(root, p, 10, 1.9 * sc, 1.0 * sc, 0.34 * sc, 0.38, {"enter": 0.05, "leave": 0.33, "to_r": 0.05, "to_y": 0.0, "whirl": 3.4, "from_y": 0.0, "spin": 3.0}, 0.0, 0.7 * sc)
			MomentKit.hoops(root, p.glow, [[0.15, 1.9 * sc, 0.3, 0.0], [1.0 * sc, 1.7 * sc, 0.24, 0.04]], 0.36, {"swell": Vector2(1.0, 0.05)})
			MomentKit.later(root, 0.33, func() -> void:
				MomentKit.flash(root, p, chest, 0.62 * sc)
				MomentKit.sparks(root, p, chest, 16, 5.0 * sc, 3.0, 0.5)
				MomentKit.puff(root, p, 0.5 * sc, 0.7, 3.4, 0.8))
		"shatter":
			# The outline breaks into pieces and flies apart.
			PaneFx.up(root, PaneFx.shard(), p.glow, PaneFx.splinters(16, chest, 0.75 * sc) + PaneFx.splinters(8, Vector3(0, 1.7 * sc, 0), 0.5 * sc), 0.95, {"fly": 5.5 * sc, "glass": 0.45})
			MomentKit.fling(root, p, 9, chest, {"out": 3.8 * sc, "up": 4.0, "size": 0.32 * sc, "life": 0.95, "ring": 0.3})
			MomentKit.flash(root, p, chest, 0.6 * sc, 0.22)
			MomentKit.burst(root, p, 0.8 * sc, 0.7 * sc, 0.6, 7)
		"sink":
			# Down through a hatch in the deck, which shuts.
			RiseFx.up(root, RiseFx.plate(), p.low.darkened(0.1), p.high, RiseFx.ring(7, 1.15 * sc, Vector3(1.05, 0.44, 0.8) * sc, 0.75, 0.0, 0.0), 0.62, 0.8, 0.88)
			MomentKit.hoops(root, p.glow, [[1.9 * sc, 0.75 * sc, 0.26, 0.0], [1.9 * sc, 0.85 * sc, 0.26, 0.09], [1.9 * sc, 0.95 * sc, 0.26, 0.18]], 0.42, {"climb": -4.4 * sc})
			MomentKit.circle(root, p, 8, 0.7 * sc, 1.5 * sc, 0.32 * sc, 0.45, {"enter": 0.04, "leave": 0.4, "to_r": 0.5, "to_y": -1.6 * sc, "whirl": 2.6, "from_y": 0.0}, 0.0, 0.5 * sc)
			MomentKit.later(root, 0.36, func() -> void:
				MomentKit.puff(root, p, 0.9 * sc, 0.8, 2.6, 0.8)
				MomentKit.sparks(root, p, Vector3(0, 0.15, 0), 14, 3.2, 3.6, 0.5, 0.0, 0.8 * sc)
				MomentKit.pool(root, p, 1.3 * sc, 0.5))
		"launch":
			# A rocket leaving, gone in half a second.
			var head := Node3D.new()
			root.add_child(head)
			head.position = chest
			OrbFx.hang(head, OrbFx.SUN, p.glow, [[Vector3.ZERO, 0.30 * sc]], 0.6, {"dawn": 0.03, "dusk": 0.2})
			FlameFx.light(head, p.glow, [[Vector3.ZERO, 0.75 * sc, 2.6 * sc, 0.0, Vector3.DOWN], [Vector3(0.1, 0, 0), 0.5 * sc, 1.7 * sc, 0.03, Vector3.DOWN], [Vector3(-0.1, 0, 0), 0.5 * sc, 1.9 * sc, 0.05, Vector3.DOWN]], 0.8)
			head.create_tween().tween_property(head, "position:y", 13.0, 0.52).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
			RayFx.light(root, p.glow, [RayFx.column(Vector3(0, 0.2, 0), 0.8 * sc, 11.0, 0.12)], 0.62, {"flow": 9.0, "tip": 0.5})
			MomentKit.puff(root, p, 0.6 * sc, 1.2, 4.2, 1.15, 0.0, 0.75)
			MomentKit.puff(root, p, 0.3 * sc, 0.8, 1.6, 1.0, 0.1, 0.6)
			MomentKit.fling(root, p, 7, Vector3(0, 0.2, 0), {"out": 4.0 * sc, "up": 3.0, "size": 0.28 * sc, "life": 0.8})
		"bloom":
			# Opens out flat across the deck like a flower.
			GrowFx.up(root, GrowFx.petal(), p.glow[0], p.glow[1], GrowFx.ring(8, 0.25 * sc, Vector3(0.95, 1.7, 0.95) * sc, 1.25, 0.0, 0.1)
				+ GrowFx.ring(6, 0.18 * sc, Vector3(0.75, 1.35, 0.75) * sc, 0.8, 0.05, 0.1, 0.4), 1.05, {"soft": true, "glow": 0.8, "sprout": 0.12, "open_at": 0.06, "open_time": 0.4})
			MomentKit.circle(root, p, 9, 1.7 * sc, 0.45 * sc, 0.32 * sc, 0.95, {"enter": 0.45, "leave": 0.35, "from_r": 0.15, "from_y": 0.4, "to_y": 0.4}, 0.05, 0.2)
			MomentKit.hoops(root, p.glow, [[0.15, 2.1 * sc, 0.3, 0.05]], 0.7, {"swell": Vector2(0.15, 1.0)})
			MomentKit.pool(root, p, 1.8 * sc, 0.9, 0.5)
		"fold":
			# Walls around it clap flat (0.3 s) and seal.
			GrowFx.up(root, RiseFx.plate(), p.low, p.high, GrowFx.ring(6, 0.95 * sc, Vector3(1.0, 1.75, 1.0) * sc, -1.5, 0.0, 0.0), 0.75, {"glow": 0.8, "sprout": 0.06, "open_at": 0.06, "open_time": 0.24, "sway": 0.0})
			MomentKit.hoops(root, p.glow, [[1.75 * sc, 0.95 * sc, 0.26, 0.04]], 0.3, {"climb": -5.0 * sc, "swell": Vector2(1.0, 0.7)})
			MomentKit.later(root, 0.3, func() -> void:
				MomentKit.hoops(root, p.glow, [[0.14, 1.5 * sc, 0.34, 0.0], [0.14, 0.9 * sc, 0.24, 0.04]], 0.7, {"swell": Vector2(0.55, 1.0), "beads": 6.0})
				MomentKit.puff(root, p, 0.95 * sc, 0.8, 3.0, 0.8)
				MomentKit.fling(root, p, 7, Vector3(0, 0.25, 0), {"out": 2.8 * sc, "up": 3.6, "size": 0.28 * sc, "ring": 0.8 * sc, "life": 0.8})
				MomentKit.pool(root, p, 1.4 * sc, 0.7, 0.55))
		_:
			# "blink": gone between two frames; what it wore hangs there a moment.
			RayFx.light(root, p.glow, [RayFx.column(Vector3(0, -0.2, 0), 0.9 * sc, 5.0)], 0.3, {"flow": 12.0, "tip": 0.6, "taper": 0.9})
			MomentKit.flash(root, p, chest, 0.55 * sc, 0.2)
			MomentKit.circle(root, p, 10, 0.75 * sc, 1.1 * sc, 0.32 * sc, 0.9, {"enter": 0.03, "leave": 0.5, "to_y": 0.7, "to_r": 1.5, "from_y": 0.0, "spin": 1.2}, 0.0, 0.8 * sc)
			MomentKit.hoops(root, p.glow, [[0.2, 1.5 * sc, 0.22, 0.02], [1.0 * sc, 1.7 * sc, 0.22, 0.0], [1.8 * sc, 1.3 * sc, 0.2, 0.02]], 0.42, {"swell": Vector2(0.3, 1.0)})


# -------------------------------------------------------------------- death

## Champion `c` died where the viewer could see it: its own death effect.
## Beat one plays as it falls, beat two as its body vanishes (BODY_GONE).
static func death(c) -> void:
	if c == null or not is_instance_valid(c) or not c.is_inside_tree() or not AbilityFx.enabled():
		return
	var st := of(c)
	var id := FxCatalog.champion_id(c)
	var rec := FxCatalog.recipe("passive:" + id, "", c)
	var sc := AbilityFx._scale(c)
	var root := AbilityFx.spawn_root(c.global_position, BODY_GONE + 1.6)
	if root == null:
		return
	root.name = "VoyagerDeath"
	root.set_meta("death", st.death)
	var tc := Game.team_color(c.team)
	# Shared: hoops of the team's light closing down the body, so whose Voyager
	# fell reads at once, whatever the form.
	MomentKit.hoops(root, StrandFx.tint(tc), [[0.12, 1.25 * sc, 0.3, 0.0], [0.95 * sc, 1.1 * sc, 0.24, 0.05], [1.75 * sc, 0.95 * sc, 0.2, 0.1]], 0.6,
		{"swell": Vector2(1.0, 0.2), "climb": -0.8 * sc})
	if c.model != null and c.model.hips != null:
		BodyWatch.make(root, c, st.death == "crater")
	death_beats(root, st.death, rec, sc, ArtDirection.paint(id, tc))


## The two beats of death `form` under `root` (at the Voyager's feet).
## `hull` is the Voyager's paint, for pieces of its own body.
static func death_beats(root: Node3D, form: String, rec: Dictionary, sc: float, hull: Color) -> void:
	var kit := FxKit.for_rec(rec)
	if kit != null and kit.dies(root, rec, sc):
		return
	var p := MomentKit.paint(rec)
	var chest := Vector3(0, 1.0 * sc, 0)
	# Where the body lies by the time it vanishes.
	var lying := Vector3(0, 0.45 * sc, 0)
	match form:
		"shatter":
			# Cracks run through the hull; then it bursts and the pieces rain down.
			PaneFx.up(root, PaneFx.shard(), p.glow, PaneFx.splinters(8, chest, 0.4 * sc), 0.7, {"fly": 2.6, "glass": 0.5})
			MomentKit.sparks(root, p, chest, 12, 3.0, 2.5, 0.5)
			MomentKit.later(root, BODY_GONE, func() -> void:
				PaneFx.up(root, PaneFx.shard(), p.glow, PaneFx.splinters(18, lying, 0.75 * sc, 0.0, 0.8), 1.05, {"fly": 5.0 * sc, "glass": 0.45})
				MomentKit.fling(root, p, 10, lying, {"out": 3.6 * sc, "up": 5.4, "size": 0.34 * sc, "life": 1.1})
				MomentKit.wreck(root, hull, 8, lying, {"size": 0.4 * sc})
				MomentKit.flash(root, p, lying, 0.55 * sc, 0.22)
				MomentKit.puff(root, p, 0.6 * sc, 0.8, 2.4, 0.9))
		"implode":
			# The hull buckles inward, is pulled into one point and crushed at 0.4 s.
			OrbitFx.hang(root, OrbitFx.scrap(), hull.darkened(0.15), p.high, OrbitFx.ring(8, 1.5 * sc, 0.8 * sc, Vector3.ONE * 0.34 * sc, 0.0, 0.5, 0.5), BODY_GONE + 0.4,
				{"enter": 0.7, "from_r": 0.35, "leave": 0.42, "to_r": 0.02, "to_y": -0.35 * sc, "whirl": 4.0, "spin": 1.6, "tumble": 2.0, "glow": 0.5})
			MomentKit.hoops(root, p.glow, [[0.15, 1.7 * sc, 0.3, 0.1], [0.8 * sc, 1.5 * sc, 0.24, 0.3]], 0.9, {"swell": Vector2(1.0, 0.25)})
			MomentKit.later(root, BODY_GONE, func() -> void:
				HoleFx.open(root, lying, 0.46 * sc, p.glow, 0.44, {"open": 0.14, "shut": 0.1})
				MomentKit.circle(root, p, 10, 1.9 * sc, 0.6 * sc, 0.34 * sc, 0.42, {"enter": 0.04, "leave": 0.38, "to_r": 0.02, "whirl": 3.6, "to_y": 0.0, "from_y": 0.0}, 0.0, 0.5 * sc)
				MomentKit.later(root, 0.4, func() -> void:
					MomentKit.flash(root, p, lying, 0.6 * sc)
					MomentKit.hoops(root, p.glow, [[0.15, 2.0 * sc, 0.34, 0.0]], 0.5, {"swell": Vector2(0.1, 1.0)})
					MomentKit.sparks(root, p, lying, 18, 5.0 * sc, 3.6, 0.6)
					MomentKit.puff(root, p, 0.5 * sc, 0.8, 3.6, 0.9)))
		"burnout":
			# Flame gutters out of the joints; the last fuel catches, then smoke.
			FlameFx.light(root, p.glow, _licks(9, 0.42 * sc, 1.45 * sc, 0.75), 0.75)
			MomentKit.later(root, BODY_GONE, func() -> void:
				FlameFx.light(root, p.glow, FlameFx.ring(9, 0.62 * sc, 0.75 * sc, 1.45 * sc) + FlameFx.ring(4, 0.2 * sc, 0.8 * sc, 2.3 * sc, 0.04), 0.85)
				PuffFx.burst(root, Color(0.07, 0.06, 0.07), Color(0.30, 0.27, 0.27), _column(8, 0.35 * sc, 0.8 * sc, 2.4, 0.15), 1.25, 0.6, {"rise": 0.9, "drag": 1.6})
				MomentKit.wreck(root, hull.darkened(0.45), 6, lying, {"heat": 0.9, "size": 0.32 * sc, "up": 3.4})
				MomentKit.fling(root, p, 6, lying, {"out": 2.4 * sc, "up": 4.4, "size": 0.28 * sc}))
		"short":
			# Its wiring sputters the whole way down; then the main bus blows.
			ArcFx.strike(root, p.glow, _crossed(8, 0.62 * sc, 1.6 * sc), BODY_GONE, 0.4)
			for i in 3:
				MomentKit.sparks(root, p, Vector3(0, (1.4 - 0.4 * i) * sc, 0), 8, 2.6, 2.6, 0.5, 0.05 + 0.42 * i)
			MomentKit.later(root, BODY_GONE, func() -> void:
				ArcFx.strike(root, p.glow, ArcFx.crawl(6, 1.8 * sc, 0.6, 0.6) + ArcFx.cage(4, 0.7 * sc, 1.8 * sc, 0.6, 0.6), 0.5, 0.15)
				MomentKit.flash(root, p, lying, 0.6 * sc, 0.2)
				MomentKit.sparks(root, p, lying, 26, 5.5 * sc, 5.5, 0.8)
				MomentKit.wreck(root, hull, 6, lying, {"heat": 0.8, "size": 0.34 * sc})
				MomentKit.fling(root, p, 7, lying, {"out": 3.2 * sc, "up": 4.6, "size": 0.3 * sc})
				PuffFx.burst(root, Color(0.10, 0.10, 0.12), Color(0.44, 0.44, 0.48), _column(6, 0.35 * sc, 0.75 * sc, 1.6, 0.05), 1.1, 0.55, {"rise": 0.7}))
		"ascend":
			# Light gathers on the body, lifts off it and climbs away.
			RayFx.light(root, p.glow, [RayFx.column(Vector3.ZERO, 1.5 * sc, 7.0, 0.35)], BODY_GONE + 0.5, {"flow": -2.0, "tip": 0.7, "boil": 0.5, "power": 0.5})
			MomentKit.hoops(root, p.glow, [[0.15, 0.9 * sc, 0.22, 0.1], [0.15, 0.85 * sc, 0.22, 0.5], [0.15, 0.8 * sc, 0.22, 0.9]], 0.95, {"climb": 1.9 * sc, "swell": Vector2(1.0, 0.7)})
			MomentKit.later(root, BODY_GONE, func() -> void:
				var soul := Node3D.new()
				root.add_child(soul)
				soul.position = lying
				OrbFx.hang(soul, OrbFx.SUN, p.glow, [[Vector3.ZERO, 0.30 * sc]], 1.3, {"dawn": 0.1, "dusk": 0.45, "reach": 3.0})
				MomentKit.circle(soul, p, 4, 0.55 * sc, -0.05, 0.34 * sc, 1.3, {"enter": 0.2, "leave": 0.4, "spin": 5.0, "from_y": 0.0, "to_y": 0.3})
				StrandFx.up(soul, StrandFx.helix(1.2, 0.2), p.glow, [[Transform3D(Basis.from_scale(Vector3(0.42, -1.5, 0.42) * sc), Vector3.ZERO), 0.1, 0.2],
					[Transform3D(Basis(Vector3.UP, PI) * Basis.from_scale(Vector3(0.42, -1.5, 0.42) * sc), Vector3.ZERO), 0.1, 0.2]], 1.2, {"spin": 6.0})
				soul.create_tween().tween_property(soul, "position:y", 5.2 * sc, 1.25).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE)
				MomentKit.hoops(root, p.glow, [[0.15, 1.5 * sc, 0.26, 0.0]], 0.6, {"swell": Vector2(0.2, 1.0)})
				MomentKit.pool(root, p, 1.3 * sc, 0.8, 0.5))
		"freeze":
			# Frost closes over the body; then the frozen body breaks.
			var frost := RiseFx.ring(8, 0.75 * sc, Vector3(0.24, 0.8, 0.24) * sc, -0.35, 0.1, 0.6) + RiseFx.ring(7, 0.42 * sc, Vector3(0.24, 1.05, 0.24) * sc, -0.2, 0.5, 0.6, 0.4)
			for i in frost.size():
				frost[i][1] += 0.45 * RiseFx.odd(i * 3 + 1)
			var ice := RiseFx.up(root, RiseFx.crystal(), p.low, p.glow[2], frost, 4.0, 0.7)
			PuffFx.burst(root, p.dust, p.haze, PuffFx.disc(8, 0.8 * sc, 0.7, 0.8, 0.1), 1.3, 0.4, {"rise": 0.05})
			MomentKit.later(root, BODY_GONE, func() -> void:
				ice.queue_free()
				TossFx.fling(root, RiseFx.crystal(), p.low, p.glow[2], 14, lying, {"out": 3.8 * sc, "up": 5.0, "size": 0.44 * sc, "heat": 0.5, "life": 1.1, "ring": 0.4 * sc})
				PaneFx.up(root, PaneFx.shard(), p.glow, PaneFx.splinters(12, lying, 0.5 * sc, 0.0, 0.7), 0.95, {"fly": 4.6, "glass": 0.5})
				MomentKit.wreck(root, hull.lerp(p.haze, 0.5), 5, lying, {"size": 0.34 * sc})
				MomentKit.puff(root, p, 0.6 * sc, 1.0, 3.0, 1.1, 0.0, 0.7)
				MomentKit.hoops(root, p.glow, [[0.15, 1.8 * sc, 0.28, 0.0]], 0.5, {"swell": Vector2(0.2, 1.0)}))
		"scatter":
			# The first pieces come loose; then all it carried flies off both ways.
			MomentKit.fling(root, p, 5, chest, {"out": 2.0, "up": 3.4, "size": 0.32 * sc, "life": 0.95})
			MomentKit.puff(root, p, 0.4 * sc, 0.6, 1.4, 0.7)
			MomentKit.later(root, BODY_GONE, func() -> void:
				for side: float in [-1.0, 1.0]:
					MomentKit.fling(root, p, 9, lying, {"aim": Vector3(side, 0, -0.15), "out": 4.8 * sc, "up": 5.2, "size": 0.38 * sc, "life": 1.15})
				MomentKit.wreck(root, hull, 7, lying, {"size": 0.34 * sc})
				MomentKit.burst(root, p, 0.7 * sc, 0.9 * sc, 0.75, 7)
				MomentKit.sparks(root, p, lying, 14, 4.0, 4.4, 0.7))
		"spiral":
			# Air starts to turn around the body; a whirlwind takes it, and a bell
			# rings at the top (0.75 s).
			MomentKit.circle(root, p, 6, 1.05 * sc, 0.5 * sc, 0.32 * sc, BODY_GONE + 0.1, {"enter": 0.5, "leave": 0.2, "spin": 3.2, "from_r": 1.5}, 0.05, 0.3)
			MomentKit.winds(root, p, 0.95 * sc, 1.2 * sc, 1.2, 0.1, {"spin": 4.0, "climb": 0.1})
			MomentKit.later(root, BODY_GONE, func() -> void:
				VeilFx.raise(root, [p.dust, p.haze, p.glow[2]], 0.5 * sc, 2.5 * sc, 1.45, {"spin": 9.0, "climb": 2.4, "flare": 0.9, "cover": 0.5, "thick": 0.8})
				MomentKit.circle(root, p, 10, 0.95 * sc, 0.4 * sc, 0.36 * sc, 0.95, {"enter": 0.06, "leave": 0.85, "spin": 7.0, "whirl": 3.0, "to_y": 2.5 * sc, "to_r": 1.2, "from_y": 0.0}, 0.0, 0.3)
				MomentKit.puff(root, p, 0.6 * sc, 0.8, 1.8, 0.9)
				MomentKit.later(root, 0.75, func() -> void:
					var top := 2.1 * sc
					MomentKit.hoops(root, p.glow, [[top, 1.5 * sc, 0.28, 0.0], [top, 0.8 * sc, 0.2, 0.05]], 0.6, {"swell": Vector2(0.15, 1.0)})
					MomentKit.flash(root, p, Vector3(0, top, 0), 0.2 * sc)))
		"crater":
			# It goes down like a dropped engine; the deck gives way and settles.
			RiseFx.up(root, RiseFx.slab(), p.low.darkened(0.25), p.low.lightened(0.15), RiseFx.ring(10, 0.95 * sc, Vector3(0.75, 0.62, 0.8) * sc, 0.75, 0.0, 0.6), BODY_GONE + 0.75, 0.1)
			MomentKit.puff(root, p, 0.8 * sc, 1.1, 3.6, 1.1, 0.0, 0.75)
			TossFx.fling(root, OrbitFx.rock(1), p.low.darkened(0.15), p.high, 9, Vector3(0, 0.2, 0), {"out": 3.6 * sc, "up": 5.0, "size": 0.26 * sc, "heat": 0.1, "ring": 0.5 * sc})
			MomentKit.later(root, BODY_GONE, func() -> void:
				PuffFx.burst(root, p.dust, p.haze, PuffFx.ring(10, 0.9 * sc, 1.1, 1.5, 0.9) + PuffFx.disc(5, 0.5 * sc, 1.0, 0.4), 1.3, 0.75)
				MomentKit.fling(root, p, 9, lying, {"out": 2.8 * sc, "up": 4.2, "size": 0.34 * sc})
				MomentKit.wreck(root, hull, 7, lying, {"size": 0.36 * sc, "up": 3.4})
				MomentKit.burst(root, p, 0.55 * sc, 0.8 * sc, 0.7, 6))
		"detonate":
			# The core runs away, faster and faster; and it goes.
			var core := Node3D.new()
			root.add_child(core)
			core.position = chest
			core.create_tween().tween_property(core, "position:y", 0.55 * sc, BODY_GONE).set_ease(Tween.EASE_IN)
			OrbFx.hang(core, OrbFx.SUN, p.glow, [[Vector3.ZERO, 0.34 * sc]], BODY_GONE + 0.05, {"swell": Vector2(0.3, 1.0), "dusk": 0.03, "boil": 2.5})
			var ticks := []
			var at := 0.0
			for i in 7:
				ticks.append([0.0, (0.85 - 0.06 * i) * sc, 0.2, at])
				at += 0.30 - 0.036 * i
			MomentKit.hoops(core, p.glow, ticks, 0.24, {"swell": Vector2(1.3, 0.35)})
			MomentKit.later(root, BODY_GONE, func() -> void:
				MomentKit.flash(root, p, lying, 0.95 * sc, 0.3)
				FlameFx.light(root, p.glow, FlameFx.ring(10, 0.85 * sc, 0.95 * sc, 1.7 * sc) + FlameFx.ring(5, 0.3 * sc, 1.1 * sc, 2.5 * sc, 0.02), 0.7)
				MomentKit.hoops(root, p.glow, [[0.18, 2.3 * sc, 0.42, 0.0]], 0.5, {"swell": Vector2(0.15, 1.0)})
				MomentKit.wreck(root, hull, 12, lying, {"out": 5.0 * sc, "up": 6.0, "heat": 0.8, "size": 0.42 * sc, "life": 1.15})
				MomentKit.fling(root, p, 8, lying, {"out": 4.6 * sc, "up": 6.0, "size": 0.32 * sc, "life": 1.1})
				PuffFx.burst(root, Color(0.09, 0.08, 0.09), Color(0.40, 0.36, 0.35), PuffFx.ring(9, 0.6 * sc, 1.2, 2.2, 1.4, 0.08), 1.25, 0.6, {"rise": 0.8}))
		"glitch":
			# The suit's systems stutter and drop out; then it is torn away in slices.
			Jitter.make(root, p, sc, BODY_GONE)
			MomentKit.later(root, BODY_GONE, func() -> void:
				var slices := []
				for i in 9:
					var side := 1.0 if i % 2 == 0 else -1.0
					slices.append([Transform3D(PaneFx.facing(Vector3(side, 0.05, 0.25)) * Basis.from_scale(Vector3(0.95, 0.55, 1.0) * sc), Vector3(0.1 * side, (0.15 + 0.13 * i) * sc, 0)), 0.03 * i])
				PaneFx.up(root, PaneFx.hex(), p.glow, slices, 0.7, {"fly": 6.0, "glass": 0.4, "tiles": 5.0})
				ArcFx.strike(root, p.glow2, _crossed(4, 0.7 * sc, 1.3 * sc), 0.35, 0.4)
				MomentKit.fling(root, p, 9, lying, {"out": 3.2 * sc, "up": 4.0, "size": 0.32 * sc, "life": 0.85, "spin": 16.0})
				MomentKit.wreck(root, hull, 5, lying, {"size": 0.32 * sc}))
		"dissolve":
			# It blows away like sand on a wind all the way down; the last of it goes
			# in one gust.
			PuffFx.burst(root, p.dust, p.haze, _blown(14, 0.9 * sc, 1.9, BODY_GONE - 0.25, sc), 1.0, 0.55, {"drag": 0.7, "rise": 0.35, "glow": 0.2})
			TossFx.fling(root, MomentKit.mesh(p.thing), p.low, p.high, 7, chest, {"aim": WIND, "out": 2.6, "up": 1.6, "gravity": 0.8, "drag": 0.4, "size": 0.3 * sc * MomentKit.size_of(p.thing), "life": 1.4, "heat": p.shine, "ring": 0.35 * sc, "delay": 0.2})
			MomentKit.later(root, BODY_GONE, func() -> void:
				PuffFx.burst(root, p.dust, p.haze, _blown(12, 1.1 * sc, 3.4, 0.15, sc * 0.5), 1.15, 0.7, {"drag": 1.0, "rise": 0.5, "glow": 0.2})
				MomentKit.fling(root, p, 12, lying, {"aim": WIND, "out": 4.6, "up": 2.4, "gravity": 1.6, "drag": 0.6, "size": 0.36 * sc, "life": 1.25, "ring": 0.5 * sc})
				StrandFx.up(root, StrandFx.line(), p.glow, _gusts(sc), 0.8, {"wriggle": 0.14, "wisp": 0.7, "draw_time": 0.25}))
		"eclipse":
			# The light drains out toward the dark; the dark closes.
			MomentKit.circle(root, p, 7, 1.6 * sc, 0.9 * sc, 0.32 * sc, BODY_GONE, {"enter": 0.25, "leave": 1.0, "to_r": 0.05, "to_y": -0.3, "whirl": 2.2, "spin": 1.0, "from_r": 1.2}, 0.05, 0.5)
			MomentKit.hoops(root, p.glow, [[0.15, 1.9 * sc, 0.3, 0.1], [0.15, 1.9 * sc, 0.26, 0.5]], 0.85, {"swell": Vector2(1.0, 0.1)})
			MomentKit.later(root, BODY_GONE - 0.35, func() -> void:
				OrbFx.hang(root, OrbFx.ECLIPSE, p.glow, [[Vector3(0, 0.85 * sc, 0), 0.52 * sc]], 0.95, {"swell": Vector2(0.4, 1.0), "dawn": 0.2, "dusk": 0.3}))
			MomentKit.later(root, BODY_GONE, func() -> void:
				MomentKit.puff(root, p, 0.6 * sc, 1.0, 2.2, 1.1, 0.0, 0.7)
				MomentKit.wreck(root, hull.darkened(0.6), 6, lying, {"size": 0.32 * sc, "heat": 0.0})
				MomentKit.fling(root, p, 8, Vector3(0, 0.8 * sc, 0), {"out": 3.6 * sc, "up": 2.8, "size": 0.32 * sc, "delay": 0.1})
				MomentKit.hoops(root, p.glow, [[0.8 * sc, 1.8 * sc, 0.26, 0.05]], 0.6, {"swell": Vector2(0.3, 1.0)}))
		"beacon":
			# Its distress beacon pips twice; then a flare goes up.
			for i in 2:
				MomentKit.hoops(root, p.glow, [[1.0 * sc, 1.35 * sc, 0.26, 0.2 + 0.5 * i], [1.0 * sc, 0.8 * sc, 0.2, 0.26 + 0.5 * i]], 0.42, {"swell": Vector2(0.15, 1.0)})
			OrbFx.hang(root, OrbFx.SUN, p.glow, [[chest, 0.2 * sc, 0.18], [chest + Vector3(0, -0.2, 0), 0.2 * sc, 0.68]], 0.3, {"dawn": 0.04})
			MomentKit.later(root, BODY_GONE, func() -> void:
				RayFx.light(root, p.glow, [RayFx.column(Vector3.ZERO, 1.2 * sc, 10.0)], 0.95, {"flow": -7.0, "floor": 1.1 * sc, "tip": 0.4})
				var flare := Node3D.new()
				root.add_child(flare)
				flare.position = lying
				OrbFx.hang(flare, OrbFx.SUN, p.glow2, [[Vector3.ZERO, 0.32 * sc]], 1.1, {"dawn": 0.03, "dusk": 0.5, "reach": 3.0})
				flare.create_tween().tween_property(flare, "position:y", 5.6 * sc, 0.9).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
				MomentKit.hoops(root, p.glow, [[0.2, 0.8 * sc, 0.24, 0.0], [0.2, 0.8 * sc, 0.24, 0.14], [0.2, 0.8 * sc, 0.24, 0.28]], 0.75, {"climb": 5.0 * sc})
				MomentKit.fling(root, p, 8, lying, {"out": 2.2 * sc, "up": 6.5, "size": 0.32 * sc})
				MomentKit.wreck(root, hull, 5, lying, {"size": 0.32 * sc})
				MomentKit.puff(root, p, 0.6 * sc, 0.8, 2.4, 0.9))
		_:
			death_beats(root, "shatter", rec, sc, hull)


## Keeps a death on its body, which falls over to one side of where the
## Voyager stood, until it vanishes. A crater stays where it was struck, and
## only what comes after the body's gone moves over to it.
class BodyWatch extends Node:
	var root: Node3D
	var c
	var crater := false
	var left := BODY_GONE - 0.02

	static func make(r: Node3D, who, stays: bool) -> void:
		var w := BodyWatch.new()
		w.root = r
		w.c = who
		w.crater = stays
		r.add_child(w)

	func _process(delta: float) -> void:
		left -= delta
		if not is_instance_valid(c) or c.alive or c.model == null:
			queue_free()
			return
		if not crater or left <= 0.0:
			var stood: Vector3 = c.global_position
			var lies: Vector3 = c.model.hips.global_position
			if c.model.head != null:
				lies = (lies + c.model.head.global_position) * 0.5
			# Never further than a body is long, however the model poses.
			lies = stood + (lies - stood).limit_length(1.6)
			var off := Vector3(lies.x - root.global_position.x, 0, lies.z - root.global_position.z)
			root.global_position += off
			if crater:
				for n in root.get_children():
					if n is Node3D:
						n.position -= off
		if left <= 0.0:
			queue_free()


## Which way the wind takes a body that dissolves: across the screen and a
## little away from the camera.
const WIND := Vector3(0.92, 0.0, -0.38)


## `count` flames licking out of a falling body at different heights: the later
## a lick starts, the lower it is.
static func _licks(count: int, r: float, tall: float, secs: float) -> Array:
	var out := []
	for i in count:
		var u := float(i) / count
		var a := i * 2.4
		out.append([Vector3(cos(a) * r, tall * maxf(0.72 - 1.1 * u, 0.04) * RiseFx.odd(i * 3 + 1), sin(a) * r * 0.7), r * 1.1, tall * (0.45 + 0.3 * RiseFx.odd(i)), secs * u])
	return out


## Smoke puffs going up one after the other.
static func _column(count: int, r: float, size: float, up: float, delay: float) -> Array:
	var out := []
	for i in count:
		var a := i * 2.4
		out.append([Vector3(cos(a) * r, 0.3, sin(a) * r), Vector3(cos(a) * 0.3, up * (0.6 + 0.8 * RiseFx.odd(i * 3)), sin(a) * 0.3), size * (0.8 + 0.5 * RiseFx.odd(i * 5)), delay + 0.06 * i])
	return out


## Short bolts jumping over the skin of a body `tall` high.
static func _crossed(count: int, r: float, tall: float) -> Array:
	var out := []
	for i in count:
		var a := i * 2.4
		var y := tall * (0.12 + 0.75 * i / count)
		out.append([Vector3(cos(a) * r, y, sin(a) * r), Vector3(cos(a + 1.3) * r, y + tall * (0.5 * RiseFx.odd(i * 3) - 0.15), sin(a + 1.3) * r), 0.6, 0.06 * i])
	return out


## Puffs torn off a body by the wind, spread over `secs`, lower as it falls.
static func _blown(count: int, size: float, speed: float, secs: float, tall: float) -> Array:
	var out := []
	for i in count:
		var u := float(i) / count
		var from := Vector3((RiseFx.odd(i * 3) - 0.5) * 0.7, tall * (1.5 - 1.1 * u) * (0.4 + 0.6 * RiseFx.odd(i * 5)) + 0.15, (RiseFx.odd(i * 7) - 0.5) * 0.6)
		out.append([from, WIND * speed * (0.7 + 0.6 * RiseFx.odd(i * 11)) + Vector3(0, 0.3 * speed * RiseFx.odd(i), 0), size * (0.45 + 0.4 * RiseFx.odd(i * 13)), secs * u])
	return out


## Threads of wind running past where the body lay.
static func _gusts(sc: float) -> Array:
	var out := []
	for i in 5:
		var way := (WIND + Vector3(0, 0.12 * RiseFx.odd(i), 0)).normalized() * (2.4 + 1.2 * RiseFx.odd(i * 3)) * sc
		var turn := Basis(Quaternion(Vector3.UP, way.normalized()))
		out.append([Transform3D(turn * Basis.from_scale(Vector3(1, way.length(), 1)), Vector3(-0.8 * sc, (0.2 + 0.28 * i) * sc, (RiseFx.odd(i * 5) - 0.5) * 0.9 * sc)), 0.05 * i, 0.16])
	return out


## A body whose systems are failing: slices of its picture and its things jump
## about where it falls, a new place many times a second.
class Jitter extends Node3D:
	const COUNT := 7
	var paint: MomentKit.Paint
	var sc := 1.0
	var left := 1.0
	var _all := 1.0
	var _next := 0.0
	var _rng := RandomNumberGenerator.new()
	var _panes: PaneFx.Panes
	var _things: RiseFx.Pieces

	static func make(root: Node3D, p: MomentKit.Paint, s: float, secs: float) -> Jitter:
		var j := Jitter.new()
		j.name = "Jitter"
		j.paint = p
		j.sc = s
		j.left = secs
		j._all = secs
		j._rng.randomize()
		root.add_child(j)
		var rows := []
		for i in COUNT:
			rows.append([Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3.ZERO), 0.0])
		j._panes = PaneFx.up(j, PaneFx.panel(), p.glow, rows, 60.0, {"glass": 0.4, "tiles": 6.0, "snap": 0.01})
		j._panes.custom_aabb = AABB(Vector3(-1.5, 0, -1.5), Vector3(3, 3, 3))
		j._things = MomentKit.props(j, p, 3)
		return j

	func _process(delta: float) -> void:
		left -= delta
		if left <= 0.0:
			queue_free()
			return
		_next -= delta
		if _next > 0.0:
			return
		_next = _rng.randf_range(0.04, 0.13)
		# The body sinks as it falls, so its slices drift down with it.
		var top := (1.75 - 1.1 * (1.0 - left / _all)) * sc
		for i in COUNT:
			var on := _rng.randf() < 0.6
			var at := Vector3(_rng.randf_range(-0.35, 0.35) * sc, _rng.randf_range(0.1, top), _rng.randf_range(-0.2, 0.3) * sc)
			var size := Vector3(_rng.randf_range(0.5, 1.15), _rng.randf_range(0.1, 0.3), 1.0) * sc if on else Vector3.ONE * 0.001
			_panes.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.RIGHT, -0.3) * Basis.from_scale(size), at))
		for i in 3:
			MomentKit.put(_things, paint, i, Vector3(_rng.randf_range(-0.6, 0.6) * sc, _rng.randf_range(0.2, top), _rng.randf_range(-0.4, 0.4) * sc),
				0.32 * sc if _rng.randf() < 0.7 else 0.001, Vector3(_rng.randf() * 6.0, _rng.randf() * 6.0, 0))
