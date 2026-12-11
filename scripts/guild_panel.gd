extends Panel
signal examine_requested(index: int)
signal acknowledged(index: int)
signal register_requested(member_name: String, gender: String, job: String)
signal swap_requested(party_index: int, reserve_index: int)
signal reorder_requested(first: int, second: int)
signal add_requested(index: int)
signal remove_requested(index: int)
signal closed
const Data = preload("res://scripts/adventurer.gd")
var selected := 0
var page := "menu"
var registry: Array = []

func setup() -> void:
	position = Vector2(140, 35)
	size = Vector2(1000, 650)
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

func button_at(text: String, pos: Vector2, callback: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.position = pos
	button.size = Vector2(270, 44)
	button.pressed.connect(callback)
	add_child(button)

func marked(items: Array, seen: Array) -> String:
	var labels: Array[String] = []
	for item in items:
		labels.append(item + (" new" if not item in seen else ""))
	return "なし" if labels.is_empty() else "、".join(labels)

func refresh(members: Array, message := "") -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	if page != "status":
		show_page(members, message)
		return
	label_at("冒険者ギルド ／ ステータス確認", Vector2(30, 20), 26)
	var m: Dictionary = members[selected]
	Data.ensure_progress(m)
	var report: Dictionary = m.guild_report
	for i in range(members.size()):
		var index := i
		button_at("%s Lv%d%s" % [members[i].name, members[i].level, " 成長可能" if members[i].xp >= members[i].level * 30 else ""], Vector2(30, 82 + i * 57), func() -> void:
			selected = index
			refresh(members))
	label_at("名前：%s    性別：%s    職業：%s" % [m.name, m.gender, m.job], Vector2(330, 80), 21)
	label_at("称号：" + marked(m.titles, m.seen_titles), Vector2(330, 118), 20)
	var keys := ["level", "max_hp", "max_mp", "str", "agi", "dex", "int"]
	var names := ["レベル", "最大HP", "最大MP", "ちから", "すばやさ", "きようさ", "かしこさ"]
	for i in range(keys.size()):
		var key: String = keys[i]
		var value := str(m[key])
		if report.has(key) and report[key] != m[key]:
			value = "%d → %d" % [report[key], m[key]]
		label_at(names[i] + "：" + value, Vector2(330, 157 + i * 34), 21)
	label_at("スキル：" + marked(m.skills, m.seen_skills), Vector2(330, 402), 20)
	label_at("経験値：%d ／ 次のレベルまであと%d" % [m.xp, maxi(0, m.level * 30 - m.xp)], Vector2(330, 440), 19)
	label_at("生命力：最大HP+5 ／ 精神力：最大MP+3（常時効果）", Vector2(30, 493), 19)
	label_at(message, Vector2(30, 528), 18)
	if report.is_empty():
		button_at("この冒険者の成長を確認", Vector2(330, 575), func() -> void: examine_requested.emit(selected))
	else:
		button_at("確認済みにして次の人へ", Vector2(330, 575), func() -> void: acknowledged.emit(selected))
	button_at("メンバー選択へ", Vector2(700, 575), func() -> void:
		page = "select"
		refresh(members))

func navigate(target: String, members: Array) -> void:
	page = target
	refresh(members)

func show_page(members: Array, message: String) -> void:
	label_at("冒険者ギルド", Vector2(30, 20), 28)
	if page == "menu":
		button_at("冒険者登録", Vector2(365, 160), func() -> void: navigate("register", members))
		button_at("冒険者一覧", Vector2(365, 230), func() -> void: navigate("formation", members))
		button_at("ステータス確認", Vector2(365, 300), func() -> void: navigate("select", members))
		button_at("街へ戻る", Vector2(700, 575), func() -> void: closed.emit())
		return
	button_at("ギルドメニューへ", Vector2(700, 575), func() -> void: navigate("menu", members))
	label_at(message, Vector2(30, 525), 19)
	if page in ["formation", "list"]:
		label_at("冒険者一覧：右から参加（最大6人）／6人のときは左の人と交代", Vector2(30, 75), 21)
		for i in range(members.size()):
			var index := i
			var m: Dictionary = members[i]
			button_at("%s%d %s ／ %s" % ["▶ " if selected == i else "", i + 1, m.name, "前衛" if i < 3 else "後衛"], Vector2(30, 120 + i * 58), func() -> void:
				selected = index
				refresh(members))
		button_at("選択した人を前の位置へ", Vector2(30, 465), func() -> void:
			if selected > 0: reorder_requested.emit(selected, selected - 1))
		button_at("選択した人を待機に戻す", Vector2(340, 465), func() -> void: remove_requested.emit(selected))
		var scroll := ScrollContainer.new()
		scroll.position = Vector2(340, 120)
		scroll.size = Vector2(620, 330)
		add_child(scroll)
		var rows := VBoxContainer.new()
		rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.add_child(rows)
		for i in range(registry.size()):
			var index := i
			var m: Dictionary = registry[i]
			var button := Button.new()
			button.text = "%s ／ %s ／ %s Lv%d%s" % [m.name, m.gender, m.job, m.level, "・死亡" if m.hp == 0 else ""]
			button.custom_minimum_size = Vector2(590, 48)
			button.pressed.connect(func() -> void:
				if members.size() < 6: add_requested.emit(index)
				else: swap_requested.emit(selected, index))
			rows.add_child(button)
		if registry.is_empty():
			label_at("待機メンバーはいません。冒険者登録で追加できます。", Vector2(340, 130), 18)
	elif page == "select":
		label_at("ステータスを確認するパーティーメンバーを選択", Vector2(30, 82), 22)
		for i in range(members.size()):
			var index := i
			button_at("%s Lv%d" % [members[i].name, members[i].level], Vector2(80 + (i % 2) * 430, 155 + int(i / 2) * 85), func() -> void:
				selected = index
				navigate("status", members))
	elif page == "list":
		label_at("冒険者一覧 ／ パーティー %d人・待機 %d人" % [members.size(), registry.size()], Vector2(30, 82), 22)
		var scroll := ScrollContainer.new()
		scroll.position = Vector2(30, 130)
		scroll.size = Vector2(940, 375)
		add_child(scroll)
		var rows := VBoxContainer.new()
		rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rows.add_theme_constant_override("separation", 12)
		scroll.add_child(rows)
		var all_members := members + registry
		for i in range(all_members.size()):
			var m: Dictionary = all_members[i]
			var row := Label.new()
			row.text = "%s ／ %s ／ %s ／ Lv%d ／ %s%s" % [m.name, m.gender, m.job, m.level, "パーティー" if i < members.size() else "待機", "・死亡" if m.hp == 0 else ""]
			row.add_theme_font_size_override("font_size", 21)
			rows.add_child(row)
	elif page == "register":
		label_at("冒険者登録 ／ キャラクター作成", Vector2(30, 82), 23)
		label_at("名前（1～20文字）", Vector2(70, 150))
		var name_input := LineEdit.new()
		name_input.position = Vector2(330, 145)
		name_input.size = Vector2(400, 45)
		name_input.max_length = 20
		add_child(name_input)
		label_at("性別", Vector2(70, 230))
		var gender := OptionButton.new()
		gender.position = Vector2(330, 225)
		gender.size = Vector2(400, 45)
		for item in ["男性", "女性"]:
			gender.add_item(item)
		add_child(gender)
		label_at("職業", Vector2(70, 310))
		var job := OptionButton.new()
		job.position = Vector2(330, 305)
		job.size = Vector2(400, 45)
		for item in Data.JOBS:
			job.add_item(item)
		add_child(job)
		label_at("Lv1で登録します。新しい冒険者は待機メンバーになります。", Vector2(70, 390), 20)
		label_at("登録後は「パーティー編成」で交代できます。", Vector2(70, 425), 20)
		button_at("登録する", Vector2(330, 470), func() -> void:
			register_requested.emit(name_input.text, gender.get_item_text(gender.selected), job.get_item_text(job.selected)))
