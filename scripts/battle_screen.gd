extends Control
signal finished(result: String)
const PartyHUD = preload("res://scripts/party_hud.gd")
const PartyCanvas = preload("res://scripts/party_canvas.gd")
const Loot = preload("res://scripts/loot_model.gd")
const Data = preload("res://scripts/adventurer.gd")
const Visual = preload("res://scripts/adventurer_visual.gd")
const Model = preload("res://scripts/battle_model.gd")
var model
var members: Array
var commands: Array = []
var actor := 0
var resolving := false
var enemy_target := 0
var ally_target := 0
var turn_number := 1
var heading: Label
var log_label: Label
var roster: Label
var command_box: VBoxContainer
var enemy_buttons: VBoxContainer
var ally_buttons: VBoxContainer
var figures: Array = []
var slimes: Array = []
var battle_view: SubViewport
var logs: Array[String] = []
var return_button: Button
var intent_label: Label
var ended := false
var party_hud: Control
var party_canvas: Control
var menu := "main"
var pending_kind := "attack"
var pending_item := ""
var bag: Dictionary = {}
var submenu: VBoxContainer
var menu_title: Label
var description: Label

func setup(party_members: Array, profile: Dictionary = {}, shared_bag: Dictionary = {}) -> void:
	bag = shared_bag
	members = party_members
	model = Model.new(members)
	model.start(profile)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color("#101119")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var display := SubViewportContainer.new()
	display.position = Vector2(24, 70)
	display.size = Vector2(1232, 310)
	display.stretch = true
	add_child(display)
	battle_view = SubViewport.new()
	battle_view.size = Vector2i(1232, 310)
	battle_view.own_world_3d = true
	display.add_child(battle_view)
	build_stage()
	display.hide()
	party_canvas = PartyCanvas.new()
	party_canvas.battle = true
	party_canvas.members = members
	party_canvas.enemies = model.enemies
	party_canvas.position = Vector2(16, 60)
	party_canvas.size = Vector2(944, 328)
	add_child(party_canvas)
	party_hud = PartyHUD.new()
	party_hud.members = members
	add_child(party_hud)
	for rect in [Rect2(16,399,200,221), Rect2(231,399,414,221), Rect2(660,399,300,221)]:
		var panel := Panel.new()
		panel.position = rect.position
		panel.size = rect.size
		var style := StyleBoxFlat.new()
		style.bg_color = Color("#1b2736")
		style.border_color = Color("#a99576")
		style.set_border_width_all(1)
		panel.add_theme_stylebox_override("panel", style)
		add_child(panel)
	menu_title = label_at(Vector2(28, 405), 20)
	description = label_at(Vector2(674, 413), 17)
	description.size = Vector2(270, 195)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(241, 410)
	scroll.size = Vector2(393, 199)
	add_child(scroll)
	submenu = VBoxContainer.new()
	submenu.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(submenu)
	heading = label_at(Vector2(30, 20), 25)
	intent_label = label_at(Vector2(30, 51), 16)
	intent_label.modulate = Color("#e7bc77")
	roster = label_at(Vector2(32, 383), 17)
	roster.hide()
	enemy_buttons = VBoxContainer.new()
	enemy_buttons.position = Vector2(32, 435)
	add_child(enemy_buttons)
	enemy_buttons.hide()
	ally_buttons = VBoxContainer.new()
	ally_buttons.position = Vector2(32, 476)
	add_child(ally_buttons)
	ally_buttons.hide()
	command_box = VBoxContainer.new()
	command_box.position = Vector2(28, 439)
	command_box.add_theme_constant_override("separation", 1)
	add_child(command_box)
	log_label = label_at(Vector2(22, 632), 16)
	log_label.size = Vector2(940, 80)
	log_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return_button = Button.new()
	return_button.position = Vector2(1030, 630)
	return_button.size = Vector2(210, 48)
	return_button.hide()
	add_child(return_button)
	add_log("魔物が現れた！ 全員の行動を選択してください。")
	actor = model.living(members)[0]
	refresh()

func label_at(pos: Vector2, font_size: int) -> Label:
	var result := Label.new()
	result.position = pos
	result.add_theme_font_size_override("font_size", font_size)
	add_child(result)
	return result

func button(parent: Node, text: String, action: Callable, disabled := false) -> Button:
	var result := Button.new()
	result.text = text
	result.custom_minimum_size = Vector2(174, 29)
	result.disabled = disabled
	result.pressed.connect(action)
	parent.add_child(result)
	return result

func clear(parent: Node) -> void:
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()

