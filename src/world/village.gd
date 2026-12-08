extends Node3D
## Builds the floating autumn island and its cottages, and answers the
## "can I stand here / is this blocked" questions the roofer and robots ask.

const PixelArt = preload("res://src/world/pixel_art.gd")
const Tuning = preload("res://src/core/tuning.gd")
const Crate = preload("res://src/gameplay/crate.gd")


## One cottage. Its flat slate roof (`top`) is what everyone walks on.
class Building extends RefCounted:
	var center := Vector3.ZERO
	## Roof slab footprint (x = width, y = depth).
	var size := Vector2.ZERO
	var top := 0.0
	## Spots taken on the roof: {x, z, r, deco}. Decor never moves; holes and patches come and go.
	var occupied: Array = []


var buildings: Array = []
var chimneys: Array[Vector3] = []
## Breakable crates on the roofs (scrap sources).
var crates: Array = []
## {pos: Vector3, scale: float} per tree, for falling leaves.
var trees: Array[Dictionary] = []
var island_radius := 19.0

var _boxes: Array[Dictionary] = []
var _rng: RandomNumberGenerator
var _t: Tuning


## Builds everything. Call once, before anything queries the village.
func build(rng: RandomNumberGenerator, tuning: Tuning) -> void:
	_rng = rng
	_t = tuning
	island_radius = tuning.island_radius
	_build_island()
	_build_houses()
	_build_trees()
	_build_fence()
	_build_well_and_flowers()


## The middle cottage, where the game starts.
func home() -> Building:
	return buildings[4]


## Highest surface under (x, z) that someone with feet at `feet` can step onto.
## Returns [height, Building or null]; height 0 is the grass.
func ground_at(x: float, z: float, feet: float, step: float) -> Array:
	var g := 0.0
	var b: Building = null
	for o in _boxes:
		if x > o["x0"] and x < o["x1"] and z > o["z0"] and z < o["z1"]:
			var top: float = o["top"]
			if top <= feet + step and top > g:
				g = top
				b = o["b"]
	return [g, b]


## True when a body of `radius` at (x, z) would walk into something too tall to step onto.
func blocked(x: float, z: float, feet: float, radius: float, step: float) -> bool:
	for o in _boxes:
		var top: float = o["top"]
		if top > feet + step and x > o["x0"] - radius and x < o["x1"] + radius and z > o["z0"] - radius and z < o["z1"] + radius:
			return true
	return false


## True when a circle of radius `r` at (x, z) on the roof of `b` is free.
func spot_ok(b: Building, x: float, z: float, r: float, deco_only: bool = false) -> bool:
	for o in b.occupied:
		if deco_only and not o["deco"]:
			continue
		if Vector2(float(o["x"]) - x, float(o["z"]) - z).length() < float(o["r"]) + r:
			return false
	return true


## A random free spot on the roof of `b`, kept `margin` from the edges; null if none found.
func rand_spot(b: Building, margin: float, r: float, deco_only: bool = false) -> Variant:
	for k in 40:
		var x := _rng.randf_range(b.center.x - b.size.x / 2.0 + margin, b.center.x + b.size.x / 2.0 - margin)
		var z := _rng.randf_range(b.center.z - b.size.y / 2.0 + margin, b.center.z + b.size.y / 2.0 - margin)
		if spot_ok(b, x, z, r, deco_only):
			return Vector3(x, b.top, z)
	return null


## True for open grass: on the island and clear of every cottage.
func on_ground(x: float, z: float) -> bool:
	if Vector2(x, z).length() > island_radius - 1.5:
		return false
	for o in _boxes:
		if x > o["x0"] - 0.8 and x < o["x1"] + 0.8 and z > o["z0"] - 0.8 and z < o["z1"] + 0.8:
			return false
	return true


func _add_box(x: float, z: float, w: float, d: float, top: float, b: Building) -> void:
	_boxes.append({"x0": x - w / 2.0, "x1": x + w / 2.0, "z0": z - d / 2.0, "z1": z + d / 2.0, "top": top, "b": b})


func _add(node: Node3D) -> Node3D:
	add_child(node)
	return node


