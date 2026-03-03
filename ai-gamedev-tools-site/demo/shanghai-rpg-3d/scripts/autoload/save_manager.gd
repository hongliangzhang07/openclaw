extends Node

func save_game(slot: int = 0):
	var data := {
		"player_name": GameData.player_name,
		"player_class": GameData.player_class,
		"player_level": GameData.player_level,
		"player_exp": GameData.player_exp,
		"player_gold": GameData.player_gold,
		"player_stats": GameData.player_stats,
		"player_current_hp": GameData.player_current_hp,
		"player_current_mp": GameData.player_current_mp,
		"player_max_hp": GameData.player_max_hp,
		"player_max_mp": GameData.player_max_mp,
		"equipped": GameData.equipped,
		"inventory": GameData.inventory,
	}
	var json_str = JSON.stringify(data)
	var file = FileAccess.open("user://save_%d.json" % slot, FileAccess.WRITE)
	if file:
		file.store_string(json_str)
		file.close()
		return true
	return false

func load_game(slot: int = 0) -> bool:
	var path = "user://save_%d.json" % slot
	if not FileAccess.file_exists(path):
		return false
	var file = FileAccess.open(path, FileAccess.READ)
	if not file:
		return false
	var json_str = file.get_as_text()
	file.close()
	var json = JSON.new()
	var err = json.parse(json_str)
	if err != OK:
		return false
	var data = json.data
	if not data is Dictionary:
		return false
	GameData.player_name = data.get("player_name", "无名")
	GameData.player_class = data.get("player_class", "sword")
	GameData.player_level = data.get("player_level", 1)
	GameData.player_exp = data.get("player_exp", 0)
	GameData.player_gold = data.get("player_gold", 100)
	GameData.player_stats = data.get("player_stats", {})
	GameData.player_current_hp = data.get("player_current_hp", 100)
	GameData.player_current_mp = data.get("player_current_mp", 50)
	GameData.player_max_hp = data.get("player_max_hp", 100)
	GameData.player_max_mp = data.get("player_max_mp", 50)
	GameData.equipped = data.get("equipped", {"weapon": "", "armor": ""})
	GameData.inventory = data.get("inventory", [])
	return true

func has_save(slot: int = 0) -> bool:
	return FileAccess.file_exists("user://save_%d.json" % slot)

func delete_save(slot: int = 0):
	var path = "user://save_%d.json" % slot
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
