class_name BuildTree
extends Control
## The shop's visual build path for one item: what it builds into on top,
## the item in the middle, and its recipe tree below, drawn as icon nodes
## joined by glowing connector lines. Each node shows its cost; parts you
## already own are framed green and say "owned" (and, like Shop prices them,
## an owned part is used whole, so its own parts are not shown). Left-click
## a node to select that item, right-click to buy it. `highlight` frames one
## part in bright white (the shop sets it to the part whose details are open).
##
## Everything comes from ItemData (recipe, cost, icon) and Shop.builds_into,
## so the tree follows item changes with no code changes, however many
## levels a recipe has. The frames, glows and connectors are white art in
## ART_DIR (tools/build_tree_art/gen.py), tinted here; without it the tree
## falls back to DarkRelay panel frames and plain lines.

signal item_clicked(it: ItemData)
signal item_right_clicked(it: ItemData)

const ART_DIR := "res://art/ui/build_tree/"
const ROOT_SIZE := 48.0
const NODE_SIZE := 40.0
const INTO_SIZE := 30.0
const MIN_NODE := 26.0
const GAP := 6.0
## Vertical room between rows, for the cost label and the connectors.
const ROW_GAP := 30.0
const CAPTION_H := 16.0
const COL_OK := Color("4FE07A")
const COL_GOLD := DarkRelay.GOLD
const COL_LINE := Color(DarkRelay.UI_LINE, 0.9)
const COL_DIM := DarkRelay.TEXT_2
## Frame of the highlighted part: white, apart from the gold root and green owned parts.
const COL_LIT := DarkRelay.TRUE_TEXT

var champ = null
var item: ItemData = null
## A part to frame in bright white, or null. Set it before show_item.
var highlight: ItemData = null
## Width the tree lays out in. Nodes shrink when a wide recipe needs it.
var layout_width := 300.0

## [{from: Vector2, to: Vector2, owned: bool}] connector lines, in local space.
var _links: Array = []
## Buttons by item id, for tests: id -> Array of Buttons (an id can repeat).
var nodes := {}
## Split points where one line fans out to several children.
var _dots: Array = []
var _frame_tex: Texture2D = null
var _frame_done_tex: Texture2D = null
var _glow_tex: Texture2D = null
var _line_v_tex: Texture2D = null
var _line_h_tex: Texture2D = null
var _dot_tex: Texture2D = null


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	_frame_tex = _art("node_frame.png")
	_frame_done_tex = _art("node_frame_completed.png")
	_glow_tex = _art("node_glow.png")
	_line_v_tex = _art("connector.png")
	_line_h_tex = _art("connector_h.png")
	_dot_tex = _art("connector_dot.png")


static func _art(file: String) -> Texture2D:
	var p := ART_DIR + file
	return load(p) as Texture2D if ResourceLoader.exists(p) else null


## Shows the build path of `it` (null clears it). Call again when the
## inventory changes so owned parts update.
func show_item(it: ItemData) -> void:
	item = it
	_rebuild()


