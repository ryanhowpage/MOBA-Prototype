class_name Chat
extends RefCounted
## In-match text chat rules, shared by the dedicated server and the HUD chat
## box (ui/chat_box.gd). Nothing here touches game state.
##
## Two scopes: TEAM (your own team only) and ALL (every player in the match,
## every team on The Delta). Quick chat lines (QUICK) are sent by index and
## the server fills in the text, so a quick line always reads the same.
## The server cleans every message (clean_text), keeps a per-player spam
## limit (take_token: a burst of BURST messages, then one per REFILL seconds)
## and sends it on to the players recipients() picks, the sender included, so
## the sender sees exactly what the others got. Spectators get no chat.
##
## Mute is local to this computer and lasts for the session: a muted player's
## messages are dropped on arrival (is_muted). Click a name in the chat log,
## or type /mute Name, /unmute Name, /mute all, /unmute all.

const TEAM := 0
const ALL := 1
## The chat box also writes to a friend outside the match. Those lines go
## through the account service (core/friend_messages.gd), never the server.
const FRIEND := 2

## Longest message, in characters.
const MAX_TEXT := 150
## Messages a player may send in a quick burst, then one every REFILL seconds.
const BURST := 4
const REFILL := 1.5

## [button label (Title Case), the line it sends].
const QUICK := [
	["On My Way", "On my way!"],
	["Need Help", "Need help here!"],
	["Careful", "Careful, enemies may be near."],
	["Back Off", "Back off!"],
	["Group Up", "Group up!"],
	["Push", "Push now!"],
	["Good Game", "Good game!"],
	["Well Played", "Well played!"],
]

## Lowercase name -> mute override. False entries exempt a name from "*".
static var muted := {}


static func valid_scope(scope: int) -> bool:
	return scope == TEAM or scope == ALL


static func scope_tag(scope: int) -> String:
	return "Friend" if scope == FRIEND else "All" if scope == ALL else "Team"


## The text quick chat line `index` sends, or "" for no such line.
static func quick_line(index: int) -> String:
	return QUICK[index][1] if index >= 0 and index < QUICK.size() else ""


## One line of chat as sent: control characters become spaces, runs of
## spaces shrink to one, and it is cut to `longest`. "" means send nothing.
static func clean_text(raw: String, longest := MAX_TEXT) -> String:
	var out := ""
	var space := false
	for ch in raw:
		var c := ch.unicode_at(0)
		if c < 32 or c == 127 or ch == " " or ch == "\u00a0":
			space = true
			continue
		if space and out != "":
			out += " "
		space = false
		out += ch
	return out.left(longest).strip_edges()


## The players a message reaches. `teams` maps each player (any key, a peer
## id on the server) to their team; returns the keys that get it.
static func recipients(scope: int, sender_team: int, teams: Dictionary) -> Array:
	var out := []
	for k in teams:
		if scope == ALL or int(teams[k]) == sender_team:
			out.append(k)
	return out


## Spam limit: `bucket` is the player's own dictionary (kept by the caller,
## one per player). True when the message may go, spending one token.
static func take_token(bucket: Dictionary, now_sec: float, slack := 0.0) -> bool:
	var tokens: float = bucket.get("tokens", float(BURST))
	var at: float = bucket.get("at", now_sec)
	tokens = minf(float(BURST), tokens + maxf(0.0, now_sec - at) / maxf(0.01, REFILL - slack))
	bucket["at"] = now_sec
	if tokens < 1.0:
		bucket["tokens"] = tokens
		return false
	bucket["tokens"] = tokens - 1.0
	return true


static func is_muted(sender: String) -> bool:
	return muted.get(sender.to_lower(), muted.has("*"))


static func set_muted(sender: String, on: bool) -> void:
	var key := sender.to_lower()
	if on == muted.has("*"):
		muted.erase(key)
	else:
		muted[key] = on


## Text safe to put in a RichTextLabel with BBCode on: player text can't
## open tags or links.
static func escape(text: String) -> String:
	return text.replace("[", "[lb]")


## Handles a /command typed in the chat box. Returns the line to show the
## player (always non-empty), or "" when `text` isn't a command. Our own
## lines always show, even with /mute all (the chat box checks that).
static func command(text: String, players = null) -> String:
	if not text.begins_with("/"):
		return ""
	var parts := text.substr(1).split(" ", false, 1)
	var cmd := parts[0].to_lower() if parts.size() > 0 else ""
	var arg := parts[1].strip_edges() if parts.size() > 1 else ""
	if cmd == "mute" or cmd == "unmute":
		var on := cmd == "mute"
		if arg == "":
			return KillFeed.title_case("Type /%s and a player's name, or /%s all.") % [cmd, cmd]
		if arg.to_lower() == "all":
			if on:
				muted.clear()
				muted["*"] = true
				return KillFeed.title_case("Chat from every other player is muted. /unmute all turns it back on.")
			muted.clear()
			return KillFeed.title_case("Nobody is muted now.")
		if players != null:
			var found := false
			for player in players:
				if arg.nocasecmp_to(player) == 0:
					arg = player
					found = true
					break
			if not found:
				return KillFeed.title_case("No other player named %s is in this match.") % arg
		set_muted(arg, on)
		return (KillFeed.title_case("%s is muted. /unmute %s turns them back on.") % [arg, arg]) if on else (KillFeed.title_case("%s is unmuted.") % arg)
	if cmd == "help" or cmd == "?":
		return KillFeed.title_case("Enter sends. Tab switches Team / All / a friend who wrote to you. /mute Name, /unmute Name, /mute all. Click a name to mute or unmute it.")
	return KillFeed.title_case("Unknown command /%s. Type /help for the list.") % cmd
