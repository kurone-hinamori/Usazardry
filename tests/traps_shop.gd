extends SceneTree
const Data = preload("res://scripts/adventurer.gd")
const Traps = preload("res://scripts/floor_traps.gd")
const Dungeon = preload("res://scripts/dungeon_generator.gd")
const Shop = preload("res://scripts/shop_model.gd")
const Loot = preload("res://scripts/loot_model.gd")
const Saves = preload("res://scripts/campaign_save.gd")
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
	for seed_value in range(40):
		for difficulty in range(2):
			for depth in range([3, 10][difficulty]):
				var seed_number: int = seed_value + difficulty * 2000033
				var map := Dungeon.generate(seed_number, depth)
				var traps := Traps.generate(map, seed_number, depth, difficulty)
				check(not traps.is_empty() and traps == Traps.generate(map, seed_number, depth, difficulty), "trap generation deterministic")
				for id in traps:
					var pos := Traps.position(id)
					assert(map.cells.has(pos))
					assert(absi(pos.x - map.up.x) + absi(pos.y - map.up.y) > 1)
					assert(absi(pos.x - map.down.x) + absi(pos.y - map.down.y) > 1)
	var members := Data.initial_party()
	check(Traps.chance(members[2]) > Traps.chance(members[0]), "scout disarm bonus")
	var trap := {"kind": "dart", "concealment": 30, "damage": 8}
	check(Traps.detects(members, trap), "living scout detects")
	members[2].hp = 0
	check(not Traps.detects(members, trap), "dead scout cannot detect")
	Data.restore(members)
	var rng := RandomNumberGenerator.new()
	var success_seed := 0
	var failure_seed := 0
	for i in range(1, 1000):
		rng.seed = i
		if rng.randf() < Traps.chance(members[2]):
			success_seed = i
		else:
			failure_seed = i
		if success_seed > 0 and failure_seed > 0:
			break
	rng.seed = success_seed
	check(Traps.attempt(trap, members, 2, rng).success, "trap disarm success")
	rng.seed = failure_seed
	check(not Traps.attempt(trap, members, 2, rng).success and members[2].hp < members[2].max_hp, "disarm failure damages actor")
	members[2].hp = 0
	check(not Traps.attempt(trap, members, 2, rng).ok, "dead disarmer rejected")
	var bag := Loot.initial_bag()
	var stock := {"herb": 2}
	var result := Shop.transact(bag, 12, "herb", false, stock)
	check(result.ok and result.gold == 0 and bag.herb == 4, "purchase exact price")
	result = Shop.transact(bag, 11, "herb", false, stock)
	check(not result.ok and result.gold == 11 and bag.herb == 4, "insufficient funds")
	bag.ore = 2
	result = Shop.transact(bag, 0, "ore", true)
	check(result.ok and result.gold == 8 and bag.ore == 1, "material sale")
	bag.ore = 0
	check(not Shop.transact(bag, 0, "ore", true).ok, "cannot sell absent material")
	check(not Shop.transact(bag, 100, "unknown", false).ok, "unknown item rejected")
	var game = load("res://scenes/main.tscn").instantiate()
	game.saving_enabled = false
	root.add_child(game)
	await process_frame
	game.encounters_enabled = false
	game.start_exploration()
	var key: String = game.floor_traps.keys()[0]
	var pos := Traps.position(key)
	var before := pos
	for dir: Vector2i in game.DIRECTIONS:
		if game.cells.has(pos - dir):
			before = pos - dir
			game.facing = game.DIRECTIONS.find(dir)
			break
	game.tile = before
	game.sync_rig()
	var edge: String = game.edge_key(before, pos)
	if game.doors.has(edge):
		game.doors[edge].hide()
	game.search_trap()
	check(key in game.known_traps and game.trap_markers[key].visible, "manual search reveals visual trap")
	game.open_trap_panel()
	check(game.trap_panel != null and not game.exploring, "disarm panel pauses movement")
	game.loot_rng.seed = success_seed
	game.disarm_floor_trap(2)
	check(key in game.spent_traps and not game.trap_markers[key].visible, "disarm persists and removes marker")
	game.close_trap_panel()
	await game.move_step(1)
	check(game.hazard_notice == "" and game.exploring, "disarmed tile is safe")
	game.store_floor()
	game.select_floor(1, true)
	game.store_floor()
	game.select_floor(0, true)
	check(key in game.spent_traps, "disarmed state survives floor travel")
	game.return_to_surface()
	check(key in game.spent_traps, "ordinary return keeps traps spent")
	game.start_exploration()
	var other_key: String = game.floor_traps.keys()[1]
	game.tile = Traps.position(other_key)
	game.floor_traps[other_key].kind = "blast"
	for member in game.members:
		member.hp = 1
	check(game.resolve_floor_trap(), "stepped trap triggers")
	check(Loot.living(game.members).is_empty() and game.trap_panel != null and not game.hazard_notice.is_empty(), "trap total defeat visible")
	check(not game.resolve_floor_trap(), "spent trap cannot trigger twice")
	var path := "user://traps_%d.json" % Time.get_ticks_usec()
	check(Saves.write(path, game.snapshot()) == "", "hazard result saved")
	var reloaded = load("res://scenes/main.tscn").instantiate()
	reloaded.save_path = path
	root.add_child(reloaded)
	await process_frame
	reloaded.start_exploration()
	check(not reloaded.exploring and reloaded.trap_panel != null and Loot.living(reloaded.members).is_empty(), "reload resumes death result without repeat damage")
	reloaded.close_trap_panel()
	check(reloaded.members[0].hp == 0 and reloaded.town_panel != null and not reloaded.on_expedition, "death recovery reaches surface")
	reloaded.queue_free()
	game.close_trap_panel()
	game.shop_stock = {"ether": 1} # Previously sold stock fixture.
	game.gold = 50
	game.bag.ore = 1
	game.show_shop()
	check(game.shop_panel != null and not game.title.visible, "surface shop opens")
	game.shop_transaction("ether", false)
	check(game.gold == 20 and game.bag.ether == 2, "shop UI purchase")
	game.shop_transaction("ore", true)
	check(game.gold == 28 and game.bag.ore == 0, "shop UI sale")
	game.close_shop()
	game.town_service("church")
	game.start_exploration()
	game.show_shop()
	check(game.shop_panel == null, "shop unavailable during expedition")
	var state: Dictionary = game.snapshot()
	var invalid: Dictionary = state.duplicate(true)
	invalid.floors[0].trap_known.append("99,99")
	check(Saves.validate(invalid) != "", "invalid trap record rejected")
	game.returns = 9
	game.return_to_surface()
	check(game.generation == 1 and game.spent_traps.is_empty(), "reconstruction resets spent traps")
	# Exact old v0.5 schema and completed beginner campaign.
	game.beginner_cleared = true
	game.boss_defeated_generation = 0
	state = game.snapshot()
	state.version = 3
	state.erase("hazard_notice")
	for floor_state in state.floors + state.other_floors:
		floor_state.erase("trap_known")
		floor_state.erase("trap_spent")
	var migration_path := "user://trap_migration_%d.json" % Time.get_ticks_usec()
	Saves.Old.write(migration_path, state)
	var migrated := Saves.read(migration_path)
	if not migrated.ok: print(migrated)
	check(migrated.ok and migrated.data.beginner_cleared and migrated.data.gold == game.gold and migrated.data.version == Saves.VERSION, "v0.5 migration preserves completed game")
	check(Saves.write(migration_path, migrated.data) == "" and FileAccess.file_exists(migration_path + ".v0.5"), "v0.5 migration backup")
	print("PASS: %d floor-trap/shop checks across 520 floors" % checks)
	quit()


