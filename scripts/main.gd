extends Node

const PartyHUD = preload("res://scripts/party_hud.gd")
const PartyCanvas = preload("res://scripts/party_canvas.gd")
const Data = preload("res://scripts/adventurer.gd")
const Visual = preload("res://scripts/adventurer_visual.gd")
const Battle = preload("res://scripts/battle_screen.gd")
const Loot = preload("res://scripts/loot_model.gd")
const Saves = preload("res://scripts/campaign_save.gd")
const ChestPanel = preload("res://scripts/chest_panel.gd")
const InventoryPanel = preload("res://scripts/inventory_panel.gd")
const Dungeon = preload("res://scripts/dungeon_generator.gd")
const MapPanel = preload("res://scripts/dungeon_map.gd")
const Encounters = preload("res://scripts/encounters.gd")
const Traps = preload("res://scripts/floor_traps.gd")
const TrapPanel = preload("res://scripts/trap_panel.gd")
const Shop = preload("res://scripts/shop_model.gd")
const GuildPanel = preload("res://scripts/guild_panel.gd")
const TownPanel = preload("res://scripts/town_panel.gd")
const ShopPanel = preload("res://scripts/shop_panel.gd")
const SIZE := 20
const STEP := 3.0
const DIRECTIONS := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
var cells: Dictionary = {}
var doors: Dictionary = {}
var tile := Vector2i(10, 17)
var facing := 0
var exploring := false
var moving := false
var dungeon_view: SubViewport
var dungeon_display: SubViewportContainer
var party_canvas: Control
var party_hud: Control
var world: Node3D
var rig: Node3D
var party: Node3D
var title: Control
var hud: Control
var status: Label
var hint: Label
var clock := 0.0
var resume_place := "town"
var shop_stock: Dictionary = {}
var selection_panel: Panel
var members: Array = Data.initial_party()
var member_label: Label
var ui_layer: CanvasLayer
var details: Panel
var battle_screen: Control
var visited_rooms: Dictionary = {}
var safe_steps := 3
var encounter_rng := RandomNumberGenerator.new()
var encounters_enabled := true
var bag: Dictionary = Loot.initial_bag()
var gold := 0
var pending_chest: Dictionary = {}
var loot_rng := RandomNumberGenerator.new()
var chest_panel: Panel
var inventory_panel: Panel
var save_notice: Label
var save_indicator: Label
var start_button: Button
var new_game_dialog: ConfirmationDialog
var save_path := "user://usazardry_v1.json"
var saving_enabled := true
var save_blocked := false
var run_seed := 0
var generation := 0
var floor_index := 0
var returns := 0
var on_expedition := false
var legacy_first := false
var floors: Array = Saves.empty_floors()
var layout: Dictionary
var discovered: Dictionary = {}
var map_panel: Control
var progress_label: Label
var difficulty := 0
var other_floors: Array = Saves.empty_floors(10)
var beginner_cleared := false
var boss_defeated_generation := -1
var active_boss := false
var boss_marker: Label3D
var boss_dialog: ConfirmationDialog
var completion_panel: Panel
var dungeon_choices: HBoxContainer
var floor_traps: Dictionary = {}
var known_traps: Array = []
var spent_traps: Array = []
var trap_markers: Dictionary = {}
var trap_panel: Panel
var trap_target := ""
var hazard_notice := ""
var traps_enabled := true
var registered_members: Array = []
var guild_panel: Panel
var town_panel: Panel
var shop_panel: Panel
var shop_button: Button

func _ready() -> void:
	encounter_rng.randomize()
	loot_rng.randomize()
	run_seed = encounter_rng.randi_range(1, 1000000000)
	layout = Dungeon.generate(run_seed, 0, legacy_first)
	tile = layout.up
	build_world()
	build_ui()
	if saving_enabled and (FileAccess.file_exists(save_path) or FileAccess.file_exists(save_path + ".bak")):
		load_saved_game()
	show_title()

func material(color: Color) -> StandardMaterial3D:
	var result := StandardMaterial3D.new()
	result.albedo_color = color
	result.roughness = 0.92
	return result

