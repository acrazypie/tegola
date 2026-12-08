extends Node3D
## A propeller robot. It wanders one roof and sometimes pries a slate loose.
## Three kinds, all coral with one red eye so they read as "the robots":
## Scuttler (small, quick, 1 hit), Pryer (regular), Bruiser (big, slow, tough).
## Tougher robots drop more scraps. They never hurt the player.

## Out of hit points, or fell off the roof. The game removes it and drops its scraps.
signal popped(robot)

const PixelArt = preload("res://src/world/pixel_art.gd")
const Tuning = preload("res://src/core/tuning.gd")
const SCUTTLER := 0
const PRYER := 1
const BRUISER := 2
const NAMES := ["Scuttler", "Pryer", "Bruiser"]
const BODY_COLORS := ["#ffb0a8", "#ff8fa3", "#e8708a"]
const SCALES := [0.75, 1.0, 1.3]

var building = null
var kind := PRYER
var hp := 2
## Scraps this robot drops when popped.
var scrap_value := 4
## "drop" (descending), "idle", "walk", "pry", "fall" or "gone".
var state := "idle"

var _game
var _t: Tuning
var _speed := 1.1
var _timer := 1.0
var _target := Vector3.ZERO
var _knock := Vector3.ZERO
var _vy := 0.0
var _flash := 0.0
var _hover := 0.0
var _pry_fx := 0.0
var _body_mat: ShaderMaterial
var _prop: Node3D
var _thruster: MeshInstance3D


## `game` must offer: particles, village, can_make_hole(b, x, z), robot_pried(b, at).
func setup(game, b, at: Vector3, drop: bool, tuning: Tuning, robot_kind: int) -> void:
	_game = game
	building = b
	_t = tuning
	kind = clampi(robot_kind, SCUTTLER, BRUISER)
	hp = tuning.robot_hp[kind]
	scrap_value = tuning.robot_scraps[kind]
	_speed = tuning.robot_speed[kind]
	_hover = randf() * TAU
	_build_model()
	scale = Vector3.ONE * SCALES[kind]
	state = "drop" if drop else "idle"
	_timer = randf_range(0.5, 1.5)
	position = Vector3(at.x, b.top + (12.0 if drop else 0.35), at.z)
	rotation.y = randf() * TAU


func display_name() -> String:
	return NAMES[kind]


func is_targetable() -> bool:
	return state != "drop" and state != "fall" and state != "gone"


## A bonk from someone standing at `from`: flash, get pushed away, maybe pop.
func hit(from: Vector3) -> void:
	if not is_targetable():
		return
	hp -= 1
	_flash = 0.14
	var away := Vector3(position.x - from.x, 0.0, position.z - from.z)
	if away.length() < 0.001:
		away = Vector3(0, 0, 1)
	# Bigger robots get pushed less.
	_knock = away.normalized() * _t.knockback / SCALES[kind]
	if state == "pry":
		state = "idle"
		_timer = 1.0
		rotation.x = 0.0
		rotation.z = 0.0
	if hp <= 0:
		state = "gone"
		popped.emit(self)


