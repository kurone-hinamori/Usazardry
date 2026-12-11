extends RefCounted
const CLERIC_M = preload("res://assets/characters/cleric_male_16.png")
const SCOUT_F = preload("res://assets/characters/scout_female_16.png")
const MAGE_M = preload("res://assets/characters/mage_male_16.png")
const MAGE_F = preload("res://assets/characters/mage_female_16.png")
const CLERIC = preload("res://assets/characters/cleric_female_16.png")
const SHEET = preload("res://assets/characters/warrior_male_draft.png")
const FEMALE = preload("res://assets/characters/warrior_female_16_v3.png")
const SCOUT = preload("res://assets/characters/scout_male_16.png")
static func is_warrior(member: Dictionary) -> bool:
	return member.job == "戦士" and member.gender == "男性"
static func texture(pose: String, frame := 0, member: Dictionary = {}) -> AtlasTexture:
	if not member.is_empty() and not is_warrior(member):
		return extra_texture(member, pose, frame)
	var region := Rect2(33, 325, 259, 310)
	match pose:
		"back": region = Rect2(54 + (frame % 4) * 313, 7, 231, 311)
		"face": region = Rect2(969, 948, 272, 289)
		"dead": region = Rect2(329, 1051, 313, 179)
		"attack": region = Rect2(899, 347, 344, 285)
		"cast": region = Rect2(605, 646, 323, 292)
		"victory": region = Rect2(680, 925, 248, 318)
		"guard": region = Rect2(978, 640, 260, 298)
	var result := AtlasTexture.new()
	result.atlas = SHEET
	result.region = region
	result.filter_clip = true
	return result

static func has_art(member: Dictionary) -> bool:
	return member.job in ["戦士", "魔導師"] or member.job == "聖職者" or member.job == "スカウト"

static func extra_texture(member: Dictionary, pose: String, frame: int) -> AtlasTexture:
	var female: bool = member.job == "戦士"
	var regions: Array = FEMALE_REGIONS if female else SCOUT_REGIONS
	var sheet = FEMALE if female else SCOUT
	if member.job == "スカウト" and member.gender == "女性":
		sheet = SCOUT_F
		regions = SCOUT_F_REGIONS
	elif member.job == "魔導師":
		sheet = MAGE_F if member.gender == "女性" else MAGE_M
		regions = MAGE_F_REGIONS if member.gender == "女性" else MAGE_M_REGIONS
	elif member.job == "聖職者":
		sheet = CLERIC if member.gender == "女性" else CLERIC_M
		regions = CLERIC_REGIONS if member.gender == "女性" else CLERIC_M_REGIONS
	var index := 4
	match pose:
		"back": index = posmod(frame, 4)
		"idle_b": index = 5
		"windup": index = 6
		"attack": index = 7
		"recovery": index = 8
		"cast_prepare": index = 9
		"cast": index = 10
		"guard": index = 11
		"hit": index = 12
		"dead": index = 13
		"victory": index = 14
		"face": index = 15
	var result := AtlasTexture.new()
	result.atlas = sheet
	result.region = regions[index]
	result.filter_clip = true
	return result

const FEMALE_REGIONS = [
	Rect2(67, 15, 225, 309),
	Rect2(381, 14, 216, 310),
	Rect2(685, 16, 234, 309),
	Rect2(997, 16, 233, 310),
	Rect2(50, 340, 239, 308),
	Rect2(362, 342, 224, 304),
	Rect2(673, 330, 234, 315),
	Rect2(916, 366, 306, 281),
	Rect2(18, 661, 281, 288),
	Rect2(385, 654, 208, 298),
	Rect2(599, 661, 333, 280),
	Rect2(1002, 660, 227, 292),
	Rect2(36, 969, 255, 267),
	Rect2(325, 1048, 321, 172),
	Rect2(682, 945, 250, 291),
	Rect2(991, 952, 248, 286)
]

const SCOUT_REGIONS = [
	Rect2(70, 16, 202, 313),
	Rect2(393, 16, 184, 313),
	Rect2(692, 16, 205, 313),
	Rect2(1023, 16, 181, 313),
	Rect2(59, 346, 184, 293),
	Rect2(368, 346, 186, 292),
	Rect2(665, 361, 240, 276),
	Rect2(934, 352, 291, 285),
	Rect2(47, 658, 253, 265),
	Rect2(387, 668, 209, 253),
	Rect2(637, 667, 302, 255),
	Rect2(1011, 658, 223, 265),
	Rect2(50, 958, 218, 277),
	Rect2(318, 1073, 332, 150),
	Rect2(696, 936, 200, 299),
	Rect2(990, 955, 225, 269)
]

