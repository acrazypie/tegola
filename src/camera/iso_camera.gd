extends Camera3D
## Orthographic isometric camera that follows a point and snaps to whole
## pixels of the low-resolution viewport, so the pixel art never shimmers.

## Direction from the focus point to the camera.
const VIEW := Vector3(1.0, 0.75, 1.0)
const DISTANCE := 50.0

var pixels_per_unit := 13.0
var sharpness := 0.004
var _focus := Vector3.ZERO


func _ready() -> void:
	projection = PROJECTION_ORTHOGONAL
	near = 0.1
	far = 200.0


## Jumps straight to `point`.
func snap_to(point: Vector3) -> void:
	_focus = point
	_apply()


## Eases toward `point`; call every frame.
func follow(point: Vector3, delta: float) -> void:
	_focus = _focus.lerp(point, 1.0 - pow(sharpness, delta))
	_apply()


func _apply() -> void:
	var view_height := get_viewport().get_visible_rect().size.y
	size = view_height / pixels_per_unit
	var units_per_pixel := size / view_height
	look_at_from_position(_focus + VIEW.normalized() * DISTANCE, _focus, Vector3.UP)
	var b := global_transform.basis
	var p := global_position
	var right := snappedf(p.dot(b.x), units_per_pixel)
	var up := snappedf(p.dot(b.y), units_per_pixel)
	var back := p.dot(b.z)
	global_position = b.x * right + b.y * up + b.z * back
