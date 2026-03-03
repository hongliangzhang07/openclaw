extends Node

var player: CharacterBody2D = null

var current_chapter: String = "prologue"
var visited_scenes: Array[String] = []
var inventory: Array[Dictionary] = []
var flags: Dictionary = {}

var aria_battery: int = 87
var aria_unlocked_skills: Array[String] = ["scan"]
var collected_fragments: int = 0

var trust_shenyue: int = 0
var trust_fangbo: int = 0
var know_kman_truth: bool = false

# Quest system
var current_quest: String = "talk_shenyue"
var quest_descriptions: Dictionary = {
	"talk_shenyue": "与外滩的记者沈月华交谈",
	"explore_ballroom": "前往百乐门舞厅调查失踪案",
	"solve_password": "破解外滩仓库的密码锁",
	"visit_institute": "前往远东物理研究所找方伯教授",
	"solve_artifact": "帮方伯鉴定真正的时间文物",
	"explore_lab": "进入地下秘密实验室",
	"solve_circuit": "修复实验室的电路系统",
	"find_alley": "前往法租界小巷寻找线索",
	"survive_chase": "躲避K先生手下的追击！",
	"confront_k": "与K先生对峙",
	"goto_wukang": "前往武康路，面对最终裂隙",
	"final_choice": "在时间裂隙前做出最终抉择",
}

# Combat stats
var player_hp: int = 100
var player_max_hp: int = 100

signal dialogue_started
signal dialogue_ended
signal choice_made(choice_index: int)
signal quest_updated(quest_id: String)
signal battery_changed(value: int)
signal puzzle_completed(puzzle_id: String)

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS

func save_game() -> Dictionary:
	return {
		"chapter": current_chapter,
		"inventory": inventory,
		"flags": flags,
		"aria_battery": aria_battery,
		"fragments": collected_fragments,
		"player_pos": player.save_position() if player else Vector2.ZERO,
		"current_scene": get_tree().current_scene.scene_file_path,
		"current_quest": current_quest,
	}

func load_game(data: Dictionary):
	current_chapter = data.get("chapter", "prologue")
	inventory = data.get("inventory", [])
	flags = data.get("flags", {})
	aria_battery = data.get("aria_battery", 87)
	collected_fragments = data.get("fragments", 0)
	current_quest = data.get("current_quest", "talk_shenyue")

func add_item(item: Dictionary):
	if not inventory.has(item):
		inventory.append(item)
		DialogueUI.show_notification("获得物品: " + item.get("name", "未知"))

func has_item(item_id: String) -> bool:
	for item in inventory:
		if item.get("id") == item_id:
			return true
	return false

func remove_item(item_id: String):
	for i in range(inventory.size() - 1, -1, -1):
		if inventory[i].get("id") == item_id:
			inventory.remove_at(i)
			return

func set_flag(flag: String, value = true):
	flags[flag] = value

func get_flag(flag: String, default = false):
	return flags.get(flag, default)

func drain_battery(amount: int) -> bool:
	if aria_battery >= amount:
		aria_battery -= amount
		battery_changed.emit(aria_battery)
		return true
	return false

func charge_battery(amount: int):
	aria_battery = min(100, aria_battery + amount)
	battery_changed.emit(aria_battery)
	DialogueUI.show_notification("ARIA 充电 +" + str(amount) + "% → " + str(aria_battery) + "%")

func advance_quest(quest_id: String):
	current_quest = quest_id
	quest_updated.emit(quest_id)
	var desc = quest_descriptions.get(quest_id, quest_id)
	DialogueUI.show_notification("任务更新: " + desc)

func get_quest_text() -> String:
	return quest_descriptions.get(current_quest, "探索上海")

func aria_scan() -> Dictionary:
	# Returns scan result based on current scene and position
	if aria_battery < 5:
		return {"success": false, "message": "电量不足，无法扫描"}
	drain_battery(5)
	var scene_path = get_tree().current_scene.scene_file_path
	# Check for hidden items in current scene
	if scene_path.contains("bund_street") and not get_flag("scanned_bund_note"):
		set_flag("scanned_bund_note", true)
		add_item({"id": "old_note", "name": "泛黄纸条", "desc": "上面写着：1935年的月亮特别圆"})
		return {"success": true, "message": "发现隐藏物品：泛黄纸条。上面写着一串数字暗示……"}
	if scene_path.contains("ballroom") and not get_flag("scanned_ballroom_ring"):
		set_flag("scanned_ballroom_ring", true)
		add_item({"id": "strange_ring", "name": "奇异戒指", "desc": "散发微弱蓝光的戒指"})
		return {"success": true, "message": "在舞池角落发现一枚散发蓝光的奇异戒指"}
	if scene_path.contains("alley") and not get_flag("scanned_alley_map"):
		set_flag("scanned_alley_map", true)
		add_item({"id": "secret_map", "name": "密道地图", "desc": "标注了法租界地下通道的地图"})
		return {"success": true, "message": "墙壁裂缝中发现一张密道地图"}
	if scene_path.contains("secret_lab") and not get_flag("scanned_lab_diary"):
		set_flag("scanned_lab_diary", true)
		add_item({"id": "tesla_diary", "name": "特斯拉日记", "desc": "记录了共振装置的秘密"})
		return {"success": true, "message": "在设备缝隙中发现特斯拉的实验日记残页"}
	if scene_path.contains("institute") and not get_flag("scanned_institute_photo"):
		set_flag("scanned_institute_photo", true)
		add_item({"id": "old_photo", "name": "旧照片", "desc": "方伯年轻时与一个神秘人的合影"})
		return {"success": true, "message": "书架后面发现一张旧照片，方伯身边站着一个……穿着很现代的人？"}
	return {"success": true, "message": "扫描完成，未发现异常"}
