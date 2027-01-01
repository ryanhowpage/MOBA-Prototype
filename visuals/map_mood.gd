class_name MapMood
extends Node
## The map grows more tense as a match goes on: the sky thickens into a storm,
## the light shifts and the drifting dust picks up. Two things drive it:
##
## - `late`: how far along the match is, from its clock. It starts halfway to
##   the first heavier wave (ModeRules.minion_look_seconds) and is full well
##   after the second, so nobody sees it change, only that it has.
## - `peril`: how close a team's base is to falling: a gate down, a core tower
##   down, then the core open and losing health. It gathers over that base and
##   eases off again when a gate or tower comes back.
##
## Relay Prime's nebula turns to a plum storm cloud with pale lightning, The
## Delta's molten rivers swell and its smoke glows, and The Spire's cloud sea
## darkens to violet with lightning deep inside it.
##
## Readability rules: the light keeps its direction and nearly all of its
## strength, lightning stays in the sky and never lights the deck, no color is
## a team's, and it says nothing a player can't already see: every team sees
## every building and its health.
##
## Presentation only, skipped without a display (attach). Its switch is
## Display.EFFECTS "map_mood". It works from the match's state alone, so
## someone who joins late or jumps in a replay sees the right sky.

## Tests build it headless when this is true.
static var force := false

## The sky's node, added by each map's ground.
const SKY := &"match_sky"

## How much peril each step is worth.
const GATE_DOWN := 0.3
const TOWER_DOWN := 0.5
const CORE_OPEN := 0.75
## Gates each team starts with. Every base has two core towers.
const GATES := {MatchSetup.MAP_PRIME: 3, MatchSetup.MAP_DELTA: 2, MatchSetup.MAP_SPIRE: 1}
const CORE_TOWERS := 2

## Seconds between looks at the match.
const EVERY := 0.1
## Peril moves this much per second of the match.
const EASE := 0.12
## The clock moving farther than this at once is a jump, not play.
const JUMP := 2.0
## Smaller changes than this aren't worth telling the renderer about.
const STEP := 0.002

## What the lights are multiplied by once `late` and `peril` are full
## [key, fill, ambient], the dust's color, and how much faster it drifts.
const LOOKS := {
	MatchSetup.MAP_PRIME: {
		"late": [Color(0.98, 0.89, 0.86), Color(1.25, 0.95, 1.25), Color(1.02, 0.93, 1.06)],
		"peril": [Color(1.02, 0.91, 0.86), Color(1.25, 0.92, 1.2), Color(1.04, 0.94, 1.03)],
		"dust": Color(1.0, 0.76, 0.62, 1.0), "rush": 1.2,
	},
	MatchSetup.MAP_DELTA: {
		"late": [Color(1.03, 0.92, 0.81), Color(1.12, 0.95, 0.83), Color(1.04, 0.94, 0.87)],
		"peril": [Color(1.04, 0.92, 0.82), Color(1.15, 0.97, 0.85), Color(1.04, 0.96, 0.9)],
		"dust": Color(1.0, 0.56, 0.2, 1.0), "rush": 1.6,
	},
	MatchSetup.MAP_SPIRE: {
		"late": [Color(0.89, 0.91, 1.04), Color(1.15, 0.95, 1.25), Color(0.98, 0.95, 1.08)],
		"peril": [Color(0.98, 0.94, 1.1), Color(1.25, 0.97, 1.25), Color(1.02, 0.95, 1.08)],
		"dust": Color(0.94, 0.9, 1.0, 1.0), "rush": 1.2,
	},
}

## For the sky shaders. mood_base holds each base's place and peril. Slow,
## soft pulses: a spot lights up at most once in five seconds and fades over one.
const GLSL := """
uniform float mood_late = 0.0;
uniform vec3 mood_base[3];
float mood_hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float mood_peril(vec2 p) {
	float most = 0.0;
	for (int i = 0; i < 3; i++) {
		most = max(most, mood_base[i].z * (1.0 - 0.7 * smoothstep(25.0, 100.0, distance(p, mood_base[i].xy))));
	}
	return most;
}
float mood_jag(float x) {
	float i = floor(x);
	return mix(mood_hash(vec2(i, 3.1)), mood_hash(vec2(i + 1.0, 3.1)), x - i) - 0.5;
}
// x: glow in the cloud round `p`, y: the bolt itself.
vec2 mood_flash(vec2 p, float amount) {
	vec2 lit = vec2(0.0);
	for (int i = 0; i < 2; i++) {
		vec2 at = p / 18.0 + float(i) * vec2(0.5, 0.37);
		vec2 cell = floor(at);
		float own = mood_hash(cell + float(i) * 19.0);
		float beat = TIME / 5.0 + own * 31.0;
		float age = fract(beat);
		float turn = mood_hash(cell + floor(beat) * 1.37);
		float on = step(1.0 - 0.6 * amount, turn) * smoothstep(0.0, 0.04, age) * exp(-age * 12.0);
		if (on > 0.004) {
			vec2 q = fract(at) - vec2(0.5) - (vec2(own, mood_hash(cell + 5.3)) - 0.5) * 0.3;
			lit.x += on * (1.0 - smoothstep(0.0, 0.42, length(q)));
			vec2 along = vec2(cos(turn * 40.0), sin(turn * 40.0));
			float x = dot(q, along);
			float y = abs(dot(q, vec2(-along.y, along.x)) - 0.16 * mood_jag(x * 9.0 + own * 90.0) - 0.07 * mood_jag(x * 31.0 + own * 50.0));
			lit.y += on * (1.0 - smoothstep(0.003, 0.013, y)) * (1.0 - smoothstep(0.12, 0.32, abs(x)));
		}
	}
	return lit * amount;
}
"""

