extends "res://entities/models/compactor.gd"
## Star Press (Flagship), a skin for Compactor: a night shift bin, then a
## violet press with a galaxy in its mouth, then the Diamond Works. The pivots
## hold parts of the skin's mesh (tools/voyager_meshes/skins). What was there
## already carries something new:
##   _door_l/_door_r the doors; from form 2 on each has half a round window
##   _ram            the press plate, with _galaxy turning on its face
##   _cube           the cube in the top: scrap, two crushed planets, pressed starlight
##   hand_l/hand_r   the press plates it slaps with
##   _warn           the beacon, then a star on a pin; _can the oil can, then a star in a jar

var _halo: Node3D  ## The ring of star cubes above the hopper. rotation.y turns it. Form 3 only: empty before.
## The six star cubes on the halo, 0 in front, then round toward the left. Each
## turns about its own middle. Form 3 only.
var _stars: Array[Node3D] = []
var _hopper: Node3D  ## The flap over the back of the hopper, hinged at the rear. rotation.x 0 leans on the cube, 1.05 lies shut.
var _galaxy: Node3D  ## In front of the press plate, facing front: the galaxy (form 2), the furnace (form 3). rotation.z turns it. Empty in form 1.
## Draw it back (position.z 0.06) while someone is inside.


func _build() -> void:
	super()
	_halo = pivot(Vector3(0, 1.45, -0.04), torso)
	for i in 6:
		var a := TAU * i / 6.0
		_stars.append(pivot(Vector3(sin(a) * 0.5, 0, cos(a) * 0.46), _halo))
	_hopper = pivot(Vector3(0, 1.29, -0.4), torso)
	_galaxy = pivot(Vector3(0, 0, 0.2), _ram)
	_on_form()


## The lamps and the bay change color with the form.
func _on_form() -> void:
	var bay: Color = [Color(1.0, 0.86, 0.5), Color(0.78, 0.56, 1.0), Color(1.0, 0.92, 0.72)][form - 1]
	_bay_mat.albedo_color = bay
	_bay_mat.emission = bay