func _process(delta: float) -> void:
	if state == "gone":
		return
	var top: float = building.top
	_hover += delta * 3.0
	var base: float = top + 0.35 * SCALES[kind] + sin(_hover) * 0.06
	_prop.rotation.y += delta * (30.0 if state == "pry" else 16.0)
	_thruster.scale.y = randf_range(0.8, 1.3)
	_flash -= delta
	var f := 0.9 if _flash > 0.0 and not Settings.get_value("access/reduce_flashing") else 0.0
	_body_mat.set_shader_parameter("flash", Vector3(f, f, f))

	if state == "drop":
		position.y = maxf(base, position.y - delta * 3.5)
		rotation.y += delta
		if position.y <= base:
			state = "idle"
			_timer = 0.5
		return
	if state == "fall":
		_vy -= 16.0 * delta
		position += Vector3(_knock.x, _vy, _knock.z) * delta
		rotation.x += delta * 6.0
		if position.y < top - 3.0:
			state = "gone"
			popped.emit(self)
		return

	position.x += _knock.x * delta
	position.z += _knock.z * delta
	_knock *= pow(0.02, delta)
	var c: Vector3 = building.center
	var half: Vector2 = building.size / 2.0
	if absf(position.x - c.x) > half.x + 0.3 or absf(position.z - c.z) > half.y + 0.3:
		state = "fall"
		_vy = 2.0
		return
	position.y = base

	match state:
		"walk":
			var to := Vector2(_target.x - position.x, _target.z - position.z)
			var dist := to.length()
			if dist < 0.2:
				if randf() < _t.pry_chance and _game.can_make_hole(building, position.x, position.z):
					state = "pry"
					_timer = _t.pry_seconds
				else:
					state = "idle"
					_timer = randf_range(0.6, 2.0)
			else:
				var dir := to / dist
				position.x += dir.x * _speed * delta
				position.z += dir.y * _speed * delta
				rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.y), minf(1.0, delta * 6.0))
		"pry":
			_timer -= delta
			rotation.x = 0.35
			rotation.z = sin(_timer * 30.0) * 0.08
			_pry_fx -= delta
			if _pry_fx < 0.0:
				_pry_fx = 0.25
				_game.particles.burst(Vector3(position.x, top + 0.1, position.z), 2, [Color("#ffe066"), Color.WHITE], 1.2, 2.0)
			if _timer <= 0.0:
				rotation.x = 0.0
				rotation.z = 0.0
				_game.robot_pried(building, Vector3(position.x, top, position.z))
				state = "idle"
				_timer = 1.2
		"idle":
			rotation.x = 0.0
			rotation.z = 0.0
			_timer -= delta
			if _timer <= 0.0:
				var spot = _game.village.rand_spot(building, 1.1, 0.5, true)
				if spot != null:
					_target = spot
					state = "walk"
				else:
					_timer = 1.0


func _build_model() -> void:
	_body_mat = PixelArt.toon_unique(Color(BODY_COLORS[kind]))
	var head := PixelArt.toon(Color("#f4ecf7"))
	var dark := PixelArt.toon(Color("#4a4466"))
	var eye := PixelArt.glow(Color("#ff3b5c"))
	var body_w := 0.72 if kind == BRUISER else 0.6
	add_child(PixelArt.box(Vector3(body_w, 0.48, 0.48), _body_mat, Vector3(0, 0.24, 0), 0.04))
	add_child(PixelArt.ball(0.24, head, Vector3(0, 0.66, 0), 0.04, 10))
	if kind == BRUISER:
		# Two eyes and a red beacon: the one to watch out for.
		for x in [-0.08, 0.08]:
			add_child(PixelArt.box(Vector3(0.09, 0.09, 0.06), eye, Vector3(x, 0.68, 0.22), 0.0))
		add_child(PixelArt.box(Vector3(0.04, 0.22, 0.04), dark, Vector3(0.14, 0.96, 0), 0.0))
		add_child(PixelArt.box(Vector3.ONE * 0.08, eye, Vector3(0.14, 1.1, 0), 0.0))
	else:
		add_child(PixelArt.box(Vector3(0.14, 0.14, 0.06), eye, Vector3(0, 0.68, 0.22), 0.0))
	add_child(PixelArt.box(Vector3(0.06, 0.16, 0.06), dark, Vector3(0, 0.92, 0), 0.0))
	if kind != SCUTTLER:
		for a in [-0.38, 0.38]:
			var arm := PixelArt.box(Vector3(0.08, 0.3, 0.08), dark, Vector3(a * body_w / 0.6, 0.2, 0), 0.03)
			arm.rotation.z = a * 0.5
			add_child(arm)
	_thruster = PixelArt.cylinder(0.14, 0.0, 0.28, 6, PixelArt.glow(Color("#9ff0d1")), Vector3(0, -0.12, 0), 0.0)
	_thruster.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_thruster)
	_prop = Node3D.new()
	_prop.position.y = 1.0
	_prop.add_child(PixelArt.box(Vector3(0.62, 0.04, 0.1), dark, Vector3.ZERO, 0.03))
	add_child(_prop)