func _rebuild() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_links.clear()
	_dots.clear()
	nodes.clear()
	if item == null:
		custom_minimum_size = Vector2(layout_width, 0)
		queue_redraw()
		return

	var y := 0.0
	# Builds into: small icons on top, wrapped into rows.
	var into := Shop.builds_into(item.id)
	var into_bottoms: Array = []
	if not into.is_empty():
		_caption("Builds into", Vector2(0, y))
		y += CAPTION_H
		var per_row := maxi(1, int((layout_width + GAP) / (INTO_SIZE + GAP)))
		var rows := ceili(float(into.size()) / per_row)
		for r in rows:
			var row_items := into.slice(r * per_row, mini((r + 1) * per_row, into.size()))
			var row_w := row_items.size() * (INTO_SIZE + GAP) - GAP
			var x := (layout_width - row_w) / 2.0
			for it in row_items:
				var pos := Vector2(x, y)
				_node(it, pos, INTO_SIZE, false, "")
				into_bottoms.append(pos + Vector2(INTO_SIZE / 2.0, INTO_SIZE))
				x += INTO_SIZE + GAP
			y += INTO_SIZE + GAP
		y += ROW_GAP - GAP

	# The item itself.
	var used: Array = []
	var root_owned := _owned(item, used, false)
	var root_pos := Vector2((layout_width - ROOT_SIZE) / 2.0, y)
	var root_cost := ""
	if root_owned:
		root_cost = "owned"
	elif champ != null and champ.inventory != null and item.purchasable:
		var price := Shop.buy_price(champ, item)
		root_cost = str(price) if price == item.cost else "%d / %d" % [price, item.cost]
	else:
		root_cost = str(item.cost)
	_node(item, root_pos, ROOT_SIZE, root_owned, root_cost, true)
	var root_top := root_pos + Vector2(ROOT_SIZE / 2.0, 0)
	for b in into_bottoms:
		_links.append({"from": root_top, "to": b, "owned": false})
	if into_bottoms.size() > 1:
		_dots.append(Vector2(root_top.x, (root_top.y + (into_bottoms[0] as Vector2).y) / 2.0))
	y += ROOT_SIZE

	# Recipe tree below, as wide as its leaves.
	if not item.recipe.is_empty() and not root_owned:
		_caption("Built from", Vector2(0, y + CAPTION_H * 0.6))
		var tree := _plan(item, used)
		var leaves := maxi(1, int(tree["leaves"]))
		var size := clampf((layout_width + GAP) / leaves - GAP, MIN_NODE, NODE_SIZE)
		var span := leaves * (size + GAP) - GAP
		var left := (layout_width - span) / 2.0
		var bottom := _place_children(tree, Vector2(root_pos.x + ROOT_SIZE / 2.0, y + CAPTION_H),
				left, y + ROW_GAP + CAPTION_H, size)
		y = bottom
	custom_minimum_size = Vector2(layout_width, y + CAPTION_H)
	size = custom_minimum_size
	queue_redraw()


## The recipe of `it` as a tree, marking parts the champion owns the way
## Shop.buy_price uses them: {item, owned, children, leaves}.
func _plan(it: ItemData, used: Array) -> Dictionary:
	var children: Array = []
	var leaves := 0
	for cid in it.recipe:
		var comp := Shop.get_item(str(cid))
		if comp == null:
			continue
		var owned := _owned(comp, used, true)
		var sub := {"item": comp, "owned": owned, "children": [], "leaves": 1}
		if not owned and not comp.recipe.is_empty():
			sub = _plan(comp, used)
			sub["owned"] = false
		children.append(sub)
		leaves += int(sub["leaves"])
	return {"item": it, "owned": false, "children": children, "leaves": maxi(leaves, 1)}


## True if the champion holds `it` in a slot not already counted in `used`.
## With `claim`, that slot is added to `used`.
func _owned(it: ItemData, used: Array, claim: bool) -> bool:
	if champ == null or not is_instance_valid(champ) or champ.inventory == null:
		return false
	var i: int = champ.inventory.find_slot_with(it.id, used)
	if i >= 0 and claim:
		used.append(i)
	return i >= 0


## Lays out the children of `tree` left to right from `left`, each centered
## over its own leaves, and links them up to `parent_bottom`. Returns the
## lowest y used.
func _place_children(tree: Dictionary, parent_bottom: Vector2, left: float, y: float, size: float) -> float:
	var bottom := y + size
	var x := left
	if (tree["children"] as Array).size() > 1:
		_dots.append(Vector2(parent_bottom.x, (parent_bottom.y + y) / 2.0))
	for sub in tree["children"]:
		var w: float = int(sub["leaves"]) * (size + GAP) - GAP
		var pos := Vector2(x + (w - size) / 2.0, y)
		var it: ItemData = sub["item"]
		var owned: bool = sub["owned"]
		_node(it, pos, size, owned, "owned" if owned else str(it.cost))
		_links.append({"from": parent_bottom, "to": pos + Vector2(size / 2.0, 0), "owned": owned})
		if not (sub["children"] as Array).is_empty():
			bottom = maxf(bottom, _place_children(sub, pos + Vector2(size / 2.0, size + CAPTION_H - 2),
					x, y + size + ROW_GAP, size))
		x += w + GAP
	return bottom


func _caption(t: String, pos: Vector2) -> void:
	var l := DarkRelay.label(t, DarkRelay.FS_SMALL)
	l.add_theme_color_override("font_color", COL_DIM)
	l.position = pos
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)


