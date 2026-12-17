extends Node2D

enum Tile { GROUND, WATER, WALL, LEDGE, STAIRS }

const TILE_SIZE := 16
const BOUNDS := Rect2i(0, 0, 48, 32)
const SPAWN := Vector2i(16, 9)
const STAIRS := Vector2i(17, 12)
const LEDGE := Rect2i(8, 12, 12, 1)
const WATERS := [Rect2i(23, 3, 5, 24), Rect2i(5, 20, 8, 6), Rect2i(33, 19, 9, 7)]
const WALLS := [Rect2i(5, 7, 3, 6), Rect2i(20, 12, 3, 1), Rect2i(30, 7, 7, 3)]


func tile_at(cell: Vector2i) -> Tile:
	if not BOUNDS.has_point(cell):
		return Tile.WALL
	if cell == STAIRS:
		return Tile.STAIRS
	if LEDGE.has_point(cell):
		return Tile.LEDGE
	for water: Rect2i in WATERS:
		if water.has_point(cell):
			return Tile.WATER
	for wall: Rect2i in WALLS:
		if wall.has_point(cell):
			return Tile.WALL
	return Tile.GROUND


func step_destination(from: Vector2i, direction: Vector2i) -> Vector2i:
	if direction.length_squared() != 1:
		return from
	var target := from + direction
	match tile_at(target):
		Tile.GROUND, Tile.STAIRS:
			return target
		Tile.LEDGE:
			# This ledge faces south. A hop crosses it only if the landing is walkable.
			if direction == Vector2i.DOWN:
				var landing := target + direction
				if tile_at(landing) in [Tile.GROUND, Tile.STAIRS]:
					return landing
	return from


func _draw() -> void:
	for y in BOUNDS.size.y:
		for x in BOUNDS.size.x:
			var cell := Vector2i(x, y)
			var origin := Vector2(cell * TILE_SIZE)
			var tile := Rect2(origin, Vector2.ONE * TILE_SIZE)
			var alternate := (x + y) % 2 == 0
			match tile_at(cell):
				Tile.WATER:
					draw_rect(tile, Color("#225d78") if alternate else Color("#276782"))
					draw_line(origin + Vector2(3, 6), origin + Vector2(10, 6), Color("#4290a9"))
				Tile.WALL:
					draw_rect(tile, Color("#53596a"))
					draw_rect(Rect2(origin + Vector2(1, 1), Vector2(14, 11)), Color("#70798b"))
				Tile.LEDGE:
					draw_rect(tile, Color("#956b4e"))
					draw_rect(Rect2(origin + Vector2(0, 10), Vector2(16, 6)), Color("#523d35"))
					draw_polyline(
						PackedVector2Array([origin + Vector2(5, 5), origin + Vector2(8, 8), origin + Vector2(11, 5)]),
						Color("#f4d2a8")
					)
				Tile.STAIRS:
					draw_rect(tile, Color("#705744"))
					for rung in range(3, TILE_SIZE, 4):
						draw_line(origin + Vector2(2, rung), origin + Vector2(14, rung), Color("#f4d2a8"), 2)
				Tile.GROUND:
					var ground := Color("#263b40") if alternate else Color("#2b4247")
					if cell.y < LEDGE.position.y and cell.x < WATERS[0].position.x:
						ground = Color("#30473d") if alternate else Color("#354e43")
					draw_rect(tile, ground)
	for water: Rect2i in WATERS:
		var shore := Rect2(Vector2(water.position * TILE_SIZE), Vector2(water.size * TILE_SIZE))
		draw_rect(shore, Color("#65a4a9"), false, 1.0)
