extends Control

signal direction_changed(direction: Vector2i, pressed: bool)

const BUTTON_CELLS := {
	Vector2i.UP: Vector2i(1, 0),
	Vector2i.LEFT: Vector2i(0, 1),
	Vector2i.RIGHT: Vector2i(2, 1),
	Vector2i.DOWN: Vector2i(1, 2),
}

var _finger := -1
var _direction := Vector2i.ZERO


func _ready() -> void:
	resized.connect(queue_redraw)


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return

	if event is InputEventScreenTouch:
		if event.pressed and not event.canceled and _finger == -1:
			var direction := _button_at(event.position)
			if direction == Vector2i.ZERO:
				return
			_finger = event.index
			_set_direction(direction, true)
		elif (not event.pressed or event.canceled) and event.index == _finger:
			reset()
		else:
			return
	elif event is InputEventScreenDrag and event.index == _finger:
		_set_direction(_button_at(event.position), false)
	else:
		return

	get_viewport().set_input_as_handled()


func reset() -> void:
	_finger = -1
	_set_direction(Vector2i.ZERO, false)


func _button_at(screen_position: Vector2) -> Vector2i:
	var local_position := get_global_transform_with_canvas().affine_inverse() * screen_position
	for direction: Vector2i in BUTTON_CELLS:
		if _button_rect(direction).has_point(local_position):
			return direction
	return Vector2i.ZERO


func _button_rect(direction: Vector2i) -> Rect2:
	var cell_size := size / 3.0
	return Rect2(Vector2(BUTTON_CELLS[direction]) * cell_size, cell_size)


func _set_direction(direction: Vector2i, pressed: bool) -> void:
	if direction == _direction:
		return
	_direction = direction
	direction_changed.emit(direction, pressed)
	queue_redraw()


func _draw() -> void:
	for direction: Vector2i in BUTTON_CELLS:
		var cell := _button_rect(direction)
		var rect := cell.grow(-cell.size.x * 0.045)
		var active := direction == _direction
		var fill := Color("#496d83") if active else Color("#1d2b37")
		draw_rect(rect, fill)
		draw_rect(rect, Color("#526677"), false, 2.0)

		var center := rect.get_center()
		var forward := Vector2(direction) * rect.size.x * 0.19
		var sideways := forward.orthogonal() * 0.68
		var tip := center + forward
		draw_line(center - forward * 0.4 + sideways, tip, Color("#e3edf4"), 4.0, true)
		draw_line(tip, center - forward * 0.4 - sideways, Color("#e3edf4"), 4.0, true)
