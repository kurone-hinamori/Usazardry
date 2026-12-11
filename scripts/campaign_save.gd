extends RefCounted
const Old = preload("res://scripts/save_store.gd")
const Dungeon = preload("res://scripts/dungeon_generator.gd")
const Traps = preload("res://scripts/floor_traps.gd")
const VERSION := 4
const MAP_ID := "campaign_generation_v2"

static func empty_floors(count := 3) -> Array:
	var result: Array = []
	for i in range(count):
		result.append({"open_doors": [], "rooms": [], "seen": [], "trap_known": [], "trap_spent": []})
	return result

static func add_traps(state: Dictionary) -> Dictionary:
	var result := state.duplicate(true)
	result.version = VERSION
	result.hazard_notice = ""
	for floor_state in result.floors + result.other_floors:
		floor_state.trap_known = []
		floor_state.trap_spent = []
	return result

static func add_progress(state: Dictionary) -> Dictionary:
	var result := state.duplicate(true)
	result.version = VERSION
	result.map = MAP_ID
	result.difficulty = 0
	result.other_floors = empty_floors(10)
	result.beginner_cleared = false
	result.boss_defeated_generation = -1
	return result

static func migrate(state: Dictionary) -> Dictionary:
	var result := state.duplicate(true)
	result.version = VERSION
	result.map = MAP_ID
	result.run_seed = 1729
	result.generation = 0
	result.floor_index = 0
	result.returns = 0
	result.on_expedition = true
	result.legacy_first = true
	result.floors = empty_floors()
	result.floors[0].open_doors = result.open_doors.duplicate()
	result.floors[0].rooms = result.rooms.duplicate()
	result.floors[0].seen = [result.tile.duplicate()]
	return add_progress(result)

static func layout(state: Dictionary, index: int) -> Dictionary:
	return Dungeon.generate(int(state.run_seed) + int(state.generation) * 1000003 + int(state.difficulty) * 2000033, index, state.legacy_first and state.difficulty == 0)

static func validate(state: Variant) -> String:
	if not state is Dictionary:
		return "セーブ形式が不正です。"
	for key in ["version", "map", "run_seed", "generation", "floor_index", "returns", "on_expedition", "legacy_first", "floors", "difficulty", "other_floors", "beginner_cleared", "boss_defeated_generation", "hazard_notice"]:
		if not state.has(key):
			return "階層情報が不足しています。"
	if not state.hazard_notice is String:
		return "罠の結果情報が不正です。"
	if state.version != VERSION or state.map != MAP_ID:
		return "未対応のセーブ形式です。"
	for key in ["run_seed", "generation"]:
		if not Old.integer(state[key], 0, 2000000000):
			return "生成情報が不正です。"
	if not Old.integer(state.difficulty, 0, 1) or not state.beginner_cleared is bool:
		return "難易度・クリア情報が不正です。"
	if state.difficulty == 1 and not state.beginner_cleared:
		return "中級はまだ解放されていません。"
	if not Old.integer(state.boss_defeated_generation, -1, int(state.generation)) or (state.boss_defeated_generation >= 0 and not state.beginner_cleared):
		return "ボス撃破情報が不正です。"
	var depth_count: int = [3, 10][int(state.difficulty)]
	if not Old.integer(state.floor_index, 0, depth_count - 1) or not Old.integer(state.returns, 0, 9):
		return "階層・帰還回数が不正です。"
	if not state.on_expedition is bool or not state.legacy_first is bool or not state.floors is Array or state.floors.size() != depth_count:
		return "階層状態が不正です。"
	if state.on_expedition and state.get("members", []).is_empty(): return "探索中のパーティーが空です。"
	if state.has("resume_place") and state.resume_place not in ["town", "guild", "shop", "selection", "dungeon"]: return "再開位置が不正です。"
	if state.has("shop_stock"):
		if not state.shop_stock is Dictionary: return "店の在庫が不正です。"
		for id in state.shop_stock:
			if not preload("res://scripts/loot_model.gd").ITEMS.has(id) or not Old.integer(state.shop_stock[id], 0, 1000000000): return "店の在庫が不正です。"
	var active := layout(state, int(state.floor_index))
	var projected: Dictionary = state.duplicate(true)
	projected.version = Old.VERSION
	projected.map = Old.MAP_ID
	var reason := Old.validate(projected, active.cells, active.doors)
	if reason != "":
		return reason
	if not state.other_floors is Array or state.other_floors.size() != [10, 3][int(state.difficulty)]:
		return "別ダンジョンの記録が不正です。"
	for difficulty in range(2):
		var context: Dictionary = state.duplicate()
		context.difficulty = difficulty
		var floor_records: Array = state.floors if difficulty == state.difficulty else state.other_floors
		for index in range(floor_records.size()):
			var floor_state: Variant = floor_records[index]
			if not floor_state is Dictionary:
				return "階層記録が不正です。"
			for key in ["open_doors", "rooms", "seen", "trap_known", "trap_spent"]:
				if not floor_state.get(key) is Array:
					return "階層記録の項目が不正です。"
			var map := layout(context, index)
			var trap_map := Traps.generate(map, int(state.run_seed) + int(state.generation) * 1000003 + difficulty * 2000033, index, difficulty)
			for id in floor_state.trap_known:
				if not id is String or not trap_map.has(id):
					return "罠の発見記録が不正です。"
			for id in floor_state.trap_spent:
				if not id is String or not trap_map.has(id) or not id in floor_state.trap_known:
					return "罠の解除記録が不正です。"
			for door in floor_state.open_doors:
				if not map.doors.has(door):
					return "存在しない扉が記録されています。"
			for room in floor_state.rooms:
				if not Old.integer(room, 1, 4):
					return "部屋の記録が不正です。"
			for pos in floor_state.seen:
				if not pos is Array or pos.size() != 2:
					return "探索記録が不正です。"
				if not Old.integer(pos[0], 0, 19) or not Old.integer(pos[1], 0, 19) or not map.cells.has(Vector2i(pos[0], pos[1])):
					return "探索記録の座標が不正です。"
	if state.open_doors != state.floors[int(state.floor_index)].open_doors or state.rooms != state.floors[int(state.floor_index)].rooms:
		return "現在階と保存階の記録が一致しません。"
	return ""

