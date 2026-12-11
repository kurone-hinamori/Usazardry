extends RefCounted
const Loot = preload("res://scripts/loot_model.gd")
const PRICES = {"herb": 12, "ether": 30, "ore": 16, "unknown": 10}
const SELL = {"herb": 6, "ether": 15, "ore": 8, "unknown": 5}
static func transact(bag: Dictionary, gold: int, id: String, selling: bool, stock: Dictionary = {}) -> Dictionary:
	if id == "identify":
		if bag.get("unknown", 0) < 1 or gold < 5 or bag.get("herb", 0) >= 1000000000:
			return {"ok": false, "gold": gold, "message": "未鑑定品と鑑定料5Gが必要です。"}
		bag.unknown -= 1
		bag.herb += 1
		return {"ok": true, "gold": gold - 5, "message": "未鑑定の包みは薬草でした。"}
	if not SELL.has(id): return {"ok": false, "gold": gold, "message": "取引できません。"}
	if selling:
		if bag.get(id, 0) < 1 or stock.get(id, 0) >= 1000000000 or gold > 1000000000 - SELL[id]:
			return {"ok": false, "gold": gold, "message": "売却できません。"}
		bag[id] -= 1
		stock[id] = stock.get(id, 0) + 1
		return {"ok": true, "gold": gold + SELL[id], "message": "%sを売りました。" % Loot.ITEMS[id].name}
	if stock.get(id, 0) < 1 or gold < PRICES[id] or bag.get(id, 0) >= 1000000000:
		return {"ok": false, "gold": gold, "message": "在庫または所持金が不足しています。"}
	stock[id] -= 1
	bag[id] = bag.get(id, 0) + 1
	return {"ok": true, "gold": gold - PRICES[id], "message": "%sを買いました。" % Loot.ITEMS[id].name}