const CLERIC_REGIONS = [
	Rect2(91, 15, 204, 298),
	Rect2(390, 17, 193, 296),
	Rect2(702, 17, 185, 296),
	Rect2(1010, 19, 191, 294),
	Rect2(53, 320, 204, 298),
	Rect2(357, 321, 209, 296),
	Rect2(696, 318, 215, 300),
	Rect2(920, 337, 306, 281),
	Rect2(58, 644, 229, 281),
	Rect2(379, 641, 208, 288),
	Rect2(658, 640, 239, 286),
	Rect2(1016, 642, 197, 287),
	Rect2(45, 955, 232, 268),
	Rect2(334, 1058, 299, 157),
	Rect2(684, 917, 216, 315),
	Rect2(962, 940, 268, 298)
]

const MAGE_F_REGIONS = [
	Rect2(81, 11, 205, 312),
	Rect2(394, 10, 204, 313),
	Rect2(704, 11, 207, 312),
	Rect2(1007, 11, 206, 312),
	Rect2(66, 327, 204, 305),
	Rect2(369, 328, 202, 304),
	Rect2(661, 329, 230, 303),
	Rect2(938, 338, 278, 294),
	Rect2(54, 640, 204, 296),
	Rect2(380, 638, 201, 298),
	Rect2(633, 639, 250, 289),
	Rect2(996, 660, 209, 265),
	Rect2(38, 943, 220, 289),
	Rect2(317, 1015, 330, 194),
	Rect2(676, 944, 226, 293),
	Rect2(929, 938, 317, 297)
]

const MAGE_M_REGIONS = [
	Rect2(73, 7, 212, 321),
	Rect2(391, 7, 214, 320),
	Rect2(706, 7, 209, 321),
	Rect2(1013, 8, 211, 320),
	Rect2(57, 329, 215, 318),
	Rect2(373, 330, 209, 317),
	Rect2(656, 332, 244, 314),
	Rect2(942, 336, 285, 310),
	Rect2(52, 649, 208, 294),
	Rect2(377, 649, 204, 301),
	Rect2(630, 652, 259, 291),
	Rect2(994, 663, 223, 278),
	Rect2(34, 944, 233, 297),
	Rect2(333, 1029, 339, 193),
	Rect2(677, 953, 230, 294),
	Rect2(934, 941, 310, 300)
]

const SCOUT_F_REGIONS = [
	Rect2(64, 16, 212, 314),
	Rect2(388, 17, 201, 315),
	Rect2(690, 16, 215, 317),
	Rect2(1017, 16, 200, 316),
	Rect2(49, 344, 210, 296),
	Rect2(363, 344, 210, 296),
	Rect2(667, 352, 234, 288),
	Rect2(936, 351, 301, 288),
	Rect2(41, 657, 265, 269),
	Rect2(387, 666, 210, 259),
	Rect2(641, 674, 291, 251),
	Rect2(1016, 669, 221, 257),
	Rect2(45, 951, 226, 285),
	Rect2(312, 1076, 339, 155),
	Rect2(697, 933, 195, 303),
	Rect2(987, 944, 237, 285)
]

const CLERIC_M_REGIONS = [
	Rect2(94, 14, 201, 301),
	Rect2(410, 14, 201, 306),
	Rect2(720, 14, 201, 303),
	Rect2(1040, 14, 195, 306),
	Rect2(45, 325, 212, 304),
	Rect2(363, 326, 203, 302),
	Rect2(627, 320, 274, 306),
	Rect2(898, 338, 334, 289),
	Rect2(43, 645, 248, 286),
	Rect2(376, 642, 213, 291),
	Rect2(658, 641, 247, 290),
	Rect2(1004, 645, 218, 290),
	Rect2(33, 955, 247, 273),
	Rect2(330, 1057, 336, 165),
	Rect2(669, 939, 215, 299),
	Rect2(970, 948, 256, 287)
]
