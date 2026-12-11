extends SceneTree
const Data = preload("res://scripts/adventurer.gd")
const Model = preload("res://scripts/battle_model.gd")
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
	var members := Data.initial_party()
	var combat := Model.new(members)
	combat.start()
	combat.rng.seed = 42
	members[4].mp = 0
	var hp: int = combat.enemies[0].hp
	combat.execute({"side": "party", "actor": 4, "kind": "skill", "target": 0})
	check(combat.enemies[0].hp == hp and members[4].mp == 0, "MP shortage prevents skill")
	members[0].hp = 0
	combat.execute({"side": "party", "actor": 0, "kind": "attack", "target": 0})
	check(combat.enemies[0].hp == hp, "dead actors cannot attack")
	var mp: int = members[3].mp
	combat.execute({"side": "party", "actor": 3, "kind": "skill", "target": 0})
	check(members[0].hp == 0 and members[3].mp == mp, "healing cannot resurrect")
	members[1].hp = 1
	combat.execute({"side": "party", "actor": 3, "kind": "skill", "target": 1})
	check(members[1].hp > 1 and members[3].mp == mp - 4, "healing consumes MP and heals")
	Data.grant_xp(members[0], 30)
	Data.examine(members[0])
	check(members[0].hp == 0 and members[0].level == 2, "level does not resurrect")
	members[1].str = 99
	members[1].max_hp = 999
	Data.grant_xp(members[1], 30)
	Data.examine(members[1])
	check(members[1].str == 99 and members[1].max_hp == 999, "growth caps")
	combat.enemies[0].hp = 0
	combat.execute({"side": "party", "actor": 1, "kind": "attack", "target": 0})
	check(combat.enemies[1].hp < 32, "dead enemy retargeting")
	for member in members:
		member.hp = 0
	check(combat.outcome() == "defeat", "party defeat")
	Data.restore(members)
	for enemy in combat.enemies:
		enemy.hp = 0
	check(combat.outcome() == "victory", "enemy defeat")
	var defended_party := Data.initial_party()
	var guarded := Model.new(defended_party)
	guarded.start()
	guarded.order([{"actor": 0, "kind": "guard", "target": 0}])
	check(guarded.guards.has(0), "guard begins before turn execution")
	var base_party := Data.initial_party()
	var baseline := Model.new(base_party)
	baseline.start()
	for i in range(1, 6):
		defended_party[i].hp = 0
		base_party[i].hp = 0
	guarded.rng.seed = 95
	baseline.rng.seed = 95
	guarded.execute({"side": "enemy", "actor": 0})
	baseline.execute({"side": "enemy", "actor": 0})
	check(defended_party[0].hp > base_party[0].hp, "guard reduces incoming damage")
	var game = load("res://scenes/main.tscn").instantiate()
	game.saving_enabled = false
	game.traps_enabled = false
	game.legacy_first = true
	root.add_child(game)
	await process_frame
	game.encounters_enabled = false
	game.start_exploration()
	await game.move_step(1)
	check(game.tile == Vector2i(10, 16), "grid movement")
	await game.turn(1)
	await game.move_step(1)
	check(game.tile == Vector2i(10, 16), "wall collision")
	game.tile = Vector2i(10, 7)
	game.facing = 0
	game.sync_rig()
	await game.move_step(1)
	check(game.tile == Vector2i(10, 7), "closed door blocks")
	game.doors[game.edge_key(Vector2i(10, 7), Vector2i(10, 6))].hide()
	await game.move_step(1)
	check(game.tile == Vector2i(10, 6), "open door passes")
	game.encounters_enabled = true
	game.safe_steps = 0
	game.encounter_rng.seed = 12
	var expected_rng := RandomNumberGenerator.new()
	expected_rng.seed = 12
	var roll := expected_rng.randf()
	game.check_encounter(Vector2i(10, 7))
	check(game.visited_rooms.has(1), "room entry tracked")
	check(game.encounter_rng.state == expected_rng.state, "room check does not double-roll")
	check((game.battle_screen != null) == (roll < 0.75), "room chance applied")
	if game.battle_screen != null:
		game.finish_battle("escaped")
		await process_frame
	game.encounters_enabled = false
	game.start_battle()
	await process_frame
	check(game.battle_screen.figures.size() == 6, "same six humans in battle")
	var screen = game.battle_screen
	screen.model.rng.seed = 4
	for i in range(6):
		screen.choose("attack")
	while screen.resolving and screen.model.outcome() == "":
		await process_frame
	check(screen.turn_number == 2 or screen.model.outcome() == "victory", "complete command round")
	game.finish_battle("escaped")
	await process_frame
	check(game.exploring and game.battle_screen == null, "battle returns to exploration")
	game.members[0].hp = 0
	game.return_to_surface()
	check(game.members[0].hp == 0 and game.town_panel != null and game.tile == Vector2i(10, 17), "return preserves death and opens town")
	print("PASS: %d checks" % checks)
	quit()
