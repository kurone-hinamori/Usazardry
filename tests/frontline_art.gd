extends SceneTree
const Art = preload("res://scripts/sprite_art.gd")
const Data = preload("res://scripts/adventurer.gd")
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
	var members := Data.initial_party()
	for i in range(6):
		check(Art.has_art(members[i]), "front member has sprite")
		for pose in ["back", "side", "idle_b", "windup", "recovery", "cast_prepare", "hit", "face", "dead", "attack", "guard", "cast", "victory"]:
			var texture := Art.texture(pose, 0, members[i])
			check(Rect2(Vector2.ZERO, texture.atlas.get_size()).encloses(texture.region), "region stays inside atlas")
		for frame in range(4):
			check(Art.texture("back", frame, members[i]).get_width() > 0, "walking frame")
	check(Art.FEMALE_REGIONS.size() == 16 and Art.SCOUT_REGIONS.size() == 16, "both sheets contain sixteen regions")
	check(Art.texture("face", 0, members[4]).atlas != Art.texture("face", 0, members[5]).atlas, "male and female mages use distinct sheets")
	check(Art.texture("face", 0, members[0]).atlas != Art.texture("face", 0, members[1]).atlas, "gender selects different sheet")
	var game = load("res://scenes/main.tscn").instantiate()
	game.saving_enabled = false
	root.add_child(game)
	game.start_exploration()
	await capture("frontline-exploration.png")
	game.party_canvas.walking = true
	await capture("frontline-walking.png")
	game.start_battle()
	await capture("frontline-battle.png")
	game.battle_screen.party_canvas.action_actor = 1
	game.battle_screen.party_canvas.action_kind = "attack"
	await capture("frontline-female-attack.png")
	game.battle_screen.party_canvas.action_actor = 2
	game.battle_screen.party_canvas.action_kind = "skill"
	await capture("frontline-scout-skill.png")
	game.battle_screen.party_canvas.action_actor = 4
	game.battle_screen.party_canvas.action_kind = "skill"
	await capture("backline-female-mage-cast.png")
	game.battle_screen.party_canvas.action_actor = 5
	await capture("backline-male-mage-cast.png")
	print("PASS: %d frontline art checks" % checks)
	quit()
