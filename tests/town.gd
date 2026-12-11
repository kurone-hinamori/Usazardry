extends SceneTree
var checks := 0
func check(value: bool, message: String) -> void:
	assert(value, message)
	checks += 1
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var game = load("res://scenes/main.tscn").instantiate()
	game.save_path = "user://town_%d.json" % Time.get_ticks_usec()
	root.add_child(game)
	game.members[0].hp = 0
	game.members[0].mp = 0
	game.members[1].hp = 1
	game.members[1].mp = 0
	game.start_exploration()
	game.show_town()
	check(game.town_panel == null, "town unavailable during expedition")
	game.return_to_surface()
	check(game.members[0].hp == 0 and game.members[1].hp == 1, "return does not heal")
	check(game.town_panel != null and not game.exploring, "return opens town")
	var inn = game.town_panel.get_children().filter(func(n): return n is Button)[0]
	inn.pressed.emit()
	check(game.members[0].hp == 0 and game.members[0].mp == 0, "inn cannot resurrect")
	check(game.members[1].hp == game.members[1].max_hp and game.members[1].mp == game.members[1].max_mp, "inn restores living members")
	var church = game.town_panel.get_children().filter(func(n): return n is Button)[1]
	church.pressed.emit()
	check(game.members[0].hp == game.members[0].max_hp and game.members[0].mp == 0, "church revives without MP recovery")
	check(game.gold == 0, "free recovery at zero gold")
	game.town_service("inn")
	check(game.members[0].mp == game.members[0].max_mp, "inn restores revived member MP")
	var loaded = game.Saves.read(game.save_path)
	check(loaded.ok and loaded.data.members[0].hp == game.members[0].max_hp, "resurrection persisted")
	game.town_service("shop")
	check(game.shop_panel != null and game.town_panel == null, "town opens shop")
	game.close_shop()
	check(game.town_panel != null and game.shop_panel == null, "shop returns to town")
	for member in game.members:
		member.hp = 0
	game.save_checkpoint()
	game.close_town_panel()
	game.start_exploration()
	check(not game.on_expedition and game.town_panel != null, "dead party directed to church")
	var restarted = load("res://scenes/main.tscn").instantiate()
	restarted.save_path = game.save_path
	root.add_child(restarted)
	restarted.start_exploration()
	check(restarted.town_panel != null and restarted.members[0].hp == 0, "saved dead party can reach town")
	restarted.town_service("church")
	restarted.start_exploration()
	check(restarted.exploring and restarted.town_panel == null, "revived party can depart")
	restarted.queue_free()
	await process_frame
	game.show_town("宿屋で回復、教会で蘇生できます。")
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("user://town-preview.png")
	print("PASS: %d town checks" % checks)
	quit()
