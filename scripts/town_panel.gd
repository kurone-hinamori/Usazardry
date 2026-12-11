extends Panel
signal service_requested(service: String)
signal closed

func setup() -> void:
	position = Vector2(140, 55)
	size = Vector2(1000, 610)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#151922")
	style.border_color = Color("#bda976")
	style.set_border_width_all(2)
	add_theme_stylebox_override("panel", style)

func label_at(text: String, pos: Vector2, font_size := 21) -> void:
	var label := Label.new()
	label.text = text
	label.position = pos
	label.add_theme_font_size_override("font_size", font_size)
	add_child(label)

func refresh(members: Array, gold: int, message := "") -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	label_at("街    ／    %d G" % gold, Vector2(30, 22), 28)
	label_at("宿屋は生存者を回復。死者は教会で蘇生できます。", Vector2(30, 65), 20)
	for i in range(members.size()):
		var m: Dictionary = members[i]
		label_at("%s  %s   HP %d/%d   MP %d/%d" % [m.name, "【死亡】" if m.hp == 0 else "", m.hp, m.max_hp, m.mp, m.max_mp], Vector2(35, 112 + i * 38), 20)
	var labels := ["宿屋：生存者のHP・MP全回復（無料）", "教会：死者全員を蘇生（無料）", "道具屋", "冒険者ギルド", "ダンジョン"]
	var services := ["inn", "church", "shop", "guild", "dungeon"]
	for i in range(labels.size()):
		var button := Button.new()
		button.text = labels[i]
		button.position = Vector2(530, 108 + i * 60)
		button.size = Vector2(435, 48)
		var service: String = services[i]
		button.pressed.connect(func() -> void: service_requested.emit(service))
		add_child(button)
	label_at("教会ではHP全快で復活します。MPの回復は宿屋をご利用ください。", Vector2(30, 435), 19)
	label_at(message, Vector2(30, 475), 19)
	var done := Button.new()
	done.text = "終了：タイトルへ戻る"
	done.position = Vector2(600, 540)
	done.size = Vector2(365, 45)
	done.pressed.connect(func() -> void: closed.emit())
	add_child(done)
