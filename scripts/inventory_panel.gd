extends Panel
signal use_requested(item_id: String, target: int)
signal closed
const Loot = preload("res://scripts/loot_model.gd")
var selected := 0
var bag: Dictionary
var members: Array
var gold := 0
var message := ""

func configure() -> void:
	position = Vector2(100, 55)
	size = Vector2(1080, 610)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#15151f")
	style.border_color = Color("#728d8b")
	style.set_border_width_all(2)
	add_theme_stylebox_override("panel", style)

func label_at(text: String, pos: Vector2, font_size := 20) -> void:
	var label := Label.new()
	label.text = text
	label.position = pos
	label.add_theme_font_size_override("font_size", font_size)
	add_child(label)

func refresh(items: Dictionary, party_members: Array, coins: int, notice := "") -> void:
	bag = items
	members = party_members
	gold = coins
	if notice != "":
		message = notice
	for child in get_children():
		remove_child(child)
		child.queue_free()
	label_at("持ち物  ／  %d G" % gold, Vector2(30, 24), 28)
	label_at("使用先を選んでください。探索中のみ使用できます。", Vector2(30, 82))
	var row := HBoxContainer.new()
	row.position = Vector2(30, 124)
	add_child(row)
	for i in range(members.size()):
		var member: Dictionary = members[i]
		var button := Button.new()
		button.text = "%s%s\nHP%d/%d\nMP%d/%d" % ["▶" if selected == i else "", member.name, member.hp, member.max_hp, member.mp, member.max_mp]
		button.custom_minimum_size = Vector2(165, 84)
		button.pressed.connect(select_target.bind(i))
		row.add_child(button)
	var index := 0
	for id in Loot.ITEMS:
		var item: Dictionary = Loot.ITEMS[id]
		var y := 246 + index * 72
		label_at("%s × %d   ／   %s" % [item.name, bag[id], item.description], Vector2(30, y + 8))
		var button := Button.new()
		button.text = "使う" if item.stat != "" else "素材"
		button.position = Vector2(850, y)
		button.size = Vector2(170, 46)
		var member: Dictionary = members[selected]
		button.disabled = bag[id] <= 0 or member.hp == 0 or item.stat == "" or (item.stat != "" and member[item.stat] >= member["max_" + item.stat])
		button.pressed.connect(func() -> void: use_requested.emit(id, selected))
		add_child(button)
		index += 1
	label_at(message, Vector2(30, 480), 18)
	var close := Button.new()
	close.text = "閉じる（I / Esc）"
	close.position = Vector2(770, 535)
	close.size = Vector2(250, 44)
	close.pressed.connect(func() -> void: closed.emit())
	add_child(close)

func select_target(index: int) -> void:
	selected = index
	refresh(bag, members, gold)
