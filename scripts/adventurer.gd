extends RefCounted
# Values are initial balancing data, not final game rules.
const JOBS = {
	"戦士": {"hp": 48, "mp": 8, "str": 16, "agi": 9, "dex": 8, "int": 5, "color": Color("#b64d56"), "skill": "強打", "cost": 3, "affinity": "武技"},
	"魔導師": {"hp": 26, "mp": 24, "str": 5, "agi": 10, "dex": 9, "int": 17, "color": Color("#6c79c6"), "skill": "火球", "cost": 4, "affinity": "攻撃魔法"},
	"聖職者": {"hp": 34, "mp": 22, "str": 8, "agi": 7, "dex": 10, "int": 15, "color": Color("#ded4ae"), "skill": "癒やし", "cost": 4, "affinity": "回復魔法"},
	"スカウト": {"hp": 36, "mp": 12, "str": 10, "agi": 17, "dex": 18, "int": 8, "color": Color("#5d9a7c"), "skill": "精密攻撃", "cost": 2, "affinity": "探索技術"}
}

static func create_member(member_name: String, gender: String, job: String) -> Dictionary:
	var data: Dictionary = JOBS[job]
	return {
		"name": member_name, "gender": gender, "job": job, "titles": [],
		"level": 1, "xp": 0, "max_hp": data.hp, "hp": data.hp,
		"max_mp": data.mp, "mp": data.mp, "str": data.str,
		"agi": data.agi, "dex": data.dex, "int": data.int
	}

static func initial_party() -> Array:
	return [
		create_member("アルト", "男性", "戦士"), create_member("リナ", "女性", "戦士"),
		create_member("ノア", "男性", "スカウト"), create_member("セラ", "女性", "聖職者"),
		create_member("ミラ", "女性", "魔導師"), create_member("レオン", "男性", "魔導師")
	]

# Growth entries: HP, MP, strength, agility, dexterity, intelligence.
const GROWTH = {
	"戦士": [5, 1, 2, 1, 1, 0], "魔導師": [2, 3, 0, 1, 1, 2],
	"聖職者": [3, 3, 1, 0, 1, 2], "スカウト": [3, 1, 1, 2, 2, 0]
}

static func ensure_progress(member: Dictionary) -> void:
	if not member.has("skills"):
		member.skills = [JOBS[member.job].skill]
	if not member.has("seen_titles"):
		member.seen_titles = []
	if not member.has("seen_skills"):
		member.seen_skills = [JOBS[member.job].skill]
	if not member.has("guild_report"):
		member.guild_report = {}

static func grant_xp(member: Dictionary, amount: int) -> bool:
	member.xp = mini(30000000, member.xp + maxi(0, amount))
	return member.xp >= member.level * 30

static func examine(member: Dictionary) -> Dictionary:
	ensure_progress(member)
	if not member.guild_report.is_empty():
		return member.guild_report
	var before := {}
	for key in ["level", "max_hp", "max_mp", "str", "agi", "dex", "int"]:
		before[key] = member[key]
	while member.xp >= member.level * 30 and member.level < 1000000:
		member.xp -= member.level * 30
		member.level += 1
		var index := 0
		for key in ["max_hp", "max_mp", "str", "agi", "dex", "int"]:
			var growth: int = GROWTH[member.job][index]
			# Weak stats rise every third level; average stats every other level.
			if index >= 2:
				if growth == 0:
					growth = 1 if int(member.level) % 3 == 0 else 0
				elif growth == 1:
					growth = int(member.level) % 2
			var cap := 999 if key == "max_hp" else (2000000 if key == "max_mp" else 99)
			member[key] = mini(cap, member[key] + growth)
			index += 1
	# Two passive skills may be learned in the same visit. Effects apply once.
	for skill in ["生命力", "精神力"]:
		var threshold := 3 if skill == "生命力" else 5
		if member.level >= threshold and not skill in member.skills:
			member.skills.append(skill)
			if skill == "生命力":
				member.max_hp = mini(999, member.max_hp + 5)
			else:
				member.max_mp = mini(2000000, member.max_mp + 3)
	member.guild_report = before
	return before

static func acknowledge(member: Dictionary) -> void:
	ensure_progress(member)
	member.seen_titles = member.titles.duplicate()
	member.seen_skills = member.skills.duplicate()
	member.guild_report = {}

static func restore(members: Array) -> void:
	for member in members:
		member.hp = member.max_hp
		member.mp = member.max_mp