func _no_shadow(node: MeshInstance3D) -> MeshInstance3D:
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


# ---------- island ----------

func _build_island() -> void:
	var r := island_radius
	_add(_no_shadow(PixelArt.cylinder(r, r - 0.4, 0.8, 16, PixelArt.toon(Color.WHITE, "dirt", "grass"), Vector3(0, -0.4, 0), 0.08)))
	_add(PixelArt.cylinder(r - 0.4, 0.4, 9.0, 16, PixelArt.toon(Color.WHITE, "dirt"), Vector3(0, -5.3, 0), 0.08))
	var root_mat := PixelArt.toon(Color("#4a3a54"))
	for k in 10:
		var a := _rng.randf() * TAU
		var d := _rng.randf_range(6.0, 13.0)
		var h := _rng.randf_range(2.0, 4.0)
		_add(PixelArt.cylinder(_rng.randf_range(0.4, 0.9), 0.02, h, 5, root_mat, Vector3(cos(a) * d, -9.0 - h / 2.0 + d * 0.25, sin(a) * d), 0.0))


# ---------- cottages ----------

func _build_houses() -> void:
	var brick := PixelArt.toon(Color.WHITE, "brick")
	var wood := PixelArt.toon(Color.WHITE, "wood")
	var roof := PixelArt.toon(Color.WHITE, "wood", "slate")
	var door := PixelArt.toon(Color.WHITE, "door", "", 1.0)
	var cap := PixelArt.toon(Color("#4a4466"))
	var pot := PixelArt.toon(Color("#a87a9e"))
	var leaf := PixelArt.toon(Color("#6aa99d"))
	var lamp := PixelArt.glow(Color("#ffd9a0"))
	var flowers := [PixelArt.glow(Color("#ff9fb8")), PixelArt.glow(Color("#ffe38a")), PixelArt.glow(Color("#c9b8ff"))]
	var sp := _t.grid_spacing
	for i in range(-1, 2):
		for j in range(-1, 2):
			var mid := i == 0 and j == 0
			var w := _rng.randf_range(_t.house_size_min, _t.house_size_max)
			var d := _rng.randf_range(_t.house_size_min, _t.house_size_max)
			var h := 3.6 if mid else _t.house_height_min + _rng.randf() * _t.house_height_variation
			var x := i * sp + _rng.randf_range(-0.2, 0.2)
			var z := j * sp + _rng.randf_range(-0.2, 0.2)
			var t := h + 0.35
			var b := Building.new()
			b.center = Vector3(x, 0, z)
			b.size = Vector2(w + 0.6, d + 0.6)
			b.top = t
			buildings.append(b)
			_add_box(x, z, w + 0.6, d + 0.6, t, b)

			# walls, corner posts, beam, slate roof slab and its wooden lip
			_add(PixelArt.box(Vector3(w, h, d), brick, Vector3(x, h / 2.0, z)))
			for c in [Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(-1, -1)]:
				_add(PixelArt.box(Vector3(0.4, h, 0.4), wood, Vector3(x + c.x * (w / 2.0 - 0.1), h / 2.0, z + c.y * (d / 2.0 - 0.1)), 0.0))
			_add(PixelArt.box(Vector3(w + 0.12, 0.3, d + 0.12), wood, Vector3(x, h - 0.15, z), 0.0))
			_add(PixelArt.box(Vector3(w + 0.6, 0.35, d + 0.6), roof, Vector3(x, h + 0.175, z)))
			for lip in [Vector4(0, d / 2.0 + 0.3, w + 0.8, 0.22), Vector4(0, -d / 2.0 - 0.3, w + 0.8, 0.22), Vector4(w / 2.0 + 0.3, 0, 0.22, d + 0.8), Vector4(-w / 2.0 - 0.3, 0, 0.22, d + 0.8)]:
				_add(PixelArt.box(Vector3(lip.z, 0.2, lip.w), wood, Vector3(x + lip.x, t + 0.04, z + lip.y), 0.0))

			# arched door on the front, lit windows with flower boxes on the side
			var dx := x + _rng.randf_range(-w / 4.0, w / 4.0)
			_add(PixelArt.box(Vector3(1.2, 1.8, 0.1), wood, Vector3(dx, 0.9, z + d / 2.0 + 0.02), 0.0))
			_add(PixelArt.box(Vector3(0.9, 1.5, 0.12), door, Vector3(dx, 0.75, z + d / 2.0 + 0.06), 0.04))
			for off in [-w / 4.0, w / 4.0]:
				if _rng.randf() < 0.8:
					var wz: float = z + off
					var wy := h * 0.55
					_add(PixelArt.box(Vector3(0.1, 1.0, 0.9), wood, Vector3(x + w / 2.0 + 0.03, wy, wz), 0.0))
					_add(PixelArt.box(Vector3(0.12, 0.75, 0.62), lamp, Vector3(x + w / 2.0 + 0.06, wy, wz), 0.0))
					_add(PixelArt.box(Vector3(0.3, 0.22, 1.0), wood, Vector3(x + w / 2.0 + 0.15, wy - 0.55, wz), 0.0))
					for k in 4:
						_add(_no_shadow(PixelArt.box(Vector3.ONE * 0.14, flowers[_rng.randi() % 3], Vector3(x + w / 2.0 + 0.18, wy - 0.38, wz - 0.36 + k * 0.24), 0.0)))

			# roof decor in shuffled corners: chimney, then a tower or a crate, then a plant
			var corners := [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]
			for k in range(corners.size() - 1, 0, -1):
				var s := _rng.randi_range(0, k)
				var tmp: Vector2 = corners[k]
				corners[k] = corners[s]
				corners[s] = tmp
			var c0: Vector2 = corners[0]
			var c1: Vector2 = corners[1]
			var c2: Vector2 = corners[2]
			var c3: Vector2 = corners[3]
			var inset := Vector2(w / 2.0 - 1.1, d / 2.0 - 1.1)

			var chim := Vector3(x + c0.x * inset.x, t, z + c0.y * inset.y)
			_add(PixelArt.box(Vector3(0.8, 1.3, 0.8), brick, chim + Vector3(0, 0.65, 0)))
			_add(PixelArt.cylinder(0.22, 0.26, 0.35, 8, cap, chim + Vector3(0, 1.45, 0)))
			_add_box(chim.x, chim.z, 0.9, 0.9, t + 1.3, b)
			b.occupied.append({"x": chim.x, "z": chim.z, "r": 1.0, "deco": true})
			chimneys.append(chim + Vector3(0, 1.65, 0))

			if _rng.randf() < 0.35:
				var tx := x + c1.x * (w / 2.0 + 0.2)
				var tz := z + c1.y * (d / 2.0 + 0.2)
				var th := t + 1.3
				_add(PixelArt.cylinder(1.3, 1.3, th, 12, brick, Vector3(tx, th / 2.0, tz)))
				_add(PixelArt.cylinder(1.5, 1.5, 0.25, 12, wood, Vector3(tx, th + 0.12, tz)))
				_add(PixelArt.box(Vector3(0.6, 0.7, 0.6), lamp, Vector3(tx + c1.x * 0.95, th - 1.1, tz + c1.y * 0.95), 0.0))
				_add_box(tx, tz, 2.6, 2.6, th + 0.25, b)
				b.occupied.append({"x": tx, "z": tz, "r": 2.0, "deco": true})
			else:
				var crate = Crate.new()
				_add(crate)
				crate.setup(b, Vector3(x + c1.x * inset.x, t, z + c1.y * inset.y), _t)
				crates.append(crate)
				b.occupied.append({"x": crate.position.x, "z": crate.position.z, "r": 0.9, "deco": true})

			var pl := Vector3(x + c2.x * inset.x, t, z + c2.y * inset.y)
			_add(PixelArt.cylinder(0.28, 0.22, 0.38, 8, pot, pl + Vector3(0, 0.19, 0)))
			_add(PixelArt.ball(0.4, leaf, pl + Vector3(0, 0.6, 0), 0.055, 5))
			b.occupied.append({"x": pl.x, "z": pl.z, "r": 0.7, "deco": true})

			# a lantern on every roof: the night lighting the scene leans on
			var ln := Vector3(x + c3.x * inset.x, t, z + c3.y * inset.y)
			_add(PixelArt.box(Vector3(0.12, 1.1, 0.12), wood, ln + Vector3(0, 0.55, 0), 0.03))
			_add(PixelArt.box(Vector3(0.3, 0.34, 0.3), lamp, ln + Vector3(0, 1.25, 0), 0.04))
			var light := OmniLight3D.new()
			light.light_color = Color("#ffcf9e")
			light.light_energy = 1.1
			light.omni_range = 5.5
			light.position = ln + Vector3(0, 1.5, 0)
			add_child(light)
			b.occupied.append({"x": ln.x, "z": ln.z, "r": 0.6, "deco": true})


