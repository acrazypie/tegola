extends Node3D
## The quiet night around the roofs: chimney smoke, drifting blossom, hopping
## bunnies, fireflies, a moon and a sky of twinkling stars. Purely decorative.

const PixelArt = preload("res://src/world/pixel_art.gd")

const SMOKE := ["#8a86b8", "#9d9ac8", "#76729f"]
const LEAVES := ["#f5a9c8", "#ffd1e3", "#e58fb5"]
const STAR_COLORS := ["#ffffff", "#fff3b0", "#c9b8ff", "#a6e6d6"]

var _village
var _particles
var _rng: RandomNumberGenerator
var _smoke_timers: Array[float] = []
var _leaf_timers: Array[float] = []
var _bunnies: Array[Dictionary] = []
var _flies: Array[Dictionary] = []
var _stars: Array[Dictionary] = []
var _time := 0.0


func setup(village, particles, rng: RandomNumberGenerator) -> void:
	_village = village
	_particles = particles
	_rng = rng
	for c in village.chimneys:
		_smoke_timers.append(rng.randf())
	for t in village.trees:
		_leaf_timers.append(rng.randf_range(0.0, 2.0))
	for k in 5:
		_spawn_bunny()
	_build_sky(rng)
	var fly_mat := PixelArt.glow(Color("#c9ffe8"))
	for k in 22:
		var m := PixelArt.box(Vector3.ONE * 0.09, fly_mat, Vector3.ZERO, 0.0)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		_flies.append({"node": m, "a": rng.randf() * TAU, "r": rng.randf_range(4.0, village.island_radius), "y": rng.randf_range(1.0, 6.0), "speed": rng.randf_range(0.05, 0.15), "phase": rng.randf() * TAU})


func _spawn_bunny() -> void:
	var x := 0.0
	var z := 0.0
	for tries in 60:
		var a := _rng.randf() * TAU
		var r := _rng.randf_range(3.0, _village.island_radius - 2.0)
		x = cos(a) * r
		z = sin(a) * r
		if _village.on_ground(x, z):
			break
	var fur := PixelArt.toon(Color("#f4ecf7"))
	var g := Node3D.new()
	var body := PixelArt.ball(0.22, fur, Vector3(0, 0.2, 0), 0.04, 8)
	body.scale = Vector3(1.0, 0.85, 1.25)
	g.add_child(body)
	g.add_child(PixelArt.ball(0.15, fur, Vector3(0, 0.4, 0.2), 0.04, 8))
	for e in [-0.06, 0.06]:
		g.add_child(PixelArt.box(Vector3(0.06, 0.25, 0.04), fur, Vector3(e, 0.62, 0.16), 0.03))
	g.add_child(PixelArt.box(Vector3(0.04, 0.04, 0.02), PixelArt.glow(Color("#2a2440")), Vector3(0.07, 0.44, 0.34), 0.0))
	g.position = Vector3(x, 0, z)
	add_child(g)
	_bunnies.append({"node": g, "wait": _rng.randf_range(0.0, 3.0), "hop": 0.0, "from": g.position, "to": g.position})


