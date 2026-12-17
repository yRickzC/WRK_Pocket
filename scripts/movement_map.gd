extends Control

const BOARD := Rect2i(0, 0, 13, 8)
const BLOCKED_CELLS := [
	Vector2i(4, 2), Vector2i(4, 3), Vector2i(4, 4),
	Vector2i(8, 4), Vector2i(9, 4), Vector2i(10, 4),
	Vector2i(8, 5),
]
const KEY_DIRECTIONS := {
	KEY_W: Vector2i.UP,
	KEY_A: Vector2i.LEFT,
	KEY_S: Vector2i.DOWN,
	KEY_D: Vector2i.RIGHT,
}
const STEP_SECONDS := 0.17
const TURN_SECONDS := 0.09

@onready var _direction_pad = $DirectionPad
@onready var _keyboard_hint: Label = $KeyboardHint

var _cell := Vector2i(2, 2)
var _previous_cell := _cell
var _step_elapsed := STEP_SECONDS
var _facing := Vector2i.DOWN
var _turn_remaining := 0.0
var _queued_direction := Vector2i.ZERO
var _held_keys: Array[Vector2i] = []
var _touch_direction := Vector2i.ZERO
var _board_origin := Vector2.ZERO
var _cell_size := 1.0


func _ready() -> void:
	_direction_pad.visible = _has_mobile_controls()
	_keyboard_hint.visible = not _direction_pad.visible
	_direction_pad.direction_changed.connect(_on_touch_direction_changed)
	resized.connect(_layout_map)
	_layout_map()


func _has_mobile_controls() -> bool:
	if OS.has_feature("android") or OS.has_feature("ios"):
		return true
	if not OS.has_feature("web"):
		return false
	if OS.has_feature("web_android") or OS.has_feature("web_ios"):
		return true
	# iPad Safari can identify itself as macOS when requesting a desktop site.
	return OS.has_feature("web_macos") and JavaScriptBridge.eval("navigator.maxTouchPoints > 1") == true


func _layout_map() -> void:
	var area := Rect2(Vector2.ZERO, size).grow(-24.0)
	if _direction_pad.visible:
		var button_size := minf(size.x * 0.15, size.y * 0.14)
		var pad_side := button_size * 3.0
		# Leave room for system gestures along the phone's left and bottom edges.
		var pad_margin := maxf(area.position.x, button_size * 0.7)
		_direction_pad.size = Vector2(pad_side, pad_side)
		_direction_pad.position = Vector2(pad_margin, size.y - pad_margin - pad_side)
		var inset := pad_side + pad_margin - area.position.x + 20.0
		if size.x > size.y:
			area.position.x += inset
			area.size.x -= inset
		else:
			area.size.y -= inset
	else:
		area.size.y -= 36.0

	_cell_size = maxf(1.0, floorf(minf(area.size.x / BOARD.size.x, area.size.y / BOARD.size.y)))
	_board_origin = (area.get_center() - Vector2(BOARD.size) * _cell_size * 0.5).floor()
	queue_redraw()


func _input(event: InputEvent) -> void:
	if not event is InputEventKey or event.echo or _direction_pad.visible:
		return

	var direction: Vector2i = KEY_DIRECTIONS.get(event.physical_keycode, Vector2i.ZERO)
	if direction == Vector2i.ZERO:
		return
	if event.pressed:
		if direction not in _held_keys:
			_held_keys.append(direction)
			_press_direction(direction)
	else:
		_held_keys.erase(direction)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready():
		_held_keys.clear()
		_queued_direction = Vector2i.ZERO
		_turn_remaining = 0.0
		_direction_pad.reset()


func _on_touch_direction_changed(direction: Vector2i, pressed: bool) -> void:
	_touch_direction = direction
	if pressed:
		_press_direction(direction)
	elif direction != Vector2i.ZERO:
		# A slide replaces the old direction, including a tap queued mid-step.
		_queued_direction = Vector2i.ZERO
		if _step_elapsed >= STEP_SECONDS:
			_turn_or_step(direction)


func _press_direction(direction: Vector2i) -> void:
	if _step_elapsed < STEP_SECONDS:
		_queued_direction = direction
	else:
		# A second press in the direction we're already facing can walk immediately.
		if direction == _facing:
			_turn_remaining = 0.0
		_turn_or_step(direction)


func _process(delta: float) -> void:
	_turn_remaining = maxf(0.0, _turn_remaining - delta)
	if _step_elapsed < STEP_SECONDS:
		_step_elapsed = minf(_step_elapsed + delta, STEP_SECONDS)
		queue_redraw()
		if _step_elapsed < STEP_SECONDS:
			return

	if _queued_direction != Vector2i.ZERO:
		var direction := _queued_direction
		_queued_direction = Vector2i.ZERO
		_turn_or_step(direction)
	elif _touch_direction != Vector2i.ZERO:
		_turn_or_step(_touch_direction)
	elif not _held_keys.is_empty():
		_turn_or_step(_held_keys.back())


func _turn_or_step(direction: Vector2i) -> void:
	if direction != _facing:
		_facing = direction
		_turn_remaining = TURN_SECONDS
		queue_redraw()
		return
	if _turn_remaining > 0.0:
		return

	var target := _cell + direction
	if not BOARD.has_point(target) or target in BLOCKED_CELLS:
		return
	_previous_cell = _cell
	_cell = target
	_step_elapsed = 0.0
	queue_redraw()


func _draw() -> void:
	var tile_size := Vector2.ONE * _cell_size
	var board_rect := Rect2(_board_origin, Vector2(BOARD.size) * _cell_size)
	draw_rect(board_rect.grow(2.0), Color("#566977"))
	for y in BOARD.size.y:
		for x in BOARD.size.x:
			var cell := Vector2i(x, y)
			var rect := Rect2(_board_origin + Vector2(cell) * _cell_size, tile_size).grow(-1.0)
			var color := Color("#263b40") if (x + y) % 2 == 0 else Color("#2b4247")
			if cell in BLOCKED_CELLS:
				color = Color("#556378")
			draw_rect(rect, color)

	var player_cell := Vector2(_previous_cell).lerp(Vector2(_cell), _step_elapsed / STEP_SECONDS)
	var player_rect := Rect2(_board_origin + player_cell * _cell_size, tile_size).grow(-_cell_size * 0.22)
	draw_rect(player_rect, Color("#dc4145"))
	var center := player_rect.get_center()
	var forward := Vector2(_facing) * player_rect.size.x * 0.28
	var sideways := forward.orthogonal() * 0.69
	var tip := center + forward
	var color := Color("#fff4e8")
	var line_width := maxf(1.0, player_rect.size.x * 0.08)
	draw_line(center - forward, tip, color, line_width, true)
	draw_line(tip, center + sideways, color, line_width, true)
	draw_line(tip, center - sideways, color, line_width, true)
