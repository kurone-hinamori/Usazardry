extends RefCounted
const Loot = preload("res://scripts/loot_model.gd")

static func id(pos: Vector2i) -> String:
	return "%d,%d" % [pos.x, pos.y]

static func position(key: String) -> Vector2i:
	var parts := key.split(",")
	return Vector2i(int(parts[0]), int(parts[1]))

static func generate(map: Dictionary, seed_value: int, depth: int, difficulty: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value + depth * 7919 + 904711
	var candidates: Array = []
	for cell: Vector2i in map.cells:
		if absi(cell.x - map.up.x) + absi(cell.y - map.up.y) <= 1 or absi(cell.x - map.down.x) + absi(cell.y - map.down.y) <= 1:
			continue
		candidates.append(cell)
	candidates.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.x * 20 + a.y < b.x * 20 + b.y)
	var traps: Dictionary = {}
	for i in range(mini(candidates.size(), 3 + difficulty * 2 + int(depth / 3))):
		var index := rng.randi_range(0, candidates.size() - 1)
		var cell: Vector2i = candidates.pop_at(index)
		traps[id(cell)] = {"kind": "dart" if rng.randf() < 0.6 else "blast", "concealment": rng.randi_range(16, 35), "damage": 8 + depth + difficulty * 4}
	return traps

static func chance(member: Dictionary) -> float:
	return clampf(0.15 + member.dex * 0.018 + (0.30 if member.job == "スカウト" else 0.0), 0.05, 0.95)

static func detects(members: Array, trap: Dictionary) -> bool:
	for member in members:
		if member.hp > 0 and member.job == "スカウト" and member.dex + 12 >= trap.concealment:
			return true
	return false

static func trigger(trap: Dictionary, members: Array, actor: int, rng: RandomNumberGenerator) -> String:
	var alive := Loot.living(members)
	if alive.is_empty():
		return ""
	if not actor in alive:
		actor = alive[0]
	var targets: Array = [actor] if trap.kind == "dart" else alive
	var messages: Array[String] = []
	for index in targets:
		var damage: int = trap.damage + rng.randi_range(0, 4)
		members[index].hp = maxi(0, members[index].hp - damage)
		messages.append("%sに%dダメージ%s" % [members[index].name, damage, "（死亡）" if members[index].hp == 0 else ""])
	return ("矢の罠！ " if trap.kind == "dart" else "爆発の床！ ") + "／".join(messages)

static func attempt(trap: Dictionary, members: Array, actor: int, rng: RandomNumberGenerator) -> Dictionary:
	if actor < 0 or actor >= members.size() or members[actor].hp <= 0:
		return {"ok": false, "success": false, "message": "担当者が行動できません。"}
	var success := rng.randf() < chance(members[actor])
	return {"ok": true, "success": success, "message": "%sは床の罠を解除した。" % members[actor].name if success else "解除失敗！ " + trigger(trap, members, actor, rng)}
