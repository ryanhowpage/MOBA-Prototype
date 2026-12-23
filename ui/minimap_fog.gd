class_name MinimapFog
extends RefCounted
## Fog of war for the minimap: a small picture of the ground the viewer's team
## can see, by the same rules as the fog on the ground (core/fog_overlay.gd):
## each sight source clears a circle, walls, blocks and rocks cast shadows,
## ground in a static cloud is only seen from inside it, within touching
## distance, or by true sight, and structures see a plain circle. Unseen
## ground is shaded. Presentation only: which units show is still decided by
## Game.can_see. Rebuilt a few times a second, not every frame.

## Cells across the longer side of the minimap's ground area.
const CELLS := 72
## Seconds between rebuilds.
const REFRESH := 0.2
## Shade over unseen ground, and over seen ground (none).
const FOG := Color(0.02, 0.02, 0.06, 0.62)

var texture: ImageTexture = null
var _img: Image = null
var _left := 0.0
var _w := 0
var _h := 0
var _half := Vector2.ZERO


## Rebuilds the picture when it is due. `half` is the ground area the minimap
## covers (half-extents in x and z). Returns false when there is no fog to
## draw (no vision, or a spectator watching with fog off).
var _viewer := -2


func update(delta: float, half: Vector2) -> bool:
	var vt := Game.viewer_team()
	if Game.vision == null or vt < 0:
		return false
	_left -= delta
	if texture != null and _left > 0.0 and half == _half and vt == _viewer:
		return true
	_viewer = vt
	_left = REFRESH
	if half != _half or _img == null:
		_half = half
		var cell := maxf(half.x, half.y) * 2.0 / CELLS
		_w = maxi(1, ceili(half.x * 2.0 / cell))
		_h = maxi(1, ceili(half.y * 2.0 / cell))
		_img = Image.create(_w, _h, false, Image.FORMAT_RGBA8)
		texture = null
	var lit := PackedByteArray()
	lit.resize(_w * _h)
	lit.fill(0)
	var blk := SightBlockers.current()
	var walls := blk.has_walls()
	var has_clouds := not blk.clouds.is_empty()
	var cw := half.x * 2.0 / _w
	var ch := half.y * 2.0 / _h
	for s in FogOverlay.collect_sources(vt, blk):
		var o := Vector2(s.x, s.y)
		var r: float = s.z
		var flags := int(s.w)
		var touch := SightBlockers.CLOUD_TOUCH + (s.w - flags) * 16.0
		var structure := flags >= 512
		var src_cloud := flags % 256 - 1
		var sees_true := flags >= 256 and not structure
		var x0 := clampi(floori((o.x - r + half.x) / cw), 0, _w - 1)
		var x1 := clampi(floori((o.x + r + half.x) / cw), 0, _w - 1)
		var z0 := clampi(floori((o.y - r + half.y) / ch), 0, _h - 1)
		var z1 := clampi(floori((o.y + r + half.y) / ch), 0, _h - 1)
		for z in range(z0, z1 + 1):
			for x in range(x0, x1 + 1):
				var i := z * _w + x
				if lit[i] == 1:
					continue
				var p := Vector2(-half.x + (x + 0.5) * cw, -half.y + (z + 0.5) * ch)
				var d := p.distance_to(o)
				if d > r:
					continue
				if not structure:
					if has_clouds and not sees_true and d > touch:
						var here := blk.cloud_at(p)
						if here >= 0 and here != src_cloud:
							continue
					if walls and blk.blocked(o, p):
						continue
				lit[i] = 1
	# Beacon sight follows the river, except inside static clouds.
	for camp in Game.map_info.get("koi", []):
		if not is_instance_valid(camp) or camp.owner_team != vt or Game.match_time >= camp.beacon_until:
			continue
		for z in _h:
			for x in _w:
				var i := z * _w + x
				if lit[i] == 1:
					continue
				var p := Vector2(-half.x + (x + 0.5) * cw, -half.y + (z + 0.5) * ch)
				if camp.in_half(p) and (not has_clouds or blk.cloud_at(p) == -1):
					lit[i] = 1
	if "reveal_all_until" in Game.vision and Game.match_time < Game.vision.reveal_all_until[vt]:
		lit.fill(1)
	for dome in VisionDome.hidden_discs(vt):
		for z in range(maxi(0, floori((dome.y - dome.z + half.y) / ch)), mini(_h, ceili((dome.y + dome.z + half.y) / ch))):
			for x in range(maxi(0, floori((dome.x - dome.z + half.x) / cw)), mini(_w, ceili((dome.x + dome.z + half.x) / cw))):
				var p := Vector2(-half.x + (x + 0.5) * cw, -half.y + (z + 0.5) * ch)
				if p.distance_squared_to(Vector2(dome.x, dome.y)) <= dome.z * dome.z:
					lit[z * _w + x] = 0
	var data := PackedByteArray()
	data.resize(_w * _h * 4)
	var fog_px := PackedByteArray([FOG.r8, FOG.g8, FOG.b8, FOG.a8])
	for i in _w * _h:
		if lit[i] == 0:
			data[i * 4] = fog_px[0]
			data[i * 4 + 1] = fog_px[1]
			data[i * 4 + 2] = fog_px[2]
			data[i * 4 + 3] = fog_px[3]
	_img.set_data(_w, _h, false, Image.FORMAT_RGBA8, data)
	if texture == null:
		texture = ImageTexture.create_from_image(_img)
	else:
		texture.update(_img)
	return true
