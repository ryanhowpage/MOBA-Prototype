class_name LearnedDraft
extends RefCounted
## The draft policy bots learn from bot-vs-bot sims (tools/bot_sim_draft.py),
## read from data/bot_draft_weights.json. For each free Voyager it scores
##   learn * (strength + mean synergy with the team's picks
##            + mean counter against the enemy picks so far)
## and picks by softmax of those scores, mixed with a `floor` share spread
## evenly over every free Voyager, so nobody's odds ever reach zero.
## Voyagers are keyed by data file name ("beepis"); pairs as "a|b" (synergy:
## names sorted; counter: the picker first, then the enemy).

var learn := 4.0
var floor_share := 0.05
var strength := {}
var synergy := {}
var counter := {}
var batches := 0
var games := 0


## The policy in `path`, or null when the file is missing or unreadable.
static func load_from(path: String) -> LearnedDraft:
	if path == "" or not FileAccess.file_exists(path):
		return null
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (data is Dictionary) or not data.has("strength"):
		return null
	var p := LearnedDraft.new()
	p.learn = float(data.get("learn", 4.0))
	p.floor_share = clampf(float(data.get("floor", 0.05)), 0.0, 1.0)
	p.strength = data.get("strength", {})
	p.synergy = data.get("synergy", {})
	p.counter = data.get("counter", {})
	p.batches = int(data.get("batches", 0))
	p.games = int(data.get("games", 0))
	return p


static func id_of(c) -> String:
	return c.resource_path.get_file().get_basename() if c != null else ""


## How much the policy likes `c` for a team holding `mine` against `theirs`.
func score(c, mine: Array, theirs: Array) -> float:
	var v := id_of(c)
	var s := float(strength.get(v, 0.0))
	if not mine.is_empty():
		var sum := 0.0
		for m in mine:
			var a := id_of(m)
			sum += float(synergy.get(a + "|" + v if a < v else v + "|" + a, 0.0))
		s += sum / mine.size()
	if not theirs.is_empty():
		var sum2 := 0.0
		for e in theirs:
			sum2 += float(counter.get(v + "|" + id_of(e), 0.0))
		s += sum2 / theirs.size()
	return learn * s


## Pick odds for each of `choices` (same order).
func odds(choices: Array, mine: Array, theirs: Array) -> Array:
	var out := []
	if choices.is_empty():
		return out
	var scores := []
	var top := -INF
	for c in choices:
		var s := score(c, mine, theirs)
		scores.append(s)
		top = maxf(top, s)
	var total := 0.0
	for s in scores:
		total += exp(s - top)
	for s in scores:
		out.append((1.0 - floor_share) * exp(s - top) / total + floor_share / choices.size())
	return out


## One of `choices`, drawn by the policy's odds.
func choose(choices: Array, mine: Array, theirs: Array, rng: RandomNumberGenerator):
	if choices.is_empty():
		return null
	var p := odds(choices, mine, theirs)
	var r := rng.randf()
	var acc := 0.0
	for i in choices.size():
		acc += p[i]
		if r <= acc:
			return choices[i]
	return choices[choices.size() - 1]
