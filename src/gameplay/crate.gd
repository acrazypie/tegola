extends Node3D
## A wooden crate on a roof. Tap it with the wrench to smash it for a few scraps.
## It comes back after a while, so there is always something to do.

const PixelArt = preload("res://src/world/pixel_art.gd")
const Tuning = preload("res://src/core/tuning.gd")

var building = null
## False while smashed and waiting to come back.
var alive := true
var hp := 2

var _t: Tuning
var _respawn := 0.0
var _body: MeshInstance3D


## Add the crate to the tree first, then call setup().
func setup(b, at: Vector3, tuning: Tuning) -> void:
	building = b
	_t = tuning
	hp = tuning.crate_hits
	position = at
	_body = PixelArt.box(Vector3(0.7, 0.7, 0.7), PixelArt.toon(Color.WHITE, "wood"), Vector3(0, 0.35, 0))
	add_child(_body)
	var strap := PixelArt.toon(Color("#6e5266"))
	for y in [-0.2, 0.2]:
		_body.add_child(PixelArt.box(Vector3(0.74, 0.1, 0.74), strap, Vector3(0, y, 0), 0.0))


## One tap. Returns true when the crate breaks.
func hit() -> bool:
	if not alive:
		return false
	hp -= 1
	var tw := create_tween()
	tw.tween_property(_body, "scale", Vector3(1.15, 0.85, 1.15), 0.05)
	tw.tween_property(_body, "scale", Vector3.ONE, 0.12)
	if hp > 0:
		return false
	alive = false
	_body.visible = false
	_respawn = _t.crate_respawn_seconds
	return true


func _process(delta: float) -> void:
	if alive:
		return
	_respawn -= delta
	if _respawn > 0.0:
		return
	alive = true
	hp = _t.crate_hits
	_body.visible = true
	_body.scale = Vector3.ONE * 0.01
	create_tween().tween_property(_body, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