func _process(delta: float) -> void:
	_time += delta
	for i in _smoke_timers.size():
		_smoke_timers[i] -= delta
		if _smoke_timers[i] < 0.0:
			_smoke_timers[i] = _rng.randf_range(0.4, 0.8)
			var vel := Vector3(_rng.randf_range(0.1, 0.4), _rng.randf_range(0.6, 1.0), _rng.randf_range(-0.3, 0.0))
			_particles.add(_village.chimneys[i], Color(SMOKE[_rng.randi() % SMOKE.size()]), vel, _rng.randf_range(2.0, 3.0), {"gravity": 0.0, "grow": 0.5, "size": 1.4})
	for i in _leaf_timers.size():
		_leaf_timers[i] -= delta
		if _leaf_timers[i] < 0.0:
			_leaf_timers[i] = _rng.randf_range(1.0, 2.5)
			var tree: Dictionary = _village.trees[i]
			var p: Vector3 = tree["pos"]
			var s: float = tree["scale"]
			var at := p + Vector3(_rng.randf_range(-1.2, 1.2), s * _rng.randf_range(2.5, 3.5), _rng.randf_range(-1.2, 1.2))
			var vel := Vector3(_rng.randf_range(-0.3, 0.3), -0.5, _rng.randf_range(-0.3, 0.3))
			_particles.add(at, Color(LEAVES[_rng.randi() % LEAVES.size()]), vel, 6.0, {"gravity": 0.0, "sway": _rng.randf() * TAU, "ground": true})
	for b in _bunnies:
		_update_bunny(b, delta)
	if not Settings.get_value("access/reduce_flashing"):
		for st in _stars:
			var node: MeshInstance3D = st["node"]
			node.visible = sin(_time * float(st["speed"]) + float(st["phase"])) > -0.6
	for f in _flies:
		var node: MeshInstance3D = f["node"]
		f["a"] = float(f["a"]) + float(f["speed"]) * delta
		var a: float = f["a"]
		var r: float = f["r"]
		node.position = Vector3(cos(a) * r, float(f["y"]) + sin(_time * 0.8 + float(f["phase"])) * 0.6, sin(a) * r)
		node.visible = sin(_time * 2.0 + float(f["phase"])) > -0.3


func _update_bunny(b: Dictionary, delta: float) -> void:
	var node: Node3D = b["node"]
	var hop: float = b["hop"]
	if hop > 0.0:
		hop = maxf(0.0, hop - delta * 2.5)
		b["hop"] = hop
		var q := 1.0 - hop
		var from: Vector3 = b["from"]
		var to: Vector3 = b["to"]
		node.position = from.lerp(to, q) + Vector3(0, sin(q * PI) * 0.4, 0)
		return
	b["wait"] = float(b["wait"]) - delta
	if float(b["wait"]) > 0.0:
		return
	var a := _rng.randf() * TAU
	var next := node.position + Vector3(cos(a) * 1.2, 0, sin(a) * 1.2)
	next.y = 0.0
	if _village.on_ground(next.x, next.z):
		b["from"] = node.position
		b["to"] = next
		b["hop"] = 1.0
		node.rotation.y = atan2(next.x - node.position.x, next.z - node.position.z)
	b["wait"] = _rng.randf_range(0.2, 0.5) if _rng.randf() < 0.3 else _rng.randf_range(1.5, 4.0)


## Stars on a big dome behind the island, and a pastel moon. The camera is
## orthographic, so they sit far below and around the island where it looks.
func _build_sky(rng: RandomNumberGenerator) -> void:
	var mats := []
	for c in STAR_COLORS:
		mats.append(PixelArt.glow(Color(c)))
	for k in 140:
		var a := rng.randf() * TAU
		var r := rng.randf_range(_village.island_radius + 6.0, 70.0)
		var size := 0.12 if rng.randf() < 0.8 else 0.24
		var m := PixelArt.box(Vector3.ONE * size, mats[rng.randi() % mats.size()], Vector3(cos(a) * r, rng.randf_range(-40.0, -6.0), sin(a) * r), 0.0)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		_stars.append({"node": m, "speed": rng.randf_range(0.6, 2.2), "phase": rng.randf() * TAU})
	# The moon: up and behind the island, as seen from the camera.
	var moon := Node3D.new()
	moon.position = Vector3(-26, 14, -30)
	add_child(moon)
	var disc := PixelArt.ball(3.2, PixelArt.glow(Color("#fff3d6")), Vector3.ZERO, 0.0, 10)
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	moon.add_child(disc)
	for spot in [Vector3(1.0, 0.8, 2.6), Vector3(-1.2, -0.6, 2.7), Vector3(0.4, -1.4, 2.6)]:
		var crater := PixelArt.ball(0.6, PixelArt.glow(Color("#e8dcc0")), spot, 0.0, 6)
		crater.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		moon.add_child(crater)
