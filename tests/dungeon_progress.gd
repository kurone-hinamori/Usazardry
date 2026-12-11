extends SceneTree
const Dungeon = preload("res://scripts/dungeon_generator.gd")
const Saves = preload("res://scripts/campaign_save.gd")
const Old = preload("res://scripts/save_store.gd")
var checks := 0

func check(value: bool, message: String) -> void:
	if not value:
		push_error("FAIL: " + message)
		quit(1)
		assert(value, message)
	checks += 1

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	for seed_value in range(200):
		for depth in range(3):
			var map := Dungeon.generate(seed_value, depth)
			check(Dungeon.connected(map), "all generated floor cells and stairs connected")
			check(map.up != map.down, "distinct stairs")
			for cell: Vector2i in map.cells:
				assert(cell.x >= 0 and cell.x < 20 and cell.y >= 0 and cell.y < 20)
			for pair in map.doors.values():
				assert(map.cells.has(pair[0]) and map.cells.has(pair[1]))
				assert(absi(pair[0].x - pair[1].x) + absi(pair[0].y - pair[1].y) == 1)
	var first := Dungeon.generate(54321, 0)
	check(first.cells == Dungeon.generate(54321, 0).cells, "same seed same map")
	check(first.cells != Dungeon.generate(54321 + 1000003, 0).cells, "reconstruction changes map")
	var game = load("res://scenes/main.tscn").instantiate()
	game.saving_enabled = false
	game.traps_enabled = false
	root.add_child(game)
	await process_frame
	game.encounters_enabled = false
	game.run_seed = 54321
	game.select_floor(0, true)
	game.start_exploration()
	game.show_title()
	game.start_exploration()
	check(game.returns == 0, "title navigation does not count returns")
	var door_id: String = game.doors.keys()[0]
	game.doors[door_id].hide()
	game.visited_rooms[1] = true
	game.tile = game.layout.down
	game.mark_seen()
	var downstairs: Vector2i = game.tile
	game.use_stairs()
	check(game.floor_index == 1 and game.tile == game.layout.up, "descend to B2 arrival stair")
	game.use_stairs()
	check(game.floor_index == 0 and game.tile == downstairs, "ascend to previous down stair")
	check(not game.doors[door_id].visible and game.visited_rooms.has(1) and game.discovered.has(downstairs), "floor state preserved")
	game.use_stairs()
	game.tile = game.layout.down
	game.use_stairs()
	check(game.floor_index == 2, "B3 reachable")
	game.tile = game.layout.down
	game.use_stairs()
	check(game.floor_index == 2, "cannot descend past B3")
	var current: Dictionary = game.snapshot()
	check(Saves.validate(current) == "", "three-floor save validates")
	var path := "user://floors_%d.json" % Time.get_ticks_usec()
	check(Saves.write(path, current) == "", "three-floor save writes")
	game.save_path = path
	game.select_floor(0, true)
	check(game.load_saved_game() and game.floor_index == 2, "load restores active floor")
	check(game.floors[0].open_doors.has(door_id), "load preserves inactive floor")
	game.members[0].level = 5
	game.gold = 321
	game.bag.ore = 6
	game.returns = 8
	game.on_expedition = true
	game.return_to_surface()
	check(game.returns == 9 and game.generation == 0, "ninth return keeps layout")
	check(game.floors[0].seen.size() > 0, "exploration survives ordinary return")
	game.return_to_surface()
	check(game.returns == 9, "cannot count twice on surface")
	game.start_exploration()
	game.return_to_surface()
	check(game.returns == 0 and game.generation == 1, "tenth return rebuilds")
	check(game.members[0].level == 5 and game.gold == 321 and game.bag.ore == 6, "rebuild retains growth and inventory")
	check(game.floors[1].seen.is_empty() and game.floors[2].seen.is_empty(), "rebuild clears old maps")
	check(game.floor_index == 0 and game.tile == game.layout.up, "rebuild places party at valid entrance")
	check(game.layout.cells != first.cells, "live rebuild changes B1")
	# Build a true v0.3 save and verify migration without touching a user's save.
	game.legacy_first = true
	game.generation = 0
	game.floors = Saves.empty_floors()
	game.select_floor(0, true)
	game.tile = Vector2i(10, 6)
	game.members[2].hp = 7
	game.pending_chest = game.Loot.create_chest(game.loot_rng)
	var legacy: Dictionary = game.snapshot()
	legacy.version = 1
	legacy.map = Old.MAP_ID
	for key in ["run_seed", "generation", "floor_index", "returns", "on_expedition", "legacy_first", "floors"]:
		legacy.erase(key)
	check(Old.validate(legacy, game.cells, game.doors) == "", "legacy fixture valid")
	var legacy_path := "user://migration_%d.json" % Time.get_ticks_usec()
	Old.write(legacy_path, legacy)
	var migrated := Saves.read(legacy_path)
	check(migrated.ok and migrated.data.version == Saves.VERSION and migrated.data.legacy_first, "legacy save migrated")
	game.save_path = legacy_path
	check(game.load_saved_game(), "legacy save applied")
	check(game.tile == Vector2i(10, 6) and game.members[2].hp == 7 and not game.pending_chest.is_empty(), "migration keeps position HP and chest")
	check(game.cells == Dungeon.legacy_map().cells, "legacy B1 retained")
	check(Saves.write(legacy_path, game.snapshot()) == "", "first migrated save write")
	check(FileAccess.get_file_as_string(legacy_path + ".v0.3") == JSON.stringify(legacy, "	"), "legacy backup preserved byte-for-byte")
	game.pending_chest = {}
	game.returns = 9
	game.on_expedition = true
	game.return_to_surface()
	check(not game.legacy_first and game.cells != Dungeon.legacy_map().cells, "legacy layout replaced at tenth return")
	print("PASS: %d generation/progression checks across 600 floors" % checks)
	quit()


