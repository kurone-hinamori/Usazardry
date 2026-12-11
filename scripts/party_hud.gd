extends Control
const Art = preload("res://scripts/sprite_art.gd")
const Data = preload("res://scripts/adventurer.gd")
var members: Array = []
var selected := -1
func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = Vector2(975, 60)
	size = Vector2(289, 560)
func _process(_delta: float) -> void:
	queue_redraw()
func text_at(pos: Vector2, text: String, size := 14, color := Color("#e5e2db")) -> void:
	draw_string(ThemeDB.fallback_font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
func _draw() -> void:
	draw_rect(Rect2(0, 0, 289, 560), Color("#182330"))
	text_at(Vector2(16, 30), "PARTY", 20, Color("#d7bc85"))
	for i in range(members.size()):
		var m: Dictionary = members[i]
		var y := 47 + i * 83
		var front := i < 3
		var accent := Color("#c8a671") if front else Color("#7b9bbc")
		draw_rect(Rect2(11, y, 267, 77), Color("#243140"))
		draw_rect(Rect2(11, y, 267, 77), Color("#efd08e") if selected == i else Color("#4c596a"), false, 2)
		var fx := 20 if front else 212
		var tx := 86 if front else 22
		draw_rect(Rect2(fx, y + 10, 56, 56), Color("#172331"))
		if Art.has_art(m):
			draw_texture_rect(Art.texture("face", 0, m), Rect2(fx, y + 10, 56, 56), false, Color.WHITE if m.hp > 0 else Color("#777777"))
		else:
			draw_circle(Vector2(fx + 28, y + 37), 19, Color("#dcb88f"))
			draw_rect(Rect2(fx + 9, y + 13, 38, 16), Data.JOBS[m.job].color)
			draw_circle(Vector2(fx + 21, y + 35), 2, Color("#202532"))
			draw_circle(Vector2(fx + 35, y + 35), 2, Color("#202532"))
			draw_line(Vector2(fx + 23, y + 47), Vector2(fx + 33, y + 47), Color("#805e50"), 2)
		draw_rect(Rect2(fx, y + 10, 56, 56), accent, false)
		text_at(Vector2(tx, y + 17), "%d %s / %s" % [i+1, m.name, m.job], 13)
		text_at(Vector2(tx, y + 36), "HP %d/%d" % [m.hp, m.max_hp], 12)
		text_at(Vector2(tx, y + 56), "MP %d/%d" % [m.mp, m.max_mp], 12, Color("#b0c5e3"))
		for stat in ["hp", "mp"]:
			var by := y + (29 if stat == "hp" else 49)
			draw_rect(Rect2(tx + 85, by, 91, 6), Color("#141e2a"))
			var ratio := float(m[stat]) / maxf(1, m["max_" + stat])
			draw_rect(Rect2(tx + 85, by, 91 * ratio, 6), Color("#85b69a") if stat == "hp" else Color("#759bc7"))
		text_at(Vector2(tx, y + 71), ("前衛" if front else "後衛") + (" 死亡" if m.hp == 0 else ""), 11, accent)
