extends SceneTree
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var game = load("res://scenes/main.tscn").instantiate()
	game.save_path = "user://registration_%d.json" % Time.get_ticks_usec()
	root.add_child(game)
	game.show_town()
	game.town_service("guild")
	assert(game.guild_panel.page == "menu")
	game.guild_panel.navigate("register", game.members)
	game.guild_register("   ", "女性", "戦士")
	assert(game.registered_members.is_empty())
	game.guild_register("レナ", "女性", "戦士")
	assert(game.registered_members.size() == 1 and game.members.size() == 6)
	assert(game.guild_panel.page == "list" and game.registered_members[0].level == 1)
	var result = game.Saves.read(game.save_path)
	assert(result.ok and result.data.registered_members[0].name == "レナ")
	game.registered_members.clear()
	assert(game.load_saved_game() and game.registered_members.size() == 1)
	game.guild_panel.registry = game.registered_members
	game.guild_panel.navigate("select", game.members)
	var buttons = game.guild_panel.get_children().filter(func(n): return n is Button)
	buttons[1].pressed.emit()
	assert(game.guild_panel.page == "status" and game.guild_panel.selected == 0)
	game.Data.grant_xp(game.members[0], 30)
	game.guild_examine(0)
	assert(game.members[0].level == 2 and game.members[1].level == 1)
	game.guild_panel.navigate("menu", game.members)
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("user://registration-menu.png")
	game.guild_panel.navigate("register", game.members)
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("user://registration-form.png")
	print("PASS: registration, persistence, menu navigation and individual status")
	quit()
