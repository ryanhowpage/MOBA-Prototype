class_name FriendsButton
extends Button
## The main menu's Friends button, under the profile chip: how many friends
## are online, and a gold count when requests, invites or messages wait for
## an answer.
## Hidden for a player who isn't signed in.

const ICON_SVG := '<svg viewBox="0 0 24 24" width="24" height="24" xmlns="http://www.w3.org/2000/svg"><g fill="#FFFFFF"><circle cx="9" cy="8" r="3.6"/><path d="M2 19.5c0-3.9 3.1-6.3 7-6.3s7 2.4 7 6.3z"/><circle cx="17" cy="9" r="2.8" opacity="0.7"/><path d="M17.6 19.5H22c0-3.3-2-5.4-5-5.4-.7 0-1.300.1-1.900.3 1.600 1.200 2.500 3 2.500 5.100z" opacity="0.7"/></g></svg>'
const HEIGHT := 40.0

var _count := count_label()
var _tight := false


func _init() -> void:
	name = "FriendsButton"
	icon = MainMenu.svg_icon(ICON_SVG, 20)
	custom_minimum_size = Vector2(ProfileChip.COMPACT_WIDTH, HEIGHT)
	add_theme_font_size_override("font_size", DarkRelay.FS_BODY)
	add_theme_color_override("icon_normal_color", DarkRelay.UI_LINE)
	add_theme_color_override("icon_focus_color", DarkRelay.UI_LINE)
	hide()
	add_child(_count)
	_count.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	_count.position = Vector2(-8, -8)


## A small gold count of what waits, for the corner of a button.
static func count_label() -> Label:
	var l := Label.new()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", DarkRelay.ui_font(700))
	l.add_theme_font_size_override("font_size", DarkRelay.FS_SMALL)
	l.add_theme_color_override("font_color", DarkRelay.VOID)
	var dot := StyleBoxFlat.new()
	dot.bg_color = DarkRelay.GOLD
	dot.set_corner_radius_all(10)
	l.add_theme_stylebox_override("normal", dot)
	l.custom_minimum_size = Vector2(20, 20)
	return l


func _ready() -> void:
	Social.changed.connect(refresh)
	Social.messages.changed.connect(refresh)
	pressed.connect(Social.toggle_panel)
	refresh()


func _exit_tree() -> void:
	Social.changed.disconnect(refresh)
	Social.messages.changed.disconnect(refresh)


## Only the picture and the number where the logo needs the room.
func fit(space: float) -> void:
	_tight = space < ProfileChip.COMPACT_WIDTH
	custom_minimum_size.x = ProfileChip.TINY_WIDTH if _tight else ProfileChip.COMPACT_WIDTH
	refresh()
	offset_left = offset_right - custom_minimum_size.x


func refresh() -> void:
	visible = Social.is_on()
	var online: int = Social.online_count()
	text = (str(online) if online > 0 else "") if _tight else "Friends · %d" % online if online > 0 else "Friends"
	var waiting: int = Social.waiting_count()
	_count.visible = waiting > 0
	_count.text = str(mini(waiting, 99))
	tooltip_text = NewContent.tag_feature("Friends: See Who Is Online, Message Them, Invite Them To A Lobby And Add New Ones", "friends")
