extends SceneTree
const Data = preload("res://scripts/adventurer.gd")
const Model = preload("res://scripts/battle_model.gd")
const Encounters = preload("res://scripts/encounters.gd")
const Saves = preload("res://scripts/campaign_save.gd")
const Dungeon = preload("res://scripts/dungeon_generator.gd")
var checks := 0

func check(value: bool, message: String) -> void:
	if not value:
		push_error("FAIL: " + message)
		quit(1)
		assert(value, message)
	checks += 1

func _initialize() -> void:
	call_deferred("run")

func simulation(seed_value: int) -> bool:
	var members := Data.initial_party()
	for member in members:
		Data.grant_xp(member, 90)
		Data.examine(member)
	var model := Model.new(members)
	model.start(Encounters.guardian())
	model.rng.seed = seed_value
	for turn in range(30):
		var commands: Array = []
		for index in model.living(members):
			var member: Dictionary = members[index]
			var kind := "attack"
			var target := 0
			if (model.round_number + 1) % 3 == 0:
				kind = "guard"
			elif member.job == "聖職者" and member.mp >= 4:
				for candidate in model.living(members):
					if members[candidate].max_hp - members[candidate].hp >= 15:
						target = candidate
						kind = "skill"
						break
			elif member.mp >= Data.JOBS[member.job].cost:
				kind = "skill"
			commands.append({"actor": index, "kind": kind, "target": target})
		for action in model.order(commands):
			model.execute(action)
		if model.outcome() != "":
			return model.outcome() == "victory"
	return false

