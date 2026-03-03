extends Node

# 职业数据
var CLASS_DATA := {
	"sword": {
		"name": "剑修",
		"desc": "以剑入道，物理输出，高暴击率。",
		"base_stats": {"hp": 120, "mp": 60, "atk": 18, "def": 10, "spd": 14, "crit": 15, "dodge": 5},
		"skills": [
			{"id": "normal_atk", "name": "普攻", "multiplier": 1.0, "mp_cost": 0, "target": "single", "desc": "普通攻击"},
			{"id": "wind_slash", "name": "破风斩", "multiplier": 1.5, "mp_cost": 10, "target": "single", "desc": "凝聚剑气斩出，单体高伤"},
			{"id": "sword_wave", "name": "剑气纵横", "multiplier": 1.2, "mp_cost": 20, "target": "all", "desc": "剑气四散，攻击全体敌人"},
			{"id": "iron_body", "name": "金刚护体", "multiplier": 0.0, "mp_cost": 15, "target": "self", "desc": "+50%防御持续3回合", "buff": {"stat": "def", "percent": 50, "turns": 3}}
		]
	},
	"mage": {
		"name": "法修",
		"desc": "以法术为主，群攻强力，灵力充沛。",
		"base_stats": {"hp": 90, "mp": 100, "atk": 20, "def": 7, "spd": 12, "crit": 10, "dodge": 5},
		"skills": []
	},
	"healer": {
		"name": "医修",
		"desc": "治疗辅助，续航能力极强。",
		"base_stats": {"hp": 100, "mp": 90, "atk": 10, "def": 9, "spd": 11, "crit": 5, "dodge": 8},
		"skills": []
	},
	"tank": {
		"name": "体修",
		"desc": "肉盾型，高血量高防御。",
		"base_stats": {"hp": 160, "mp": 40, "atk": 14, "def": 16, "spd": 8, "crit": 8, "dodge": 3},
		"skills": []
	}
}

# 境界系统
var REALM_DATA := {
	1: "练气", 2: "练气", 3: "练气", 4: "练气", 5: "练气",
	6: "练气", 7: "练气", 8: "练气", 9: "练气", 10: "练气",
	11: "筑基", 12: "筑基", 13: "筑基", 14: "筑基", 15: "筑基",
	16: "筑基", 17: "筑基", 18: "筑基", 19: "筑基", 20: "筑基",
	21: "金丹", 22: "金丹", 23: "金丹", 24: "金丹", 25: "金丹",
	26: "金丹", 27: "金丹", 28: "金丹", 29: "金丹", 30: "金丹",
}

# 经验表
var EXP_TABLE := {}

# 玩家数据
var player_name := "无名"
var player_class := "sword"
var player_level := 1
var player_exp := 0
var player_gold := 100
var player_stats := {"hp": 120, "mp": 60, "atk": 18, "def": 10, "spd": 14, "crit": 15, "dodge": 5}
var player_current_hp := 120
var player_current_mp := 60
var player_max_hp := 120
var player_max_mp := 60

# 装备
var equipped := {"weapon": "", "armor": ""}

# 背包
var inventory := []

# 战斗中的 buff
var buffs := []

func _ready():
	_build_exp_table()

func _build_exp_table():
	for i in range(1, 61):
		EXP_TABLE[i] = i * i * 20 + i * 30

func get_realm() -> String:
	if player_level <= 10:
		return "练气"
	elif player_level <= 20:
		return "筑基"
	elif player_level <= 30:
		return "金丹"
	elif player_level <= 40:
		return "元婴"
	else:
		return "化神"

func init_player(p_name: String, p_class: String):
	player_name = p_name
	player_class = p_class
	player_level = 1
	player_exp = 0
	player_gold = 100
	var base = CLASS_DATA[p_class]["base_stats"].duplicate()
	player_stats = base
	player_max_hp = base["hp"]
	player_max_mp = base["mp"]
	player_current_hp = player_max_hp
	player_current_mp = player_max_mp
	equipped = {"weapon": "", "armor": ""}
	inventory = [
		{"id": "hp_potion_s", "count": 5},
		{"id": "mp_potion_s", "count": 3}
	]
	buffs = []

func get_total_atk() -> int:
	var base = player_stats["atk"]
	var equip_bonus = 0
	if equipped["weapon"] != "":
		var item = InventoryMgr.ITEM_DB.get(equipped["weapon"], {})
		equip_bonus += item.get("atk", 0)
	return base + equip_bonus

func get_total_def() -> int:
	var base = player_stats["def"]
	var equip_bonus = 0
	if equipped["armor"] != "":
		var item = InventoryMgr.ITEM_DB.get(equipped["armor"], {})
		equip_bonus += item.get("def", 0)
	# buff
	for b in buffs:
		if b["stat"] == "def":
			equip_bonus += int(base * b["percent"] / 100.0)
	return base + equip_bonus

func add_exp(amount: int):
	player_exp += amount
	while player_level < 60 and player_exp >= EXP_TABLE.get(player_level, 99999):
		player_exp -= EXP_TABLE[player_level]
		player_level += 1
		_level_up()

func _level_up():
	player_stats["hp"] += 10
	player_stats["mp"] += 5
	player_stats["atk"] += 2
	player_stats["def"] += 1
	player_stats["spd"] += 1
	player_max_hp = player_stats["hp"]
	player_max_mp = player_stats["mp"]
	player_current_hp = player_max_hp
	player_current_mp = player_max_mp

func heal_full():
	player_current_hp = player_max_hp
	player_current_mp = player_max_mp

func get_skills() -> Array:
	return CLASS_DATA[player_class]["skills"]

func tick_buffs():
	var new_buffs := []
	for b in buffs:
		b["turns"] -= 1
		if b["turns"] > 0:
			new_buffs.append(b)
	buffs = new_buffs

func add_buff(buff_data: Dictionary):
	buffs.append(buff_data.duplicate())