func build_stage() -> void:
	var stage := Node3D.new()
	battle_view.add_child(stage)
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.background_mode = Environment.BG_COLOR
	environment.environment.background_color = Color("#171722")
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color("#bcc3e0")
	environment.environment.ambient_light_energy = 0.6
	stage.add_child(environment)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 4.4
	camera.position = Vector3(0, 12, 14)
	stage.add_child(camera)
	camera.look_at(Vector3(0, 0.5, 0))
	camera.current = true
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-45, -25, 0)
	light.light_energy = 1.3
	stage.add_child(light)
	Visual.part(stage, Vector3(0, -0.12, 0), Vector3(15, 0.2, 5), Color("#34303b"))
	for i in range(members.size()):
		var body := Visual.build(members[i])
		body.position = Vector3(2.0 + int(i / 3) * 1.25, 0, (i % 3 - 1) * 1.8)
		body.rotation.y = PI / 2
		stage.add_child(body)
		figures.append(body)
	for i in range(model.enemies.size()):
		var body := Node3D.new()
		body.position = Vector3(-3.2 + i * 0.45, 0, (i - 1) * 1.8)
		if model.enemies[i].get("visual") == "guardian":
			body.position = Vector3(-2.9, 0, 0)
			stage.add_child(body)
			Visual.part(body, Vector3(0, 0.83, 0), Vector3(0.82, 1.08, 0.68), Color("#747c88"))
			Visual.part(body, Vector3(0, 1.68, 0), Vector3(0.75, 0.65, 0.65), Color("#949ba5"))
			for side in [-1, 1]:
				Visual.part(body, Vector3(side * 0.58, 0.90, 0), Vector3(0.36, 0.93, 0.46), Color("#65717d"))
				Visual.part(body, Vector3(side * 0.23, 0.22, 0), Vector3(0.36, 0.45, 0.55), Color("#515c69"))
				Visual.part(body, Vector3(side * 0.17, 1.72, 0.34), Vector3(0.12, 0.09, 0.04), Color("#f3bd62"))
			body.rotation.y = PI / 5
			slimes.append(body)
			continue
		stage.add_child(body)
		var mesh := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 0.53
		sphere.height = 0.75
		mesh.mesh = sphere
		mesh.position.y = 0.38
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color("#64a394")
		mesh.material_override = mat
		body.add_child(mesh)
		for side in [-1, 1]:
			Visual.part(body, Vector3(0.43, 0.48, side * 0.16), Vector3(0.10, 0.09, 0.06), Color("#15242b"))
		slimes.append(body)

func add_log(message: String) -> void:
	logs.append(message)
	while logs.size() > 3:
		logs.pop_front()
	if log_label:
		log_label.text = "\n".join(logs)

func refresh() -> void:
	intent_label.text = model.intent() if not ended and not resolving else ""
	var lines: Array[String] = []
	for i in range(members.size()):
		var m: Dictionary = members[i]
		lines.append("%s Lv%d HP %d/%d MP %d" % [m.name, m.level, m.hp, m.max_hp, m.mp])
		Visual.pose(figures[i], 0, false, m.hp > 0)
	roster.text = "   |   ".join(lines.slice(0, 3)) + "\n" + "   |   ".join(lines.slice(3))
	for i in range(slimes.size()):
		slimes[i].visible = model.enemies[i].hp > 0
	party_hud.selected = actor if not resolving else -1
	party_canvas.selected = party_hud.selected
	party_canvas.target = enemy_target
	clear(submenu)
	clear(command_box)
	clear(enemy_buttons)
	clear(ally_buttons)
	if resolving or model.outcome() != "":
		return
	heading.text = "TURN %d   /   %s［%s］の行動  (%d / %d)" % [turn_number, members[actor].name, members[actor].job, commands.size() + 1, model.living(members).size()]
	menu_title.text = members[actor].name
	button(command_box, "攻撃", open_targets.bind("attack"))
	button(command_box, "スキル", open_menu.bind("skills"))
	button(command_box, "防御", choose.bind("guard"))
	button(command_box, "持ち物", open_menu.bind("items"))
	button(command_box, "逃走", escape)
	refresh_submenu()

func open_menu(value: String) -> void:
	menu = value
	refresh()

func open_targets(kind: String) -> void:
	pending_kind = kind
	menu = "targets"
	refresh()

func choose_item(id: String) -> void:
	pending_item = id
	open_targets("item")

func refresh_submenu() -> void:
	clear(submenu)
	var job: Dictionary = Data.JOBS[members[actor].job]
	description.text = "コマンドを選択してください。"
	if menu == "skills":
		description.text = "%s：消費MP %d\n\nスキルを選んだ後に対象を指定します。" % [job.skill, job.cost]
		button(submenu, "%s  MP%d" % [job.skill, job.cost], open_targets.bind("skill"), members[actor].mp < job.cost)
		for skill in members[actor].get("skills", []):
			if skill != job.skill: button(submenu, skill + "（常時効果）", func() -> void: pass, true)
	elif menu == "items":
		description.text = "アイテムを選び、対象の仲間を指定します。\n\n使用した時点で1個消費します。"
		for id in Loot.ITEMS:
			var reserved := 0
			for command in commands:
				if command.get("item", "") == id: reserved += 1
			button(submenu, "%s ×%d" % [Loot.ITEMS[id].name, bag.get(id,0)], choose_item.bind(id), bag.get(id,0) <= reserved or Loot.ITEMS[id].stat == "")
	elif menu == "targets":
		var healing: bool = pending_kind == "item" or (pending_kind == "skill" and members[actor].job == "聖職者")
		description.text = "対象を選ぶと行動が確定します。"
		if pending_kind == "item": description.text = Loot.ITEMS[pending_item].description
		var group: Array = members if healing else model.enemies
		for i in range(group.size()):
			var disabled: bool = group[i].hp == 0
			if pending_kind == "item":
				var stat: String = Loot.ITEMS[pending_item].stat
				disabled = disabled or group[i][stat] >= group[i]["max_" + stat]
			button(submenu, "%s HP%d" % [group[i].name, group[i].hp], confirm_target.bind(i, healing), disabled)
	else:
		description.text = "スキル・持ち物は一覧から選択。\n\n対象の決定後、次の仲間へ進みます。"
		button(submenu, "全員の行動を選び直す", reset_commands, commands.is_empty())
	if menu != "main": button(submenu, "戻る", open_menu.bind("main"))

