extends CanvasLayer

@onready var char_info = $TopLeft/CharInfo
@onready var hp_bar = $TopLeft/HPBar
@onready var mp_bar = $TopLeft/MPBar
@onready var gold_label = $TopLeft/GoldLabel
@onready var minimap = $TopRight/Minimap
@onready var quickbar = $Bottom/QuickBar
@onready var dialogue_panel = $DialoguePanel
@onready var dialogue_name_label = $DialoguePanel/VBox/NameLabel
@onready var dialogue_text_label = $DialoguePanel/VBox/TextLabel
@onready var shop_panel = $ShopPanel
@onready var inventory_panel = $InventoryPanel
@onready var character_panel = $CharacterPanel
@onready var dungeon_confirm = $DungeonConfirm

var dialogue_lines := []
var dialogue_index := 0
var current_shop_type := ""

func _ready():
	add_to_group("hud")
	dialogue_panel.visible = false
	shop_panel.visible = false
	inventory_panel.visible = false
	character_panel.visible = false
	dungeon_confirm.visible = false

func _process(_delta):
	_update_hud()
	if Input.is_action_just_pressed("open_inventory"):
		inventory_panel.visible = not inventory_panel.visible
		if inventory_panel.visible:
			_refresh_inventory()
		character_panel.visible = false
	if Input.is_action_just_pressed("open_character"):
		character_panel.visible = not character_panel.visible
		if character_panel.visible:
			_refresh_character()
		inventory_panel.visible = false

func _update_hud():
	var realm = GameData.get_realm()
	char_info.text = "%s  Lv.%d  [%s]" % [GameData.player_name, GameData.player_level, realm]
	hp_bar.value = float(GameData.player_current_hp) / float(GameData.player_max_hp) * 100.0
	mp_bar.value = float(GameData.player_current_mp) / float(GameData.player_max_mp) * 100.0
	gold_label.text = "灵石: %d" % GameData.player_gold

# === Dialogue ===
func show_dialogue(speaker: String, lines: Array):
	dialogue_lines = lines
	dialogue_index = 0
	dialogue_panel.visible = true
	dialogue_name_label.text = speaker
	dialogue_text_label.text = lines[0]
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _on_dialogue_next_pressed():
	dialogue_index += 1
	if dialogue_index >= dialogue_lines.size():
		dialogue_panel.visible = false
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	else:
		dialogue_text_label.text = dialogue_lines[dialogue_index]

# === Shop ===
func open_shop(shop_type: String):
	current_shop_type = shop_type
	shop_panel.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_refresh_shop()

func _refresh_shop():
	var item_list = $ShopPanel/VBox/ItemList
	item_list.clear()
	var items_to_show := []
	if current_shop_type == "weapon":
		items_to_show = ["wood_sword", "iron_sword", "spirit_sword", "cloth_armor", "iron_armor", "spirit_robe"]
	else:
		items_to_show = ["hp_potion_s", "hp_potion_m", "mp_potion_s", "mp_potion_m"]
	for item_id in items_to_show:
		var item = InventoryMgr.ITEM_DB.get(item_id, {})
		var text = "%s - %d灵石" % [item.get("name", "?"), item.get("price", 0)]
		item_list.add_item(text)
		item_list.set_item_metadata(item_list.item_count - 1, item_id)

func _on_shop_buy_pressed():
	var item_list = $ShopPanel/VBox/ItemList
	var selected = item_list.get_selected_items()
	if selected.is_empty():
		return
	var item_id = item_list.get_item_metadata(selected[0])
	var item = InventoryMgr.ITEM_DB.get(item_id, {})
	var price = item.get("price", 0)
	if GameData.player_gold >= price:
		GameData.player_gold -= price
		InventoryMgr.add_item(item_id)

func _on_shop_close_pressed():
	shop_panel.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

# === Inventory ===
func _refresh_inventory():
	var item_list = $InventoryPanel/VBox/ItemList
	item_list.clear()
	for entry in GameData.inventory:
		var item = InventoryMgr.ITEM_DB.get(entry["id"], {})
		var text = "%s x%d" % [item.get("name", "?"), entry["count"]]
		item_list.add_item(text)
		item_list.set_item_metadata(item_list.item_count - 1, entry["id"])

func _on_inv_use_pressed():
	var item_list = $InventoryPanel/VBox/ItemList
	var selected = item_list.get_selected_items()
	if selected.is_empty():
		return
	var item_id = item_list.get_item_metadata(selected[0])
	var item = InventoryMgr.ITEM_DB.get(item_id, {})
	if item.get("type") == "consumable":
		InventoryMgr.use_consumable(item_id)
	elif item.get("type") == "equipment":
		InventoryMgr.equip_item(item_id)
	_refresh_inventory()

func _on_inv_close_pressed():
	inventory_panel.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

# === Character Panel ===
func _refresh_character():
	var info = $CharacterPanel/VBox/Info
	var class_name_str = GameData.CLASS_DATA[GameData.player_class]["name"]
	var realm = GameData.get_realm()
	var atk = GameData.get_total_atk()
	var def = GameData.get_total_def()
	var weapon_name = "无"
	var armor_name = "无"
	if GameData.equipped["weapon"] != "":
		weapon_name = InventoryMgr.ITEM_DB.get(GameData.equipped["weapon"], {}).get("name", "?")
	if GameData.equipped["armor"] != "":
		armor_name = InventoryMgr.ITEM_DB.get(GameData.equipped["armor"], {}).get("name", "?")
	var exp_need = GameData.EXP_TABLE.get(GameData.player_level, 999)
	info.text = "%s [%s] Lv.%d\n境界: %s\n经验: %d/%d\n气血: %d/%d\n灵力: %d/%d\n攻击: %d  防御: %d\n速度: %d  暴击: %d%%\n武器: %s\n防具: %s\n灵石: %d" % [
		GameData.player_name, class_name_str, GameData.player_level, realm,
		GameData.player_exp, exp_need,
		GameData.player_current_hp, GameData.player_max_hp,
		GameData.player_current_mp, GameData.player_max_mp,
		atk, def,
		GameData.player_stats["spd"], GameData.player_stats["crit"],
		weapon_name, armor_name, GameData.player_gold
	]

func _on_char_close_pressed():
	character_panel.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

# === Dungeon ===
func show_dungeon_confirm():
	dungeon_confirm.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _on_dungeon_enter_pressed():
	dungeon_confirm.visible = false
	get_tree().change_scene_to_file("res://scenes/dungeon_pearl.tscn")

func _on_dungeon_cancel_pressed():
	dungeon_confirm.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
