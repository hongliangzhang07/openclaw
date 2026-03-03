extends Node

# 物品数据库
var ITEM_DB := {
	# 消耗品
	"hp_potion_s": {"name": "小回气丹", "type": "consumable", "subtype": "hp", "value": 50, "price": 20, "desc": "恢复50气血"},
	"hp_potion_m": {"name": "中回气丹", "type": "consumable", "subtype": "hp", "value": 120, "price": 60, "desc": "恢复120气血"},
	"mp_potion_s": {"name": "小聚灵丹", "type": "consumable", "subtype": "mp", "value": 30, "price": 25, "desc": "恢复30灵力"},
	"mp_potion_m": {"name": "中聚灵丹", "type": "consumable", "subtype": "mp", "value": 80, "price": 70, "desc": "恢复80灵力"},
	# 武器
	"wood_sword": {"name": "木剑", "type": "equipment", "subtype": "weapon", "atk": 5, "price": 50, "quality": "white", "desc": "新手木剑，聊胜于无"},
	"iron_sword": {"name": "铁剑", "type": "equipment", "subtype": "weapon", "atk": 10, "price": 200, "quality": "green", "desc": "精铁打造，锋利耐用"},
	"spirit_sword": {"name": "灵纹剑", "type": "equipment", "subtype": "weapon", "atk": 18, "price": 600, "quality": "blue", "desc": "刻有灵纹，蕴含灵力"},
	# 防具
	"cloth_armor": {"name": "布衣", "type": "equipment", "subtype": "armor", "def": 3, "price": 40, "quality": "white", "desc": "普通布衣"},
	"iron_armor": {"name": "铁甲", "type": "equipment", "subtype": "armor", "def": 8, "price": 180, "quality": "green", "desc": "铁片缝制，防御尚可"},
	"spirit_robe": {"name": "灵纹袍", "type": "equipment", "subtype": "armor", "def": 15, "price": 550, "quality": "blue", "desc": "灵纹护体，刀枪不入"},
	# 材料
	"spirit_stone": {"name": "灵石", "type": "material", "price": 10, "desc": "修仙通用货币材料"},
}

# 品质颜色
var QUALITY_COLORS := {
	"white": Color(0.9, 0.9, 0.9),
	"green": Color(0.2, 0.9, 0.2),
	"blue": Color(0.3, 0.5, 1.0),
	"purple": Color(0.7, 0.3, 0.9),
	"orange": Color(1.0, 0.6, 0.1),
}

func add_item(item_id: String, count: int = 1):
	for entry in GameData.inventory:
		if entry["id"] == item_id:
			entry["count"] += count
			return
	GameData.inventory.append({"id": item_id, "count": count})

func remove_item(item_id: String, count: int = 1) -> bool:
	for i in range(GameData.inventory.size()):
		if GameData.inventory[i]["id"] == item_id:
			if GameData.inventory[i]["count"] >= count:
				GameData.inventory[i]["count"] -= count
				if GameData.inventory[i]["count"] <= 0:
					GameData.inventory.remove_at(i)
				return true
			return false
	return false

func has_item(item_id: String, count: int = 1) -> bool:
	for entry in GameData.inventory:
		if entry["id"] == item_id and entry["count"] >= count:
			return true
	return false

func get_item_count(item_id: String) -> int:
	for entry in GameData.inventory:
		if entry["id"] == item_id:
			return entry["count"]
	return 0

func equip_item(item_id: String) -> bool:
	var item = ITEM_DB.get(item_id, {})
	if item.get("type") != "equipment":
		return false
	var slot = item["subtype"]  # "weapon" or "armor"
	# Unequip current
	if GameData.equipped[slot] != "":
		add_item(GameData.equipped[slot])
	# Remove from inventory and equip
	if remove_item(item_id):
		GameData.equipped[slot] = item_id
		return true
	return false

func unequip_item(slot: String) -> bool:
	if GameData.equipped[slot] == "":
		return false
	add_item(GameData.equipped[slot])
	GameData.equipped[slot] = ""
	return true

func use_consumable(item_id: String) -> Dictionary:
	var item = ITEM_DB.get(item_id, {})
	if item.get("type") != "consumable":
		return {"success": false, "msg": "无法使用"}
	if not remove_item(item_id):
		return {"success": false, "msg": "物品不足"}
	var result := {"success": true, "msg": ""}
	match item["subtype"]:
		"hp":
			var heal = item["value"]
			GameData.player_current_hp = mini(GameData.player_current_hp + heal, GameData.player_max_hp)
			result["msg"] = "恢复 %d 气血" % heal
		"mp":
			var restore = item["value"]
			GameData.player_current_mp = mini(GameData.player_current_mp + restore, GameData.player_max_mp)
			result["msg"] = "恢复 %d 灵力" % restore
	return result