func box(parent: Node3D, pos: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	node.material_override = material(color)
	node.position = pos
	parent.add_child(node)
	return node

func build_world() -> void:
	boss_marker = null
	trap_markers.clear()
	floor_traps = Traps.generate(layout, run_seed + generation * 1000003 + difficulty * 2000033, floor_index, difficulty)
	if dungeon_view == null:
		dungeon_display = SubViewportContainer.new()
		dungeon_display.position = Vector2(16, 60)
		dungeon_display.size = Vector2(944, 560)
		dungeon_display.stretch = true
		dungeon_display.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(dungeon_display)
		dungeon_view = SubViewport.new()
		dungeon_view.size = Vector2i(944, 560)
		dungeon_view.own_world_3d = true
		dungeon_display.add_child(dungeon_view)
	world = Node3D.new()
	dungeon_view.add_child(world)
	var ambient := WorldEnvironment.new()
	ambient.environment = Environment.new()
	ambient.environment.background_mode = Environment.BG_COLOR
	ambient.environment.background_color = Color("#10151d")
	ambient.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ambient.environment.ambient_light_color = Color("#b1bdcb")
	ambient.environment.ambient_light_energy = 0.45
	world.add_child(ambient)
	cells = layout.cells
	for cell: Vector2i in cells:
		var origin := Vector3(cell.x * STEP, 0, cell.y * STEP)
		box(world, origin + Vector3(0, -0.1, 0), Vector3(STEP, 0.2, STEP), Color("#25262c"))
		box(world, origin + Vector3(0, 3.0, 0), Vector3(STEP, 0.2, STEP), Color("#17171c"))
		for direction: Vector2i in DIRECTIONS:
			if not cells.has(cell + direction):
				var wall_size := Vector3(STEP, 3, 0.14) if direction.y != 0 else Vector3(0.14, 3, STEP)
				box(world, origin + Vector3(direction.x * STEP / 2, 1.5, direction.y * STEP / 2), wall_size, Color("#45414a"))
	for id in floor_traps:
		var pos := Traps.position(id)
		var marker := box(world, Vector3(pos.x * STEP, 0.04, pos.y * STEP), Vector3(2.25, 0.07, 2.25), Color("#b75644"))
		marker.visible = false
		trap_markers[id] = marker
	for pair in layout.doors.values():
		add_door(pair[0], pair[1])
	for stair in [layout.up, layout.down]:
		var is_up: bool = stair == layout.up
		box(world, Vector3(stair.x * STEP, 0.03, stair.y * STEP), Vector3(1.5, 0.06, 1.5), Color("#4a999b") if is_up else Color("#ad863c"))
		for step_index in range(5):
			box(world, Vector3(stair.x * STEP, 0.05 + step_index * 0.055, stair.y * STEP + 0.6 - step_index * 0.3), Vector3(1.65, 0.10, 0.28), Color("#a5abae"))
		var sign_label := Label3D.new()
		sign_label.text = ("出口 [F]" if floor_index == 0 else "上り階段 [F]") if is_up else (("石の番人 [F]" if difficulty == 0 else "最深部") if floor_index == depth_limit() - 1 else "下り階段 [F]")
		if not is_up and difficulty == 0 and floor_index == 2:
			boss_marker = sign_label
			if boss_defeated_generation == generation:
				sign_label.text = "番人撃破済み"
		sign_label.font_size = 45
		sign_label.pixel_size = 0.0012
		sign_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sign_label.no_depth_test = false
		sign_label.position = Vector3(stair.x * STEP, 1.95, stair.y * STEP)
		world.add_child(sign_label)
	rig = Node3D.new()
	world.add_child(rig)
	var camera := Camera3D.new()
	camera.position = Vector3(0, 1.85, 1.12)
	camera.rotation_degrees.x = -22
	camera.fov = 70
	camera.far = 12
	camera.current = true
	rig.add_child(camera)
	var light := OmniLight3D.new()
	light.position = Vector3(0, 2, -0.6)
	light.light_color = Color("#ffd6a2")
	light.light_energy = 1.7
	light.omni_range = 7
	rig.add_child(light)
	# Opaque darkness closes the view at the far edge of the next tile.
	var darkness := box(rig, Vector3(0, 1.5, -STEP * 1.5), Vector3(30, 12, 0.05), Color.BLACK)
	var dark_material := material(Color.BLACK)
	dark_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	darkness.material_override = dark_material
	party = Node3D.new()
	rig.add_child(party)
	party.hide()
	for i in range(members.size()):
		var body := Visual.build(members[i])
		party.add_child(body)
		body.position = Vector3((i % 3 - 1) * 0.57, 0, -0.85 - int(i / 3) * 0.75)
	sync_rig()

func edge_key(a: Vector2i, b: Vector2i) -> String:
	if a.x > b.x or (a.x == b.x and a.y > b.y):
		return "%s:%s" % [b, a]
	return "%s:%s" % [a, b]

func add_door(a: Vector2i, b: Vector2i) -> void:
	var center := Vector3((a.x + b.x) * STEP / 2, 1.4, (a.y + b.y) * STEP / 2)
	var size := Vector3(2.9, 2.8, 0.18) if a.y != b.y else Vector3(0.18, 2.8, 2.9)
	doors[edge_key(a, b)] = box(world, center, size, Color("#704531"))

func build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	ui_layer = layer
	title = Control.new()
	title.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(title)
	var background := ColorRect.new()
	background.color = Color.BLACK
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	title.add_child(background)
	var stack := VBoxContainer.new()
	stack.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	stack.position = Vector2(-470, -285)
	stack.size = Vector2(940, 570)
	stack.add_theme_constant_override("separation", 12)
	title.add_child(stack)
	var logo := TextureRect.new()
	logo.texture = load("res://Usazardry_logo.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.custom_minimum_size = Vector2(940, 270)
	stack.add_child(logo)
	var subtitle := Label.new()
	subtitle.text = "PLAYGROUND OF THE VORPAL BUNNY"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.modulate = Color("#a78c8c")
	stack.add_child(subtitle)
	subtitle.hide()
	var start := Button.new()
	start_button = start
	start.text = "つづき"
	start.custom_minimum_size.y = 52
	start.pressed.connect(continue_game)
	stack.add_child(start)
	progress_label = Label.new()
	progress_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(progress_label)
	dungeon_choices = HBoxContainer.new()
	dungeon_choices.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_child(dungeon_choices)
	boss_dialog = ConfirmationDialog.new()
	boss_dialog.title = "初級ボス：石の番人"
	boss_dialog.dialog_text = "石の番人に挑みますか？\n推奨：Lv3以上。HPとMPを整えて挑みましょう。\n溜め動作の次のターンは全体攻撃です。"
	boss_dialog.confirmed.connect(begin_boss)
	layer.add_child(boss_dialog)
	shop_button = Button.new()
	shop_button.text = "街へ：宿屋・教会・道具屋"
	shop_button.pressed.connect(show_town)
	stack.add_child(shop_button)
	var fresh := Button.new()
	fresh.text = "はじめから"
	fresh.custom_minimum_size.y = 52
	fresh.pressed.connect(func() -> void:
		if FileAccess.file_exists(save_path): new_game_dialog.popup_centered()
		else: new_game())
	stack.add_child(fresh)
	stack.move_child(fresh, stack.get_children().find(start))
	save_notice = Label.new()
	save_notice.text = ""
	save_notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	save_notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(save_notice)
	new_game_dialog = ConfirmationDialog.new()
	new_game_dialog.title = "新しい冒険"
	new_game_dialog.dialog_text = "現在の冒険と保存データを新しい冒険で置き換えます。よろしいですか？"
	new_game_dialog.confirmed.connect(new_game)
	layer.add_child(new_game_dialog)
	var quit := Button.new()
	quit.text = "終了"
	quit.custom_minimum_size.y = 52
	quit.pressed.connect(func() -> void: get_tree().quit())
	stack.add_child(quit)
	hud = Control.new()
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(hud)
	party_canvas = PartyCanvas.new()
	party_canvas.position = Vector2(16, 60)
	party_canvas.size = Vector2(944, 560)
	party_canvas.members = members
	hud.add_child(party_canvas)
	party_hud = PartyHUD.new()
	party_hud.members = members
	hud.add_child(party_hud)
	status = Label.new()
	status.position = Vector2(28, 22)
	status.add_theme_font_size_override("font_size", 17)
	hud.add_child(status)
	save_indicator = Label.new()
	save_indicator.position = Vector2(875, 20)
	save_indicator.size.x = 370
	save_indicator.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	save_indicator.add_theme_font_size_override("font_size", 15)
	hud.add_child(save_indicator)
	hint = Label.new()
	hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	hint.position = Vector2(28, -86)
	hint.size = Vector2(1210, 80)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_font_size_override("font_size", 16)
	hud.add_child(hint)
	member_label = Label.new()
	member_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	member_label.position = Vector2(28, -52)
	member_label.add_theme_font_size_override("font_size", 16)
	member_label.modulate = Color("#ddc3aa")
	hud.add_child(member_label)
	member_label.hide()
	details = Panel.new()
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color("#15151f")
	panel_style.border_color = Color("#806d65")
	panel_style.set_border_width_all(2)
	details.add_theme_stylebox_override("panel", panel_style)
	details.position = Vector2(90, 60)
	details.size = Vector2(1100, 590)
	layer.add_child(details)
	details.hide()

func show_title() -> void:
	progress_label.text = "%s B1～B%d ／ 初級%s ／ 再構築まであと%d回" % [Encounters.NAMES[difficulty], depth_limit(), "クリア済み" if beginner_cleared else "未クリア", 10 - returns]
	progress_label.hide()
	dungeon_choices.hide()
	shop_button.hide()
	start_button.disabled = save_blocked or not FileAccess.file_exists(save_path)
	shop_button.disabled = on_expedition or save_blocked
	shop_button.tooltip_text = "街の施設を使うには出口から地上へ帰還してください。"
	boss_dialog.hide()
	exploring = false
	title.show()
	hud.hide()
	world.hide()

func start_exploration() -> void:
	if members.is_empty():
		show_town("冒険者ギルドでパーティーを編成してください。")
		return
	if not on_expedition and Loot.living(members).is_empty():
		show_town("全員が死亡しています。教会で蘇生してください。")
		return
	close_town_panel()
	if save_blocked:
		return
	on_expedition = true
	resume_place = "dungeon"
	exploring = true
	title.hide()
	hud.show()
	world.show()
	mark_seen()
	update_hud("階段の上でF ／ Mで探索マップを表示できます。")
	if not hazard_notice.is_empty():
		show_trap_result()
	elif not pending_chest.is_empty():
		show_chest()
	save_checkpoint()

func sync_rig() -> void:
	rig.position = Vector3(tile.x * STEP, 0, tile.y * STEP)
	rig.rotation.y = -facing * PI / 2

func update_hud(message: String) -> void:
	status.text = "%s B%d  /  (%02d, %02d) %s  /  再構築まで%d回" % [Encounters.NAMES[difficulty], floor_index + 1, tile.x, tile.y, ["N", "E", "S", "W"][facing], 10 - returns]
	var location_note := ""
	if tile == layout.up:
		location_note = "［F：地上へ帰還］" if floor_index == 0 else "［F：上の階へ］"
	elif tile == layout.down:
		location_note = ("［F：石の番人に挑む］" if boss_defeated_generation != generation else "［この迷宮の番人は撃破済み］") if difficulty == 0 and floor_index == 2 else ("［中級最深部：ボスは今後追加］" if floor_index == depth_limit() - 1 else "［F：下の階へ］")
	var front_key := Traps.id(tile + DIRECTIONS[facing])
	if front_key in known_traps and not front_key in spent_traps and can_reach_front():
		location_note += "［正面に罠：Gで解除］"
	hint.text = location_note + " " + message + "\nW/S：前後移動  A/D：旋回  E：扉 F：階段 M：地図 T：調査 G：解除 P：能力 I：持物 F2：保存 Esc：戻る"
	var lines: Array[String] = []
	for member in members:
		lines.append("%s HP%d/%d MP%d" % [member.name, member.hp, member.max_hp, member.mp])
	member_label.text = "   |   ".join(lines.slice(0, 3)) + "\n" + "   |   ".join(lines.slice(3))

func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo() or not exploring or moving:
		return
	if boss_dialog.visible:
		return
	var key := (event as InputEventKey).physical_keycode
	if map_panel != null:
		if key == KEY_M or key == KEY_ESCAPE:
			map_panel.queue_free()
			map_panel = null
		return
	if inventory_panel != null:
		if key == KEY_I or key == KEY_ESCAPE:
			close_inventory()
		return
	if details.visible:
		if key == KEY_P or key == KEY_ESCAPE:
			details.hide()
		return
	match key:
		KEY_T:
			search_trap()
		KEY_G:
			open_trap_panel()
		KEY_F:
			use_stairs()
		KEY_M:
			show_map()
		KEY_I:
			show_inventory()
		KEY_F2:
			save_checkpoint(true)
		KEY_P:
			show_details()
		KEY_R:
			if floor_index == 0 and tile == layout.up:
				return_to_surface()
			else:
				update_hud("帰還するにはB1の出口へ戻ってください。")
		KEY_ESCAPE:
			show_title()
		KEY_W, KEY_UP:
			move_step(1)
		KEY_S, KEY_DOWN:
			move_step(-1)
		KEY_A, KEY_LEFT:
			turn(-1)
		KEY_D, KEY_RIGHT:
			turn(1)
		KEY_E, KEY_SPACE:
			var id := edge_key(tile, tile + DIRECTIONS[facing])
			if doors.has(id) and doors[id].visible:
				doors[id].hide()
				mark_seen()
				update_hud("扉を開けた。")
				save_checkpoint()
			else:
				update_hud("正面に閉じた扉はない。")

func turn(amount: int) -> void:
	moving = true
	var tween := create_tween()
	tween.tween_property(rig, "rotation:y", rig.rotation.y - amount * PI / 2, 0.18)
	await tween.finished
	facing = posmod(facing + amount, 4)
	sync_rig()
	moving = false
	mark_seen()
	update_hud("")
	save_checkpoint()

func move_step(amount: int) -> void:
	var next: Vector2i = tile + DIRECTIONS[facing] * amount
	var id := edge_key(tile, next)
	if not cells.has(next):
		update_hud("壁があり進めない。")
		return
	if doors.has(id) and doors[id].visible:
		update_hud("扉が閉じている。正面を向いてEで開けよう。")
		return
	moving = true
	var previous := tile
	tile = next
	var tween := create_tween()
	tween.tween_property(rig, "position", Vector3(tile.x * STEP, 0, tile.y * STEP), 0.32)
	await tween.finished
	moving = false
	mark_seen()
	update_hud("")
	if resolve_floor_trap():
		return
	check_encounter(previous)
	if battle_screen == null:
		save_checkpoint()

func _process(delta: float) -> void:
	clock += delta
	if party_canvas != null:
		party_canvas.members = members
		party_canvas.walking = moving
		party_hud.members = members
		dungeon_display.visible = world.visible
	if party == null:
		return
	for i in range(party.get_child_count()):
		Visual.pose(party.get_child(i), clock + i * 0.07, moving, members[i].hp > 0)

func room_at(position: Vector2i) -> int:
	return layout.rooms.get(position, 0)

func check_encounter(previous: Vector2i) -> void:
	if not encounters_enabled or tile == layout.up or tile == layout.down:
		return
	var room := room_at(tile)
	var entered := room != 0 and room_at(previous) != room and doors.has(edge_key(previous, tile))
	# Room-entry and ordinary movement checks are mutually exclusive.
	if entered and not visited_rooms.has(room):
		visited_rooms[room] = true
		if encounter_rng.randf() < 0.75:
			start_battle()
		return
	if safe_steps > 0:
		safe_steps -= 1
		return
	if encounter_rng.randf() < 0.08:
		start_battle()

func start_battle(profile: Dictionary = {}) -> void:
	if profile.is_empty():
		profile = Encounters.normal(floor_index, difficulty)
	active_boss = profile.boss
	exploring = false
	hud.hide()
	world.hide()
	battle_screen = Battle.new()
	ui_layer.add_child(battle_screen)
	battle_screen.setup(members, profile, bag)
	battle_screen.finished.connect(finish_battle)

func finish_battle(result: String) -> void:
	if battle_screen == null:
		return
	var boss_victory: bool = active_boss and result == "victory" and battle_screen.model.outcome() == "victory"
	active_boss = false
	battle_screen.queue_free()
	battle_screen = null
	safe_steps = 3
	if result == "defeat":
		return_to_surface()
		return
	if boss_victory:
		var first_clear := not beginner_cleared
		beginner_cleared = true
		boss_defeated_generation = generation
		if boss_marker != null:
			boss_marker.text = "番人撃破済み"
		if first_clear:
			gold += 200
			for member in members:
				if member.hp > 0 and not "初級踏破" in member.titles:
					member.titles.append("初級踏破")
		start_exploration()
		show_completion(first_clear)
		save_checkpoint()
		return
	if result == "victory" and loot_rng.randf() < 0.65:
		pending_chest = Loot.create_chest(loot_rng)
	start_exploration()
	update_hud("戦闘終了。出口から街へ帰還し、宿屋・教会を利用できます。")

func return_to_surface() -> void:
	store_floor()
	for state in floors + other_floors:
		state.open_doors.clear()
		state.rooms.clear()
	var rebuilt := false
	if on_expedition:
		returns += 1
		on_expedition = false
		if returns >= 10:
			returns = 0
			generation += 1
			legacy_first = false
			floors = Saves.empty_floors(depth_limit())
			other_floors = Saves.empty_floors(Encounters.DEPTHS[1 - difficulty])
			rebuilt = true
	select_floor(0, true)
	facing = 0
	sync_rig()
	safe_steps = 3
	show_title()
	save_checkpoint()
	if rebuilt:
		save_notice.text = "10回帰還しました。初級・中級の地形を再構築しました。"
	show_town("帰還しました。宿屋で回復、教会で蘇生できます。" + (" 地形を再構築しました。" if rebuilt else ""))

func show_details() -> void:
	for child in details.get_children():
		details.remove_child(child)
		child.queue_free()
	var header := Label.new()
	header.text = "冒険者たち    ／    P・Escで閉じる"
	header.position = Vector2(24, 16)
	header.add_theme_font_size_override("font_size", 24)
	details.add_child(header)
	for i in range(members.size()):
		var member: Dictionary = members[i]
		var entry := Label.new()
		entry.position = Vector2(24, 62 + i * 76)
		entry.add_theme_font_size_override("font_size", 18)
		entry.text = "%s［%s／%s］ Lv%d  EXP %d/%d  称号：%s%s\nHP %d/%d  MP %d/%d   ちから %d   すばやさ %d   きようさ %d   かしこさ %d" % [
			member.name, member.gender, member.job, member.level, member.xp, member.level * 30,
			"なし" if member.titles.is_empty() else "・".join(member.titles),
			"  【死亡】" if member.hp == 0 else "",
			member.hp, member.max_hp, member.mp, member.max_mp, member.str, member.agi, member.dex, member.int]
		details.add_child(entry)
	var note := Label.new()
	note.position = Vector2(24, 530)
	note.text = "職業・性別による仮の外見。名前・編成・成長値は試作用です。"
	details.add_child(note)
	details.show()



func show_inventory() -> void:
	if inventory_panel != null:
		return
	inventory_panel = InventoryPanel.new()
	ui_layer.add_child(inventory_panel)
	inventory_panel.configure()
	inventory_panel.refresh(bag, members, gold)
	inventory_panel.use_requested.connect(use_inventory_item)
	inventory_panel.closed.connect(close_inventory)

func close_inventory() -> void:
	if inventory_panel != null:
		inventory_panel.queue_free()
		inventory_panel = null
	update_hud("")

func use_inventory_item(id: String, target: int) -> void:
	if target < 0 or target >= members.size():
		return
	var result := Loot.use_item(bag, id, members[target])
	if result.ok:
		save_checkpoint()
	inventory_panel.refresh(bag, members, gold, result.text)
	update_hud(result.text)

func show_chest() -> void:
	exploring = false
	if chest_panel == null:
		chest_panel = ChestPanel.new()
		ui_layer.add_child(chest_panel)
		chest_panel.configure()
		chest_panel.action_requested.connect(chest_action)
		chest_panel.closed.connect(close_chest)
		chest_panel.selected = -1
	chest_panel.refresh(pending_chest, members)

func chest_action(action: String, actor: int) -> void:
	var result := Loot.act(pending_chest, members, bag, actor, action, loot_rng)
	gold += int(result.gold)
	if result.changed:
		save_checkpoint()
	chest_panel.refresh(pending_chest, members)
	update_hud("")

func close_chest() -> void:
	if not pending_chest.get("resolved", false):
		return
	pending_chest = {}
	chest_panel.queue_free()
	chest_panel = null
	if Loot.living(members).is_empty():
		return_to_surface()
	else:
		start_exploration()

func snapshot() -> Dictionary:
	store_floor()
	var open_doors: Array = []
	for id in doors:
		if not doors[id].visible:
			open_doors.append(id)
	return {
		"version": Saves.VERSION, "map": Saves.MAP_ID,
		"resume_place": resume_place, "shop_stock": shop_stock.duplicate(),
		"run_seed": run_seed, "generation": generation, "floor_index": floor_index,
		"returns": returns, "on_expedition": on_expedition, "legacy_first": legacy_first,
		"floors": floors.duplicate(true), "other_floors": other_floors.duplicate(true),
		"difficulty": difficulty, "beginner_cleared": beginner_cleared,
		"boss_defeated_generation": boss_defeated_generation, "hazard_notice": hazard_notice,
		"registered_members": registered_members.duplicate(true), "members": members.duplicate(true), "bag": bag.duplicate(true),
		"gold": gold, "tile": [tile.x, tile.y], "facing": facing,
		"open_doors": open_doors, "rooms": visited_rooms.keys(),
		"safe_steps": safe_steps, "encounter_rng": str(encounter_rng.state),
		"loot_rng": str(loot_rng.state), "chest": pending_chest.duplicate(true)
	}

func save_checkpoint(manual := false) -> bool:
	if not saving_enabled or save_blocked or battle_screen != null or moving:
		return false
	var state := snapshot()
	var error := Saves.validate(state)
	if error == "":
		error = Saves.write(save_path, state)
	if error != "":
		save_notice.text = "保存失敗：" + error
		save_indicator.text = save_notice.text
		save_indicator.modulate = Color("#ff9898")
		if hud.visible:
			update_hud(save_notice.text)
		return false
	save_notice.text = "冒険を保存しました ／ 次回も「続きから」で再開できます"
	save_indicator.text = "自動保存済み"
	save_indicator.modulate = Color("#9fbdac")
	if manual:
		update_hud("保存しました。")
	return true

func load_saved_game() -> bool:
	var result := Saves.read(save_path)
	if not result.ok:
		save_notice.text = result.message + " 元のデータは上書きしていません。"
		save_blocked = true
		start_button.disabled = true
		return false
	var state: Dictionary = result.data
	resume_place = state.get("resume_place", "dungeon" if state.on_expedition else "town")
	shop_stock = state.get("shop_stock", {})
	run_seed = int(state.run_seed)
	generation = int(state.generation)
	floor_index = int(state.floor_index)
	returns = int(state.returns)
	on_expedition = state.on_expedition
	legacy_first = state.legacy_first
	floors = state.floors
	other_floors = state.other_floors
	hazard_notice = state.hazard_notice
	difficulty = int(state.difficulty)
	beginner_cleared = state.beginner_cleared
	boss_defeated_generation = int(state.boss_defeated_generation)
	select_floor(floor_index, true)
	registered_members = state.get("registered_members", [])
	members = state.members
	for member in members:
		for key in ["level", "xp", "hp", "max_hp", "mp", "max_mp", "str", "agi", "dex", "int"]:
			member[key] = int(member[key])
	bag = state.bag
	for id in bag:
		bag[id] = int(bag[id])
	gold = int(state.gold)
	tile = Vector2i(state.tile[0], state.tile[1])
	facing = int(state.facing)
	safe_steps = int(state.safe_steps)
	visited_rooms.clear()
	for id in state.rooms:
		visited_rooms[int(id)] = true
	for id in doors:
		doors[id].visible = not id in state.open_doors
	encounter_rng.state = int(state.encounter_rng)
	loot_rng.state = int(state.loot_rng)
	pending_chest = state.chest
	if not pending_chest.is_empty():
		pending_chest.gold = int(pending_chest.gold)
		pending_chest.count = int(pending_chest.count)
	rebuild_party()
	sync_rig()
	save_blocked = false
	start_button.disabled = false
	save_notice.text = result.message if result.message != "" else "保存した冒険を読み込みました"
	return true

func rebuild_party() -> void:
	for child in party.get_children():
		party.remove_child(child)
		child.queue_free()
	for i in range(members.size()):
		var body := Visual.build(members[i])
		party.add_child(body)
		body.position = Vector3((i % 3 - 1) * 0.57, 0, -0.85 - int(i / 3) * 0.75)

func new_game() -> void:
	registered_members = []
	members = []
	shop_stock = {}
	resume_place = "guild"
	bag = Loot.initial_bag()
	gold = 0
	pending_chest = {}
	hazard_notice = ""
	save_blocked = false
	start_button.disabled = false
	encounter_rng.randomize()
	loot_rng.randomize()
	run_seed = encounter_rng.randi_range(1, 1000000000)
	generation = 0
	returns = 0
	on_expedition = false
	legacy_first = false
	difficulty = 0
	beginner_cleared = false
	boss_defeated_generation = -1
	other_floors = Saves.empty_floors(10)
	floors = Saves.empty_floors()
	select_floor(0, true)
	rebuild_party()
	close_town_panel()
	show_guild()


func store_floor() -> void:
	var opened: Array = []
	for id in doors:
		if not doors[id].visible:
			opened.append(id)
	var seen: Array = []
	for pos: Vector2i in discovered:
		seen.append([pos.x, pos.y])
	floors[floor_index] = {"open_doors": opened, "rooms": visited_rooms.keys(), "seen": seen, "trap_known": known_traps.duplicate(), "trap_spent": spent_traps.duplicate()}

func select_floor(index: int, arrive_up: bool) -> void:
	floor_index = index
	layout = Dungeon.generate(run_seed + generation * 1000003 + difficulty * 2000033, index, legacy_first and difficulty == 0)
	tile = layout.up if arrive_up else layout.down
	if world != null:
		world.hide()
		world.get_parent().remove_child(world)
		world.queue_free()
	doors.clear()
	visited_rooms.clear()
	discovered.clear()
	known_traps = []
	spent_traps = []
	build_world()
	var state: Dictionary = floors[index]
	known_traps = state.trap_known.duplicate()
	spent_traps = state.trap_spent.duplicate()
	for id in state.open_doors:
		if doors.has(id):
			doors[id].hide()
	for room in state.rooms:
		visited_rooms[int(room)] = true
	for pos in state.seen:
		discovered[Vector2i(pos[0], pos[1])] = true
	mark_seen()
	safe_steps = 3

func use_stairs() -> void:
	if difficulty == 0 and floor_index == 2 and tile == layout.down:
		if boss_defeated_generation == generation:
			update_hud("この迷宮の石の番人は撃破済みです。")
		else:
			boss_dialog.popup_centered()
		return
	if tile == layout.up:
		if floor_index == 0:
			return_to_surface()
			return
		store_floor()
		select_floor(floor_index - 1, false)
	elif tile == layout.down and floor_index < depth_limit() - 1:
		store_floor()
		select_floor(floor_index + 1, true)
	else:
		update_hud("階段のあるマスでFを押してください。")
		return
	update_hud("階段を移動しました。")
	save_checkpoint()

func mark_seen() -> void:
	discovered[tile] = true
	var next: Vector2i = tile + DIRECTIONS[facing]
	var edge_id := edge_key(tile, next)
	if cells.has(next) and (not doors.has(edge_id) or not doors[edge_id].visible):
		discovered[next] = true
	if traps_enabled:
		for pos in [tile, next]:
			var key := Traps.id(pos)
			if floor_traps.has(key) and (pos == tile or can_reach_front()) and Traps.detects(members, floor_traps[key]) and not key in known_traps:
				known_traps.append(key)
	refresh_trap_markers()

func show_map() -> void:
	map_panel = MapPanel.new()
	ui_layer.add_child(map_panel)
	map_panel.setup(layout, discovered, tile, facing, floor_index, difficulty, known_traps, spent_traps)



func depth_limit() -> int:
	return Encounters.DEPTHS[difficulty]

func begin_boss() -> void:
	boss_dialog.hide()
	if difficulty != 0 or floor_index != 2 or tile != layout.down or boss_defeated_generation == generation or battle_screen != null:
		return
	save_checkpoint()
	start_battle(Encounters.guardian())

func refresh_dungeon_choices() -> void:
	for child in dungeon_choices.get_children():
		dungeon_choices.remove_child(child)
		child.queue_free()
	for index in range(2):
		var button := Button.new()
		button.text = "%s%s（%d階層）" % ["▶ " if index == difficulty else "", Encounters.NAMES[index], Encounters.DEPTHS[index]]
		if index == 1 and not beginner_cleared:
			button.text = "中級：初級クリアで解放"
		button.disabled = on_expedition or index == difficulty or (index == 1 and not beginner_cleared) or save_blocked
		button.tooltip_text = "ダンジョンの変更は地上に帰還してから行えます。"
		button.pressed.connect(select_dungeon.bind(index))
		dungeon_choices.add_child(button)

func select_dungeon(index: int) -> bool:
	if on_expedition or not index in [0, 1] or index == difficulty or (index == 1 and not beginner_cleared) or not pending_chest.is_empty() or save_blocked:
		return false
	store_floor()
	var previous: Array = floors
	floors = other_floors
	other_floors = previous
	difficulty = index
	select_floor(0, true)
	facing = 0
	sync_rig()
	show_title()
	save_checkpoint()
	return true

func show_completion(first_clear: bool) -> void:
	exploring = false
	hud.hide()
	completion_panel = Panel.new()
	completion_panel.position = Vector2(230, 160)
	completion_panel.size = Vector2(820, 390)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#151722")
	style.border_color = Color("#b9a26d")
	style.set_border_width_all(2)
	completion_panel.add_theme_stylebox_override("panel", style)
	ui_layer.add_child(completion_panel)
	var label := Label.new()
	label.position = Vector2(35, 35)
	label.add_theme_font_size_override("font_size", 27)
	label.text = "初級クリア！" if first_clear else "石の番人を撃破！"
	completion_panel.add_child(label)
	var description := Label.new()
	description.position = Vector2(35, 105)
	description.add_theme_font_size_override("font_size", 20)
	description.text = "中級ダンジョン（10階層）が解放されました。\n初回報酬：200 G ／ 生存者に称号「初級踏破」\n\n地上へ帰還すると、中級を選択できます。" if first_clear else "この再構築世代の番人を倒しました。\n初級クリア実績と中級の解放は引き続き維持されます。"
	completion_panel.add_child(description)
	var button := Button.new()
	button.position = Vector2(500, 295)
	button.size = Vector2(275, 50)
	button.text = "探索を続ける"
	button.pressed.connect(close_completion)
	completion_panel.add_child(button)

func close_completion() -> void:
	completion_panel.queue_free()
	completion_panel = null
	start_exploration()


func can_reach_front() -> bool:
	var next: Vector2i = tile + DIRECTIONS[facing]
	var id := edge_key(tile, next)
	return cells.has(next) and (not doors.has(id) or not doors[id].visible)

func refresh_trap_markers() -> void:
	for id in trap_markers:
		trap_markers[id].visible = id in known_traps and not id in spent_traps

func search_trap() -> void:
	if not can_reach_front():
		update_hud("壁や閉じた扉の向こうは調べられません。")
		return
	var key := Traps.id(tile + DIRECTIONS[facing])
	if floor_traps.has(key) and not key in spent_traps:
		if not key in known_traps:
			known_traps.append(key)
		refresh_trap_markers()
		save_checkpoint()
		update_hud("正面の床に罠を発見！ Gで解除できます。")
	else:
		update_hud("正面の床に作動する罠はありません。")

func open_trap_panel() -> void:
	var key := Traps.id(tile + DIRECTIONS[facing])
	if not can_reach_front() or not key in known_traps or key in spent_traps:
		update_hud("正面に発見済みの罠はありません。Tで調査できます。")
		return
	trap_target = key
	exploring = false
	trap_panel = TrapPanel.new()
	ui_layer.add_child(trap_panel)
	trap_panel.setup()
	trap_panel.refresh(members, floor_traps[key])
	trap_panel.disarm_requested.connect(disarm_floor_trap)
	trap_panel.closed.connect(close_trap_panel)

func disarm_floor_trap(actor: int) -> void:
	if trap_panel == null or trap_target in spent_traps or not floor_traps.has(trap_target):
		return
	var result := Traps.attempt(floor_traps[trap_target], members, actor, loot_rng)
	if not result.ok:
		return
	spent_traps.append(trap_target)
	hazard_notice = result.message
	if Loot.living(members).is_empty():
		hazard_notice += "\n全員が倒れました。街へ搬送します。教会で蘇生してください。"
	refresh_trap_markers()
	trap_panel.show_result(hazard_notice, Loot.living(members).is_empty())
	update_hud("")
	save_checkpoint()

func resolve_floor_trap() -> bool:
	var key := Traps.id(tile)
	if not traps_enabled or not floor_traps.has(key) or key in spent_traps:
		return false
	if not key in known_traps:
		known_traps.append(key)
	spent_traps.append(key)
	hazard_notice = Traps.trigger(floor_traps[key], members, -1, loot_rng)
	if Loot.living(members).is_empty():
		hazard_notice += "\n全員が倒れました。街へ搬送します。教会で蘇生してください。"
	refresh_trap_markers()
	show_trap_result()
	update_hud("")
	save_checkpoint()
	return true

func show_trap_result() -> void:
	exploring = false
	if trap_panel == null:
		trap_panel = TrapPanel.new()
		ui_layer.add_child(trap_panel)
		trap_panel.setup()
		trap_panel.closed.connect(close_trap_panel)
	trap_panel.show_result(hazard_notice, Loot.living(members).is_empty())

func close_trap_panel() -> void:
	if trap_panel != null:
		trap_panel.queue_free()
		trap_panel = null
	trap_target = ""
	hazard_notice = ""
	if Loot.living(members).is_empty():
		return_to_surface()
	else:
		start_exploration()

func show_shop() -> void:
	if on_expedition or save_blocked or shop_panel != null:
		return
	close_town_panel()
	title.hide()
	shop_panel = ShopPanel.new()
	ui_layer.add_child(shop_panel)
	shop_panel.setup()
	shop_panel.stock = shop_stock
	shop_panel.refresh(bag, gold)
	resume_place = "shop"
	save_checkpoint()
	shop_panel.buy_requested.connect(shop_transaction)
	shop_panel.closed.connect(close_shop)

func shop_transaction(id: String, selling: bool) -> void:
	if on_expedition or shop_panel == null:
		return
	var old_bag := bag.duplicate()
	var old_stock := shop_stock.duplicate()
	var old_gold := gold
	var result := Shop.transact(bag, gold, id, selling, shop_stock)
	gold = result.gold
	var message: String = result.message
	if result.ok:
		if not save_checkpoint() and saving_enabled:
			bag = old_bag
			shop_stock = old_stock
			gold = old_gold
			shop_panel.stock = shop_stock
			message = "保存に失敗したため取引を取り消しました。"
	shop_panel.refresh(bag, gold, message)

func close_shop() -> void:
	shop_panel.queue_free()
	shop_panel = null
	show_town()

func close_town_panel() -> void:
	if town_panel != null:
		town_panel.queue_free()
		town_panel = null

func show_town(message := "") -> void:
	if on_expedition or save_blocked or shop_panel != null:
		return
	exploring = false
	title.hide()
	hud.hide()
	world.hide()
	if town_panel == null:
		town_panel = TownPanel.new()
		ui_layer.add_child(town_panel)
		town_panel.setup()
		town_panel.service_requested.connect(town_service)
		town_panel.closed.connect(func() -> void:
			close_town_panel()
			show_title())
	town_panel.refresh(members, gold, message)
	resume_place = "town"
	save_checkpoint()

func town_service(service: String) -> void:
	if on_expedition or save_blocked or town_panel == null:
		return
	if service == "dungeon":
		show_dungeon_selection()
		return
	if service == "guild":
		show_guild()
		return
	if service == "shop":
		show_shop()
		return
	if service not in ["inn", "church"]:
		return
	var count := 0
	for member in members:
		if service == "inn" and member.hp > 0 and (member.hp < member.max_hp or member.mp < member.max_mp):
			member.hp = member.max_hp
			member.mp = member.max_mp
			count += 1
		elif service == "church" and member.hp == 0:
			member.hp = member.max_hp
			count += 1
	var message := ("宿屋：%d人のHP・MPを回復しました。" if service == "inn" else "教会：%d人を蘇生しました。") % count
	if count == 0:
		message = "回復が必要な生存者はいません。" if service == "inn" else "蘇生が必要な死者はいません。"
	if count > 0 and not save_checkpoint() and saving_enabled:
		message += " 保存に失敗しました。"
	town_panel.refresh(members, gold, message)

func show_guild() -> void:
	if on_expedition or save_blocked or guild_panel != null:
		return
	close_town_panel()
	guild_panel = GuildPanel.new()
	ui_layer.add_child(guild_panel)
	guild_panel.setup()
	guild_panel.registry = registered_members
	guild_panel.register_requested.connect(guild_register)
	guild_panel.swap_requested.connect(guild_swap)
	guild_panel.add_requested.connect(guild_add)
	guild_panel.remove_requested.connect(guild_remove)
	guild_panel.reorder_requested.connect(guild_reorder)
	guild_panel.examine_requested.connect(guild_examine)
	guild_panel.acknowledged.connect(guild_acknowledge)
	guild_panel.closed.connect(func() -> void:
		guild_panel.queue_free()
		guild_panel = null
		show_town())
	guild_panel.refresh(members)
	resume_place = "guild"
	save_checkpoint()

func guild_examine(index: int) -> void:
	if guild_panel == null or on_expedition or index < 0 or index >= members.size():
		return
	guild_panel.page = "status"
	Data.examine(members[index])
	var saved := save_checkpoint()
	guild_panel.refresh(members, "確認結果を保存しました。" if saved else "保存に失敗しました。")

func guild_acknowledge(index: int) -> void:
	if guild_panel == null or on_expedition or index < 0 or index >= members.size():
		return
	Data.acknowledge(members[index])
	guild_panel.selected = (index + 1) % members.size()
	var saved := save_checkpoint()
	guild_panel.refresh(members, "次の冒険者を確認してください。" if saved else "保存に失敗しました。")

func guild_register(member_name: String, gender: String, job: String) -> void:
	if guild_panel == null or on_expedition or save_blocked:
		return
	var clean_name := member_name.strip_edges()
	if clean_name.is_empty() or clean_name.length() > 20 or "\n" in clean_name or "\r" in clean_name:
		guild_panel.refresh(members, "名前は1～20文字で入力してください。")
		return
	if gender not in ["男性", "女性"] or not Data.JOBS.has(job):
		return
	if registered_members.size() >= 100:
		guild_panel.refresh(members, "待機メンバーの登録上限（100人）です。")
		return
	var member := Data.create_member(clean_name, gender, job)
	Data.ensure_progress(member)
	registered_members.append(member)
	if not save_checkpoint() and saving_enabled:
		registered_members.pop_back()
		guild_panel.refresh(members, "保存できなかったため登録を取り消しました。")
		return
	guild_panel.page = "list"
	guild_panel.refresh(members, "%sを冒険者として登録しました。" % clean_name)

func guild_swap(party_index: int, reserve_index: int) -> void:
	if guild_panel == null or on_expedition or save_blocked:
		return
	if party_index < 0 or party_index >= members.size() or reserve_index < 0 or reserve_index >= registered_members.size():
		return
	var outgoing: Dictionary = members[party_index]
	members[party_index] = registered_members[reserve_index]
	registered_members[reserve_index] = outgoing
	if not save_checkpoint() and saving_enabled:
		registered_members[reserve_index] = members[party_index]
		members[party_index] = outgoing
		guild_panel.refresh(members, "保存できなかったため入れ替えを取り消しました。")
		return
	rebuild_party()
	guild_panel.refresh(members, "%sがパーティーに加わりました。" % members[party_index].name)

func guild_reorder(first: int, second: int) -> void:
	if guild_panel == null or on_expedition or save_blocked:
		return
	if first < 0 or second < 0 or first >= members.size() or second >= members.size():
		return
	var member: Dictionary = members[first]
	members[first] = members[second]
	members[second] = member
	if not save_checkpoint() and saving_enabled:
		members[second] = members[first]
		members[first] = member
		guild_panel.refresh(members, "保存できなかったため並び替えを取り消しました。")
		return
	guild_panel.selected = second
	rebuild_party()
	guild_panel.refresh(members, "並び順を変更しました。1～3番が前衛です。")

func continue_game() -> void:
	if not load_saved_game(): return
	if on_expedition:
		start_exploration()
	elif resume_place == "guild":
		show_guild()
	elif resume_place == "shop":
		show_shop()
	elif resume_place == "selection":
		show_dungeon_selection()
	else:
		show_town()

func show_dungeon_selection() -> void:
	close_town_panel()
	title.hide()
	if selection_panel != null: return
	selection_panel = Panel.new()
	selection_panel.position = Vector2(340, 170)
	selection_panel.size = Vector2(600, 390)
	ui_layer.add_child(selection_panel)
	for i in range(4):
		var button := Button.new()
		button.position = Vector2(40, 35 + i * 85)
		button.size = Vector2(520, 60)
		button.text = ["初級（3階層）", "中級（10階層）" if beginner_cleared else "中級：初級クリアで解放", "上級（99階層）：準備中", "街へ戻る"][i]
		button.disabled = i == 2 or (i == 1 and not beginner_cleared)
		var index := i
		button.pressed.connect(func() -> void:
			selection_panel.queue_free()
			selection_panel = null
			if index == 3:
				show_town()
			else:
				if index != difficulty: select_dungeon(index)
				start_exploration())
		selection_panel.add_child(button)
	resume_place = "selection"
	save_checkpoint()

func guild_add(index: int) -> void:
	if guild_panel == null or on_expedition or save_blocked or members.size() >= 6 or index < 0 or index >= registered_members.size(): return
	var member: Dictionary = registered_members[index]
	registered_members.remove_at(index)
	members.append(member)
	if not save_checkpoint() and saving_enabled:
		members.pop_back()
		registered_members.insert(index, member)
		guild_panel.refresh(members, "保存に失敗しました。")
		return
	rebuild_party()
	guild_panel.refresh(members, "%sが参加しました。" % member.name)

func guild_remove(index: int) -> void:
	if guild_panel == null or on_expedition or save_blocked or index < 0 or index >= members.size() or registered_members.size() >= 100: return
	var member: Dictionary = members[index]
	members.remove_at(index)
	registered_members.append(member)
	if not save_checkpoint() and saving_enabled:
		registered_members.pop_back()
		members.insert(index, member)
		guild_panel.refresh(members, "保存に失敗しました。")
		return
	rebuild_party()
	guild_panel.selected = maxi(0, mini(index, members.size()-1))
	guild_panel.refresh(members, "%sが待機に戻りました。" % member.name)