## One icon node with its cost under it.
func _node(it: ItemData, pos: Vector2, size: float, owned: bool, cost: String, is_root := false) -> void:
	var lit := highlight != null and it == highlight and not is_root
	var col := COL_LIT if lit else (COL_OK if owned else (DarkRelay.CRIT_ATTACK if is_root else DarkRelay.SIGNAL))
	if _glow_tex != null and (is_root or owned or lit):
		var glow := TextureRect.new()
		glow.texture = _glow_tex
		glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		glow.modulate = Color(col, 0.7)
		glow.position = pos - Vector2(size, size) * 0.25
		glow.size = Vector2(size, size) * 1.5
		add_child(glow)

	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.position = pos
	b.size = Vector2(size, size)
	b.custom_minimum_size = b.size
	b.tooltip_text = NewContent.tag_item(it.display_name + ("\n" + it.stat_text() if it.stat_text() != "" else ""), it)
	for state in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(state, _frame_style(col, state == "hover", it.tier == "completed"))
	if it.icon != null:
		var icon := TextureRect.new()
		icon.texture = it.icon
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(icon)
		icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var pad := maxf(3.0, size * 0.1)
		icon.offset_left = pad
		icon.offset_top = pad
		icon.offset_right = -pad
		icon.offset_bottom = -pad
	else:
		b.text = it.display_name.left(3)
		b.add_theme_font_size_override("font_size", DarkRelay.FS_MICRO)
	b.pressed.connect(func() -> void: item_clicked.emit(it))
	b.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
			# Taken before the buy rebuilds the tree and frees this button,
			# so the click can't fall through and move the Voyager.
			b.accept_event()
			item_right_clicked.emit(it))
	add_child(b)
	if not nodes.has(it.id):
		nodes[it.id] = []
	nodes[it.id].append(b)

	if cost != "":
		var l := DarkRelay.label(cost, 12 if size >= NODE_SIZE else 11)
		l.add_theme_color_override("font_color", COL_OK if owned else COL_GOLD)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.position = Vector2(pos.x - 14, pos.y + size)
		l.size = Vector2(size + 28, CAPTION_H)
		add_child(l)


func _frame_style(col: Color, hover: bool, completed: bool) -> StyleBox:
	var tex := _frame_done_tex if completed and _frame_done_tex != null else _frame_tex
	if tex != null:
		var st := StyleBoxTexture.new()
		st.texture = tex
		st.set_texture_margin_all(12)
		st.modulate_color = col.lightened(0.25) if hover else col
		st.draw_center = true
		return st
	var s := DarkRelay.panel_style(col.lightened(0.3) if hover else col, 2, 6)
	s.bg_color = DarkRelay.HULL.lightened(0.08) if hover else DarkRelay.HULL
	s.set_content_margin_all(0)
	return s


## Connectors: elbow lines from each parent to its child, with a dot where
## a line splits.
func _draw() -> void:
	for link in _links:
		var a: Vector2 = link["from"]
		var b: Vector2 = link["to"]
		var col: Color = COL_OK if link["owned"] else COL_LINE
		var mid := (a.y + b.y) / 2.0
		var pts := PackedVector2Array([a, Vector2(a.x, mid), Vector2(b.x, mid), b])
		if _line_v_tex != null and _line_h_tex != null:
			for i in pts.size() - 1:
				_draw_segment_tex(pts[i], pts[i + 1], col)
		else:
			draw_polyline(pts, Color(col, 0.18), 6.0, true)
			draw_polyline(pts, col, 2.0, true)
	for d: Vector2 in _dots:
		if _dot_tex != null:
			draw_texture_rect(_dot_tex, Rect2(d - Vector2(6, 6), Vector2(12, 12)), false, COL_LINE)
		else:
			draw_circle(d, 3.5, COL_LINE)


## One straight connector piece, stretched from the vertical or horizontal art.
func _draw_segment_tex(a: Vector2, b: Vector2, col: Color) -> void:
	if a.is_equal_approx(b):
		return
	var w := 4.0
	var r := Rect2(a.min(b), (b - a).abs())
	if is_zero_approx(r.size.x):
		draw_texture_rect(_line_v_tex, r.grow_individual(w / 2.0, 0, w / 2.0, 0), false, col)
	else:
		draw_texture_rect(_line_h_tex, r.grow_individual(w / 2.0, w / 2.0, w / 2.0, w / 2.0), false, col)
