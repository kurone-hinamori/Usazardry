extends SceneTree
const Art = preload("res://scripts/sprite_art.gd")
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
	game.show_town()
	game.town_service("guild")
	game.guild_register("ルカ", "男性", "聖職者")
	game.guild_swap(5, game.registered_members.size() - 1)
	assert(game.members[5].job == "聖職者" and game.members[5].gender == "男性")
	assert(Art.has_art(game.members[5]))
	assert(Art.texture("face", 0, game.members[5]).atlas != Art.texture("face", 0, game.members[3]).atlas)
	for pose in ["side", "idle_b", "windup", "attack", "recovery", "cast_prepare", "cast", "guard", "hit", "dead", "victory", "face"]:
		var texture = Art.texture(pose, 0, game.members[5])
		assert(Rect2(Vector2.ZERO, texture.atlas.get_size()).encloses(texture.region))
	for frame in range(4):
		assert(Art.texture("back", frame, game.members[5]).get_width() > 0)
	game.guild_panel.queue_free()
	game.guild_panel = null
	game.start_exploration()
	await capture("cleric-male-exploration.png")
	game.start_battle()
	await capture("cleric-male-battle.png")
	game.battle_screen.party_canvas.action_actor = 5
	game.battle_screen.party_canvas.action_kind = "skill"
	await capture("cleric-male-cast.png")
	print("PASS: male cleric registration, swap, atlas selection, sixteen regions and exploration/battle/cast rendering")
	quit()
