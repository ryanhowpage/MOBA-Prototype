class_name HowItWorks
extends CanvasLayer
## The Relay Spectator's full-screen explainers (ui/how_it_works_board.gd). It
## stays from the home screen through the draft, the match and the results, so a
## caster can explain the game whenever there is time: F5 to F8 on any screen,
## the How It Works list on the home screen and in the Control Window. The same
## key, or Esc, puts one away.

const NODE_NAME := "HowItWorks"
## In the order of their keys.
const TOPICS := {"tower": "Buy Back A Tower", "ordnance": "Team Ordnance", "pool": "Team Gold Pool", "delta": "The Delta"}

## Which one is up, or "".
var topic := ""
var _board := HowItWorksBoard.new()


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
	_board.hide()
	add_child(_board)


## Puts `what` over everything, or takes it away when it is already up or "".
func press(what: String) -> void:
	topic = "" if what == topic or not TOPICS.has(what) else what
	_board.topic = topic
	_board.visible = topic != ""
	_fill()


func _process(_delta: float) -> void:
	if topic != "":
		_fill()


func _fill() -> void:
	BroadcastGraphics.fit(_board, get_viewport().get_visible_rect().size)
	var feed := EventFeed.instance(get_tree())
	_board.title = str(feed.data.name) if feed.has_event() else "The Relay"
	var in_match := get_tree().current_scene is ClientWorld
	var names: Array = DedicatedServer.instance(get_tree()).lobby.get("comp", {}).get("team_names", [])
	_board.sides = names.filter(func(n: Variant) -> bool: return str(n) != "")
	_board.pools = Game.teams().map(func(t: int) -> int: return Game.pool.available(t)) if in_match and Game.pool != null else []


func _unhandled_key_input(event: InputEvent) -> void:
	for what in TOPICS:
		if Keybinds.pressed(event, action(what)):
			press(what)
			get_viewport().set_input_as_handled()
			return
	if topic != "" and event.is_action_pressed("main_menu"):
		press("")
		get_viewport().set_input_as_handled()


static func action(what: String) -> String:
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
			var key := Keybinds.short_label(action(what), "")
			list.add_check_item(TOPICS[what] if key == "" else "%s  (%s)" % [TOPICS[what], key])
			list.set_item_checked(-1, topic == what))
	list.index_pressed.connect(func(i: int) -> void: press(TOPICS.keys()[i]))
	return b
