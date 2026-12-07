class_name MazeWalker
extends RefCounted
## Something that travels along maze lanes, one tile at a time: from `from_tile` to `to_tile`, `progress` of the way.

signal arrived(tile: Vector2i)

var from_tile: Vector2i = Vector2i.ZERO
var to_tile: Vector2i = Vector2i.ZERO
var progress: float = 0.0
var heading: Vector2i = Vector2i.ZERO


## Stands still on `tile`.
func place(tile: Vector2i) -> void:
	from_tile = tile
	to_tile = tile
	progress = 0.0
	heading = Vector2i.ZERO


## Turns around mid-lane; does nothing while standing on a tile.
func reverse() -> void:
	if from_tile == to_tile:
		return
	var tile: Vector2i = from_tile
	from_tile = to_tile
	to_tile = tile
	progress = 1.0 - progress
	heading = -heading


func is_moving() -> bool:
	return from_tile != to_tile
