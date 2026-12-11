extends RefCounted
const DEPTHS := [3, 10]
const NAMES := ["初級", "中級"]

static func normal(depth: int, difficulty: int) -> Dictionary:
	var enemies: Array = []
	for i in range(3):
		var hp := 32 + depth * 4 + difficulty * 24
		enemies.append({"name": "%sスライム %s" % ["洞窟" if difficulty == 0 else "深層", ["A", "B", "C"][i]],
			"hp": hp, "max_hp": hp, "str": 10 + depth + difficulty * 5,
			"agi": 7 + depth, "int": 5 + depth + difficulty * 4, "visual": "slime"})
	return {"enemies": enemies, "xp": 18 + depth * 3 + difficulty * 12, "boss": false}

static func guardian() -> Dictionary:
	return {"enemies": [
		{"name": "石の番人", "hp": 420, "max_hp": 420, "str": 21, "agi": 12, "int": 20, "visual": "guardian"}
	], "xp": 90, "boss": true}
