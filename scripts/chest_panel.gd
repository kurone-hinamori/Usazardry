extends Panel
signal action_requested(action: String, actor: int)
signal closed
const Loot = preload("res://scripts/loot_model.gd")
var selected := 0
var chest: Dictionary
var members: Array

func label_at(text: String, pos: Vector2, size_px := 20, width := 960) -> Label:
	var label := Label.new()
	label.text = text
	label.position = pos
	label.size.x = width
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", size_px)
	add_child(label)
	return label

func configure() -> void:
	position = Vector2(100, 55)
	size = Vector2(1080, 610)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#15151f")
	style.border_color = Color("#b49a61")
	style.set_border_width_all(2)
	add_theme_stylebox_override("panel", style)

func refresh(box: Dictionary, group: Array) -> void:
	chest = box
	members = group
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var alive := Loot.living(members)
	if not selected in alive and not alive.is_empty():
		selected = alive[0]
		for index in alive:
			if Loot.disarm_chance(members[index], chest.known) > Loot.disarm_chance(members[selected], chest.known):
				selected = index
	label_at("TREASURE  ／  罠付きの宝箱", Vector2(30, 22), 28)
	# Simple code-native chest illustration, independent of external art.
	var wood := ColorRect.new()
	wood.color = Color("#805035")
	wood.position = Vector2(420, 88)
	wood.size = Vector2(230, 100)
	add_child(wood)
	for x in [440, 600]:
		var band := ColorRect.new()
		band.color = Color("#c6a461")
		band.position = Vector2(x, 88)
		band.size = Vector2(18, 100)
		add_child(band)
	label_at("開封済み" if chest.claimed else ("処理済み" if chest.resolved else ("罠あり" if chest.armed else "安全")), Vector2(462, 122), 22, 170)
	var information: String = chest.message
	label_at(information, Vector2(30, 210), 20, 1020)
	if chest.resolved:
		var done := Button.new()
		done.text = "地上へ戻る" if alive.is_empty() else "探索へ戻る"
		done.position = Vector2(750, 525)
		done.size = Vector2(270, 48)
		done.pressed.connect(func() -> void: closed.emit())
		add_child(done)
		return
	var actor_row := HBoxContainer.new()
	actor_row.position = Vector2(30, 370)
	add_child(actor_row)
	for i in range(members.size()):
		var member: Dictionary = members[i]
		var button := Button.new()
		button.text = "%s%s\nHP %d" % ["▶" if selected == i else "", member.name, member.hp]
		button.custom_minimum_size = Vector2(165, 50)
		button.disabled = member.hp == 0
		button.pressed.connect(select_actor.bind(i))
		actor_row.add_child(button)
	if not alive.is_empty():
		label_at("担当：%s［%s］ きようさ%d ／ 解除成功率 %d%%" % [members[selected].name, members[selected].job, members[selected].dex, roundi(Loot.disarm_chance(members[selected], chest.known) * 100)], Vector2(30, 438), 20)
	var choices := HBoxContainer.new()
	choices.position = Vector2(30, 485)
	choices.add_theme_constant_override("separation", 12)
	add_child(choices)
	for action in ["inspect", "disarm", "open", "leave"]:
		var button := Button.new()
		button.text = {"inspect": "調べる（1回）", "disarm": "解除する", "open": "開ける", "leave": "諦める"}[action]
		button.custom_minimum_size = Vector2(235, 45)
		button.disabled = (action == "inspect" and (chest.inspected or not chest.armed)) or (action == "disarm" and (chest.disarm_attempted or not chest.armed))
		button.pressed.connect(func() -> void: action_requested.emit(action, selected))
		choices.add_child(button)
	label_at("解除失敗や罠を残した開封でダメージ。HPが0になると死亡します。", Vector2(30, 550), 17)

func select_actor(index: int) -> void:
	selected = index
	refresh(chest, members)
