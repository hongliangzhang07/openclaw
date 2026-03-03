extends Control

var current_floor := 1
var max_floors := 5
var current_wave := 1
var max_waves := 2
var waiting_for_battle := false

@onready var floor_label = $VBox/FloorLabel
@onready var info_label = $VBox/InfoLabel
@onready var fight_btn = $VBox/ActionPanel/FightBtn
@onready var continue_btn = $VBox/ActionPanel/ContinueBtn
@onready var retreat_btn = $VBox/ActionPanel/RetreatBtn
@onready var hp_label = $StatusBar/HPLabel
@onready var mp_label = $StatusBar/MPLabel

func _ready():
	# Check if returning from battle
	if BattleManager.battle_ended.is_connected(_on_battle_ended):
		BattleManager.battle_ended.disconnect(_on_battle_ended)
	# Restore dungeon state from a simple global
	if GameData.get_meta("dungeon_floor", 0) > 0:
		current_floor = GameData.get_meta("dungeon_floor", 1)
		current_wave = GameData.get_meta("dungeon_wave", 1)
		var battle_won = GameData.get_meta("dungeon_battle_won", false)
		GameData.set_meta("dungeon_floor", 0)
		if not battle_won:
			get_tree().change_scene_to_file("res://scenes/main_city.tscn")
			return
		_after_battle_won()
	else:
		current_floor = 1
		current_wave = 1
		_show_floor_intro()
	_update_display()
	_update_status()

func _process(_delta):
	_update_status()

func _update_status():
	if hp_label:
		hp_label.text = "气血: %d/%d" % [GameData.player_current_hp, GameData.player_max_hp]
	if mp_label:
		mp_label.text = "灵力: %d/%d" % [GameData.player_current_mp, GameData.player_max_mp]

func _update_display():
	floor_label.text = "通天塔 - 第 %d 层 / %d 层" % [current_floor, max_floors]

func _show_floor_intro():
	if current_floor == max_floors:
		info_label.text = "最顶层！塔灵·珠仙在此等候...\n准备好迎战Boss了吗？"
	else:
		info_label.text = "第 %d 层 - 第 %d 波怪物\n灵气浓郁，妖气弥漫..." % [current_floor, current_wave]
	fight_btn.visible = true
	continue_btn.visible = false
	retreat_btn.visible = true
	retreat_btn.text = "撤退"

func _generate_wave_enemies() -> Array:
	var enemies := []
	if current_floor == max_floors:
		enemies.append(BattleManager.generate_enemy("pearl_boss", 10))
	elif current_floor >= 3:
		var count = randi_range(1, 2)
		for i in range(count):
			if randf() < 0.4:
				enemies.append(BattleManager.generate_enemy("stone_golem"))
			else:
				enemies.append(BattleManager.generate_enemy("fox_spirit", randi_range(2, 3)))
	else:
		var count = randi_range(1, 3)
		for i in range(count):
			enemies.append(BattleManager.generate_enemy("fox_spirit"))
	return enemies

func _on_fight_btn_pressed():
	var enemies = _generate_wave_enemies()
	# Save dungeon state
	GameData.set_meta("dungeon_floor", current_floor)
	GameData.set_meta("dungeon_wave", current_wave)
	GameData.set_meta("dungeon_battle_won", false)
	# Setup battle
	BattleManager.return_scene = "res://scenes/dungeon_pearl.tscn"
	BattleManager.enemies = enemies
	BattleManager.in_battle = true
	BattleManager._build_turn_order()
	BattleManager.current_turn_index = 0
	BattleManager.battle_ended.connect(_on_battle_result, CONNECT_ONE_SHOT)
	get_tree().change_scene_to_file("res://scenes/battle.tscn")

func _on_battle_result(result: Dictionary):
	GameData.set_meta("dungeon_battle_won", result["victory"])

func _on_battle_ended(_result: Dictionary):
	pass

func _after_battle_won():
	if current_floor == max_floors:
		_show_dungeon_complete()
		return
	current_wave += 1
	if current_wave > max_waves:
		info_label.text = "第 %d 层清除完毕！\n继续前进还是撤退？" % current_floor
		fight_btn.visible = false
		continue_btn.visible = true
		retreat_btn.visible = true
	else:
		info_label.text = "第 %d 层 - 第 %d 波\n还有敌人！" % [current_floor, current_wave]
		fight_btn.visible = true
		continue_btn.visible = false

func _on_continue_btn_pressed():
	current_floor += 1
	current_wave = 1
	_update_display()
	_show_floor_intro()

func _on_retreat_btn_pressed():
	GameData.set_meta("dungeon_floor", 0)
	SaveManager.save_game(0)
	get_tree().change_scene_to_file("res://scenes/main_city.tscn")

func _show_dungeon_complete():
	info_label.text = "恭喜！通天塔通关！\n\n塔灵·珠仙已被击败！\n获得额外奖励：灵石 x10"
	InventoryMgr.add_item("spirit_stone", 10)
	GameData.add_exp(100)
	fight_btn.visible = false
	continue_btn.visible = false
	retreat_btn.visible = true
	retreat_btn.text = "返回仙城"
	SaveManager.save_game(0)
