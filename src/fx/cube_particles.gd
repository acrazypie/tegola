extends Node3D
## Tiny pixel cubes for bursts, chimney smoke and falling leaves.

const PixelArt = preload("res://src/world/pixel_art.gd")

var _mesh := BoxMesh.new()
var _parts: Array[Dictionary] = []
var _time := 0.0


func _ready() -> void:
	_mesh.size = Vector3.ONE * 0.1


## Adds one cube. Options: size, gravity (default 14), grow (scale per second),
## sway (phase; drifts sideways), ground (settles on the grass instead of spinning).
func add(pos: Vector3, color: Color, velocity: Vector3, life: float, options: Dictionary = {}) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = _mesh
	mi.material_override = PixelArt.glow(color)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.scale = Vector3.ONE * float(options.get("size", randf_range(0.7, 1.4)))
	mi.position = pos
	add_child(mi)
	_parts.append({
		"node": mi,
		"vel": velocity,
		"life": life,
		"gravity": float(options.get("gravity", 14.0)),
		"grow": float(options.get("grow", 0.0)),
		"sway": float(options.get("sway", -1.0)),
		"ground": bool(options.get("ground", false)),
	})


## A little explosion of `count` cubes in random colours from `colors`.
func burst(pos: Vector3, count: int, colors: Array, spread: float = 3.0, up: float = 3.0) -> void:
	for i in count:
		var vel := Vector3(randf_range(-spread, spread), randf_range(up * 0.5, up * 1.3), randf_range(-spread, spread))
		add(pos, colors[randi() % colors.size()], vel, randf_range(0.5, 0.9))


func _process(delta: float) -> void:
	_time += delta
	for i in range(_parts.size() - 1, -1, -1):
		var p: Dictionary = _parts[i]
		var node: MeshInstance3D = p["node"]
		var vel: Vector3 = p["vel"]
		vel.y -= float(p["gravity"]) * delta
		node.position += vel * delta
		var sway: float = p["sway"]
		if sway >= 0.0:
			node.position.x += sin(_time * 2.0 + sway) * delta * 0.6
		var grow: float = p["grow"]
		if grow > 0.0:
			node.scale *= 1.0 + grow * delta
		if p["ground"]:
			if node.position.y < 0.06:
				node.position.y = 0.06
				vel = Vector3.ZERO
		else:
			node.rotation += Vector3(8.0, 6.0, 0.0) * delta
		p["vel"] = vel
		var life: float = float(p["life"]) - delta
		p["life"] = life
		if life <= 0.0:
			node.queue_free()
			_parts.remove_at(i)
