extends Node

signal battle_started
signal battle_ended(result)
signal turn_changed(unit_name)

# 怪物数据库
var ENEMY_DB := {
	"fox_spirit": {
		"name": "灵狐妖", "min_lv": 1, "max_lv": 3,
		"base_hp": 50, "hp_per_lv": 10,
		"base_atk": 8, "atk_per_lv": 2,
		"base_def": 3, "def_per_lv": 1,
		"base_spd": 10, "spd_per_lv": 1,
		"exp": 15, "gold": 10,
		"shape": "sphere", "color": Color(1.0, 0.5, 0.2),
		"drops": [{"id": "hp_potion_s", "chance": 0.3}, {"id": "spirit_stone", "chance": 0.2}]
	},
	"stone_golem": {
		"name": "石魔偶", "min_lv": 3, "max_lv": 5,
		"base_hp": 100, "hp_per_lv": 15,
		"base_atk": 10, "atk_per_lv": 2,
		"base_def": 8, "def_per_lv": 2,
		"base_spd": 6, "spd_per_lv": 1,
		"exp": 30, "gold": 20,
		"shape": "box", "color": Color(0.5, 0.5, 0.5),
		"drops": [{"id": "iron_sword", "chance": 0.05}, {"id": "spirit_stone", "chance": 0.4}, {"id": "mp_potion_s", "chance": 0.2}]
	},
	"pearl_boss": {
		"name": "塔灵·珠仙", "min_lv": 10, "max_lv": 10,
		"base_hp": 500, "hp_per_lv": 0,
		"base_atk": 25, "atk_per_lv": 0,
		"base_def": 15, "def_per_lv": 0,
		"base_spd": 12, "spd_per_lv": 0,
		"exp": 200, "gold": 150,
		"shape": "boss_sphere", "color": Color(0.9, 0.2, 0.8),
		"is_boss": true, "enrage_threshold": 0.5,
		"drops": [{"id": "spirit_sword", "chance": 0.15}, {"id": "spirit_robe", "chance": 0.1}, {"id": "spirit_stone", "chance": 1.0}]
	}
}

# 战斗状态
var in_battle := false
var enemies := []  # Array of enemy dicts
var turn_order := []  # Array of {name, spd, is_player, index}
var current_turn_index := 0
var return_scene := "res://scenes/main_city.tscn"

func generate_enemy(enemy_id: String, level: int = -1) -> Dictionary:
	var template = ENEMY_DB[enemy_id]
	var lv = level
	if lv < 0:
		lv = randi_range(template["min_lv"], template["max_lv"])
	var enemy := {
		"id": enemy_id,
		"name": template["name"],
		"level": lv,
		"max_hp": template["base_hp"] + template["hp_per_lv"] * lv,
		"current_hp": 0,
		"atk": template["base_atk"] + template["atk_per_lv"] * lv,
		"def": template["base_def"] + template["def_per_lv"] * lv,
		"spd": template["base_spd"] + template["spd_per_lv"] * lv,
		"shape": template["shape"],
		"color": template["color"],
		"exp": template["exp"],
		"gold": template["gold"],
		"drops": template["drops"],
		"is_boss": template.get("is_boss", false),
		"enrage_threshold": template.get("enrage_threshold", 0.0),
		"enraged": false,
		"buffs": []
	}
	enemy["current_hp"] = enemy["max_hp"]
	return enemy

func start_battle(enemy_list: Array, ret_scene: String = ""):
	if ret_scene != "":
		return_scene = ret_scene
	enemies = enemy_list
	in_battle = true
	_build_turn_order()
	current_turn_index = 0
	battle_started.emit()
	get_tree().change_scene_to_file("res://scenes/battle.tscn")

func _build_turn_order():
	turn_order.clear()
	turn_order.append({"name": GameData.player_name, "spd": GameData.player_stats["spd"], "is_player": true, "index": 0})
	for i in range(enemies.size()):
		turn_order.append({"name": enemies[i]["name"], "spd": enemies[i]["spd"], "is_player": false, "index": i})
	turn_order.sort_custom(func(a, b): return a["spd"] > b["spd"])

func get_current_turn() -> Dictionary:
	if turn_order.is_empty():
		return {}
	return turn_order[current_turn_index % turn_order.size()]

func advance_turn():
	current_turn_index += 1
	# Remove dead enemies from turn order
	turn_order = turn_order.filter(func(t):
		if t["is_player"]:
			return true
		return enemies[t["index"]]["current_hp"] > 0
	)
	if turn_order.is_empty():
		return
	current_turn_index = current_turn_index % turn_order.size()

func calculate_damage(atk: int, multiplier: float, target_def: int) -> Dictionary:
	var base_dmg = atk * multiplier - target_def * 0.5
	base_dmg = maxf(base_dmg, 1.0)
	var variance = randf_range(0.9, 1.1)
	var dmg = int(base_dmg * variance)
	var is_crit = randf() * 100.0 < GameData.player_stats.get("crit", 10)
	if is_crit:
		dmg = int(dmg * 1.5)
	return {"damage": maxi(dmg, 1), "is_crit": is_crit}

func calculate_enemy_damage(enemy: Dictionary, target_def: int) -> Dictionary:
	var base_dmg = enemy["atk"] * 1.0 - target_def * 0.5
	base_dmg = maxf(base_dmg, 1.0)
	var variance = randf_range(0.9, 1.1)
	var dmg = int(base_dmg * variance)
	var is_crit = randf() < 0.05
	if is_crit:
		dmg = int(dmg * 1.5)
	return {"damage": maxi(dmg, 1), "is_crit": is_crit}

func check_boss_enrage(enemy: Dictionary):
	if enemy["is_boss"] and not enemy["enraged"]:
		var ratio = float(enemy["current_hp"]) / float(enemy["max_hp"])
		if ratio <= enemy["enrage_threshold"]:
			enemy["enraged"] = true
			enemy["atk"] = int(enemy["atk"] * 1.5)

func get_battle_rewards() -> Dictionary:
	var total_exp := 0
	var total_gold := 0
	var drops := []
	for e in enemies:
		total_exp += e["exp"]
		total_gold += e["gold"]
		for drop in e["drops"]:
			if randf() <= drop["chance"]:
				drops.append(drop["id"])
	return {"exp": total_exp, "gold": total_gold, "drops": drops}

func end_battle(victory: bool):
	in_battle = false
	if victory:
		var rewards = get_battle_rewards()
		GameData.add_exp(rewards["exp"])
		GameData.player_gold += rewards["gold"]
		for item_id in rewards["drops"]:
			InventoryMgr.add_item(item_id)
		battle_ended.emit({"victory": true, "rewards": rewards})
	else:
		GameData.player_gold = maxi(GameData.player_gold - 20, 0)
		GameData.heal_full()
		battle_ended.emit({"victory": false, "rewards": {}})

func all_enemies_dead() -> bool:
	for e in enemies:
		if e["current_hp"] > 0:
			return false
	return true

func player_dead() -> bool:
	return GameData.player_current_hp <= 0
