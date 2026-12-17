extends Node2D

var facing := Vector2i.DOWN:
	set(direction):
		if facing != direction:
			facing = direction
			queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(-4.5, -4.5, 9.0, 9.0), Color("#dc4145"))
	var forward := Vector2(facing) * 2.5
	var sideways := forward.orthogonal() * 0.69
	var color := Color("#fff4e8")
	draw_line(-forward, forward, color, 1.0)
	draw_line(forward, sideways, color, 1.0)
	draw_line(forward, -sideways, color, 1.0)
