extends RefCounted
const Encounters = preload("res://scripts/encounters.gd")
const Data = preload("res://scripts/adventurer.gd")
var members: Array
var enemies: Array = []
var rng := RandomNumberGenerator.new()
var guards: Dictionary = {}
var boss := false
var reward_xp := 18
var round_number := 0

func _init(party_members: Array = []) -> void:
	members = party_members
	rng.randomize()

func start(profile: Dictionary = {}) -> void:
	if profile.is_empty():
		profile = Encounters.normal(0, 0)
	enemies = profile.enemies.duplicate(true)
	boss = profile.boss
	reward_xp = profile.xp
	round_number = 0
	guards.clear()

func intent() -> String:
	if not boss:
		return ""
	var next := round_number + 1
	if next % 3 == 0:
		return "番人は次に全体魔法「地響き」を放つ！ 防御で備えよう。"
	if next % 3 == 2:
		return "番人の周囲に力が集まり始めている……。"
	return "石の番人が行く手を塞いでいる。"

func living(group: Array) -> Array:
	var result: Array = []
	for i in range(group.size()):
		if group[i].hp > 0:
			result.append(i)
	return result

func outcome() -> String:
	if living(members).is_empty():
		return "defeat"
	if living(enemies).is_empty():
		return "victory"
	return ""

func order(commands: Array) -> Array:
	round_number += 1
	guards.clear()
	var turns: Array = []
	for command in commands:
		var index: int = command.actor
		if members[index].hp <= 0:
			continue
		if command.kind == "guard":
			guards[index] = true
		var action: Dictionary = command.duplicate()
		action.side = "party"
		action.speed = members[index].agi + rng.randi_range(0, 3)
		turns.append(action)
	for index in living(enemies):
		turns.append({"side": "enemy", "actor": index, "speed": enemies[index].agi + rng.randi_range(0, 3)})
	turns.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.speed > b.speed)
	return turns

func execute(action: Dictionary) -> Dictionary:
	var result := {"text": "", "side": action.side, "actor": action.actor, "kind": "skip"}
	if outcome() != "":
		return result
	if action.side == "enemy":
		var enemy: Dictionary = enemies[action.actor]
		if enemy.hp <= 0:
			return result
		if boss and round_number % 3 == 2:
			result.kind = "charge"
			result.text = "石の番人は力を溜めた。次のターン、全体攻撃！"
			return result
		if boss and round_number > 0 and round_number % 3 == 0:
			result.kind = "quake"
			var messages: Array[String] = []
			for target in living(members):
				var defender: Dictionary = members[target]
				var damage := maxi(1, enemy.int - int(defender.int / 3))
				if guards.has(target):
					damage = maxi(1, int(damage / 2))
				defender.hp = maxi(0, defender.hp - damage)
				messages.append("%sに%d%s" % [defender.name, damage, "（死亡）" if defender.hp == 0 else ""])
			result.text = "地響き！ " + "／".join(messages)
			return result
		var targets := living(members)
		var target: int = targets[rng.randi_range(0, targets.size() - 1)]
		var defender: Dictionary = members[target]
		result.target = target
		result.kind = "attack"
		if rng.randf() < clampf(defender.agi * 0.008, 0.02, 0.45):
			result.text = "%sの攻撃！ %sはかわした。" % [enemy.name, defender.name]
		else:
			var damage := maxi(1, enemy.str + rng.randi_range(0, 3) - int(defender.str / 3))
			if guards.has(target):
				damage = maxi(1, int(damage / 2))
			defender.hp = maxi(0, defender.hp - damage)
			result.text = "%s → %sに%dダメージ%s" % [enemy.name, defender.name, damage, "／死亡" if defender.hp == 0 else ""]
		return result
	var member: Dictionary = members[action.actor]
	if member.hp <= 0:
		return result
	result.kind = action.kind
	if action.kind == "guard":
		result.text = "%sは身を守っている。" % member.name
		return result
	var job: Dictionary = Data.JOBS[member.job]
	var target: int = action.get("target", 0)
	if action.kind == "skill":
		if member.mp < job.cost:
			result.text = "%sはMPが足りない。" % member.name
			return result
		if member.job == "聖職者":
			if target < 0 or target >= members.size() or members[target].hp <= 0:
				result.text = "%s：死亡した仲間には癒やしを使えない。" % member.name
				return result
			member.mp -= job.cost
			var healed: int = mini(members[target].max_hp - members[target].hp, member.int * 2)
			members[target].hp += healed
			result.target = target
			result.kind = "heal"
			result.text = "%sの癒やし → %sのHPが%d回復" % [member.name, members[target].name, healed]
			return result
		member.mp -= job.cost
	if target < 0 or target >= enemies.size() or enemies[target].hp <= 0:
		target = living(enemies)[0]
	var enemy: Dictionary = enemies[target]
	var power: int = member.str + rng.randi_range(0, 4)
	if action.kind == "skill":
		if member.job == "魔導師":
			power = member.int * 2 - int(enemy.int / 3)
		elif member.job == "戦士":
			power = int(member.str * 1.7)
		else:
			power = member.dex + int(member.str / 2)
	else:
		power -= int(enemy.str / 4)
	power = maxi(1, power)
	enemy.hp = maxi(0, enemy.hp - power)
	result.target = target
	result.text = "%sの%s → %sに%dダメージ" % [member.name, job.skill if action.kind == "skill" else "攻撃", enemy.name, power]
	return result
