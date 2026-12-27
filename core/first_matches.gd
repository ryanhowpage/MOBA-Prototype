class_name FirstMatches
extends RefCounted
## The first four matches of a new player: matches against bots on Relay Prime
## that show a few new things at a time and set the rest to the defaults the
## game already has. Match 1 is eight easy Voyagers and a small shop; match 2
## adds every Voyager, talents and the full shop; match 3 adds spells, relics,
## the Jammer and Ordnance; match 4 adds the Reactor and bot seats, and from
## there it is the normal game.
##
## Nothing is locked and nothing opens by itself. One click on the Play menu or
## Voyager select ends the plan, Settings > Gameplay turns it off or back on,
## and nobody who has played before sees it. Online matches never use it.
##
## Saved in user://profile.cfg [profile]: "first_match" is the next match (1 to
## LAST, DONE when finished or skipped).

const LAST := 4
const DONE := 5
## The first match that shows each thing. Before it, the game sets it.
const OPENS := {"voyagers": 2, "talents": 2, "shop": 2, "spells": 3, "relics": 3, "jammer": 3,
	"ordnance": 3, "timers": 3, "reactor": 4, "bots": 4}
## The easy Voyagers of match 1: what each does in a few words, then how to play it.
const EASY := {
	"vesper": ["Shoots from far away", "Stay behind your team and shoot from far away. Every third shot hits harder."],
	"corona": ["Burns groups with fire", "Stand back and set groups of enemies on fire with your abilities."],
	"rivet": ["Brawls up close", "Walk up and keep hitting. You are tough enough to stay in the fight."],
	"glass": ["Jumps in, bursts one target", "Wait for an enemy who is alone or hurt, jump in, and get out."],
	"rime": ["Soaks damage, slows enemies", "Stand in front of your team, take the hits and slow whoever comes close."],
	"cordon": ["Shields allies nearby", "Stay next to an ally and keep them safe with shields."],
	"lumen": ["Heals the team", "Stay behind your team and heal whoever gets hurt."],
	"regolith": ["Charges in to start fights", "Charge into the enemy team when your allies are close behind you."],
}
## What each match adds, for the results screen of the match before it.
const NEWS := {
	2: [["All %d Voyagers", "Pick anyone. Your last one is marked."],
		["Talents", "At level 10, 15, 20 and 25 you choose how an ability changes."],
		["The Full Shop", "Swap any item. The recommended build stays on top."]],
	3: [["Spells", "Pick two spells, such as a short jump or a heal."],
		["Relics", "Win the Relay Gate and pick a free bonus you keep all match."],
		["The Jammer And Ordnance", "Place your team's Jammer, and call in strikes your team earns."]],
	4: [["The Reactor", "Spend points on small bonuses before the match. Recommended stays picked."],
		["Bot Seats And Lanes", "Choose who the bots play and where they go."],
		["Every Mode", "Change the map and team size on Voyager select. From here it's the normal game."]],
}
## The Start Here card's line for each match.
const LINES := {1: "Your First Match", 2: "All Voyagers, Talents And The Full Shop",
	3: "Spells, Relics, The Jammer And Ordnance", 4: "The Reactor, Bot Seats And Lanes"}

## Off in headless runs (servers and tests), which start with an empty profile.
static var enabled := DisplayServer.get_name() != "headless"
## The plan's match being set up or played, 0 outside it.
static var current := 0
## The Voyager of the lesson just finished, for the Voyager select after it.
static var after_lesson := ""


## The next match of the plan, or 0 when this player isn't on it.
static func stage() -> int:
	if not enabled:
		return 0
	var cfg := _load()
	if not cfg.has_section_key("profile", "first_match"):
		var initial := 1 if _is_new(cfg) else DONE
		_save({"first_match": initial})
		return 1 if initial == 1 else 0
	var n = cfg.get_value("profile", "first_match")
	if not n is int or n < 1 or n > LAST:
		return 0
	# Account XP comes only from finished online matches.
	if not bool(cfg.get_value("profile", "first_match_picked", false)) and _has_account_xp():
		return 0
	return n


## True while the plan's current match sets `what` (a key of OPENS) by itself.
static func hides(what: String) -> bool:
	return current > 0 and current < int(OPENS[what])


## Sets up the next match of the plan on Relay Prime with nothing left over
## from earlier matches. Does nothing for players who aren't on it.
static func begin() -> void:
	current = stage()
	if current == 0:
		return
	Game.picked_champion = null
	Game.picked_spire_lineup = []
	Game.picked_team_size = MatchSetup.THREE_LANE_SIZE
	Game.picked_map = MatchSetup.MAP_PRIME
	Game.picked_bot_champions = [[], [], []]
	Game.picked_bot_lanes = [[], [], []]
	Game.picked_match_setup = {}
	Game.picked_relics = []
	Game.picked_spells = []
	Game.picked_reactor_page = {}
	Game.picked_random_bots = false


## Everything outside the plan's own matches opens with this: the main menu,
## online, the Practice Range and the lessons. Nothing is hidden there.
static func leave() -> void:
	current = 0
	after_lesson = ""


## A match against bots or online ended. The plan's own match opens the next
## one; any other match means the player no longer needs it.
static func finish(voyager := "") -> void:
	var next := stage()
	if next == 0:
		return
	if current == 0:
		# Turned on by hand in Settings: it waits for the next Relay Prime match.
		if not bool(_load().get_value("profile", "first_match_picked", false)):
			skip()
	else:
		_save({"first_match": next + 1, "first_match_voyager": voyager})


## Ends the plan for good (Settings can start it again).
static func skip() -> void:
	current = 0
	_save({"first_match": DONE, "first_match_picked": false})


## Settings > Gameplay > First Matches Plan. Turning it on starts at match 1.
static func set_on(on: bool) -> void:
	if not on:
		skip()
	elif stage() == 0:
		_save({"first_match": 1, "first_match_picked": true})


## The Voyager to mark on Voyager select, "" for the usual one: the lesson's
## right after a lesson, else last match's while the plan runs.
static func take_mark() -> String:
	var out := after_lesson if after_lesson != "" else (last_voyager() if current > 0 else "")
	after_lesson = ""
	return out


static func last_voyager() -> String:
	var last := str(_load().get_value("profile", "first_match_voyager", ""))
	return last if last != "" else PlayerProfile.lesson_voyager()


## What the game sets in the current match, for Voyager select's bottom bar.
static func set_for_you() -> String:
	return {1: "Spells, items, talents, relic and Reactor", 2: "Spells, relic, Jammer and Reactor", 3: "Reactor"}.get(current, "")


static func _load() -> ConfigFile:
	var cfg := ConfigFile.new()
	cfg.load(PlayerProfile.CONFIG_PATH)
	return cfg


static func _save(values: Dictionary) -> void:
	var cfg := _load()
	for key: String in values:
		cfg.set_value("profile", key, values[key])
	if cfg.save(PlayerProfile.CONFIG_PATH) != OK:
		push_warning("Could not save the first matches plan")


## Nothing on this computer shows an earlier match, Reactor page or build. The
## HUD writes its file the first time it opens.
static func _is_new(cfg: ConfigFile) -> bool:
	return not cfg.has_section_key("reactor", "pages") and not FileAccess.file_exists("user://hud.cfg") \
		and not FileAccess.file_exists("user://item_builds.cfg") and not _has_account_xp()


static func _has_account_xp() -> bool:
	var state := AccountProgress.current()
	return int(state.get("level", 1)) > 1 or int(state.get("into", 0)) > 0
