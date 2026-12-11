extends RefCounted
const Data = preload("res://scripts/adventurer.gd")
const Loot = preload("res://scripts/loot_model.gd")
const VERSION := 1
const MAP_ID := "fixed_b1_v1"

static func integer(value: Variant, low: int, high: int) -> bool:
	return (typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT) and is_finite(float(value)) and float(value) == floor(float(value)) and value >= low and value <= high

static func validate(value: Variant, cells: Dictionary, doors: Dictionary) -> String:
	if not value is Dictionary:
		return "セーブの形式が不正です。"
	var state: Dictionary = value
	for key in ["version", "map", "members", "bag", "gold", "tile", "facing", "open_doors", "rooms", "safe_steps", "encounter_rng", "loot_rng", "chest"]:
		if not state.has(key):
			return "セーブに必要な項目がありません：" + key
	if state.version != VERSION or state.map != MAP_ID:
		return "このバージョンでは読み込めないセーブです。"
	if not state.members is Array or state.members.size() > 6:
		return "パーティー情報が不正です。"
	for member in state.members:
		if not member is Dictionary:
			return "冒険者情報が不正です。"
		for key in ["name", "gender", "job", "titles", "level", "xp", "hp", "max_hp", "mp", "max_mp", "str", "agi", "dex", "int"]:
			if not member.has(key):
				return "冒険者の項目が不足しています。"
		if not member.name is String or not member.gender in ["男性", "女性"] or not Data.JOBS.has(member.job) or not member.titles is Array:
			return "冒険者の職業・外見情報が不正です。"
		for title in member.titles:
			if not title is String:
				return "称号情報が不正です。"
		for field in ["skills", "seen_skills", "seen_titles"]:
			if member.has(field):
				if not member[field] is Array:
					return "成長記録が不正です。"
				for entry in member[field]:
					if not entry is String:
						return "成長記録が不正です。"
		if member.has("guild_report"):
			if not member.guild_report is Dictionary:
				return "ギルド確認記録が不正です。"
			if not member.guild_report.is_empty():
				for key in ["level", "max_hp", "max_mp", "str", "agi", "dex", "int"]:
					if not integer(member.guild_report.get(key), 0, 2000000):
						return "ギルド確認記録が不正です。"
		if not integer(member.level, 1, 1000000) or not integer(member.xp, 0, 30000000):
			return "経験値・レベルが不正です。"
		if not integer(member.max_hp, 10, 999) or not integer(member.hp, 0, int(member.max_hp)):
			return "HPが不正です。"
		if not integer(member.max_mp, 0, 2000000) or not integer(member.mp, 0, int(member.max_mp)):
			return "MPが不正です。"
		for key in ["str", "agi", "dex", "int"]:
			if not integer(member[key], 1, 99):
				return "基本能力が不正です。"
	if state.has("registered_members"):
		if not state.registered_members is Array or state.registered_members.size() > 100:
			return "冒険者登録簿が不正です。"
		for reserve in state.registered_members:
			var projected := state.duplicate()
			projected.erase("registered_members")
			projected.members = [reserve]
			var reason := validate(projected, cells, doors)
			if reason != "":
				return reason
	if not state.bag is Dictionary or state.bag.size() != Loot.ITEMS.size():
		return "持ち物情報が不正です。"
	for id in Loot.ITEMS:
		if not integer(state.bag.get(id), 0, 1000000000):
			return "アイテム個数が不正です。"
	if not integer(state.gold, 0, 1000000000) or not integer(state.facing, 0, 3) or not integer(state.safe_steps, 0, 3):
		return "探索情報が不正です。"
	if not state.tile is Array or state.tile.size() != 2:
		return "位置情報が不正です。"
	if not integer(state.tile[0], 0, 19) or not integer(state.tile[1], 0, 19) or not cells.has(Vector2i(state.tile[0], state.tile[1])):
		return "通行不能な位置です。"
	if not state.open_doors is Array or not state.rooms is Array:
		return "扉・部屋情報が不正です。"
	for id in state.open_doors:
		if not id is String or not doors.has(id):
			return "扉情報が不正です。"
	for id in state.rooms:
		if not integer(id, 1, 4):
			return "部屋情報が不正です。"
	for key in ["encounter_rng", "loot_rng"]:
		if not state[key] is String or not state[key].is_valid_int():
			return "乱数状態が不正です。"
	if not state.chest is Dictionary:
		return "宝箱情報が不正です。"
	var chest: Dictionary = state.chest
	if not chest.is_empty():
		for key in ["trap", "armed", "inspected", "known", "disarm_attempted", "resolved", "claimed", "gold", "item", "count", "message"]:
			if not chest.has(key):
				return "宝箱の項目が不足しています。"
		for key in ["armed", "inspected", "known", "disarm_attempted", "resolved", "claimed"]:
			if not chest[key] is bool:
				return "宝箱の状態が不正です。"
		if not chest.trap in ["needle", "blast"] or not Loot.ITEMS.has(chest.item) or not chest.message is String:
			return "宝箱の内容が不正です。"
		if not integer(chest.gold, 12, 35) or not integer(chest.count, 1, 2):
			return "宝箱の報酬が不正です。"
		if chest.claimed and (not chest.resolved or chest.armed):
			return "開封済み宝箱の状態が不正です。"
	return ""

static func write(path: String, state: Dictionary) -> String:
	var absolute := ProjectSettings.globalize_path(path)
	var temporary := absolute + ".tmp"
	var backup := absolute + ".bak"
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		return "セーブファイルを作成できません（%s）。" % FileAccess.get_open_error()
	file.store_string(JSON.stringify(state, "\t"))
	file.flush()
	var error := file.get_error()
	file.close()
	if error != OK:
		return "セーブの書き込みに失敗しました。"
	if FileAccess.file_exists(absolute):
		if FileAccess.file_exists(backup):
			if DirAccess.remove_absolute(backup) != OK:
				return "バックアップを更新できません。"
		if DirAccess.rename_absolute(absolute, backup) != OK:
			return "既存セーブをバックアップできません。"
	if DirAccess.rename_absolute(temporary, absolute) != OK:
		if FileAccess.file_exists(backup):
			DirAccess.rename_absolute(backup, absolute)
		return "セーブを確定できません。"
	return ""

static func read_one(path: String, cells: Dictionary, doors: Dictionary) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {"ok": false, "message": "セーブを開けません。"}
	var parser := JSON.new()
	var error := parser.parse(file.get_as_text())
	file.close()
	if error != OK:
		return {"ok": false, "message": "セーブが破損しています。"}
	var reason := validate(parser.data, cells, doors)
	if reason != "":
		return {"ok": false, "message": reason}
	return {"ok": true, "data": parser.data, "message": ""}

static func read(path: String, cells: Dictionary, doors: Dictionary) -> Dictionary:
	var result := read_one(path, cells, doors)
	if result.ok:
		return result
	var backup := read_one(path + ".bak", cells, doors)
	if backup.ok:
		backup.message = "直前のバックアップから復元しました。"
		backup.recovered = true
		return backup
	return result

