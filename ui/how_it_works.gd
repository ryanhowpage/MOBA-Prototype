class_name HowItWorks
extends CanvasLayer
## The Relay Spectator's full-screen explainers (ui/how_it_works_board.gd). It
## stays from the home screen through the draft, the match and the results, so a
## caster can explain the game whenever there is time: F5 to F8 on any screen, F
## for the draft that is on, and the How It Works list on the home screen and in
## the Control Window. Voyager Stats (G, ui/voyager_stats_board.gd) lives here
## too, since casters want it during a draft. The same key, or Esc, puts one away.

const KEYED := ["tower", "ordnance", "pool", "delta", "draft", "voyagers"]
const NODE_NAME := "HowItWorks"
## In the order of their keys.
const TOPICS := {"tower": "Buy Back A Tower", "ordnance": "Team Ordnance", "pool": "Team Gold Pool", "delta": "The Delta",
	"draft_delta": "Pick And Ban: The Delta", "draft_five": "Pick And Ban: 5v5"}
const VOYAGERS := "voyagers"

## Which one is up, or "".
var topic := ""
var _board := HowItWorksBoard.new()
var _voyagers := VoyagerStatsBoard.new()


static func instance(tree: SceneTree) -> HowItWorks:
	var node: HowItWorks = tree.root.get_node_or_null(NODE_NAME)
	if node == null:
		node = HowItWorks.new()
		node.name = NODE_NAME
		tree.root.add_child(node)
	return node


func _init() -> void:
	# Over the match, its results and the standings.
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	_voyagers.feed = EventFeed.instance(get_tree())
	for board: Control in [_board, _voyagers]:
		board.hide()
		add_child(board)


## Why `what` can't be shown now, or "".
func problem(what: String) -> String:
	if what == VOYAGERS:
		if not _voyagers.feed.has_event():
			return "Set the Tournament Page on the home screen first"
		if _voyagers.feed.voyagers.is_empty():
			return "This Tournament Page doesn't send Voyager stats"
	return ""


## The draft of the match that is on: three teams on The Delta or 5v5. With
## none, the one the tournament is at.
func draft_topic() -> String:
	var net := DedicatedServer.instance(get_tree())
	var phase := str(_voyagers.feed.data.get("phase", ""))
	var three := int(net.lobby.team_count) == 3 if net.lobby.has("team_count") else phase.begins_with("stage1")
	return "draft_delta" if three else "draft_five"


## Puts `what` over everything, or takes it away when it is already up or "".
func press(what: String) -> void:
	topic = "" if what == topic or not (TOPICS.has(what) or what == VOYAGERS) or problem(what) != "" else what
	_board.topic = topic
	_board.visible = TOPICS.has(topic)
	_voyagers.visible = topic == VOYAGERS
	_fill()


func _process(_delta: float) -> void:
	if topic != "":
		_fill()


func _fill() -> void:
	for board: Control in [_board, _voyagers]:
		BroadcastGraphics.fit(board, get_viewport().get_visible_rect().size)
	var feed := EventFeed.instance(get_tree())
	_board.title = str(feed.data.get("name", "The Relay")) if feed.has_event() else "The Relay"
	var in_match := get_tree().current_scene is ClientWorld
	var net := DedicatedServer.instance(get_tree())
	# The first ban is the first team's.
	var order: Array = net.draft_state.get("order", []) if net.draft_state.get("tournament", false) else []
	_board.first_team = int(order[0][1][0]) if not order.is_empty() and net.draft_state.teams.size() == 2 else -1
	var names: Array = net.lobby.get("comp", {}).get("team_names", [])
	_board.sides = names.filter(func(n: Variant) -> bool: return str(n) != "")
	_board.pools = Game.teams().map(func(t: int) -> int: return Game.pool.available(t)) if in_match and Game.pool != null else []


func _unhandled_key_input(event: InputEvent) -> void:
	for what in KEYED:
		if Keybinds.pressed(event, action(what)):
			press(draft_topic() if what == "draft" else what)
			get_viewport().set_input_as_handled()
			return
	if topic != "" and event.is_action_pressed("main_menu"):
		press("")
		get_viewport().set_input_as_handled()


## The key that brings `what` up. One key has both drafts.
static func action(what: String) -> String:
	if what.begins_with("draft"):
		what = "draft"
	return "spectate_explain_%s" % what


## A button that lists the topics.
func menu() -> MenuButton:
	var b := MenuButton.new()
	b.text = "How It Works"
	b.flat = false
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size.y = DarkRelay.H_MD
	b.tooltip_text = "Full-screen graphics that explain the game, for drafts and breaks."
	var list := b.get_popup()
	list.about_to_popup.connect(func() -> void:
		list.clear()
		for what in TOPICS:
			var key := Keybinds.short_label(action(what), "") if not what.begins_with("draft") or what == draft_topic() else ""
			list.add_check_item(TOPICS[what] if key == "" else "%s  (%s)" % [TOPICS[what], key])
			list.set_item_checked(-1, topic == what))
	list.index_pressed.connect(func(i: int) -> void: press(TOPICS.keys()[i]))
	return b