var map_id := ""
var late := 0.0
## Each team's peril as shown, and the most of them.
var base_peril := PackedFloat32Array([0.0, 0.0, 0.0])
var peril := 0.0

var _sky: ShaderMaterial
var _atmosphere: MapAtmosphere
var _env: Environment
## [light, its own color, its place in a look]
var _lights: Array = []
var _ambient: Color
## Where the cores stand (x, z).
var _bases := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
## The clock at the last look, -1 before the first, and what was last shown.
var _clock := -1.0
var _wait := 0.0
var _shown := [-1.0, PackedFloat32Array()]


## Call it last: it starts from the light the map and its look left behind.
static func attach(world: Node, map: String) -> MapMood:
	if not LOOKS.has(map) or (not force and (not Game.presentation or DisplayServer.get_name() == "headless")):
		return null
	var m := MapMood.new()
	m.name = "MapMood"
	m.map_id = map
	world.add_child(m)
	return m


func _ready() -> void:
	for n in get_parent().get_children():
		if n is WorldEnvironment and n.environment != null:
			_env = n.environment
			_ambient = _env.ambient_light_color
		elif n is DirectionalLight3D:
			_lights.append([n, n.light_color, 1 if n.name == &"FillLight" else 0])
		elif n is MapAtmosphere:
			_atmosphere = n
		elif n.is_in_group(SKY):
			_sky = (n as GeometryInstance3D).material_override as ShaderMaterial
	Display.effect_changed.connect(_on_setting.unbind(2))
	_on_setting()


func _on_setting() -> void:
	var on := Display.effect("map_mood")
	set_process(on)
	_clock = -1.0
	_wait = 0.0
	if not on:
		late = 0.0
		base_peril.fill(0.0)
		_show()


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = EVERY
	look()


## Catches up with the match.
func look() -> void:
	var now := Game.match_time
	var jumped := _clock < 0.0 or now < _clock or now - _clock > JUMP
	var step := EASE * (now - _clock)
	_clock = now
	late = late_at(now)
	# Once it is over the sky stays as it was.
	if not Game.game_over:
		var want := perils()
		for t in want.size():
			base_peril[t] = want[t] if jumped else move_toward(base_peril[t], want[t], step)
	_show()


## 0 to 1 over a match that has run `seconds`.
static func late_at(seconds: float) -> float:
	var at := Game.mode_rules().minion_look_seconds
	if at.size() < 2:
		return 0.0
	return smoothstep(at[0] * 0.5, at[1] * 1.3, seconds)


## How close each team's base is to falling, 0 to 1, from its buildings.
func perils() -> PackedFloat32Array:
	var gates := PackedInt32Array([0, 0, 0])
	var towers := PackedInt32Array([0, 0, 0])
	var out := PackedFloat32Array([0.0, 0.0, 0.0])
	var cores := [null, null, null]
	for u in Game.units:
		if not is_instance_valid(u) or not u.is_structure or not u.alive or not Game.is_team(u.team):
			continue
		if u is LaneGate:
			gates[u.team] += 1
		elif u is Tower and u.tier == TowerRules.CORE:
			towers[u.team] += 1
		elif u is CoreStructure:
			cores[u.team] = u
	for t in Game.teams():
		var core = cores[t]
		# No core: not there yet, or the team is out and has nothing to lose.
		if core == null:
			continue
		_bases[t] = Vector2(core.global_position.x, core.global_position.z)
		if towers[t] == 0:
			out[t] = lerpf(1.0, CORE_OPEN, clampf(core.hp / maxf(core.max_hp, 1.0), 0.0, 1.0))
		elif towers[t] < CORE_TOWERS:
			out[t] = TOWER_DOWN
		elif gates[t] < GATES[map_id]:
			out[t] = GATE_DOWN
	return out


func _show() -> void:
	peril = maxf(base_peril[0], maxf(base_peril[1], base_peril[2]))
	if not _changed():
		return
	_shown = [late, base_peril.duplicate()]
	var row: Dictionary = LOOKS[map_id]
	for l in _lights:
		if is_instance_valid(l[0]):
			l[0].light_color = _tinted(l[1], row, l[2])
	if _env != null:
		_env.ambient_light_color = _tinted(_ambient, row, 2)
	if _sky != null:
		var storm := PackedVector3Array()
		for t in 3:
			storm.append(Vector3(_bases[t].x, _bases[t].y, base_peril[t]))
		_sky.set_shader_parameter("mood_late", late)
		_sky.set_shader_parameter("mood_base", storm)
	if is_instance_valid(_atmosphere):
		_atmosphere.set_mood(maxf(late * 0.6, peril), row.dust, row.rush)


func _changed() -> bool:
	# Back to nothing counts however small the step.
	if absf(late - _shown[0]) > STEP or (late == 0.0) != (_shown[0] == 0.0) or _shown[1].is_empty():
		return true
	for t in 3:
		var was: float = _shown[1][t]
		if absf(base_peril[t] - was) > STEP or (base_peril[t] != was and base_peril[t] in [0.0, 1.0]):
			return true
	return false


func _tinted(own: Color, row: Dictionary, part: int) -> Color:
	var c := own * Color.WHITE.lerp(row.late[part], late) * Color.WHITE.lerp(row.peril[part], peril)
	return Color(c.r, c.g, c.b, own.a)
