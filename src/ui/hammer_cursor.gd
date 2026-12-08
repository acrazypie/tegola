extends CanvasLayer
## The player is the wrench: a small pixel wrench that replaces the mouse
## pointer in game. Its jaw sits on the pointer; it tilts over a target and
## swings on click.

const SPRITE := [
	"....kkk.........",
	"...khhk.........",
	"..khgk..kkk.....",
	"..khgk.khhk.....",
	"..khggkhggk.....",
	"...khgggggk.....",
	"....kkgggdk.....",
	".....kkggdkk....",
	"......kkgdlk....",
	".......klldlk...",
	"........klldlk..",
	".........klldlk.",
	"..........klldk.",
	"...........kllk.",
	"............kk..",
	"................",
]
const PALETTE := {
	"k": Color("#12142a"),
	"h": Color("#f4ecf7"),
	"g": Color("#b8c0e8"),
	"d": Color("#7f8fd6"),
	"l": Color("#c58cff"),
}
const GRIP := Vector2(12.5, 13.5)
const HEAD := Vector2(4.5, 3.5)
const REST_ANGLE := 0.0
const AIM_ANGLE := -0.3

var _pivot: Node2D
var _sprite: Sprite2D
var _in_game := false
var _hovering := false
var _swing_tween: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 50
	_pivot = Node2D.new()
	add_child(_pivot)
	_sprite = Sprite2D.new()
	_sprite.texture = _build_texture()
	_sprite.centered = false
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_pivot.add_child(_sprite)
	_pivot.rotation = REST_ANGLE
	_apply_size()
	Settings.changed.connect(_on_setting_changed)
	set_game_mode(false)


## In game the wrench replaces the pointer; in menus the normal pointer is back.
func set_game_mode(on: bool) -> void:
	_in_game = on
	_pivot.visible = on
	var confine: bool = Settings.get_value("controls/confine_cursor")
	if on:
		Input.mouse_mode = Input.MOUSE_MODE_CONFINED_HIDDEN if confine else Input.MOUSE_MODE_HIDDEN
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CONFINED if confine else Input.MOUSE_MODE_VISIBLE


## Brightens and raises the wrench while it is over something to hit.
func set_hovering(on: bool) -> void:
	if on == _hovering:
		return
	_hovering = on
	_sprite.modulate = Color(1.15, 1.15, 1.0) if on else Color.WHITE
	if _swing_tween == null or not _swing_tween.is_running():
		_pivot.rotation = AIM_ANGLE if on else REST_ANGLE


func swing() -> void:
	var rest := AIM_ANGLE if _hovering else REST_ANGLE
	if _swing_tween:
		_swing_tween.kill()
	_swing_tween = create_tween()
	if Settings.get_value("access/reduce_motion"):
		_swing_tween.tween_property(_pivot, "rotation", rest + 0.3, 0.05)
		_swing_tween.tween_property(_pivot, "rotation", rest, 0.08)
		return
	_swing_tween.tween_property(_pivot, "rotation", rest - 0.5, 0.06)
	_swing_tween.tween_property(_pivot, "rotation", rest + 0.9, 0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_swing_tween.tween_property(_pivot, "rotation", rest, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _process(_delta: float) -> void:
	if not _in_game:
		return
	var s := _scale()
	var head_offset := ((HEAD - GRIP) * s).rotated(REST_ANGLE)
	_pivot.position = get_viewport().get_mouse_position() - head_offset


func _scale() -> float:
	return Settings.CURSOR_SCALES[int(Settings.get_value("access/cursor_size"))]


func _apply_size() -> void:
	var s := _scale()
	_sprite.scale = Vector2(s, s)
	_sprite.position = -GRIP * s


func _on_setting_changed(key: String) -> void:
	if key == "access/cursor_size" or key == "*":
		_apply_size()
	if key == "controls/confine_cursor" or key == "*":
		set_game_mode(_in_game)


func _build_texture() -> ImageTexture:
	var img := Image.create_empty(16, 16, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in SPRITE.size():
		var row: String = SPRITE[y]
		for x in row.length():
			var ch := row[x]
			if PALETTE.has(ch):
				img.set_pixel(x, y, PALETTE[ch])
	return ImageTexture.create_from_image(img)
