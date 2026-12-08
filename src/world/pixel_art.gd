extends RefCounted
## The shared look of the diorama: ink materials (colours from Look), wobbly ink
## outlines and outlined primitive meshes. Everything is static and cached, so call freely.
## (The pixel textures below are kept only as keys for the old texture kinds.)

const Look = preload("res://src/world/look.gd")
const INK_SHADER: Shader = preload("res://assets/shaders/ink.gdshader")
const INK_LINE_SHADER: Shader = preload("res://assets/shaders/ink_line.gdshader")
const HOTSPOT_SHADER: Shader = preload("res://assets/shaders/hotspot.gdshader")
## One texture tile (32 px) covers this many world units: about 13 px per unit.
const TILE_UNITS := 2.4

static var _textures: Dictionary = {}
static var _materials: Dictionary = {}
static var _outline: ShaderMaterial = null
static var _hotspot: ShaderMaterial = null
static var _hotspot_dim: ShaderMaterial = null
static var _rng := RandomNumberGenerator.new()


## Returns a cached pixel texture: "slate", "brick", "wood", "grass", "dirt" or "door".
static func texture(kind: String) -> Texture2D:
	if _textures.has(kind):
		return _textures[kind]
	_rng.seed = hash(kind)
	var img: Image
	match kind:
		"slate":
			img = _slate()
		"brick":
			img = _brick()
		"wood":
			img = _wood()
		"grass":
			img = _grass()
		"dirt":
			img = _dirt()
		"door":
			img = _door()
		_:
			img = Image.create_empty(1, 1, false, Image.FORMAT_RGBA8)
			img.fill(Color.WHITE)
	var tex := ImageTexture.create_from_image(img)
	_textures[kind] = tex
	return tex


## Ink material. `side_kind` names the surface ("slate", "brick", "wood", "grass",
## "dirt", "door") and picks its colour from Look; `top_kind` does the same for upward
## faces only. Plain colours pass through, or get Look's recolour. Cached by its arguments.
static func toon(color: Color, side_kind: String = "", top_kind: String = "", scale: float = 1.0 / TILE_UNITS) -> ShaderMaterial:
	var key := "%s|%s|%s|%f" % [color.to_html(), side_kind, top_kind, scale]
	if _materials.has(key):
		return _materials[key]
	var m := ShaderMaterial.new()
	m.shader = INK_SHADER
	Look.dress(m, color, side_kind, top_kind)
	_materials[key] = m
	return m


## A fresh (uncached) flat toon material, for things that tween or flash on their own.
static func toon_unique(color: Color) -> ShaderMaterial:
	return toon(color).duplicate() as ShaderMaterial


## Unshaded flat colour: glowing windows, markers, particles, eyes.
static func glow(color: Color) -> StandardMaterial3D:
	var key := "glow|" + color.to_html()
	if _materials.has(key):
		return _materials[key]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color
	_materials[key] = m
	return m


## The flashing yellow material shared by every broken roof (bright = the marker).
static func hotspot_material(bright: bool = false) -> ShaderMaterial:
	if _hotspot == null:
		_hotspot = ShaderMaterial.new()
		_hotspot.shader = HOTSPOT_SHADER
		_hotspot.set_shader_parameter("base_color", Color("#2a2440"))
		_hotspot.set_shader_parameter("flash_color", Color("#ffe066"))
		_hotspot_dim = ShaderMaterial.new()
		_hotspot_dim.shader = HOTSPOT_SHADER
		_hotspot_dim.set_shader_parameter("base_color", Color("#c9a83a"))
		_hotspot_dim.set_shader_parameter("flash_color", Color("#fff3b0"))
	return _hotspot_dim if bright else _hotspot


## Turns the hot-spot pulse on, or into a steady glow (Reduce flashing).
static func set_hotspot_flashing(on: bool) -> void:
	hotspot_material()
	for m in [_hotspot, _hotspot_dim]:
		m.set_shader_parameter("speed", 5.0 if on else 0.0)


static func outline_material() -> ShaderMaterial:
	if _outline == null:
		_outline = ShaderMaterial.new()
		_outline.shader = INK_LINE_SHADER
		_outline.set_shader_parameter("color", Look.c("ink"))
		_outline.set_shader_parameter("width", Look.current["line"])
		_outline.set_shader_parameter("wobble", Look.current["wobble"])
	return _outline


## A box mesh with an optional outline `outline` units thick (0 for none).
static func box(size: Vector3, mat: Material, pos: Vector3 = Vector3.ZERO, outline: float = 0.055) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _instance(mesh, mat, pos, size, outline)


