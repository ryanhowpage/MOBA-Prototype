class_name RelayCell
extends Node3D
## A relay cell dropped by a major jungle camp (5v5). Anyone picks it up with
## G (short channel, damage cancels) and carries it: carriers are 10% slower,
## show on the enemy minimap and can't recall or base-teleport. If the carrier
## dies it drops where they fell. It fades 60 s after it first dropped.
##   Power Cell: G at an empty ruin recaptures it free at its current flip
##     tier; G at an allied tower or held ruin overloads it; G in your own
##     fountain cashes it in for team pool gold.
##   Signal Cell: G anywhere plants a beacon (entities/signal_beacon.gd).
## The rules live in core/team_systems.gd; numbers in data/team_rules.tres.

const COL_POWER := Color(1.0, 0.72, 0.25)
const COL_SIGNAL := Color(0.35, 0.95, 0.85)

var kind := "power"
var rules: TeamRules
var time_left := 60.0
## The champion carrying it, or null while it lies on the ground.
var carrier = null
## Online client copy (ClientWorld._sync_cells): draws what the server says,
## never expires on its own before the server removes it, and hides with a
## carrier that drops out of sight.
var visual_only := false
## Online: carried by a Voyager of this team we can't see (-1: no). It then
## sits where the server says the carrier is, drawn only on the minimap.
var hidden_carrier_team := -1
var _orb: Node3D
## Ground marker while it lies on the ground (hidden while carried).
var _marker: MeshInstance3D
var _label: Label3D
var _t := 0.0


func _ready() -> void:
	add_to_group("relay_cells")
	if not visual_only:
		time_left = rules.cell_lifetime
	var col := color()
	_orb = Node3D.new()
	add_child(_orb)
	# Lit Hull look (visuals/prop_look.gd): a painted canister frame (two
	# caps and three ribs) round a glowing core crystal, slow motes, and a
	# marker on the ground while it lies there.
	var look: Array = PropLook.GEAR
	var trim := PropLook.trim(look[1], 0.025)
	var paint := PropLook.body(look[0], 0.025)
	for y in [-0.42, 0.42]:
		PropLook.part(_orb, PropLook.cyl(0.3, 0.3, 0.1, 6), paint, Vector3(0, y, 0)).set_meta("sharp", true)
	for i in 3:
		var a := TAU * i / 3.0 + PI / 6.0
		PropLook.part(_orb, PropLook.box(Vector3(0.06, 0.78, 0.06)), trim, Vector3(cos(a) * 0.27, 0, sin(a) * 0.27))
	var crystal := MeshInstance3D.new()
	var prism := PrismMesh.new()
	prism.size = Vector3(0.36, 0.34, 0.36)
	crystal.mesh = prism
	crystal.position.y = 0.17
	var tip := MeshInstance3D.new()
	tip.mesh = prism
	tip.position.y = -0.34
	tip.rotation.z = PI
	var glow := PropLook.light(col, ArtDirection.CORE_ENERGY)
	crystal.material_override = glow
	tip.material_override = glow
	crystal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	crystal.add_child(tip)
	_orb.add_child(crystal)
	PropLook.soften(_orb, 0.45)
	if Game.presentation:
		PropLook.motes(_orb, col, {"sphere": 0.35, "amount": 8, "speed": 0.4, "life": 1.4})
		_marker = NpcCue.marker(self, 0.9, Color(col, 0.6), 4, 0.04, 0.15)
	_label = Label3D.new()
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.font_size = 36
	_label.pixel_size = 0.01
	_label.outline_size = 8
	_label.modulate = col
	add_child(_label)


func color() -> Color:
	return COL_POWER if kind == "power" else COL_SIGNAL


func display_name() -> String:
	return "Power Cell" if kind == "power" else "Signal Cell"


func _process(delta: float) -> void:
	_t += delta
	if carrier != null:
		if not is_instance_valid(carrier) or not carrier.alive:
			drop()
		else:
			global_position = Vector3(carrier.global_position.x, 0.0, carrier.global_position.z)
	if visual_only:
		# Hide with a carrier that leaves our sight (until the server's next
		# word moves it to the minimap only).
		visible = hidden_carrier_team < 0 and (Game.viewer_sees_landing(-1, global_position) if carrier == null else is_instance_valid(carrier) and carrier.visible)
	else:
		var viewer := Game.viewer_team()
		visible = Game.viewer_sees_landing(-1, global_position) if carrier == null else (viewer < 0 or Game.can_see(viewer, carrier))
	var carried := carrier != null or hidden_carrier_team >= 0
	_orb.position.y = (3.4 if carried else 0.9) + 0.15 * sin(_t * 3.0)
	_orb.rotation.y = _t * 1.5
	_label.position.y = _orb.position.y + 0.8
	if _marker != null:
		_marker.visible = not carried
	_label.text = "%s  %ds%s" % [display_name().to_upper(), int(ceil(maxf(time_left, 0.0))), "" if carried else "  [%s]" % Keybinds.labels("interact")]
	if Game.game_over:
		return
	time_left -= delta
	# Online the server removes it; the copy only gives up well after that.
	if time_left <= (-2.0 if visual_only else 0.0):
		consume()


## Drops it on the ground where its carrier is (or was).
func drop() -> void:
	if carrier != null and is_instance_valid(carrier):
		carrier.carried_cell = null
	carrier = null


## Picks it up for `champ`.
func carry(champ) -> void:
	carrier = champ
	champ.carried_cell = self


## Used up (or faded): frees it and clears its carrier.
func consume() -> void:
	if not visual_only and is_instance_valid(carrier) and carrier.is_channeling() and carrier.channel_label in ["Planting", "Recapturing"]:
		carrier.cancel_recall()
	drop()
	if Game.team_systems != null:
		Game.team_systems.cells.erase(self)
	queue_free()
