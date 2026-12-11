extends SceneTree
var checks := 0
func check(value: bool, message: String) -> void:
	assert(value, message)
	checks += 1
func _initialize() -> void: call_deferred("run")
func capture(name: String) -> void:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("user://" + name)
func run() -> void:
	var game = load("res://scenes/main.tscn").instantiate()
	game.saving_enabled = false
	root.add_child(game)
	game.encounters_enabled = false
	game.start_exploration()
	check(game.dungeon_view.size == Vector2i(944,560) and not game.party.visible, "viewport and sprite overlay")
	# Place party directly behind a real trap without triggering it.
	var key: String = game.floor_traps.keys()[0]
	var pos = game.Traps.position(key)
	for dir in game.DIRECTIONS:
		if game.cells.has(pos-dir):
			game.tile = pos-dir
			game.facing = game.DIRECTIONS.find(dir)
			break
	for door in game.doors.values(): door.hide()
	game.known_traps.append(key)
	game.refresh_trap_markers()
	game.sync_rig()
	game.update_hud("正面の罠を表示確認中")
	await capture("layout-trap.png")
	check(game.party_hud.members == game.members, "shared roster")
	game.start_battle()
	var screen = game.battle_screen
	check(screen.command_box.get_child_count() == 5, "five vertical commands")
	screen.command_box.get_child(1).pressed.emit()
	check(screen.menu == "skills" and screen.submenu.get_child_count() >= 2, "skill submenu signal")
	screen.submenu.get_child(0).pressed.emit()
	check(screen.menu == "targets", "skill opens targets")
	screen.confirm_target(0, false)
	check(screen.commands[0].kind == "skill" and screen.actor == 1, "target confirms one actor")
	screen.reset_commands()
	game.members[0].hp = 1
	game.bag.herb = 1
	screen.open_menu("items")
	screen.submenu.get_child(0).pressed.emit()
	check(screen.menu == "targets", "item opens ally targets")
	screen.confirm_target(0, true)
	check(screen.commands[0].kind == "item" and game.bag.herb == 1, "item reserved not consumed at selection")
	screen.open_menu("items")
	check(screen.submenu.get_child(0).disabled, "last item cannot be reserved twice")
	# Keep round deterministic and nonlethal.
	for m in game.members: m.agi = 99
	for enemy in screen.model.enemies: enemy.str = 1; enemy.agi = 1
	for i in range(5): screen.choose("guard")
	while screen.resolving and not screen.ended: await process_frame
	check(game.bag.herb == 0 and game.members[0].hp > 1, "battle executes item and consumes exactly once")
	await capture("layout-battle-live.png")
	game.finish_battle("escaped")
	await process_frame
	check(game.exploring and game.hud.visible and game.party_canvas.visible, "battle returns to exploration")
	print("PASS: %d layout and command checks" % checks)
	quit()