## A cylinder (or cone, with one radius at 0).
static func cylinder(top: float, bottom: float, height: float, segments: int, mat: Material, pos: Vector3 = Vector3.ZERO, outline: float = 0.055) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = segments
	mesh.rings = 1
	var r := maxf(top, bottom)
	return _instance(mesh, mat, pos, Vector3(r * 2.0, height, r * 2.0), outline)


## A low-poly ball; few segments give the chunky faceted look of the trees.
static func ball(radius: float, mat: Material, pos: Vector3 = Vector3.ZERO, outline: float = 0.055, segments: int = 8) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = segments
	mesh.rings = maxi(2, segments / 2)
	return _instance(mesh, mat, pos, Vector3.ONE * radius * 2.0, outline)


static func _instance(mesh: Mesh, mat: Material, pos: Vector3, size: Vector3, outline: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	if outline > 0.0:
		var o := MeshInstance3D.new()
		o.mesh = mesh
		o.material_override = outline_material()
		o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		o.scale = Vector3(
			(size.x + 2.0 * outline) / maxf(size.x, 0.01),
			(size.y + 2.0 * outline) / maxf(size.y, 0.01),
			(size.z + 2.0 * outline) / maxf(size.z, 0.01))
		mi.add_child(o)
	return mi


# ---------- pixel textures (32 px = one tile) ----------

static func _new_image(n: int, base: String) -> Image:
	var img := Image.create_empty(n, n, false, Image.FORMAT_RGBA8)
	img.fill(Color(base))
	return img


static func _rect(img: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	for yy in range(maxi(y, 0), mini(y + h, img.get_height())):
		for xx in range(maxi(x, 0), mini(x + w, img.get_width())):
			img.set_pixel(xx, yy, c)


static func _pick(colors: Array) -> Color:
	return Color(colors[_rng.randi() % colors.size()])


static func _slate() -> Image:
	var img := _new_image(32, "#3a3f6e")
	for r in 4:
		for k in range(-1, 4):
			var x := k * 8 + (r % 2) * 4
			var y := r * 8
			_rect(img, x + 1, y + 1, 7, 6, _pick(["#7f8fd6", "#8a9ae0", "#7484c9"]))
			_rect(img, x + 1, y + 1, 6, 1, Color("#a9b7f2"))
			_rect(img, x + 2, y + 6, 6, 1, Color("#5d69a8"))
	return img


static func _brick() -> Image:
	var img := _new_image(32, "#5a4a6e")
	for r in 8:
		for k in range(-1, 4):
			var x := k * 8 + (r % 2) * 4
			var y := r * 4
			_rect(img, x + 1, y + 1, 7, 3, _pick(["#b89ac2", "#c4a6cc", "#ab8db6"]))
			_rect(img, x + 1, y + 1, 6, 1, Color("#d8c0de"))
	return img


static func _wood() -> Image:
	var img := _new_image(32, "#8a6a7e")
	for y in range(0, 32, 4):
		_rect(img, 0, y + 3, 32, 1, Color("#6e5266"))
		_rect(img, 0, y, 32, 1, Color("#a88aa0"))
	for i in 6:
		_rect(img, _rng.randi_range(0, 31), _rng.randi_range(0, 7) * 4 + 1, 1, 2, Color("#6e5266"))
	return img


static func _grass() -> Image:
	var img := _new_image(32, "#5f9e94")
	for i in 90:
		var c := _pick(["#78b8ab", "#4e8479", "#6aa99d", "#78b8ab", "#8fd0c0"])
		_rect(img, _rng.randi_range(0, 31), _rng.randi_range(0, 31), 1, _rng.randi_range(1, 2), c)
	return img


static func _dirt() -> Image:
	var img := _new_image(32, "#6e5a78")
	for i in 120:
		var c := _pick(["#5a4864", "#83709a", "#4a3a54"])
		_rect(img, _rng.randi_range(0, 31), _rng.randi_range(0, 31), _rng.randi_range(1, 2), 1, c)
	return img


static func _door() -> Image:
	var img := _new_image(16, "#7fc9b8")
	for x in range(0, 16, 4):
		_rect(img, x, 0, 1, 16, Color("#5aa597"))
		_rect(img, x + 1, 0, 1, 16, Color("#a6e6d6"))
	_rect(img, 0, 3, 16, 2, Color("#4a4466"))
	_rect(img, 0, 11, 16, 2, Color("#4a4466"))
	return img
