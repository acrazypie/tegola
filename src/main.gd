extends Node
## Tegola: a chill isometric game set on a sleepy village at night, drawn in ink.
## You are the wrench: bonk robots and smash crates for scraps, then hold the
## button on a flashing broken roof to fix it with those scraps.
## The 3D village renders at full resolution inside GameView, with a paper overlay
## multiplied over it; the menus and HUD render on top.

const Tuning = preload("res://src/core/tuning.gd")
const PixelArt = preload("res://src/world/pixel_art.gd")
const Look = preload("res://src/world/look.gd")
const PAPER_SHADER: Shader = preload("res://assets/shaders/paper.gdshader")
const Seasons = preload("res://src/world/seasons.gd")
const Dressing = preload("res://src/world/dressing.gd")
const RoofHole = preload("res://src/gameplay/roof_hole.gd")
const Robot = preload("res://src/actors/robot.gd")
const Scrap = preload("res://src/gameplay/scrap.gd")
const Crate = preload("res://src/gameplay/crate.gd")
const StartScreen = preload("res://src/ui/start_screen.gd")
const PauseMenu = preload("res://src/ui/pause_menu.gd")
const SettingsScreen = preload("res://src/ui/settings_screen.gd")
const TUNING_PATH := "res://assets/data/tuning.tres"
const FIX_LINES := ["Good as new.", "Snug and dry.", "Nice slate!", "Tidy.", "Lovely."]
const BONK_LINES := ["Bonk!", "Off you go.", "Recycled.", "Shoo!"]
const PATCH_FRESH := Color("#a6f0d8")
const PATCH_SETTLED := Color("#c8674a")  # Look "slate": terracotta tegole
const SCRAP_COLORS := [Color("#c58cff"), Color("#f0dcff"), Color("#9a6bff")]
## Ground directions that read as screen-right and screen-up from the camera.
const SCREEN_RIGHT := Vector3(0.70710678, 0.0, -0.70710678)
const SCREEN_UP := Vector3(-0.70710678, 0.0, -0.70710678)
## Bonks push robots away from the viewer, into the scene.
const PUSH_DIR := Vector3(-0.70710678, 0.0, -0.70710678)

enum State { TITLE, PLAYING, PAUSED }

@onready var game_view: SubViewportContainer = $GameView
@onready var world: SubViewport = $GameView/World
@onready var village = $GameView/World/Village
@onready var iso_camera = $GameView/World/IsoCamera
@onready var particles = $GameView/World/Particles
@onready var ambient = $GameView/World/AmbientLife
@onready var sun: DirectionalLight3D = $GameView/World/Sun
@onready var chiptune = $Chiptune
@onready var hud = $Hud
@onready var hammer = $HammerCursor
@onready var menus: CanvasLayer = $Menus

var tuning: Tuning
var rng := RandomNumberGenerator.new()
var holes: Array = []
var robots: Array = []
var fixed_count := 0
var bonked_count := 0
## Scraps in the pocket. Repairs use them up; they reset every game.
var scraps := 0
var scrap_bits: Array = []
var state := State.TITLE

var _start_screen
var _pause_menu
var _settings_screen
var _settings_return := State.TITLE
var _focus := Vector3.ZERO
var _zoom := 0
## Screen pixels per old game-view pixel. Zoom levels and pick radii are tuned in
## game-view pixels, so they are scaled by this ("Village size" setting).
var _view_scale := 4.0
## Which of the five villages this run is, and the season it is dressed for.
var village_name := "terraces"
var season_name := "summer"
var dressing
var _dragging := false
var _mouse_inside := true
var _cooldown := 0.0
var _spawn_timer := 0.0
var _time := 0.0
var _ring: MeshInstance3D
var _sin_elevation := 0.5
## The broken roof the wrench is being held on, or null.
var _holding = null
var _tick := 0.0


