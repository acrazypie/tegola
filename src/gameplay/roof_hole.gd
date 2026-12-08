extends Node3D
## A broken roof (a hot-spot): missing slates that flash yellow until fixed,
## with a bobbing marker above. Fixing it means holding the wrench on it,
## which uses up scraps. Add it to the tree first, then call setup().

const PixelArt = preload("res://src/world/pixel_art.gd")

var building = null
## Repair progress from 0 to 1 while the wrench is held on it.
var progress := 0.0
## The spot this hole takes on its roof; the patch that replaces it keeps it for a while.
var occupancy: Dictionary = {}

var _marker: MeshInstance3D
var _time := 0.0


func setup(b, at: Vector3) -> void:
	building = b
	position = at
	occupancy = {"x": at.x, "z": at.z, "r": 1.2, "deco": false}
	b.occupied.append(occupancy)
	_time = randf() * TAU

	var plane := PlaneMesh.new()
	plane.size = Vector2(0.95, 0.95)
	var gap := MeshInstance3D.new()
	gap.mesh = plane
	gap.material_override = PixelArt.hotspot_material()
	gap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gap.position.y = 0.02
	add_child(gap)
	var slate := PixelArt.toon(Color("#8a9ae0"))
	for k in 3:
		var a := k * 2.1 + randf() * 0.6
		var frag := PixelArt.box(Vector3(0.42, 0.06, 0.3), slate, Vector3(cos(a) * 0.7, 0.06, sin(a) * 0.7), 0.035)
		frag.rotation = Vector3(randf_range(-0.3, 0.3), randf() * 3.0, randf_range(-0.3, 0.3))
		add_child(frag)
	# A 4-sided sphere with one ring is an octahedron: the "fix me" diamond.
	_marker = PixelArt.ball(0.32, PixelArt.hotspot_material(true), Vector3(0, 1.5, 0), 0.05, 4)
	(_marker.mesh as SphereMesh).rings = 1
	add_child(_marker)

	scale = Vector3.ONE * 0.01
	create_tween().tween_property(self, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	_time += delta
	var still: bool = Settings.get_value("access/reduce_motion")
	if not still:
		_marker.rotation.y += delta * 2.0
	_marker.position.y = 1.5 if still else 1.5 + roundf(sin(_time * 3.0) * 3.0) * 0.05
	# Shake while being repaired, harder as it nears done.
	var shake := 0.0 if progress <= 0.0 or still else sin(_time * 70.0) * 0.03 * (0.5 + progress)
	position.y = building.top + shake