func confirm_target(index: int, healing: bool) -> void:
	if healing: ally_target = index
	else: enemy_target = index
	choose(pending_kind)

func select_enemy(index: int) -> void:
	enemy_target = index
	refresh()

func select_ally(index: int) -> void:
	ally_target = index
	refresh()

func reset_commands() -> void:
	menu = "main"
	commands.clear()
	actor = model.living(members)[0]
	refresh()

func choose(kind: String) -> void:
	if resolving:
		return
	if kind == "skill" and members[actor].mp < Data.JOBS[members[actor].job].cost:
		return
	commands.append({"actor": actor, "kind": kind, "item": pending_item if kind == "item" else "", "target": ally_target if kind == "item" or (kind == "skill" and members[actor].job == "聖職者") else enemy_target})
	menu = "main"
	var alive: Array = model.living(members)
	if commands.size() < alive.size():
		actor = alive[commands.size()]
		ally_target = alive[0]
		for index in alive:
			if float(members[index].hp) / members[index].max_hp < float(members[ally_target].hp) / members[ally_target].max_hp:
				ally_target = index
		refresh()
	else:
		resolve_round()

func resolve_round() -> void:
	resolving = true
	heading.text = "TURN %d   /   行動中" % turn_number
	refresh()
	for action in model.order(commands):
		var event: Dictionary
		if action.side == "party" and action.kind == "item":
			event = {"side": "party", "actor": action.actor, "kind": "skip", "text": ""}
			if members[action.actor].hp > 0:
				var result := Loot.use_item(bag, action.item, members[action.target])
				event.kind = "heal"
				event.text = result.text
		else:
			event = model.execute(action)
		if event.kind == "skip":
			continue
		add_log(event.text)
		party_canvas.action_actor = event.actor if event.side == "party" else -1
		party_canvas.action_kind = event.kind
		var figure: Node3D = figures[event.actor] if event.side == "party" else slimes[event.actor]
		var original := figure.position
		var tween := create_tween()
		if event.kind == "quake" or event.kind == "charge":
			tween.tween_property(figure, "position:y", 0.25, 0.16)
		elif event.kind == "heal" or (event.kind == "skill" and event.side == "party" and members[event.actor].job == "魔導師"):
			tween.tween_property(figure, "position:y", 0.3, 0.16)
		elif event.kind != "guard":
			tween.tween_property(figure, "position:x", original.x + (-0.5 if event.side == "party" else 0.5), 0.16)
		else:
			tween.tween_interval(0.16)
		tween.tween_property(figure, "position", original, 0.16)
		await tween.finished
		party_canvas.action_actor = -1
		refresh()
		await get_tree().create_timer(0.25).timeout
		if model.outcome() != "":
			break
	var result: String = model.outcome()
	if result != "":
		end_battle(result)
		return
	turn_number += 1
	resolving = false
	reset_commands()

func escape() -> void:
	if resolving:
		return
	if model.rng.randf() < 0.65:
		end_battle("escaped")
	else:
		add_log("逃走に失敗！ 敵が襲いかかる。")
		commands.clear()
		resolve_round()

func end_battle(result: String) -> void:
	if ended:
		return
	ended = true
	resolving = true
	refresh()
	if result == "victory":
		party_canvas.victorious = true
		heading.text = "VICTORY   /   戦闘に勝利"
		for member in members:
			if member.hp > 0 and Data.grant_xp(member, model.reward_xp):
				add_log("%sは成長可能です。街の冒険者ギルドで確認してください。" % member.name)
		add_log("生存者それぞれに%d EXP。" % model.reward_xp)
		return_button.text = "戦闘を終える"
	elif result == "defeat":
		heading.text = "DEFEAT   /   パーティーは全滅した"
		add_log("街へ搬送します。教会で蘇生し、宿屋で回復してください。")
		return_button.text = "地上へ戻る"
	else:
		heading.text = "ESCAPED   /   逃走した"
		return_button.text = "探索に戻る"
	refresh()
	return_button.pressed.connect(func() -> void: finished.emit(result), CONNECT_ONE_SHOT)
	return_button.show()


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not resolving and menu != "main":
		open_menu("main")
		get_viewport().set_input_as_handled()