func _ready() -> void:
	rng.randomize()
	tuning = load(TUNING_PATH) as Tuning
	if tuning == null:
		push_warning("Tegola: %s missing, using default tuning." % TUNING_PATH)
		tuning = Tuning.new()
	# The "sun" is the moon: a cool, low light from the upper left.
	sun.look_at_from_position(Vector3(-14, 20, 8), Vector3.ZERO, Vector3.UP)
	# Pick the village and the time of year first: colours and layout depend on them.
	village_name = _pick_village()
	season_name = _pick_season()
	Look.set_season(season_name)
	Dressing.tune(tuning, village_name)
	Look.apply_environment($GameView/World/WorldEnvironment.environment, sun)
	# Paper goes right after the 3D view, so the HUD and menus stay crisp above it.
	var paper := Look.paper_overlay(PAPER_SHADER)
	add_child(paper)
	move_child(paper, game_view.get_index() + 1)
	# Ground distances along screen-up are foreshortened by the camera's elevation.
	_sin_elevation = Vector3(1.0, 0.75, 1.0).normalized().y

	village.build(rng, tuning)
	ambient.setup(village, particles, rng)
	dressing = Dressing.new()
	dressing.name = "Dressing"
	world.add_child(dressing)
	dressing.build(self, village_name, season_name, rng.randi())
	_zoom = clampi(tuning.default_zoom, 0, tuning.zoom_levels.size() - 1)
	_apply_zoom()
	iso_camera.sharpness = tuning.follow_sharpness
	_focus = Vector3(0, village.home().top, 0)
	iso_camera.snap_to(_focus)
	_ring = _make_ring()
	world.add_child(_ring)

	menus.process_mode = Node.PROCESS_MODE_ALWAYS
	menus.layer = 20
	_start_screen = StartScreen.new()
	_pause_menu = PauseMenu.new()
	_settings_screen = SettingsScreen.new()
	for screen in [_start_screen, _pause_menu, _settings_screen]:
		screen.visible = false
		menus.add_child(screen)
	_start_screen.set_place("%s · %s" % [Dressing.VARIANT_NAMES[village_name], Seasons.NAMES[season_name]])
	_start_screen.play_pressed.connect(_start_game)
	_start_screen.settings_pressed.connect(_open_settings)
	_start_screen.quit_pressed.connect(_quit)
	_pause_menu.resume_pressed.connect(_resume)
	_pause_menu.settings_pressed.connect(_open_settings)
	_pause_menu.title_pressed.connect(_back_to_title)
	_pause_menu.quit_pressed.connect(_quit)
	_settings_screen.back_pressed.connect(_close_settings)
	hud.pause_pressed.connect(_pause)

	Settings.changed.connect(_on_setting_changed)
	_on_setting_changed("*")
	scraps = tuning.start_scraps
	_seed_world()
	_refresh_hud()
	chiptune.active = true
	_start_screen.open()


func _process(delta: float) -> void:
	_time += delta
	_cooldown -= delta
	var reduce_motion: bool = Settings.get_value("access/reduce_motion")
	if state == State.TITLE:
		if not reduce_motion:
			_focus = Vector3(cos(_time * 0.05) * 6.0, village.home().top, sin(_time * 0.05) * 6.0)
	elif state == State.PLAYING:
		_pan_with_keys_and_edges(delta)
		_spawn_timer -= delta
		if _spawn_timer <= 0.0:
			_spawn_timer = rng.randf_range(tuning.spawn_interval_min, tuning.spawn_interval_max)
			if robots.size() < tuning.max_robots:
				_spawn_robot_anywhere(true)
	var target = _pick() if state == State.PLAYING and not _dragging else null
	if state == State.PLAYING:
		_update_hold(target, delta)
		_sweep_scraps()
	_update_tag(target)
	hammer.set_hovering(target != null)
	_ring.visible = target != null
	if target != null:
		var p: Vector3 = target.position
		_ring.position = Vector3(p.x, target.building.top + 0.04, p.z)
		_ring.rotation.y += delta
	if reduce_motion:
		iso_camera.snap_to(_focus)
	else:
		iso_camera.follow(_focus, delta)


