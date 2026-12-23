class_name BadgeIcon
extends Control
## An account badge: Creator, Developer, Contributor, DEV Tester or Founder
## (art/badges/, given by tools/accounts/progression.go). The Creator and
## Developer badges send out a slow signal pulse; the others are still.
##
## As a node: `BadgeIcon.make("creator", 48)`. Screens that draw themselves
## call `BadgeIcon.draw_on(self, "creator", rect)` from _draw().

const TITLES := {
	"creator": "Creator", "developer": "Developer", "contributor": "Contributor",
	"tester": "DEV Tester", "founder": "Founder",
}
const COLORS := {
	"creator": DarkRelay.GOLD, "developer": DarkRelay.GOLD, "contributor": Color("B99BFF"),
	"tester": DarkRelay.UI_LINE, "founder": Color("C9D3E6"),
}
## Seconds for one signal pulse.
const PULSE := 2.4

static var _textures := {}

var badge := "":
	set(value):
		badge = value
		set_process(has_glow(value))
		queue_redraw()


static func make(id: String, side: float) -> BadgeIcon:
	var icon := BadgeIcon.new()
	icon.custom_minimum_size = Vector2(side, side)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.badge = id
	return icon


static func known(id: String) -> bool:
	return TITLES.has(id)


## "Contributor: Sound", "DEV Tester", or "" for an unknown badge.
static func title(id: String, note := "") -> String:
	if not known(id):
		return ""
	return TITLES[id] + (": " + note if note != "" else "")


static func color(id: String) -> Color:
	return COLORS.get(id, DarkRelay.SIGNAL)


static func has_glow(id: String) -> bool:
	return id == "creator" or id == "developer"


static func texture(file: String) -> Texture2D:
	if not _textures.has(file):
		var path := "res://art/badges/%s.svg" % file
		_textures[file] = load(path) if ResourceLoader.exists(path) else null
	return _textures[file]


static func draw_on(canvas: CanvasItem, id: String, rect: Rect2) -> void:
	if not known(id):
		return
	var base := texture(id)
	if base != null:
		canvas.draw_texture_rect(base, rect, false)
	if has_glow(id):
		var glow := texture(id + "_glow")
		if glow != null:
			var wave := 0.5 - 0.5 * cos(TAU * fmod(Time.get_ticks_msec() / 1000.0, PULSE) / PULSE)
			canvas.draw_texture_rect(glow, rect, false, Color(1, 1, 1, 0.25 + 0.75 * wave))


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	set_process(false)


func _process(_delta: float) -> void:
	if is_visible_in_tree():
		queue_redraw()


func _draw() -> void:
	var side := minf(size.x, size.y)
	draw_on(self, badge, Rect2((size - Vector2(side, side)) * 0.5, Vector2(side, side)))
