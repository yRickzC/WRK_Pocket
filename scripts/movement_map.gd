extends Control

const Terrain := preload("res://scripts/test_terrain.gd")
const PlayerMarker := preload("res://scripts/player_marker.gd")
const WebLandscape := preload("res://scripts/web_landscape.gd")
const KEY_DIRECTIONS := {
	KEY_W: Vector2i.UP,
	KEY_A: Vector2i.LEFT,
	KEY_S: Vector2i.DOWN,
	KEY_D: Vector2i.RIGHT,
}
const STEP_SECONDS := 0.17
const HOP_SECONDS := 0.46
const TURN_SECONDS := 0.09
const SHORT_VIEW_TILES := 10

@onready var _map_view: TextureRect = $MapView
@onready var _world: SubViewport = $WorldViewport
@onready var _terrain: Terrain = $WorldViewport/Terrain
@onready var _player: PlayerMarker = $WorldViewport/Player
@onready var _camera: Camera2D = $WorldViewport/Camera2D
@onready var _direction_pad = $DirectionPad
@onready var _keyboard_hint: Label = $KeyboardHint

var _cell := Terrain.SPAWN
var _previous_cell := _cell
var _step_duration := STEP_SECONDS
var _step_elapsed := STEP_SECONDS
var _facing := Vector2i.DOWN
var _turn_remaining := 0.0
var _queued_direction := Vector2i.ZERO
var _held_keys: Array[Vector2i] = []
var _touch_direction := Vector2i.ZERO


func _ready() -> void:
	_map_view.texture = _world.get_texture()
	_camera.limit_left = 0
	_camera.limit_top = 0
	_camera.limit_right = Terrain.BOUNDS.end.x * Terrain.TILE_SIZE
	_camera.limit_bottom = Terrain.BOUNDS.end.y * Terrain.TILE_SIZE
	_update_world_positions()
	_direction_pad.visible = _has_mobile_controls()
	if _direction_pad.visible and OS.has_feature("web"):
		WebLandscape.enable()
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
	var shorter_side := minf(size.x, size.y)
	if shorter_side <= 0.0:
		return

	# Use the same scale on each axis and reveal more of the map on the longer side.
	var visible_pixels := SHORT_VIEW_TILES * Terrain.TILE_SIZE
	var map_extent := Vector2(Terrain.BOUNDS.size * Terrain.TILE_SIZE)
	var fit_map_scale := minf(map_extent.x / size.x, map_extent.y / size.y)
	var view_scale := minf(visible_pixels / shorter_side, fit_map_scale)
	_world.size = Vector2i((size * view_scale).round()).max(Vector2i.ONE)
	_map_view.size = size
	_camera.force_update_scroll()

	if _direction_pad.visible:
		var button_size := minf(size.x * 0.15, size.y * 0.14)
		var pad_side := button_size * 3.0
		# Leave room for system gestures along the phone's left and bottom edges.
		var pad_margin := maxf(24.0, button_size * 0.7)
		_direction_pad.size = Vector2(pad_side, pad_side)
		_direction_pad.position = Vector2(pad_margin, size.y - pad_margin - pad_side)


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
		if _step_elapsed >= _step_duration:
			_turn_or_step(direction)


func _press_direction(direction: Vector2i) -> void:
	if _step_elapsed < _step_duration:
		_queued_direction = direction
	else:
		# A second press in the direction we're already facing can walk immediately.
		if direction == _facing:
			_turn_remaining = 0.0
		_turn_or_step(direction)


func _process(delta: float) -> void:
	_turn_remaining = maxf(0.0, _turn_remaining - delta)
	if _step_elapsed < _step_duration:
		_step_elapsed = minf(_step_elapsed + delta, _step_duration)
		_update_world_positions()
		if _step_elapsed < _step_duration:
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
		_player.facing = direction
		return
	if _turn_remaining > 0.0:
		return

	var target := _terrain.step_destination(_cell, direction)
	if target == _cell:
		return
	_previous_cell = _cell
	_cell = target
	_step_duration = HOP_SECONDS if target != _previous_cell + direction else STEP_SECONDS
	_step_elapsed = 0.0


func _update_world_positions() -> void:
	var progress := _step_elapsed / _step_duration
	var tile := Vector2(_previous_cell).lerp(Vector2(_cell), progress)
	var ground_position := (tile + Vector2(0.5, 0.5)) * Terrain.TILE_SIZE
	var lift := 5.0 * sin(progress * PI) if _step_duration == HOP_SECONDS else 0.0
	_player.position = ground_position - Vector2(0.0, lift)
	_camera.position = ground_position
