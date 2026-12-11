extends Control
const Art = preload("res://scripts/sprite_art.gd")
const Data = preload("res://scripts/adventurer.gd")
var members: Array = []
var enemies: Array = []
var battle := false
var walking := false
var selected := -1
var target := -1
var action_actor := -1
var action_kind := ""
var victorious := false
var clock := 0.0
func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
func _process(delta: float) -> void:
	clock += delta
	queue_redraw()
func label(pos: Vector2, value: String, size := 14) -> void:
	draw_string(ThemeDB.fallback_font, pos, value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color("#e5e2db"))
func _draw() -> void:
	if battle:
		draw_rect(Rect2(0, 0, 944, 328), Color("#303844"))
		draw_rect(Rect2(0, 195, 944, 133), Color("#44434a"))
		for y in range(15, 196, 45):
			draw_line(Vector2(0, y), Vector2(944, y), Color("#252c36"), 2)
		for i in range(enemies.size()):
			var e: Dictionary = enemies[i]
			if e.hp <= 0: continue
			var pos := Vector2(170 + (i % 2) * 210, 130 + int(i / 2) * 120)
			if e.get("visual", "") == "guardian":
				pos = Vector2(205, 240)
				draw_rect(Rect2(pos.x - 60, pos.y - 150, 120, 140), Color("#7b8493"))
				draw_rect(Rect2(pos.x - 42, pos.y - 195, 84, 64), Color("#a1a8ae"))
			else:
				draw_circle(pos + Vector2(0, -30), 42, Color("#6a9c91"))
			for side in [-1, 1]:
				draw_circle(pos + Vector2(side*15, -38 if e.get("visual", "") != "guardian" else -168), 4, Color("#1a2734"))
			label(pos + Vector2(-60, 24), e.name)
			if i == target: draw_line(pos + Vector2(-60, 5), pos + Vector2(60, 5), Color("#e6c17d"), 3)
	for i in range(members.size()):
		var m: Dictionary = members[i]
		var foot := Vector2(328 + (i % 3) * 144, 472 + int(i / 3) * 78)
		if battle: foot = Vector2(652 + int(i / 3)*173, 133 + (i % 3)*90)
		if walking and m.hp > 0: foot.y -= abs(sin(clock * 10 + i * 0.4)) * 3
		if action_actor == i: foot.x -= (abs(sin(clock*10))*18 if action_kind != "guard" else 0)
		draw_set_transform(foot, 0, Vector2(1, 0.25))
		draw_circle(Vector2.ZERO, 33, Color(0,0,0,0.3))
		draw_set_transform(Vector2.ZERO)
		if selected == i: draw_arc(foot, 36, 0, TAU, 32, Color("#e7c681"), 2)
		if Art.has_art(m):
			var pose := "side" if battle else "back"
			if m.hp == 0: pose = "dead"
			elif victorious: pose = "victory"
			elif action_actor == i:
				if action_kind == "guard": pose = "guard"
				elif action_kind == "attack": pose = "attack"
				elif action_kind == "skill": pose = "cast"
			var texture := Art.texture(pose, int(clock*8) % 4 if walking else 0, m)
			var height := 53.0 if pose == "dead" else 96.0
			var width := height * texture.get_width() / texture.get_height()
			draw_texture_rect(texture, Rect2(foot.x-width/2, foot.y-height, width, height), false)
		else:
			var col: Color = Data.JOBS[m.job].color
			if m.hp == 0:
				draw_rect(Rect2(foot.x-37,foot.y-22,74,22),col)
			else:
				draw_rect(Rect2(foot.x-22,foot.y-55,44,40),col)
				draw_circle(foot+Vector2(0,-73),22,Color("#795e48"))
				if battle:
					draw_circle(foot+Vector2(-13,-72),12,Color("#dfb58c"))
					draw_circle(foot+Vector2(-17,-77),2,Color("#222a34"))
				for side in [-1,1]: draw_rect(Rect2(foot.x+side*12-8,foot.y-15,16,15),Color("#4a3c35"))
		if battle: label(foot+Vector2(38,-38), str(i+1))