static func read_one(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {"ok": false, "message": "セーブを開けません。"}
	var parser := JSON.new()
	var error := parser.parse(file.get_as_text())
	file.close()
	if error != OK or not parser.data is Dictionary:
		return {"ok": false, "message": "セーブが破損しています。"}
	var state: Dictionary = parser.data
	var original_version: Variant = state.get("version")
	var migrated := false
	if state.get("version") == 1:
		var map := Dungeon.legacy_map()
		var reason := Old.validate(state, map.cells, map.doors)
		if reason != "":
			return {"ok": false, "message": reason}
		state = migrate(state)
		migrated = true
	elif state.get("version") == 2 and state.get("map") == "beginner_generation_v1":
		state = add_progress(state)
	if original_version == 1 or original_version == 2 or original_version == 3:
		state = add_traps(state)
	if state.get("bag") is Dictionary and not state.bag.has("unknown"):
		state.bag.unknown = 0
	var reason := validate(state)
	if reason != "":
		return {"ok": false, "message": reason}
	return {"ok": true, "data": state, "message": "旧セーブを引き継ぎました。B1の地形は再構築まで維持します。" if migrated else ""}

static func read(path: String) -> Dictionary:
	var result := read_one(path)
	if result.ok:
		return result
	var backup := read_one(path + ".bak")
	if backup.ok:
		backup.message = "バックアップから復元しました。"
		backup.recovered = true
		return backup
	return result

static func write(path: String, state: Dictionary) -> String:
	# Preserve a one-time copy before the first v1 -> v2 replacement.
	if FileAccess.file_exists(path) and not FileAccess.file_exists(path + ".v0.3"):
		var previous: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if previous is Dictionary and previous.get("version") == 1:
			var error := DirAccess.copy_absolute(ProjectSettings.globalize_path(path), ProjectSettings.globalize_path(path + ".v0.3"))
			if error != OK:
				return "旧バージョンの保存データを保護できません。"
	if FileAccess.file_exists(path) and not FileAccess.file_exists(path + ".v0.4"):
		var previous: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if previous is Dictionary and previous.get("version") == 2:
			var error := DirAccess.copy_absolute(ProjectSettings.globalize_path(path), ProjectSettings.globalize_path(path + ".v0.4"))
			if error != OK:
				return "旧バージョンの保存データを保護できません。"
	if FileAccess.file_exists(path) and not FileAccess.file_exists(path + ".v0.5"):
		var previous: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if previous is Dictionary and previous.get("version") == 3:
			var error := DirAccess.copy_absolute(ProjectSettings.globalize_path(path), ProjectSettings.globalize_path(path + ".v0.5"))
			if error != OK:
				return "旧バージョンの保存データを保護できません。"
	return Old.write(path, state)



