extends Control
## Title screen over the live village: the name, one line, and three slate tiles.

signal play_pressed
signal settings_pressed
signal quit_pressed

const UiKit = preload("res://src/ui/ui_kit.gd")
const VERSION := "Version 0.2"

var _title: Label
var _play: Button
var _played_intro := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UiKit.theme()
	# Near-opaque under the whole text column (to ~910 px), fading out by 70%.
	add_child(UiKit.left_scrim(0.94, 0.7, 0.68))

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 160)
	margin.add_theme_constant_override("margin_bottom", 48)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(margin)
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 0)
	margin.add_child(column)

	_title = UiKit.label("Tegola", UiKit.SIZE_TITLE, UiKit.MIST)
	_title.add_theme_color_override("font_shadow_color", UiKit.MORTAR)
	_title.add_theme_constant_override("shadow_offset_x", 0)
	_title.add_theme_constant_override("shadow_offset_y", 12)
	column.add_child(_title)
	var tagline := UiKit.label("A quiet night of fixing roofs and bonking robots.", 30, UiKit.MIST_MUTED)
	column.add_child(tagline)

	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 64)
	column.add_child(gap)

	var tiles := VBoxContainer.new()
	tiles.add_theme_constant_override("separation", 10)
	column.add_child(tiles)
	_play = UiKit.tile_button("Play")
	_play.pressed.connect(func() -> void: play_pressed.emit())
	tiles.add_child(UiKit.course(_play, 0))
	var settings := UiKit.tile_button("Settings")
	settings.pressed.connect(func() -> void: settings_pressed.emit())
	tiles.add_child(UiKit.course(settings, UiKit.COURSE_OFFSET))
	var quit := UiKit.tile_button("Quit")
	quit.pressed.connect(func() -> void: quit_pressed.emit())
	tiles.add_child(UiKit.course(quit, 0))

	var version := UiKit.label(VERSION, UiKit.SIZE_SMALL, UiKit.MIST_MUTED)
	add_child(version)
	# Bottom-left corner, lined up with the column: 160 px in, 40 px up.
	version.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 40)
	version.grow_vertical = Control.GROW_DIRECTION_BEGIN
	version.offset_left = 160
	version.offset_right = 160 + version.get_combined_minimum_size().x


func open() -> void:
	visible = true
	_play.grab_focus()
	if not _played_intro:
		_played_intro = true
		_drop_title_in()


## The one orchestrated moment: the title lands like a tile.
func _drop_title_in() -> void:
	if Settings.get_value("access/reduce_motion"):
		return
	_title.modulate.a = 0.0
	await get_tree().process_frame
	var rest := _title.position
	_title.position = rest - Vector2(0, 56)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_title, "position", rest, 0.55).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_property(_title, "modulate:a", 1.0, 0.2)
