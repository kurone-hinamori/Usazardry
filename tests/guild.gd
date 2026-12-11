extends SceneTree
const Data = preload("res://scripts/adventurer.gd")
var checks := 0
func check(value: bool, message: String) -> void:
	assert(value, message)
	checks += 1
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var game = load("res://scenes/main.tscn").instantiate()
	game.save_path = "user://guild_%d.json" % Time.get_ticks_usec()
	root.add_child(game)
	var m: Dictionary = game.members[0]
	Data.grant_xp(m, 300)
	check(m.level == 1 and m.xp == 300, "XP does not auto level")
	m.hp = 0
	m.titles.append("初級踏破")
	game.show_guild()
	game.guild_examine(0)
	check(m.level == 5 and m.xp == 0, "multi level in single visit")
	check(game.members[1].level == 1, "individual only")
	check(m.hp == 0, "growth cannot revive")
	check(m.guild_report.level == 1 and m.guild_report.max_hp == 48, "before values recorded")
	check(m.skills.has("生命力") and m.skills.has("精神力"), "multiple skills learned")
	check(not m.seen_titles.has("初級踏破") and not m.seen_skills.has("生命力"), "new markers pending")
	var hp: int = m.max_hp
	game.guild_examine(0)
	check(m.max_hp == hp, "repeat examine cannot duplicate bonuses")
	var loaded = game.Saves.read(game.save_path)
	check(loaded.ok and loaded.data.members[0].guild_report.level == 1, "pending result saved")
	check(loaded.data.members[0].seen_skills.size() == 1, "new flags survive reload")
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("user://guild-preview.png")
	game.guild_acknowledge(0)
	check(m.guild_report.is_empty() and m.seen_skills.has("精神力") and game.guild_panel.selected == 1, "acknowledge and advance")
	var weak := Data.create_member("test", "女性", "戦士")
	Data.grant_xp(weak, 30)
	Data.examine(weak)
	check(weak.int == 5 and weak.str == 18, "job-specific zero growth")
	var low := Data.create_member("low", "女性", "魔導師")
	Data.grant_xp(low, 29)
	Data.examine(low)
	check(low.level == 1 and low.xp == 29, "insufficient XP remains")
	print("PASS: %d guild checks" % checks)
	quit()