func run() -> void:
	var members := Data.initial_party()
	var model := Model.new(members)
	model.start(Encounters.guardian())
	check(model.boss and model.enemies.size() == 1 and model.enemies[0].name == "石の番人", "distinct beginner boss")
	model.round_number = 1
	model.order([])
	var old_hp: int = members[0].hp
	var event := model.execute({"side": "enemy", "actor": 0})
	check(event.kind == "charge" and members[0].hp == old_hp, "charge turn does not damage")
	check("全体魔法" in model.intent(), "quake telegraph")
	model.order([{"actor": 0, "kind": "guard", "target": 0}])
	old_hp = members[0].hp
	event = model.execute({"side": "enemy", "actor": 0})
	check(event.kind == "quake" and members[0].hp < old_hp and members[1].hp < members[1].max_hp, "quake hits living party")
	check(old_hp - members[0].hp < members[1].max_hp - members[1].hp, "guard halves quake damage")
	var wise := Data.initial_party()
	wise[0].int = 99
	var magical := Model.new(wise)
	magical.start(Encounters.guardian())
	magical.round_number = 3
	magical.execute({"side": "enemy", "actor": 0})
	check(wise[0].max_hp - wise[0].hp < wise[1].max_hp - wise[1].hp, "intelligence reduces magic damage")
	var wins := 0
	for seed_value in range(100):
		if simulation(seed_value):
			wins += 1
	check(wins >= 95, "prepared Lv3 party can defeat boss with telegraph response")
	var game = load("res://scenes/main.tscn").instantiate()
	game.saving_enabled = false
	game.traps_enabled = false
	root.add_child(game)
	await process_frame
	game.encounters_enabled = false
	check(not game.select_dungeon(1), "middle locked before clear")
	game.begin_boss()
	check(game.battle_screen == null, "boss cannot start outside B3")
	game.start_exploration()
	game.store_floor()
	game.select_floor(2, true)
	game.tile = game.layout.down
	game.begin_boss()
	check(game.active_boss and game.battle_screen.model.boss, "boss marker launches boss profile")
	game.finish_battle("escaped")
	await process_frame
	check(not game.beginner_cleared and game.floor_index == 2, "escape does not clear")
	game.begin_boss()
	for member in game.members:
		member.hp = 1
	game.battle_screen.model.round_number = 3
	game.battle_screen.model.execute({"side": "enemy", "actor": 0})
	check(game.battle_screen.model.outcome() == "defeat", "boss quake causes total defeat")
	game.battle_screen.end_battle("defeat")
	game.finish_battle("defeat")
	await process_frame
	check(not game.beginner_cleared and game.floor_index == 0 and game.members[0].hp == 0, "defeat returns without unlocking")
	game.town_service("church")
	game.town_service("inn")
	game.start_exploration()
	game.store_floor()
	game.select_floor(2, true)
	game.tile = game.layout.down
	game.begin_boss()
	var screen = game.battle_screen
	for round_index in range(3):
		for member_index in range(6):
			screen.choose("guard")
		while screen.resolving and not screen.ended:
			await process_frame
	check(screen.model.round_number == 3 and screen.turn_number == 4, "boss UI executes attack charge and quake rounds")
	game.battle_screen.model.enemies[0].hp = 1
	game.battle_screen.model.execute({"side": "party", "actor": 0, "kind": "attack", "target": 0})
	game.battle_screen.end_battle("victory")
	var after_xp: int = game.members[0].level
	game.battle_screen.end_battle("victory")
	check(game.members[0].level == after_xp, "battle end cannot award XP twice")
	game.finish_battle("victory")
	await process_frame
	check(game.beginner_cleared and game.boss_defeated_generation == game.generation, "boss win clears beginner")
	check(game.gold == 200 and "初級踏破" in game.members[0].titles, "first clear rewards")
	check(game.completion_panel != null and not game.exploring, "clear screen stops exploration")
	var path := "user://boss_%d.json" % Time.get_ticks_usec()
	check(Saves.write(path, game.snapshot()) == "", "clear state saved")
	game.close_completion()
	game.begin_boss()
	check(game.battle_screen == null, "defeated boss cannot repeat in generation")
	check(not game.select_dungeon(1), "cannot switch during expedition")
	game.return_to_surface()
	check(game.select_dungeon(1) and game.floors.size() == 10, "middle selection after return")
	game.start_exploration()
	for depth in range(9):
		game.tile = game.layout.down
		game.use_stairs()
		check(game.floor_index == depth + 1, "middle stairs descend")
	game.tile = game.layout.down
	game.use_stairs()
	check(game.floor_index == 9 and game.battle_screen == null, "middle stops at B10")
	var middle: Dictionary = game.snapshot()
	check(Saves.validate(middle) == "", "middle state validates")
	check(Saves.write(path, middle) == "", "middle checkpoint writes")
	game.save_path = path
	check(game.load_saved_game() and game.difficulty == 1 and game.floor_index == 9 and game.beginner_cleared, "middle and unlock load")
	game.returns = 9
	game.on_expedition = true
	game.return_to_surface()
	check(game.generation == 1 and game.beginner_cleared and game.boss_defeated_generation == 0, "clear persists across reconstruction")
	check(game.floors.size() == 10 and game.other_floors.size() == 3 and game.other_floors[2].seen.is_empty(), "both dungeons reset on tenth return")
	check(game.select_dungeon(0), "switch back to beginner")
	game.start_exploration()
	game.store_floor()
	game.select_floor(2, true)
	game.tile = game.layout.down
	game.begin_boss()
	check(game.battle_screen != null, "new generation boss respawns")
	game.battle_screen.model.enemies[0].hp = 0
	game.finish_battle("victory")
	check(game.gold == 200 and game.members[0].titles.count("初級踏破") == 1, "repeated clear has no duplicate first reward")
	game.close_completion()
	# Explicit migration fixture matching v0.4, with no new fields.
	var old: Dictionary = game.snapshot()
	old.version = 2
	old.map = "beginner_generation_v1"
	for key in ["difficulty", "other_floors", "beginner_cleared", "boss_defeated_generation"]:
		old.erase(key)
	var migration_path := "user://boss_migrate_%d.json" % Time.get_ticks_usec()
	Saves.Old.write(migration_path, old)
	var loaded := Saves.read(migration_path)
	check(loaded.ok and not loaded.data.beginner_cleared and loaded.data.other_floors.size() == 10, "v0.4 adds locked progression")
	check(Saves.write(migration_path, loaded.data) == "" and FileAccess.file_exists(migration_path + ".v0.4"), "v0.4 backup preserved")
	var invalid: Dictionary = middle.duplicate(true)
	invalid.beginner_cleared = false
	check(Saves.validate(invalid) != "", "locked intermediate save rejected")
	for seed_value in range(40):
		for depth in range(10):
			check(Dungeon.connected(Dungeon.generate(seed_value + 2000033, depth)), "middle map connectivity")
	print("PASS: %d boss/progression checks; Lv3 simulations won %d/100; 400 middle maps" % [checks, wins])
	quit()
