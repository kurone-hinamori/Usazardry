extends SceneTree
const Loot = preload("res://scripts/loot_model.gd")
const Data = preload("res://scripts/adventurer.gd")
const Saves = preload("res://scripts/campaign_save.gd")
const Combat = preload("res://scripts/battle_model.gd")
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
	var rng := RandomNumberGenerator.new()
	rng.seed = 82
	var members := Data.initial_party()
	var bag := Loot.initial_bag()
	var chest := Loot.create_chest(rng)
	check(chest.armed and not chest.resolved, "every drop starts trapped")
	check(Loot.disarm_chance(members[2], false) > Loot.disarm_chance(members[0], false), "scout disarm advantage")
	var dex_member: Dictionary = members[0].duplicate()
	dex_member.dex += 10
	check(Loot.disarm_chance(dex_member, false) > Loot.disarm_chance(members[0], false), "dexterity improves disarm")
	Loot.act(chest, members, bag, 2, "inspect", rng)
	var saved_rng := rng.state
	Loot.act(chest, members, bag, 2, "inspect", rng)
	check(chest.inspected and rng.state == saved_rng, "inspection cannot be spammed")
	chest.armed = false
	var item: String = chest.item
	var old_count: int = bag[item]
	var result := Loot.act(chest, members, bag, 2, "open", rng)
	check(result.gold == chest.gold and bag[item] == old_count + chest.count, "opening grants fixed loot")
	result = Loot.act(chest, members, bag, 2, "open", rng)
	check(result.gold == 0 and bag[item] == old_count + chest.count, "loot only once")
	chest = Loot.create_chest(rng)
	var old_bag := bag.duplicate()
	Loot.act(chest, members, bag, 0, "leave", rng)
	check(chest.resolved and bag == old_bag and not chest.claimed, "abandon has no rewards")
	chest = Loot.create_chest(rng)
	chest.trap = "needle"
	members[0].hp = 1
	Loot.act(chest, members, bag, 0, "open", rng)
	check(members[0].hp == 0 and chest.claimed, "needle causes death; survivors collect loot")
	var herb_count: int = bag.herb
	result = Loot.use_item(bag, "herb", members[0])
	check(not result.ok and bag.herb == herb_count and members[0].hp == 0, "items cannot resurrect")
	members[1].hp = members[1].max_hp - 3
	result = Loot.use_item(bag, "herb", members[1])
	check(result.ok and members[1].hp == members[1].max_hp and bag.herb == herb_count - 1, "healing caps and consumes one")
	herb_count = bag.herb
	result = Loot.use_item(bag, "herb", members[1])
	check(not result.ok and bag.herb == herb_count, "full HP consumes nothing")
	members[4].mp = 0
	var ether_count: int = bag.ether
	result = Loot.use_item(bag, "ether", members[4])
	check(result.ok and members[4].mp == 10 and bag.ether == ether_count - 1, "MP recovery")
	bag.herb = 0
	members[1].hp = 1
	result = Loot.use_item(bag, "herb", members[1])
	check(not result.ok and members[1].hp == 1, "empty inventory cannot heal")
	chest = Loot.create_chest(rng)
	chest.trap = "blast"
	for member in members:
		member.hp = 1
	old_bag = bag.duplicate()
	result = Loot.act(chest, members, bag, 0, "open", rng)
	check(Loot.living(members).is_empty() and result.gold == 0 and bag == old_bag and not chest.claimed, "blast total defeat loses treasure")
	Data.restore(members)
	chest = Loot.create_chest(rng)
	chest.trap = "needle"
	var success_seed := 0
	var failure_seed := 0
	for candidate in range(1, 1000):
		rng.seed = candidate
		if rng.randf() < Loot.disarm_chance(members[2], false):
			success_seed = candidate
		else:
			failure_seed = candidate
		if success_seed != 0 and failure_seed != 0:
			break
	rng.seed = success_seed
	Loot.act(chest, members, bag, 2, "disarm", rng)
	check(not chest.armed and members[2].hp == members[2].max_hp, "successful disarm causes no damage")
	chest = Loot.create_chest(rng)
	chest.trap = "needle"
	rng.seed = failure_seed
	Loot.act(chest, members, bag, 2, "disarm", rng)
	check(not chest.armed and members[2].hp < members[2].max_hp, "failed disarm triggers trap once")
	var hp: int = members[2].hp
	Loot.act(chest, members, bag, 2, "disarm", rng)
	check(members[2].hp == hp, "failed trap cannot retrigger")
	# An actual enemy damage action, rather than directly setting HP to zero.
	Data.restore(members)
	for i in range(members.size()):
		members[i].hp = 1 if i == 0 else 0
	var combat := Combat.new(members)
	combat.start()
	combat.rng.seed = 95
	combat.execute({"side": "enemy", "actor": 0})
	check(members[0].hp == 0 and combat.outcome() == "defeat", "enemy damage produces death and defeat")
	var game = load("res://scenes/main.tscn").instantiate()
	game.saving_enabled = false
	game.traps_enabled = false
	game.legacy_first = true
	root.add_child(game)
	await process_frame
	game.encounters_enabled = false
	game.tile = Vector2i(10, 6)
	game.facing = 2
	game.gold = 73
	game.bag.ore = 4
	game.members[0].hp = 0
	game.members[4].mp = 0
	game.visited_rooms[1] = true
	var door_id: String = game.doors.keys()[0]
	game.doors[door_id].hide()
	game.pending_chest = Loot.create_chest(game.loot_rng)
	game.pending_chest.inspected = true
	game.pending_chest.known = true
	var state: Dictionary = game.snapshot()
	check(Saves.validate(state) == "", "snapshot validates")
	var file_path := "user://loot_test_%d.json" % Time.get_ticks_usec()
	check(Saves.write(file_path, state) == "", "save write")
	var loaded := Saves.read(file_path)
	check(loaded.ok and loaded.data.members[0].hp == 0 and loaded.data.bag.ore == 4 and loaded.data.gold == 73, "save restores death and inventory")
	check(loaded.data.chest.trap == state.chest.trap and loaded.data.chest.item == state.chest.item and int(loaded.data.chest.gold) == state.chest.gold and loaded.data.chest.known and loaded.data.chest.inspected and loaded.data.loot_rng == state.loot_rng, "pending trap loot and random state preserved")
	var invalid: Dictionary = state.duplicate(true)
	invalid.tile = [0, 0]
	check(Saves.validate(invalid) != "", "blocked tile rejected")
	invalid = state.duplicate(true)
	invalid.members[0].hp = -1
	check(Saves.validate(invalid) != "", "negative HP rejected")
	invalid = state.duplicate(true)
	invalid.version = 999
	check(Saves.validate(invalid) != "", "future save rejected")
	var restarted = load("res://scenes/main.tscn").instantiate()
	restarted.save_path = file_path
	root.add_child(restarted)
	await process_frame
	check(restarted.gold == 73 and restarted.members[0].hp == 0 and restarted.pending_chest.known, "fresh launch loads saved adventure")
	restarted.start_exploration()
	check(restarted.chest_panel != null and not restarted.exploring, "fresh launch resumes pending chest")
	restarted.queue_free()
	await process_frame
	game.save_path = file_path
	game.gold = 0
	check(game.load_saved_game(), "apply saved game")
	check(game.gold == 73 and game.tile == Vector2i(10, 6) and game.facing == 2 and not game.doors[door_id].visible and game.visited_rooms.has(1), "position doors rooms restored")
	game.start_exploration()
	check(game.chest_panel != null and not game.exploring, "pending chest resumes before exploration")
	game.pending_chest.armed = false
	game.chest_action("open", 2)
	var claimed_gold: int = game.gold
	var claimed_bag: Dictionary = game.bag.duplicate()
	state = game.snapshot()
	check(Saves.write(file_path, state) == "", "claimed state saved")
	game.load_saved_game()
	game.chest_action("open", 2)
	check(game.gold == claimed_gold and game.bag == claimed_bag, "reload cannot duplicate treasure")
	game.close_chest()
	await process_frame
	check(game.exploring and game.pending_chest.is_empty(), "chest returns to exploration")
	game.show_inventory()
	await process_frame
	game.inventory_panel.select_target(4)
	game.bag.ether = 2
	game.members[4].mp = 0
	game.use_inventory_item("ether", 4)
	check(game.members[4].mp == 10 and game.bag.ether == 1, "inventory UI consumes chosen item")
	game.close_inventory()
	state = game.snapshot()
	check(Saves.write(file_path, state) == "", "atomic replacement")
	var file := FileAccess.open(file_path, FileAccess.WRITE)
	file.store_string("{broken")
	file.close()
	loaded = Saves.read(file_path)
	check(loaded.ok and loaded.get("recovered", false), "corrupt primary falls back to backup")
	var broken_path := "user://broken_test_%d.json" % Time.get_ticks_usec()
	file = FileAccess.open(broken_path, FileAccess.WRITE)
	file.store_string("{broken")
	file.close()
	game.save_path = broken_path
	check(not game.load_saved_game() and game.save_blocked and game.start_button.disabled, "broken save disables accidental overwrite")
	game.saving_enabled = true
	check(not game.save_checkpoint() and FileAccess.get_file_as_string(broken_path) == "{broken", "corrupt file preserved")
	print("PASS: %d loot/save checks" % checks)
	quit()

