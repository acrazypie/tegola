extends RefCounted
## Tegola's interface kit. The idea: menus are a roof at night. Buttons are
## periwinkle slate tiles laid in staggered courses; hovering or choosing one
## "patches" it in the same fresh mint a fixed slate has in the game. Hot-spot
## yellow marks what needs attention. Pixelify Sans only, sentence case.

const FONT_PATH := "res://assets/fonts/PixelifySans.ttf"

const GROUND := Color("#15152e")
const SLATE := Color("#3a3f6e")
const SLATE_LIGHT := Color("#5d69a8")
const MORTAR := Color("#24264a")
const PATCH := Color("#a6f0d8")
const PATCH_LIGHT := Color("#d6fff2")
const AMBER := Color("#ffe066")
const MIST := Color("#f4ecf7")
const MIST_MUTED := Color("#b8b4d8")
const INK := Color("#12142a")
## Scraps glow purple, in the game and in the HUD.
const SCRAP := Color("#c58cff")

## Type scale (px at 1920x1080).
const SIZE_TITLE := 168
const SIZE_HEADING := 64
const SIZE_BUTTON := 34
const SIZE_BODY := 26
const SIZE_SMALL := 20

## How far the second slate course is offset, like tiles on a real roof.
const COURSE_OFFSET := 44

static var _theme: Theme = null
static var _font: Font = null


## Pixelify Sans, crisp (no antialiasing), with ligatures turned off: its "fi"
## ligature draws as an "A" ("slates fixed" read "slates Axed").
static func font() -> Font:
	if _font != null:
		return _font
	if ResourceLoader.exists(FONT_PATH):
		var f := load(FONT_PATH) as FontFile
		if f != null:
			f.antialiasing = TextServer.FONT_ANTIALIASING_NONE
			f.hinting = TextServer.HINTING_NONE
			var ts := TextServerManager.get_primary_interface()
			var v := FontVariation.new()
			v.base_font = f
			v.opentype_features = {
				ts.name_to_tag("liga"): 0,
				ts.name_to_tag("clig"): 0,
			}
			_font = v
			return _font
	return ThemeDB.fallback_font


