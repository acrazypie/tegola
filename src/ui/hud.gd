extends CanvasLayer
## In-game HUD at 1920x1080: scraps counter, progress plaque, calm meter,
## pause tile, frame-rate readout, toasts, a first-time controls hint and the
## small tag beside the wrench that says what a click or hold will do.

signal pause_pressed

const UiKit = preload("res://src/ui/ui_kit.gd")
const CALM_BAR := Vector2(260, 16)
const TAG_BAR := Vector2(180, 8)

var _root: Control
var _fixed: Label
var _bonked: Label
var _calm_fill: ColorRect
var _fps: Label
var _toast: PanelContainer
var _toast_label: Label
var _toast_tween: Tween
var _hint: PanelContainer
var _scraps: Label
var _scrap_gem: ColorRect
var _tag: PanelContainer
var _tag_label: Label
var _tag_bar: ColorRect
var _tag_fill: ColorRect


func _ready() -> void:
	layer = 10
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = UiKit.theme()
	add_child(_root)
	_build_progress()
	_build_corner()
	_build_toast()
	_build_hint()
	_build_tag()
	Settings.changed.connect(_on_setting_changed)
	_on_setting_changed("*")
	visible = false


func set_stats(fixed_count: int, bonked_count: int, calm: float, scraps: int = 0, fix_cost: int = 3) -> void:
	_scraps.text = "%d %s" % [scraps, "scrap" if scraps == 1 else "scraps"]
	# The counter glows purple once there is enough for a repair.
	_scraps.add_theme_color_override("font_color", UiKit.SCRAP if scraps >= fix_cost else UiKit.MIST_MUTED)
	_scrap_gem.color = UiKit.SCRAP if scraps >= fix_cost else UiKit.SLATE_LIGHT
	_fixed.text = "%d %s fixed" % [fixed_count, "slate" if fixed_count == 1 else "slates"]
	_bonked.text = "%d %s bonked" % [bonked_count, "robot" if bonked_count == 1 else "robots"]
	_calm_fill.size.x = CALM_BAR.x * clampf(calm, 0.0, 1.0)


## A short message near the top that fades away. Off when tips are turned off.
func toast(text: String) -> void:
	if not Settings.get_value("access/show_tips"):
		return
	_toast_label.text = text
	if _toast_tween:
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_property(_toast, "modulate:a", 1.0, 0.12)
	_toast_tween.tween_interval(1.8)
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.3)


## Shows the controls once at the start of a game, then fades it.
func show_hint() -> void:
	if not Settings.get_value("access/show_tips"):
		return
	_hint.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_interval(9.0)
	tw.tween_property(_hint, "modulate:a", 0.0, 0.8)


func _process(_delta: float) -> void:
	if _fps.visible:
		_fps.text = "%d fps" % Engine.get_frames_per_second()


func _on_setting_changed(_key: String) -> void:
	_fps.visible = bool(Settings.get_value("display/show_fps"))


func _build_progress() -> void:
	var panel := PanelContainer.new()
	panel.position = Vector2(48, 40)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)
	var pocket := HBoxContainer.new()
	pocket.add_theme_constant_override("separation", 14)
	_scrap_gem = ColorRect.new()
	_scrap_gem.custom_minimum_size = Vector2(20, 20)
	_scrap_gem.rotation = PI / 4.0
	_scrap_gem.pivot_offset = Vector2(10, 10)
	_scrap_gem.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pocket.add_child(_scrap_gem)
	_scraps = UiKit.label("", UiKit.SIZE_HEADING - 20)
	pocket.add_child(_scraps)
	box.add_child(pocket)
	_fixed = UiKit.label("")
	_bonked = UiKit.label("")
	box.add_child(_fixed)
	box.add_child(_bonked)
	var calm := HBoxContainer.new()
	calm.add_theme_constant_override("separation", 14)
	calm.add_child(UiKit.label("Village calm", UiKit.SIZE_SMALL, UiKit.MIST_MUTED))
	var bar := ColorRect.new()
	bar.color = UiKit.MORTAR
	bar.custom_minimum_size = CALM_BAR
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_calm_fill = ColorRect.new()
	_calm_fill.color = UiKit.PATCH
	_calm_fill.size = CALM_BAR
	bar.add_child(_calm_fill)
	calm.add_child(bar)
	box.add_child(calm)
	_root.add_child(panel)


func _build_corner() -> void:
	var corner := VBoxContainer.new()
	var pause := UiKit.tile_button("Pause", 200.0)
	pause.focus_mode = Control.FOCUS_NONE
	pause.pressed.connect(func() -> void: pause_pressed.emit())
	corner.add_child(pause)
	_fps = UiKit.label("", UiKit.SIZE_SMALL, UiKit.MIST_MUTED)
	_fps.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	corner.add_child(_fps)
	_root.add_child(corner)
	# Top-right corner, 48 px in from the right and 40 px down.
	corner.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE)
	corner.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	var corner_size := corner.get_combined_minimum_size()
	corner.offset_right = -48
	corner.offset_left = -48 - corner_size.x
	corner.offset_top = 40
	corner.offset_bottom = 40 + corner_size.y


func _build_toast() -> void:
	_toast = PanelContainer.new()
	_toast_label = UiKit.label("", 30)
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.add_child(_toast_label)
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_toast)
	# Centred horizontally, 150 px from the top; grows both ways as the text changes.
	_toast.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 150)
	_toast.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_toast.modulate.a = 0.0


func _build_hint() -> void:
	_hint = PanelContainer.new()
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint.add_child(UiKit.label("Bonk robots and smash crates, sweep up the scraps, then hold on a flashing roof to fix it. Right-drag to look around.", UiKit.SIZE_SMALL))
	_root.add_child(_hint)
	# Centred horizontally, its bottom edge 56 px above the screen's bottom.
	_hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 56)
	_hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_hint.modulate.a = 0.0


## Shows the tag beside the pointer. progress < 0 hides the bar; warn tints it yellow.
func show_tag(at: Vector2, text: String, progress: float = -1.0, warn: bool = false) -> void:
	_tag.visible = true
	_tag_label.text = text
	_tag_label.add_theme_color_override("font_color", UiKit.AMBER if warn else UiKit.MIST)
	_tag_bar.visible = progress >= 0.0
	_tag_fill.size.x = TAG_BAR.x * clampf(progress, 0.0, 1.0)
	_tag.reset_size()
	# Below-right of the pointer, kept on screen.
	var view := _root.get_viewport_rect().size
	var pos := at + Vector2(36, 28)
	pos.x = minf(pos.x, view.x - _tag.size.x - 16)
	pos.y = minf(pos.y, view.y - _tag.size.y - 16)
	_tag.position = pos


func hide_tag() -> void:
	if _tag:
		_tag.visible = false


func _build_tag() -> void:
	_tag = PanelContainer.new()
	_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	_tag.add_child(box)
	_tag_label = UiKit.label("", UiKit.SIZE_SMALL)
	box.add_child(_tag_label)
	_tag_bar = ColorRect.new()
	_tag_bar.color = UiKit.MORTAR
	_tag_bar.custom_minimum_size = TAG_BAR
	_tag_fill = ColorRect.new()
	_tag_fill.color = UiKit.PATCH
	_tag_fill.size = Vector2(0, TAG_BAR.y)
	_tag_bar.add_child(_tag_fill)
	box.add_child(_tag_bar)
	_root.add_child(_tag)
	_tag.visible = false