func _unhandled_input(event: InputEvent) -> void:
	if state != State.PLAYING:
		return
	if event.is_action_pressed("pause"):
		_pause()
	elif event.is_action_pressed("swing"):
		_swing()
	elif event.is_action_pressed("pan_drag"):
		_dragging = true
	elif event.is_action_released("pan_drag"):
		_dragging = false
	elif event.is_action_pressed("zoom_in"):
		_set_zoom(_zoom + 1)
	elif event.is_action_pressed("zoom_out"):
		_set_zoom(_zoom - 1)
	elif event is InputEventMouseMotion and _dragging:
		var motion := event as InputEventMouseMotion
		var upp: float = iso_camera.size / get_viewport().get_visible_rect().size.y
		_focus -= SCREEN_RIGHT * motion.relative.x * upp
		_focus += SCREEN_UP * motion.relative.y * upp / _sin_elevation
		_clamp_focus()
	else:
		return
	get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_MOUSE_ENTER:
			_mouse_inside = true
		NOTIFICATION_WM_MOUSE_EXIT:
			_mouse_inside = false
		NOTIFICATION_APPLICATION_FOCUS_OUT:
			if Settings.get_value("controls/pause_unfocused"):
				_pause()


# ---------- camera ----------

func _pan_with_keys_and_edges(delta: float) -> void:
	var input := Input.get_vector("pan_left", "pan_right", "pan_up", "pan_down")
	if Settings.get_value("controls/edge_scroll") and _mouse_inside and not _dragging:
		var mouse := get_viewport().get_mouse_position()
		var view_size := get_viewport().get_visible_rect().size
		var m := tuning.edge_scroll_margin
		if mouse.x <= m:
			input.x -= 1.0
		elif mouse.x >= view_size.x - m:
			input.x += 1.0
		if mouse.y <= m:
			input.y -= 1.0
		elif mouse.y >= view_size.y - m:
			input.y += 1.0
	input = input.limit_length(1.0)
	if input == Vector2.ZERO:
		return
	var speed := lerpf(tuning.pan_speed_min, tuning.pan_speed_max, float(Settings.get_value("controls/pan_speed")) / 100.0)
	var zoom_factor: float = tuning.zoom_levels[tuning.default_zoom] * _view_scale / iso_camera.pixels_per_unit
	_focus += (SCREEN_RIGHT * input.x - SCREEN_UP * input.y / _sin_elevation) * speed * zoom_factor * delta
	_clamp_focus()


func _clamp_focus() -> void:
	var flat := Vector2(_focus.x, _focus.z).limit_length(tuning.camera_bounds)
	_focus.x = flat.x
	_focus.z = flat.y


## The village from Settings, or a random one ("Surprise me").
func _pick_village() -> String:
	var i := int(Settings.get_value("world/village"))
	if i <= 0 or i > Dressing.VARIANTS.size():
		return Dressing.VARIANTS[rng.randi() % Dressing.VARIANTS.size()]
	return Dressing.VARIANTS[i - 1]


## The season from Settings, or today's from the calendar ("Follow the calendar").
func _pick_season() -> String:
	var i := int(Settings.get_value("world/season"))
	if i <= 0 or i > Seasons.ALL.size():
		return Seasons.today()
	return Seasons.ALL[i - 1]


func _set_zoom(index: int) -> void:
	_zoom = clampi(index, 0, tuning.zoom_levels.size() - 1)
	_apply_zoom()


func _apply_zoom() -> void:
	iso_camera.pixels_per_unit = tuning.zoom_levels[_zoom] * _view_scale


# ---------- the hammer ----------