## The shared theme; build once, assign to every screen's root.
static func theme() -> Theme:
	if _theme != null:
		return _theme
	var th := Theme.new()
	th.default_font = font()
	th.default_font_size = SIZE_BODY
	th.set_color("font_color", "Label", MIST)

	# Slate-tile buttons
	th.set_stylebox("normal", "Button", slate_tile(SLATE, SLATE_LIGHT, MORTAR))
	th.set_stylebox("hover", "Button", slate_tile(PATCH, PATCH_LIGHT, SLATE_LIGHT, 14))
	th.set_stylebox("pressed", "Button", slate_tile(PATCH, PATCH_LIGHT, SLATE_LIGHT))
	th.set_stylebox("hover_pressed", "Button", slate_tile(PATCH, PATCH_LIGHT, SLATE_LIGHT))
	th.set_stylebox("disabled", "Button", slate_tile(MORTAR, MORTAR, INK))
	th.set_stylebox("focus", "Button", focus_ring())
	th.set_color("font_color", "Button", MIST)
	for key in ["font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		th.set_color(key, "Button", INK)
	th.set_color("font_disabled_color", "Button", MIST_MUTED)

	# Quiet secondary action: an outline only
	th.set_type_variation("GhostButton", "Button")
	th.set_stylebox("normal", "GhostButton", outline_box(MIST_MUTED))
	th.set_stylebox("hover", "GhostButton", outline_box(PATCH))
	th.set_stylebox("pressed", "GhostButton", outline_box(PATCH))
	th.set_stylebox("hover_pressed", "GhostButton", outline_box(PATCH))
	th.set_color("font_color", "GhostButton", MIST)
	for key in ["font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		th.set_color(key, "GhostButton", PATCH)

	# Fields: dropdowns and key bindings sit in mortar wells
	for type in ["OptionButton", "FieldButton"]:
		if type == "FieldButton":
			th.set_type_variation("FieldButton", "Button")
		th.set_stylebox("normal", type, field_box(MORTAR, SLATE))
		th.set_stylebox("hover", type, field_box(SLATE, PATCH))
		th.set_stylebox("pressed", type, field_box(SLATE, PATCH))
		th.set_stylebox("hover_pressed", type, field_box(SLATE, PATCH))
		th.set_stylebox("disabled", type, field_box(GROUND, MORTAR))
		th.set_stylebox("focus", type, focus_ring())
		th.set_color("font_color", type, MIST)
		for key in ["font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
			th.set_color(key, type, MIST)
		th.set_color("font_disabled_color", type, MIST_MUTED)
	th.set_stylebox("panel", "PopupMenu", field_box(MORTAR, SLATE_LIGHT))
	var item_hover := StyleBoxFlat.new()
	item_hover.bg_color = PATCH
	th.set_stylebox("hover", "PopupMenu", item_hover)
	th.set_color("font_color", "PopupMenu", MIST)
	th.set_color("font_hover_color", "PopupMenu", INK)
	th.set_font_size("font_size", "PopupMenu", SIZE_BODY)

	# Sliders: a mortar groove filled with slate, an amber peg
	th.set_stylebox("slider", "HSlider", _flat(MORTAR, 6))
	th.set_stylebox("grabber_area", "HSlider", _flat(SLATE_LIGHT, 6))
	th.set_stylebox("grabber_area_highlight", "HSlider", _flat(PATCH, 6))
	th.set_icon("grabber", "HSlider", _peg(AMBER))
	th.set_icon("grabber_highlight", "HSlider", _peg(PATCH_LIGHT))

	# Panels and scrollbars
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color(GROUND, 0.94)
	panel.border_color = MORTAR
	panel.set_border_width_all(4)
	panel.set_content_margin_all(28)
	th.set_stylebox("panel", "PanelContainer", panel)
	th.set_stylebox("scroll", "VScrollBar", _bar(MORTAR))
	th.set_stylebox("grabber", "VScrollBar", _bar(SLATE_LIGHT))
	th.set_stylebox("grabber_highlight", "VScrollBar", _bar(PATCH))
	th.set_stylebox("grabber_pressed", "VScrollBar", _bar(PATCH))
	_theme = th
	return th


## A slate tile: lit top edge, body, thick mortar shadow at the bottom, a seam on the left.
static func slate_tile(body: Color, top: Color, bottom: Color, nudge: int = 0) -> StyleBoxTexture:
	var img := Image.create_empty(8, 16, false, Image.FORMAT_RGBA8)
	img.fill(body)
	for x in 8:
		for y in 4:
			img.set_pixel(x, y, top)
		for y in range(10, 16):
			img.set_pixel(x, y, bottom)
	for y in 16:
		img.set_pixel(0, y, bottom)
		img.set_pixel(1, y, bottom)
	var sb := StyleBoxTexture.new()
	sb.texture = ImageTexture.create_from_image(img)
	sb.texture_margin_left = 2
	sb.texture_margin_right = 2
	sb.texture_margin_top = 4
	sb.texture_margin_bottom = 6
	sb.content_margin_left = 30 + nudge
	sb.content_margin_right = 30
	sb.content_margin_top = 12
	sb.content_margin_bottom = 16
	return sb


static func field_box(bg: Color, border: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(3)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 8
	sb.content_margin_bottom = 10
	return sb


static func outline_box(border: Color) -> StyleBoxFlat:
	var sb := field_box(Color(0, 0, 0, 0), border)
	sb.draw_center = false
	sb.content_margin_left = 26
	sb.content_margin_right = 26
	sb.content_margin_top = 12
	sb.content_margin_bottom = 14
	return sb


## Keyboard focus is amber, so it reads even on a hovered (patched) tile.
static func focus_ring() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.draw_center = false
	sb.border_color = AMBER
	sb.set_border_width_all(4)
	sb.expand_margin_left = 4
	sb.expand_margin_right = 4
	sb.expand_margin_top = 4
	sb.expand_margin_bottom = 4
	return sb


static func label(text: String, size: int = SIZE_BODY, color: Color = MIST) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


## A menu tile button, left-aligned text, fixed width.
static func tile_button(text: String, width: float = 380.0) -> Button:
	var b := Button.new()
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(width, 0)
	b.add_theme_font_size_override("font_size", SIZE_BUTTON)
	return b


## Wraps `control` with a left offset; alternate 0 and COURSE_OFFSET to lay courses.
static func course(control: Control, offset: int) -> MarginContainer:
	var m := MarginContainer.new()
	# Keep the tile at its own width instead of stretching across the column.
	m.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	m.add_theme_constant_override("margin_left", offset)
	m.add_child(control)
	return m


## A full-height moss gradient behind left-aligned text, fading out to the right.
## It holds `strength` across the first `solid` fraction of its width (where the
## text column sits), then fades to nothing at `reach` of the screen width.
static func left_scrim(strength: float = 0.94, reach: float = 0.62, solid: float = 0.6) -> TextureRect:
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(GROUND, strength), Color(GROUND, strength), Color(GROUND, 0.0)])
	g.offsets = PackedFloat32Array([0.0, solid, 1.0])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.width = 256
	tex.height = 4
	tex.fill_from = Vector2(0, 0)
	tex.fill_to = Vector2(1, 0)
	var r := TextureRect.new()
	r.texture = tex
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.anchor_left = 0.0
	r.anchor_top = 0.0
	r.anchor_right = reach
	r.anchor_bottom = 1.0
	r.offset_left = 0.0
	r.offset_top = 0.0
	r.offset_right = 0.0
	r.offset_bottom = 0.0
	return r


static func _flat(color: Color, thickness: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.content_margin_top = thickness
	sb.content_margin_bottom = thickness
	return sb


## A vertical scrollbar part, 12 px wide (a zero-margin box would make it invisible).
static func _bar(color: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	return sb


static func _peg(color: Color) -> ImageTexture:
	var img := Image.create_empty(18, 30, false, Image.FORMAT_RGBA8)
	img.fill(INK)
	for x in range(3, 15):
		for y in range(3, 27):
			img.set_pixel(x, y, color)
	return ImageTexture.create_from_image(img)
