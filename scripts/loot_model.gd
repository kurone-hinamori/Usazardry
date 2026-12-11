extends RefCounted
const ITEMS = {
	"unknown": {"name": "未鑑定の包み", "description": "道具屋で鑑定できます", "stat": "", "amount": 0},
	"herb": {"name": "薬草", "description": "生存者のHPを30回復", "stat": "hp", "amount": 30},
	"ether": {"name": "魔力の雫", "description": "生存者のMPを10回復", "stat": "mp", "amount": 10},
	"ore": {"name": "鉄鉱石", "description": "制作素材。道具屋で売却可能", "stat": "", "amount": 0}
}

static func initial_bag() -> Dictionary:
	return {"herb": 3, "ether": 1, "ore": 0, "unknown": 0}

static func use_item(bag: Dictionary, id: String, member: Dictionary) -> Dictionary:
	if not ITEMS.has(id) or bag.get(id, 0) <= 0:
		return {"ok": false, "text": "そのアイテムは持っていません。"}
	var item: Dictionary = ITEMS[id]
	if item.stat == "":
		return {"ok": false, "text": "素材は今後の制作で使用します。"}
	if member.hp <= 0:
		return {"ok": false, "text": "死亡した仲間には使えません。"}
	var stat: String = item.stat
	var amount := mini(item.amount, member["max_" + stat] - member[stat])
	if amount <= 0:
		return {"ok": false, "text": "すでに全快です。アイテムは消費しません。"}
	member[stat] += amount
	bag[id] -= 1
	return {"ok": true, "text": "%sの%sが%d回復しました。" % [member.name, stat.to_upper(), amount]}

static func create_chest(rng: RandomNumberGenerator) -> Dictionary:
	var ids := ["herb", "ether", "ore", "unknown"]
	return {
		"trap": "needle" if rng.randf() < 0.6 else "blast",
		"armed": true, "inspected": false, "known": false,
		"disarm_attempted": false, "resolved": false, "claimed": false,
		"gold": rng.randi_range(12, 35), "item": ids[rng.randi_range(0, ids.size() - 1)],
		"count": rng.randi_range(1, 2), "message": "魔物が罠付きの宝箱を落とした。誰が扱う？"
	}

static func disarm_chance(member: Dictionary, known: bool) -> float:
	return clampf(0.15 + member.dex * 0.018 + (0.30 if member.job == "スカウト" else 0.0) + (0.10 if known else 0.0), 0.05, 0.95)

static func living(members: Array) -> Array:
	var result := []
	for i in range(members.size()):
		if members[i].hp > 0:
			result.append(i)
	return result

static func trigger(chest: Dictionary, members: Array, actor: int, rng: RandomNumberGenerator) -> String:
	if not chest.armed:
		return ""
	chest.armed = false
	var targets: Array = [actor] if chest.trap == "needle" else living(members)
	var messages: Array[String] = []
	for target in targets:
		if members[target].hp <= 0:
			continue
		var damage := rng.randi_range(10, 18) if chest.trap == "needle" else rng.randi_range(6, 12)
		members[target].hp = maxi(0, members[target].hp - damage)
		messages.append("%sに%dダメージ%s" % [members[target].name, damage, "（死亡）" if members[target].hp == 0 else ""])
	return ("針の罠！ " if chest.trap == "needle" else "爆発の罠！ ") + "／".join(messages)

# Mutates chest, members and bag together. Caller checkpoints the complete state.
static func act(chest: Dictionary, members: Array, bag: Dictionary, actor: int, action: String, rng: RandomNumberGenerator) -> Dictionary:
	var result := {"gold": 0, "changed": false}
	if chest.is_empty() or chest.resolved:
		return result
	if action == "leave":
		chest.resolved = true
		chest.message = "宝箱を諦め、探索に戻る。"
		result.changed = true
		return result
	if actor < 0 or actor >= members.size() or members[actor].hp <= 0:
		return result
	var member: Dictionary = members[actor]
	if action == "inspect":
		if chest.inspected or not chest.armed:
			return result
		chest.inspected = true
		chest.known = rng.randf() < clampf(0.40 + member.dex * 0.015 + (0.25 if member.job == "スカウト" else 0.0), 0.05, 0.95)
		chest.message = ("罠を見抜いた：" + ("針の罠（担当者にダメージ）" if chest.trap == "needle" else "爆発の罠（全員にダメージ）")) if chest.known else "罠の種類は分からなかった。調査はこの宝箱につき1回。"
	elif action == "disarm":
		if chest.disarm_attempted or not chest.armed:
			return result
		chest.disarm_attempted = true
		if rng.randf() < disarm_chance(member, chest.known):
			chest.armed = false
			chest.message = "%sは罠を解除した！ 安全に開けられる。" % member.name
		else:
			chest.message = "解除失敗！ " + trigger(chest, members, actor, rng)
	elif action == "open":
		var trap_message := trigger(chest, members, actor, rng)
		chest.message = trap_message
		chest.resolved = true
		if not living(members).is_empty():
			chest.claimed = true
			bag[chest.item] = bag.get(chest.item, 0) + chest.count
			result.gold = chest.gold
			chest.message = trap_message + "\n%d G と %s ×%d を手に入れた。" % [chest.gold, ITEMS[chest.item].name, chest.count]
	else:
		return result
	result.changed = true
	if living(members).is_empty():
		chest.resolved = true
		chest.message += "\n全員が倒れた。宝箱は失われた。地上で復帰します。"
	return result

