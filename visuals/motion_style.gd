class_name MotionStyle
extends RefCounted
## How one Voyager carries its body (Dec 2026, made for the sculpted
## meshes): its own breathing and weight shift, an idle flourish it plays
## every few seconds, the character of its walk, the body behind its basic
## attack and the rhythm and body beat of its casts. A model sets one in
## _build() with ChampionModel.motion_style({...}); ChampionModel plays it
## each frame on top of the model's own pose (see ChampionModel._motion).
##
## Presentation only. Everything is driven by the inputs the model already
## gets (time, gait, wind-up, attack release, cast pulse), so online puppets
## move the same way with nothing new on the wire, and no gameplay timing
## changes: wind-ups and casts still start and land when the data says.
## At model time 0 every layer is still, so the rest pose the sculpted mesh
## was built on is unchanged.
##
## Every field defaults to the old shared motion, so a model without a style
## moves exactly as before. tests/voyager_motion_smoke.gd checks that every
## Voyager has one and that no two are alike.

## Idle flourishes for two-legged (humanoid()) bodies.
const FIDGETS := [
	"look",     # glances left, then right
	"scan",     # slow sweep of head and shoulders across the field
	"tilt",     # cocks the head to one side, curious
	"nod",      # two small nods to itself
	"shift",    # weight onto one hip, the other knee easing
	"bounce",   # springs on the knees like a boxer
	"stretch",  # rolls the neck round in a circle
	"chest",    # shoulders back, chest out, proud
	"tap",      # taps a foot, impatient
	"rock",     # rocks heel to toe
	"glance",   # looks back over the shoulder
	"hunch",    # leans in and peers ahead
	"sigh",     # one deep breath, shoulders rising and falling
	"twitch",   # quick jittery twitches of the head
	"settle",   # sinks into a lower, ready stance and back up
	"sway",     # loose side-to-side sway, easy and relaxed
]
## Idle flourishes for bodies without humanoid joints (drones, hover masts,
## crawlers); they move the model's `motion_body`, which such a model must
## set. Humanoid bodies use FIDGETS only.
const BODY_FIDGETS := ["bob", "spin", "tilt", "wobble", "dip", "scan", "rock", "pulse"]
## Body beats played at the start of every cast, on top of the cast pose.
const ACCENTS := [
	"dip",      # sinks into the cast and comes back up
	"rise",     # lifts tall into it
	"brace",    # sets the feet wide and drops the hips
	"hop",      # a small hop
	"snap",     # head and shoulders snap forward
	"lean",     # leans the whole body into it
	"recoil",   # knocked back by it
	"twist",    # coils and unwinds through the hips
	"sway",     # sways off to the side
]

# ------------------------------------------------------------------ idle
## Breathing speed (radians a second) and depth (1 = the old shared breath;
## deeper swells the chest more, the hips never bob more than at 1).
var breath_rate := 2.2
var breath := 1.0
## Slow standing weight shift: speed and amount.
var sway_rate := 1.1
var sway := 1.0
## Idle flourish (FIDGETS or BODY_FIDGETS; "" for none), how often it comes
## round (seconds) and how long it plays.
var fidget := ""
var fidget_every := 8.0
var fidget_len := 1.6

# ------------------------------------------------------------------ walk
## Weight landing on each footfall (0 smooth .. 1 heavy): the torso drops
## onto the step (the hips sink a few millimeters at most).
var bounce := 0.0
## Hips roll side to side with each step (0..1), shoulders rolling against.
var hip_roll := 0.0
## Shoulders and hips twisting against each other (1 = the old walk).
var swagger := 1.0
## Head nods with each step (+) or is held level against the bob (-).
var nod := 0.0
## Hunches low and forward while moving (0..1).
var crouch := 0.0
## The whole upper body rocks side to side with the steps, a waddle (0..1).
var tilt := 0.0

# ---------------------------------------------------------------- attack
## Torso pitches into the wind-up and the strike.
var atk_lean := 0.0
## Torso coils back during the wind-up and whips through on release
## (negative for a left-handed strike).
var atk_twist := 0.0
## Body knocked back by the release (guns, blasts).
var atk_recoil := 0.0
## How fast the release fades (per second; 4 = the old shared timing).
## Lower holds a longer follow-through, higher snaps back.
var atk_follow := 4.0

# ------------------------------------------------------------------ cast
## Sharpness of the cast hold (2.5 = the old shared timing): lower holds the
## pose longer and eases out slowly, higher snaps back early.
var cast_snap := 2.5
## Body beat on every cast (ACCENTS; "" for none) and its size.
var cast_accent := ""
var cast_amp := 1.0


## A style from a dictionary of the fields above (unknown keys are errors).
static func from(o: Dictionary) -> MotionStyle:
	var s := MotionStyle.new()
	for k in o:
		if not (k in s):
			push_error("MotionStyle: unknown field %s" % k)
			continue
		s.set(k, o[k])
	return s


## The numbers as a vector, each scaled to about 0..1, to compare styles.
func vector() -> PackedFloat32Array:
	return PackedFloat32Array([
		(breath_rate - 1.0) / 2.5, breath / 2.0, (sway_rate - 0.5) / 1.5, sway / 2.0,
		(fidget_every - 4.0) / 8.0, (fidget_len - 0.8) / 2.0,
		bounce, hip_roll, swagger / 2.0, (nod + 1.0) / 2.0, crouch, tilt,
		atk_lean, (atk_twist + 1.0) / 2.0, atk_recoil, (atk_follow - 2.0) / 5.0,
		(cast_snap - 1.5) / 2.5, cast_amp / 2.0,
	])


## 0..1 strength of the idle flourish at model time `t`: 0 until it first
## comes round, then a smooth swell and fade once every fidget_every seconds.
func fidget_env(t: float) -> float:
	if fidget == "" or fidget_len <= 0.0:
		return 0.0
	var first := _first()
	if t < first:
		return 0.0
	var u := fposmod(t - first, fidget_every)
	if u >= fidget_len:
		return 0.0
	return sin(PI * u / fidget_len)


## 0..1 through the flourish (for moves with beats inside them).
func fidget_t(t: float) -> float:
	var first := _first()
	return clampf(fposmod(t - first, fidget_every) / maxf(fidget_len, 0.01), 0.0, 1.0)


## When the first flourish starts: never in the first few seconds, so a
## Voyager that just spawned or stopped stands still first.
func _first() -> float:
	return maxf(3.0, fidget_every * 0.5)