# ---------- ground life: trees, fence, well, flowers ----------

func _build_trees() -> void:
	var trunk := PixelArt.toon(Color("#6e5266"))
	var foliage := [PixelArt.toon(Color("#f5a9c8")), PixelArt.toon(Color("#f7c4d8")), PixelArt.toon(Color("#e58fb5")), PixelArt.toon(Color("#ffd1e3"))]
	for k in 9:
		var a := k / 9.0 * TAU + _rng.randf_range(-0.15, 0.15)
		var r := _rng.randf_range(14.5, 16.5)
		var p := Vector3(cos(a) * r, 0, sin(a) * r)
		var s := _rng.randf_range(0.8, 1.15)
		var g := Node3D.new()
		g.position = p
		g.scale = Vector3.ONE * s
		_add(g)
		g.add_child(PixelArt.cylinder(0.35, 0.55, 2.4, 6, trunk, Vector3(0, 1.2, 0)))
		for q in 3:
			var root := PixelArt.box(Vector3(0.3, 0.25, 0.9), trunk, Vector3(cos(q * 2.1) * 0.45, 0.12, -sin(q * 2.1) * 0.45), 0.0)
			root.rotation.y = q * 2.1
			g.add_child(root)
		for q in 6:
			var pos := Vector3(_rng.randf_range(-1, 1), _rng.randf_range(2.5, 3.8), _rng.randf_range(-1, 1))
			g.add_child(PixelArt.ball(_rng.randf_range(0.9, 1.4), foliage[_rng.randi() % foliage.size()], pos, 0.06, 6))
		trees.append({"pos": p, "scale": s})


