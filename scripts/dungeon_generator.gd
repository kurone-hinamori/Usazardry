extends RefCounted
const SIZE := 20
const DIRS := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]

static func edge(a: Vector2i, b: Vector2i) -> String:
	return "%s:%s" % [a, b] if a.x < b.x or (a.x == b.x and a.y < b.y) else "%s:%s" % [b, a]

static func generate(seed_value: int, depth: int, legacy := false) -> Dictionary:
	if legacy and depth == 0:
		return legacy_map()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value + depth * 104729
	var cells: Dictionary = {}
	var rooms: Dictionary = {}
	var centers: Array[Vector2i] = []
	# Four isolated rooms in quadrants, linked by L-shaped corridors.
	for i in range(4):
		var x := (2 if i % 2 == 0 else 12) + rng.randi_range(0, 1)
		var y := (2 if i < 2 else 12) + rng.randi_range(0, 1)
		var width := rng.randi_range(3, 5)
		var height := rng.randi_range(3, 5)
		for py in range(y, y + height):
			for px in range(x, x + width):
				var pos := Vector2i(px, py)
				cells[pos] = true
				rooms[pos] = i + 1
		centers.append(Vector2i(x + width / 2, y + height / 2))
	var order: Array[int] = [0, 1, 3, 2]
	if rng.randf() < 0.5:
		order = [0, 2, 3, 1]
	for i in range(3):
		var cursor: Vector2i = centers[order[i]]
		var end: Vector2i = centers[order[i + 1]]
		var horizontal_first := rng.randf() < 0.5
		while cursor != end:
			cells[cursor] = true
			if (horizontal_first and cursor.x != end.x) or cursor.y == end.y:
				cursor.x += signi(end.x - cursor.x)
			else:
				cursor.y += signi(end.y - cursor.y)
		cells[end] = true
	var doors: Dictionary = {}
	for pos: Vector2i in cells:
		for dir: Vector2i in DIRS:
			var other := pos + dir
			if cells.has(other) and rooms.get(pos, 0) != rooms.get(other, 0) and (rooms.has(pos) or rooms.has(other)):
				doors[edge(pos, other)] = [pos, other]
	return {"cells": cells, "rooms": rooms, "doors": doors, "up": centers[0], "down": centers[order[3]]}

static func legacy_map() -> Dictionary:
	var cells: Dictionary = {}
	var rooms: Dictionary = {}
	for y in range(2, 19):
		cells[Vector2i(10, y)] = true
	for x in range(3, 17):
		cells[Vector2i(x, 10)] = true
	for y in range(3, 7):
		for x in range(8, 14):
			cells[Vector2i(x, y)] = true
			rooms[Vector2i(x, y)] = 1
	for y in range(12, 16):
		for x in range(3, 7):
			cells[Vector2i(x, y)] = true
			rooms[Vector2i(x, y)] = 2
	for x in range(6, 11):
		cells[Vector2i(x, 14)] = true
	var doors: Dictionary = {}
	for pair in [[Vector2i(10, 7), Vector2i(10, 6)], [Vector2i(7, 14), Vector2i(6, 14)]]:
		doors[edge(pair[0], pair[1])] = pair
	return {"cells": cells, "rooms": rooms, "doors": doors, "up": Vector2i(10, 17), "down": Vector2i(12, 4)}

static func connected(map: Dictionary) -> bool:
	var visited: Dictionary = {map.up: true}
	var queue: Array = [map.up]
	var index := 0
	while index < queue.size():
		var pos: Vector2i = queue[index]
		index += 1
		for dir: Vector2i in DIRS:
			var other := pos + dir
			if map.cells.has(other) and not visited.has(other):
				visited[other] = true
				queue.append(other)
	return visited.size() == map.cells.size() and visited.has(map.down)