## The robot, crate or broken roof under the mouse pointer, or null. Picks on screen, in
## screen pixels, so it matches exactly what the player sees.
func _pick():
	var mouse := game_view.get_local_mouse_position() / float(game_view.stretch_shrink)
	var zoom_scale: float = iso_camera.pixels_per_unit / tuning.zoom_levels[tuning.default_zoom]
	var best = null
	var best_d := INF
	for r in robots:
		if not r.is_targetable():
			continue
		var sp: Vector2 = iso_camera.unproject_position(r.position + Vector3(0, 0.45, 0))
		var dr := sp.distance_to(mouse) - 3.0
		if dr < tuning.robot_pick_radius * zoom_scale and dr < best_d:
			best_d = dr
			best = r
	for c in village.crates:
		if not c.alive:
			continue
		var sc: Vector2 = iso_camera.unproject_position(c.position + Vector3(0, 0.35, 0))
		var dc := sc.distance_to(mouse)
		if dc < tuning.crate_pick_radius * zoom_scale and dc < best_d:
			best_d = dc
			best = c
	for h in holes:
		var on_hole: Vector2 = iso_camera.unproject_position(h.position)
		var on_marker: Vector2 = iso_camera.unproject_position(h.position + Vector3(0, 1.5, 0))
		var dh := minf(on_hole.distance_to(mouse), on_marker.distance_to(mouse))
		if dh < tuning.hole_pick_radius * zoom_scale and dh < best_d:
			best_d = dh
			best = h
	return best


func _swing() -> void:
	if _cooldown > 0.0:
		return
	_cooldown = tuning.swing_cooldown
	hammer.swing()
	var target = _pick()
	if target == null:
		chiptune.play("whoosh")
	elif target is RoofHole:
		# Broken roofs are fixed by holding, not tapping (see _update_hold).
		if scraps >= tuning.fix_cost:
			_holding = target
			_tick = 0.0
		else:
			chiptune.play("whoosh")
			hud.toast("Need %d scraps. Bonk robots or smash crates." % tuning.fix_cost)
	elif target is Crate:
		chiptune.play("tok")
		particles.burst(target.position + Vector3(0, 0.4, 0), 5, [Color("#a88aa0"), Color("#6e5266")], 1.5, 2.5)
		if target.hit():
			chiptune.play("crack")
			particles.burst(target.position + Vector3(0, 0.4, 0), 14, [Color("#a88aa0"), Color("#d8c0de"), Color("#6e5266")], 2.5, 3.5)
			_drop_scraps(target.building, target.position, tuning.crate_scraps)
	else:
		chiptune.play("bonk")
		particles.burst(target.position + Vector3(0, 0.6, 0), 6, [Color("#ffe066"), Color.WHITE], 2.0, 3.0)
		target.hit(target.position - PUSH_DIR)


## Holding the button on a broken roof fills its repair; letting go or moving
## off it starts over. A full repair uses up scraps and patches the roof.
func _update_hold(target, delta: float) -> void:
	if _holding == null:
		return
	if not is_instance_valid(_holding) or target != _holding or not Input.is_action_pressed("swing") or scraps < tuning.fix_cost:
		if is_instance_valid(_holding):
			_holding.progress = 0.0
		_holding = null
		return
	_holding.progress = minf(1.0, _holding.progress + delta / tuning.fix_hold_seconds)
	_tick -= delta
	if _tick <= 0.0:
		_tick = 0.22
		chiptune.play("tok")
		hammer.swing()
		particles.burst(_holding.position + Vector3(0, 0.2, 0), 3, [Color("#ffe066"), Color("#a6f0d8")], 1.2, 2.0)
	if _holding.progress >= 1.0:
		scraps -= tuning.fix_cost
		var done = _holding
		_holding = null
		_fix_hole(done)


## Scraps are picked up by sweeping the wrench over them.
func _sweep_scraps() -> void:
	if scrap_bits.is_empty():
		return
	var mouse := game_view.get_local_mouse_position() / float(game_view.stretch_shrink)
	var zoom_scale: float = iso_camera.pixels_per_unit / tuning.zoom_levels[tuning.default_zoom]
	var picked := false
	for bit in scrap_bits.duplicate():
		if not bit.is_ready():
			continue
		var sp: Vector2 = iso_camera.unproject_position(bit.position)
		if sp.distance_to(mouse) < tuning.scrap_pickup_radius * zoom_scale:
			scrap_bits.erase(bit)
			bit.collect()
			scraps += 1
			picked = true
	if picked:
		chiptune.play("scrap")
		_refresh_hud()


