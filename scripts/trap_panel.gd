extends Panel
signal disarm_requested(actor: int)
signal closed
const Traps = preload("res://scripts/floor_traps.gd")
const Loot = preload("res://scripts/loot_model.gd")
var members: Array
var trap: Dictionary
var selected := -1

func setup() -> void:
	position = Vector2(145, 130)
	size = Vector2(990, 470)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#191820")
	style.border_color = Color("#c99762")
	style.set_border_width_all(2)
	add_theme_stylebox_override("panel", style)

func text_at(text: String, pos: Vector2, font_size := 21) -> void:
	var label := Label.new()
	label.position = pos
	label.size.x = 925
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	add_child(label)

func clear() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()

func refresh(group: Array, target: Dictionary) -> void:
	members = group
	trap = target
	clear()
	var alive := Loot.living(members)
	if not selected in alive:
		selected = alive[0]
		for i in alive:
			if Traps.chance(members[i]) > Traps.chance(members[selected]):
				selected = i
	text_at("床の罠  ／  " + ("矢の罠" if trap.kind == "dart" else "爆発の床"), Vector2(30, 25), 28)
	text_at("担当者を選んで解除を試みます。失敗すると罠が発動します。", Vector2(30, 100), 20)
	var row := HBoxContainer.new()
	row.position = Vector2(30, 165)
	add_child(row)
	for i in range(members.size()):
		var button := Button.new()
		button.custom_minimum_size = Vector2(150, 58)
		button.text = "%s%s\nHP%d" % ["▶" if i == selected else "", members[i].name, members[i].hp]
		button.disabled = members[i].hp == 0
		button.pressed.connect(select_actor.bind(i))
		row.add_child(button)
	text_at("%s［%s］ きようさ%d ／ 成功率%d%%" % [members[selected].name, members[selected].job, members[selected].dex, roundi(Traps.chance(members[selected]) * 100)], Vector2(30, 260))
	var disarm := Button.new()
	disarm.position = Vector2(30, 350)
	disarm.size = Vector2(440, 55)
	disarm.text = "解除する"
	disarm.pressed.connect(func() -> void: disarm_requested.emit(selected))
	add_child(disarm)
	var back := Button.new()
	back.position = Vector2(500, 350)
	back.size = Vector2(440, 55)
	back.text = "触らずに戻る"
	back.pressed.connect(func() -> void: closed.emit())
	add_child(back)

func show_result(message: String, defeated: bool) -> void:
	clear()
	text_at("罠の結果", Vector2(30, 25), 28)
	text_at(message, Vector2(30, 104), 21)
	var done := Button.new()
	done.position = Vector2(650, 367)
	done.size = Vector2(280, 55)
	done.text = "地上へ戻る" if defeated else "探索へ戻る"
	done.pressed.connect(func() -> void: closed.emit())
	add_child(done)

func select_actor(index: int) -> void:
	selected = index
	refresh(members, trap)
