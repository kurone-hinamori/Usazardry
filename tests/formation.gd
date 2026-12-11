extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var game = load("res://scenes/main.tscn").instantiate()
	game.save_path = "user://formation_test_%d.json" % Time.get_ticks_usec()
	root.add_child(game)
	game.show_town()
	game.town_service("guild")
	game.guild_register("サラ", "女性", "スカウト")
	var old = game.members[2].duplicate(true)
	game.guild_panel.navigate("formation", game.members)
	game.guild_swap(2, 0)
	assert(game.members[2].name == "サラ" and game.registered_members[0].name == old.name)
	assert(game.members.size() == 6)
	assert(preload("res://scripts/sprite_art.gd").has_art(game.members[2]))
	game.guild_reorder(2, 3)
	assert(game.members[3].name == "サラ")
	assert(game.load_saved_game())
	assert(game.members[3].name == "サラ" and game.registered_members[0].name == old.name)
	game.guild_panel.registry = game.registered_members
	game.guild_panel.navigate("formation", game.members)
	game.guild_swap(-1, 0)
	assert(game.members[3].name == "サラ")
	game.on_expedition = true
	game.guild_swap(3, 0)
	assert(game.members[3].name == "サラ")
	game.on_expedition = false
	var good_path = game.save_path
	game.save_path = "user://nonexistent_folder/failure.json"
	game.guild_swap(3, 0)
	assert(game.members[3].name == "サラ" and game.registered_members[0].name == old.name)
	game.save_path = good_path
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("user://formation-preview.png")
	print("PASS: formation swap, reorder, persistence, invalid/expedition guards, save failure rollback and female scout art")
	quit()