## Throws `count` scraps out from `at`, landing on roof `b`.
func _drop_scraps(b, at: Vector3, count: int) -> void:
	var c: Vector3 = b.center
	var half: Vector2 = b.size / 2.0 - Vector2(0.5, 0.5)
	for k in count:
		var a := rng.randf() * TAU
		var r := rng.randf_range(0.5, 1.6)
		var land := Vector3(
			clampf(at.x + cos(a) * r, c.x - half.x, c.x + half.x),
			b.top,
			clampf(at.z + sin(a) * r, c.z - half.y, c.z + half.y))
		var bit = Scrap.new()
		world.add_child(bit)
		bit.launch(Vector3(clampf(at.x, c.x - half.x, c.x + half.x), b.top + 0.6, clampf(at.z, c.z - half.y, c.z + half.y)), land)
		scrap_bits.append(bit)


## The little label beside the wrench: what a click or hold will do.
func _update_tag(target) -> void:
	if state != State.PLAYING or target == null or not Settings.get_value("access/show_tips"):
		hud.hide_tag()
		return
	var at := get_viewport().get_mouse_position()
	if target is RoofHole:
		if scraps < tuning.fix_cost:
			hud.show_tag(at, "Need %d scraps" % tuning.fix_cost, -1.0, true)
		else:
			hud.show_tag(at, "Hold to fix · %d scraps" % tuning.fix_cost, target.progress)
	elif target is Crate:
		hud.show_tag(at, "Crate · smash for scraps")
	else:
		hud.show_tag(at, "%s · %d scraps" % [target.display_name(), target.scrap_value])


# ---------- holes and robots (also called by robots) ----------

## True when a robot may pry a new hole at (x, z) on roof `b`.
func can_make_hole(b, x: float, z: float) -> bool:
	return holes.size() < tuning.max_holes and village.spot_ok(b, x, z, 0.8)


## A robot finished prying at `at`.
func robot_pried(b, at: Vector3) -> void:
	if can_make_hole(b, at.x, at.z):
		_make_hole(b, at)
		chiptune.play("crack")


func _make_hole(b, at: Vector3) -> void:
	var hole = RoofHole.new()
	world.add_child(hole)
	hole.setup(b, at)
	holes.append(hole)
	_refresh_hud()


func _spawn_robot(b, at: Vector3, drop: bool) -> void:
	var robot = Robot.new()
	world.add_child(robot)
	robot.setup(self, b, at, drop, tuning, _pick_kind())
	robot.popped.connect(_on_robot_popped)
	robots.append(robot)


## Picks a robot kind using the weights in tuning.
func _pick_kind() -> int:
	var total := 0.0
	for w in tuning.robot_weights:
		total += w
	var roll := rng.randf() * total
	for k in tuning.robot_weights.size():
		roll -= tuning.robot_weights[k]
		if roll <= 0.0:
			return k
	return 0


func _spawn_robot_anywhere(drop: bool) -> void:
	var in_play: Array = village.playable()
	var b = in_play[rng.randi() % in_play.size()]
	var spot = village.rand_spot(b, 1.2, 0.7, true)
	if spot != null:
		_spawn_robot(b, spot, drop)


func _seed_world() -> void:
	for k in tuning.start_holes:
		var in_play: Array = village.playable()
		var b = in_play[rng.randi() % in_play.size()]
		var spot = village.rand_spot(b, 1.1, 0.9)
		if spot != null:
			_make_hole(b, spot)
	for k in tuning.start_robots:
		_spawn_robot_anywhere(false)


