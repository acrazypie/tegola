extends Control
## Pause menu: the same slate courses as the title screen, over a dimmed village.

signal resume_pressed
signal settings_pressed
signal title_pressed
signal quit_pressed

const UiKit = preload("res://src/ui/ui_kit.gd")

var _resume: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UiKit.theme()
	var dim := ColorRect.new()
	dim.color = Color(UiKit.GROUND, 0.45)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	add_child(UiKit.left_scrim(0.9, 0.5, 0.7))

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 160)
	add_child(margin)
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 10)
	margin.add_child(column)
	var title := UiKit.label("Paused", 96, UiKit.MIST)
	title.add_theme_color_override("font_shadow_color", UiKit.MORTAR)
	title.add_theme_constant_override("shadow_offset_x", 0)
	title.add_theme_constant_override("shadow_offset_y", 8)
	column.add_child(title)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 36)
	column.add_child(gap)

	_resume = UiKit.tile_button("Resume")
	_resume.pressed.connect(func() -> void: resume_pressed.emit())
	column.add_child(UiKit.course(_resume, 0))
	var settings := UiKit.tile_button("Settings")
	settings.pressed.connect(func() -> void: settings_pressed.emit())
	column.add_child(UiKit.course(settings, UiKit.COURSE_OFFSET))
	var title_btn := UiKit.tile_button("Back to title")
	title_btn.pressed.connect(func() -> void: title_pressed.emit())
	column.add_child(UiKit.course(title_btn, 0))
	var quit := UiKit.tile_button("Quit")
	quit.pressed.connect(func() -> void: quit_pressed.emit())
	column.add_child(UiKit.course(quit, UiKit.COURSE_OFFSET))


func open() -> void:
	visible = true
	_resume.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("pause"):
		resume_pressed.emit()
		get_viewport().set_input_as_handled()