func _build_fence() -> void:
	var wood := PixelArt.toon(Color.WHITE, "wood")
	var r := island_radius - 1.4
	for k in 14:
		var a := -0.6 + k * 0.13
		_add(PixelArt.box(Vector3(0.3, 1.0, 0.3), wood, Vector3(cos(a) * r, 0.5, sin(a) * r)))
		if k < 13:
			var a2 := a + 0.065
			var rail := PixelArt.box(Vector3(0.18, 0.18, 2.3), wood, Vector3(cos(a2) * r, 0.7, sin(a2) * r), 0.0)
			rail.rotation.y = -a2
			_add(rail)


func _build_well_and_flowers() -> void:
	var well := Vector3(-3.6, 0, 12.6)
	_add(PixelArt.cylinder(0.9, 0.75, 1.0, 12, PixelArt.toon(Color("#6a8fa0")), well + Vector3(0, 0.5, 0)))
	_add(PixelArt.cylinder(0.7, 0.7, 0.05, 12, PixelArt.glow(Color("#12142a")), well + Vector3(0, 1.01, 0), 0.0))
	var mats := [PixelArt.glow(Color("#ff9fb8")), PixelArt.glow(Color("#ffe38a")), PixelArt.glow(Color("#c9b8ff")), PixelArt.toon(Color("#6aa99d"))]
	for k in 80:
		var a := _rng.randf() * TAU
		var r := _rng.randf_range(2.0, island_radius - 1.0)
		var x := cos(a) * r
		var z := sin(a) * r
		if on_ground(x, z):
			_add(_no_shadow(PixelArt.box(Vector3.ONE * 0.12, mats[_rng.randi() % mats.size()], Vector3(x, 0.06, z), 0.0)))
