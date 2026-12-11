extends Control
var cells: Dictionary
var seen: Dictionary
var doors: Dictionary
var position_cell: Vector2i
var up: Vector2i
var down: Vector2i
var facing: int
var known_traps: Array = []
var spent_traps: Array = []
const ORIGIN := Vector2(420, 138)
const SCALE := 23.0

func _draw() -> void:
	draw_rect(Rect2(150, 55, 980, 610), Color("#12151f"))
	draw_rect(Rect2(150, 55, 980, 610), Color("#8d8074"), false, 2)
	for y in range(20):
		for x in range(20):
			var cell := Vector2i(x, y)
			var rect := Rect2(ORIGIN + Vector2(cell) * SCALE, Vector2.ONE * (SCALE - 1))
			draw_rect(rect, Color("#262733"))
			if not seen.has(cell):
				continue
			draw_rect(rect, Color("#787c87"))
			if cell == up or cell == down:
				draw_rect(rect.grow(-5), Color("#79c6be") if cell == up else Color("#d3ae63"))
	for id in known_traps:
		if id in spent_traps:
			continue
		var pos := Vector2(preload("res://scripts/floor_traps.gd").position(id))
		draw_circle(ORIGIN + (pos + Vector2(0.5, 0.5)) * SCALE, 5, Color("#ff7164"))
	for id in doors:
		var pair: Array = doors[id]
		if not seen.has(pair[0]) and not seen.has(pair[1]):
			continue
		var center := ORIGIN + (Vector2(pair[0]) + Vector2(pair[1]) + Vector2.ONE) * SCALE / 2
		var half := Vector2(8, 0) if pair[0].y != pair[1].y else Vector2(0, 8)
		draw_line(center - half, center + half, Color("#d39360"), 3)
	var center := ORIGIN + (Vector2(position_cell) + Vector2(0.5, 0.5)) * SCALE
	var direction: Vector2 = [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT][facing]
	draw_circle(center, 7, Color("#f6e0ae"))
	draw_line(center, center + direction * 13, Color.WHITE, 3)

func setup(map: Dictionary, discovered: Dictionary, tile: Vector2i, direction: int, floor_index: int, difficulty := 0, trap_known: Array = [], trap_spent: Array = []) -> void:
	known_traps = trap_known
	spent_traps = trap_spent
	cells = map.cells
	seen = discovered
	doors = map.doors
	position_cell = tile
	up = map.up
	down = map.down
	facing = direction
	var heading := Label.new()
	heading.text = "%s B%d  ／  探索記録   （M・Escで閉じる）" % [["初級", "中級"][difficulty], floor_index + 1]
	heading.position = Vector2(180, 78)
	heading.add_theme_font_size_override("font_size", 24)
	add_child(heading)
	var legend := Label.new()
	legend.position = Vector2(180, 155)
	legend.text = "白：現在地と向き\n青：上り階段・出口\n金：下り階段・最深部\n橙：扉\n赤：発見した罠\n\n未探索の場所は\n表示しません。\n\n20 × 20 マス"
	add_child(legend)
	queue_redraw()