func _fix_hole(hole) -> void:
	holes.erase(hole)
	var at: Vector3 = hole.position
	var b = hole.building
	var spot: Dictionary = hole.occupancy
	hole.queue_free()
	# The fresh patch pops in bright, fades to the roof colour, then frees its spot.
	var mat := PixelArt.toon_unique(PATCH_FRESH)
	var patch := PixelArt.box(Vector3(0.95, 0.05, 0.95), mat, Vector3(at.x, b.top + 0.025, at.z), 0.03)
	world.add_child(patch)
	patch.scale = Vector3.ONE * 0.01
	var tw := patch.create_tween()
	tw.tween_property(patch, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "shader_parameter/tint", PATCH_SETTLED, tuning.patch_fade_seconds)
	tw.tween_callback(_retire_patch.bind(b, spot, patch))

	fixed_count += 1
	particles.burst(at + Vector3(0, 0.3, 0), 14, [Color("#ffe066"), Color("#a6f0d8"), Color("#f4ecf7")], 2.5, 4.0)
	if holes.is_empty():
		chiptune.play("fanfare")
		hud.toast("Every roof is fixed. The village sleeps.")
	else:
		chiptune.play("chime")
		hud.toast(FIX_LINES[rng.randi() % FIX_LINES.size()])
	_refresh_hud()


## A patch has fully faded: free its roof spot so robots can pry there again.
func _retire_patch(b, spot: Dictionary, patch: Node3D) -> void:
	b.occupied.erase(spot)
	patch.queue_free()


func _on_robot_popped(robot) -> void:
	robots.erase(robot)
	bonked_count += 1
	chiptune.play("pop")
	particles.burst(robot.position + Vector3(0, 0.5, 0), 22, [Color(Robot.BODY_COLORS[robot.kind]), Color("#f4ecf7"), Color("#ff3b5c"), Color("#4a4466")], 3.0, 4.5)
	# Robots that fell off still leave their scraps on the edge of the roof.
	_drop_scraps(robot.building, robot.position, robot.scrap_value)
	hud.toast(BONK_LINES[rng.randi() % BONK_LINES.size()])
	robot.queue_free()
	_refresh_hud()


# ---------- flow between title, game, pause and settings ----------

func _start_game() -> void:
	state = State.PLAYING
	_spawn_timer = tuning.first_spawn_delay
	_focus = Vector3(0, village.home().top, 0)
	_start_screen.visible = false
	hud.visible = true
	hud.show_hint()
	hammer.set_game_mode(true)


func _pause() -> void:
	if state != State.PLAYING:
		return
	state = State.PAUSED
	_dragging = false
	get_tree().paused = true
	hammer.set_game_mode(false)
	# Menus own the screen while open; the HUD comes back only on resume.
	hud.visible = false
	hud.hide_tag()
	_pause_menu.open()


func _resume() -> void:
	state = State.PLAYING
	get_tree().paused = false
	_pause_menu.visible = false
	_settings_screen.visible = false
	hud.visible = true
	hammer.set_game_mode(true)


func _open_settings() -> void:
	_settings_return = state
	_start_screen.visible = false
	_pause_menu.visible = false
	hud.visible = false
	_settings_screen.open()


func _close_settings() -> void:
	_settings_screen.visible = false
	if _settings_return == State.TITLE:
		_start_screen.open()
	else:
		_pause_menu.open()


func _back_to_title() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


func _quit() -> void:
	get_tree().quit()


func _on_setting_changed(key: String) -> void:
	if key == "display/pixel_size" or key == "*":
		_view_scale = float(Settings.PIXEL_SIZES[int(Settings.get_value("display/pixel_size"))])
		_apply_zoom()
	if key == "display/shadows" or key == "*":
		sun.shadow_enabled = bool(Settings.get_value("display/shadows"))
	if key == "access/reduce_flashing" or key == "*":
		PixelArt.set_hotspot_flashing(not Settings.get_value("access/reduce_flashing"))


func _refresh_hud() -> void:
	hud.set_stats(fixed_count, bonked_count, 1.0 - float(holes.size()) / float(tuning.max_holes), scraps, tuning.fix_cost)


func _make_ring() -> MeshInstance3D:
	var torus := TorusMesh.new()
	torus.inner_radius = 0.5
	torus.outer_radius = 0.66
	torus.rings = 12
	torus.ring_segments = 4
	var ring := MeshInstance3D.new()
	ring.mesh = torus
	ring.scale = Vector3(1.0, 0.15, 1.0)
	ring.material_override = PixelArt.glow(Color("#f4ecf7"))
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.visible = false
	return ring
