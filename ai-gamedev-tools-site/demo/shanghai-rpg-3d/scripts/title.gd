extends Control

var class_selected := "sword"
var showing_class_select := false

@onready var main_menu = $MainMenu
@onready var class_panel = $ClassSelectPanel
@onready var name_input = $ClassSelectPanel/VBox/NameInput
@onready var class_desc = $ClassSelectPanel/VBox/ClassDesc
@onready var class_stats = $ClassSelectPanel/VBox/ClassStats
@onready var continue_btn = $MainMenu/VBox/ContinueBtn

func _ready():
	class_panel.visible = false
	main_menu.visible = true
	continue_btn.disabled = not SaveManager.has_save(0)
	_update_class_info()

func _on_start_btn_pressed():
	main_menu.visible = false
	class_panel.visible = true
	showing_class_select = true

func _on_continue_btn_pressed():
	if SaveManager.load_game(0):
		get_tree().change_scene_to_file("res://scenes/main_city.tscn")

func _on_quit_btn_pressed():
	get_tree().quit()

func _on_sword_btn_pressed():
	class_selected = "sword"
	_update_class_info()

func _on_mage_btn_pressed():
	class_selected = "mage"
	_update_class_info()

func _on_healer_btn_pressed():
	class_selected = "healer"
	_update_class_info()

func _on_tank_btn_pressed():
	class_selected = "tank"
	_update_class_info()

func _update_class_info():
	var data = GameData.CLASS_DATA[class_selected]
	class_desc.text = data["desc"]
	var s = data["base_stats"]
	class_stats.text = "气血:%d  灵力:%d  攻击:%d  防御:%d  速度:%d  暴击:%d%%  闪避:%d%%" % [s["hp"], s["mp"], s["atk"], s["def"], s["spd"], s["crit"], s["dodge"]]

func _on_confirm_btn_pressed():
	var pname = name_input.text.strip_edges()
	if pname == "":
		pname = "无名剑客"
	GameData.init_player(pname, class_selected)
	InventoryMgr.add_item("wood_sword")
	InventoryMgr.equip_item("wood_sword")
	InventoryMgr.add_item("cloth_armor")
	InventoryMgr.equip_item("cloth_armor")
	SaveManager.save_game(0)
	get_tree().change_scene_to_file("res://scenes/main_city.tscn")

func _on_back_btn_pressed():
	class_panel.visible = false
	main_menu.visible = true
	showing_class_select = false
