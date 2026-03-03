extends Node3D

enum BattleState { PLAYER_TURN, ENEMY_TURN, ANIMATING, VICTORY, DEFEAT }

var state := BattleState.ANIMATING
var selected_skill := {}
var selected_target := 0
var enemy_nodes := []
var player_node: Node3D
var damage_label_scene: PackedScene

@onready var action_menu = $BattleUI/ActionMenu
@onready var skill_menu = $BattleUI/SkillMenu
@onready var item_menu = $BattleUI/ItemMenu
@onready var target_menu = $BattleUI/TargetMenu
@onready var info_label = $BattleUI/InfoLabel
@onready var turn_bar = $BattleUI/TurnBar
@onready var player_hp_bar = $BattleUI/PlayerStatus/HPBar
@onready var player_mp_bar = $BattleUI/PlayerStatus/MPBar
@onready var player_name_label = $BattleUI/PlayerStatus/NameLabel
@onready var result_panel = $BattleUI/ResultPanel
@onready var result_label = $BattleUI/ResultPanel/VBox/ResultText
@onready var enemy_container = $EnemyPositions

func _ready():
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_setup_enemies()
	_setup_player()
	_hide_all_menus()
	result_panel.visible = false
	BattleManager._build_turn_order()
	BattleManager.current_turn_index = 0
	_next_turn()

func _setup_player():
	player_node = $PlayerPosition/PlayerModel
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(0.3, 0.6, 1.0)
	mat.emission_enabled = true
	mat.emission = Color(0.2, 0.4, 0.8)
	mat.emission_energy_multiplier = 0.5
	var mesh_inst = player_node.get_child(0) if player_node.get_child_count() > 0 else null
	if mesh_inst and mesh_inst is MeshInstance3D:
		mesh_inst.material_override = mat

func _setup_enemies():
	var positions = [Vector3(-3, 0, -5), Vector3(0, 0, -6), Vector3(3, 0, -5)]
	for i in range(BattleManager.enemies.size()):
		var enemy = BattleManager.enemies[i]
		var node = Node3D.new()
		node.position = positions[i % 3]
		var mesh_inst = MeshInstance3D.new()
		var mat = StandardMaterial3D.new()
		mat.albedo_color = enemy["color"]
		mat.emission_enabled = true
		mat.emission = enemy["color"] * 0.5
		mat.emission_energy_multiplier = 0.5
		match enemy["shape"]:
			"sphere":
				var m = SphereMesh.new()
				m.radius = 0.6
				m.height = 1.2
				mesh_inst.mesh = m
				mesh_inst.position.y = 0.6
			"box":
				var m = BoxMesh.new()
				m.size = Vector3(1.0, 1.2, 1.0)
				mesh_inst.mesh = m
				mesh_inst.position.y = 0.6
			"boss_sphere":
				var m = SphereMesh.new()
				m.radius = 1.2
				m.height = 2.4
				mesh_inst.mesh = m
				mesh_inst.position.y = 1.2
		mesh_inst.material_override = mat
		node.add_child(mesh_inst)
		# HP bar label
		var lbl = Label3D.new()
		lbl.text = "%s Lv.%d\nHP: %d/%d" % [enemy["name"], enemy["level"], enemy["current_hp"], enemy["max_hp"]]
		lbl.font_size = 16
		lbl.outline_size = 3
		lbl.position = Vector3(0, 2.2, 0)
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.name = "HPLabel"
		node.add_child(lbl)
		enemy_container.add_child(node)
		enemy_nodes.append(node)

func _hide_all_menus():
	action_menu.visible = false
	skill_menu.visible = false
	item_menu.visible = false
	target_menu.visible = false

func _next_turn():
	if BattleManager.all_enemies_dead():
		_on_victory()
		return
	if BattleManager.player_dead():
		_on_defeat()
		return
	var turn = BattleManager.get_current_turn()
	if turn.is_empty():
		_on_victory()
		return
	_update_turn_bar()
	_update_status()
	_update_enemy_labels()
	if turn["is_player"]:
		state = BattleState.PLAYER_TURN
		info_label.text = "你的回合 - 选择行动"
		_show_action_menu()
	else:
		state = BattleState.ENEMY_TURN
		info_label.text = "%s 的回合" % turn["name"]
		_hide_all_menus()
		await get_tree().create_timer(0.8).timeout
		_enemy_act(turn["index"])

func _show_action_menu():
	_hide_all_menus()
	action_menu.visible = true

func _update_status():
	player_name_label.text = "%s Lv.%d" % [GameData.player_name, GameData.player_level]
	player_hp_bar.value = float(GameData.player_current_hp) / float(GameData.player_max_hp) * 100.0
	player_mp_bar.value = float(GameData.player_current_mp) / float(GameData.player_max_mp) * 100.0

func _update_turn_bar():
	var text = "行动顺序: "
	for i in range(BattleManager.turn_order.size()):
		var t = BattleManager.turn_order[i]
		if i == BattleManager.current_turn_index % BattleManager.turn_order.size():
			text += "【%s】 " % t["name"]
		else:
			text += "%s " % t["name"]
	turn_bar.text = text

func _update_enemy_labels():
	for i in range(BattleManager.enemies.size()):
		var enemy = BattleManager.enemies[i]
		if i < enemy_nodes.size():
			var lbl = enemy_nodes[i].get_node_or_null("HPLabel")
			if lbl:
				if enemy["current_hp"] <= 0:
					enemy_nodes[i].visible = false
				else:
					var enrage_text = " [狂暴]" if enemy.get("enraged", false) else ""
					lbl.text = "%s Lv.%d%s\nHP: %d/%d" % [enemy["name"], enemy["level"], enrage_text, enemy["current_hp"], enemy["max_hp"]]

# === Player Actions ===
func _on_attack_btn_pressed():
	selected_skill = GameData.get_skills()[0]  # normal attack
	_show_target_select()

func _on_skill_btn_pressed():
	_hide_all_menus()
	skill_menu.visible = true
	var skill_list = $BattleUI/SkillMenu/VBox/SkillList
	skill_list.clear()
	var skills = GameData.get_skills()
	for i in range(1, skills.size()):  # skip normal attack
		var s = skills[i]
		skill_list.add_item("%s (灵力:%d) - %s" % [s["name"], s["mp_cost"], s["desc"]])
		skill_list.set_item_metadata(skill_list.item_count - 1, i)

func _on_skill_confirm_pressed():
	var skill_list = $BattleUI/SkillMenu/VBox/SkillList
	var sel = skill_list.get_selected_items()
	if sel.is_empty():
		return
	var idx = skill_list.get_item_metadata(sel[0])
	selected_skill = GameData.get_skills()[idx]
	if GameData.player_current_mp < selected_skill["mp_cost"]:
		info_label.text = "灵力不足！"
		return
	if selected_skill["target"] == "self":
		_execute_self_skill()
	elif selected_skill["target"] == "all":
		_execute_aoe_skill()
	else:
		_show_target_select()

func _on_skill_back_pressed():
	_show_action_menu()

func _on_item_btn_pressed():
	_hide_all_menus()
	item_menu.visible = true
	var item_list = $BattleUI/ItemMenu/VBox/ItemList
	item_list.clear()
	for entry in GameData.inventory:
		var item = InventoryMgr.ITEM_DB.get(entry["id"], {})
		if item.get("type") == "consumable":
			item_list.add_item("%s x%d" % [item["name"], entry["count"]])
			item_list.set_item_metadata(item_list.item_count - 1, entry["id"])

func _on_item_use_pressed():
	var item_list = $BattleUI/ItemMenu/VBox/ItemList
	var sel = item_list.get_selected_items()
	if sel.is_empty():
		return
	var item_id = item_list.get_item_metadata(sel[0])
	var result = InventoryMgr.use_consumable(item_id)
	if result["success"]:
		info_label.text = result["msg"]
		_spawn_damage_number(player_node.global_position + Vector3(0, 2, 0), result["msg"], Color(0.2, 1, 0.3))
		await get_tree().create_timer(0.6).timeout
		_end_player_turn()
	else:
		info_label.text = result["msg"]

func _on_item_back_pressed():
	_show_action_menu()

func _on_defend_btn_pressed():
	GameData.add_buff({"stat": "def", "percent": 30, "turns": 1})
	info_label.text = "防御姿态！防御+30%"
	_spawn_damage_number(player_node.global_position + Vector3(0, 2, 0), "防御!", Color(0.5, 0.7, 1))
	await get_tree().create_timer(0.6).timeout
	_end_player_turn()

func _show_target_select():
	_hide_all_menus()
	target_menu.visible = true
	var tlist = $BattleUI/TargetMenu/VBox/TargetList
	tlist.clear()
	for i in range(BattleManager.enemies.size()):
		var e = BattleManager.enemies[i]
		if e["current_hp"] > 0:
			tlist.add_item("%s (HP:%d/%d)" % [e["name"], e["current_hp"], e["max_hp"]])
			tlist.set_item_metadata(tlist.item_count - 1, i)

func _on_target_confirm_pressed():
	var tlist = $BattleUI/TargetMenu/VBox/TargetList
	var sel = tlist.get_selected_items()
	if sel.is_empty():
		return
	selected_target = tlist.get_item_metadata(sel[0])
	_execute_attack()

func _on_target_back_pressed():
	_show_action_menu()

func _execute_attack():
	state = BattleState.ANIMATING
	_hide_all_menus()
	GameData.player_current_mp -= selected_skill["mp_cost"]
	var atk = GameData.get_total_atk()
	var enemy = BattleManager.enemies[selected_target]
	var result = BattleManager.calculate_damage(atk, selected_skill["multiplier"], enemy["def"])
	# Attack animation - move forward
	var orig_pos = player_node.global_position
	var tween = create_tween()
	var target_pos = enemy_nodes[selected_target].global_position + Vector3(0, 0, 1.5)
	tween.tween_property(player_node.get_parent(), "global_position", target_pos, 0.2)
	tween.tween_callback(func():
		enemy["current_hp"] -= result["damage"]
		enemy["current_hp"] = maxi(enemy["current_hp"], 0)
		BattleManager.check_boss_enrage(enemy)
		var color = Color(1, 1, 0) if result["is_crit"] else Color(1, 0.2, 0.2)
		var text = str(result["damage"])
		if result["is_crit"]:
			text = "暴击! " + text
		_spawn_damage_number(enemy_nodes[selected_target].global_position + Vector3(0, 2, 0), text, color)
		info_label.text = "%s 对 %s 造成 %d 伤害%s" % [selected_skill["name"], enemy["name"], result["damage"], " (暴击!)" if result["is_crit"] else ""]
	)
	tween.tween_interval(0.3)
	tween.tween_property(player_node.get_parent(), "global_position", orig_pos, 0.2)
	tween.tween_callback(_end_player_turn)

func _execute_self_skill():
	state = BattleState.ANIMATING
	_hide_all_menus()
	GameData.player_current_mp -= selected_skill["mp_cost"]
	if selected_skill.has("buff"):
		GameData.add_buff(selected_skill["buff"].duplicate())
	info_label.text = "%s! %s" % [selected_skill["name"], selected_skill["desc"]]
	_spawn_damage_number(player_node.global_position + Vector3(0, 2, 0), selected_skill["name"], Color(0.5, 0.8, 1))
	await get_tree().create_timer(0.8).timeout
	_end_player_turn()

func _execute_aoe_skill():
	state = BattleState.ANIMATING
	_hide_all_menus()
	GameData.player_current_mp -= selected_skill["mp_cost"]
	var atk = GameData.get_total_atk()
	var total_dmg := 0
	for i in range(BattleManager.enemies.size()):
		var enemy = BattleManager.enemies[i]
		if enemy["current_hp"] <= 0:
			continue
		var result = BattleManager.calculate_damage(atk, selected_skill["multiplier"], enemy["def"])
		enemy["current_hp"] -= result["damage"]
		enemy["current_hp"] = maxi(enemy["current_hp"], 0)
		BattleManager.check_boss_enrage(enemy)
		total_dmg += result["damage"]
		var color = Color(1, 1, 0) if result["is_crit"] else Color(1, 0.2, 0.2)
		_spawn_damage_number(enemy_nodes[i].global_position + Vector3(0, 2, 0), str(result["damage"]), color)
	info_label.text = "%s! 全体攻击，共造成 %d 伤害" % [selected_skill["name"], total_dmg]
	await get_tree().create_timer(0.8).timeout
	_end_player_turn()

func _end_player_turn():
	GameData.tick_buffs()
	BattleManager.advance_turn()
	_next_turn()

# === Enemy Actions ===
func _enemy_act(enemy_index: int):
	var enemy = BattleManager.enemies[enemy_index]
	if enemy["current_hp"] <= 0:
		BattleManager.advance_turn()
		_next_turn()
		return
	state = BattleState.ANIMATING
	var def = GameData.get_total_def()
	var result = BattleManager.calculate_enemy_damage(enemy, def)
	# Enemy attack animation
	var enode = enemy_nodes[enemy_index]
	var orig_pos = enode.position
	var tween = create_tween()
	tween.tween_property(enode, "position", orig_pos + Vector3(0, 0, 2), 0.2)
	tween.tween_callback(func():
		GameData.player_current_hp -= result["damage"]
		GameData.player_current_hp = maxi(GameData.player_current_hp, 0)
		var color = Color(1, 1, 0) if result["is_crit"] else Color(1, 0.3, 0.3)
		var text = str(result["damage"])
		if result["is_crit"]:
			text = "暴击! " + text
		_spawn_damage_number(player_node.global_position + Vector3(0, 2, 0), text, color)
		info_label.text = "%s 对你造成 %d 伤害%s" % [enemy["name"], result["damage"], " (暴击!)" if result["is_crit"] else ""]
	)
	tween.tween_interval(0.3)
	tween.tween_property(enode, "position", orig_pos, 0.2)
	tween.tween_callback(func():
		BattleManager.advance_turn()
		_next_turn()
	)

func _spawn_damage_number(pos: Vector3, text: String, color: Color):
	var lbl = Label3D.new()
	lbl.text = text
	lbl.font_size = 28
	lbl.outline_size = 5
	lbl.modulate = color
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.position = pos
	add_child(lbl)
	var tween = create_tween()
	tween.tween_property(lbl, "position", pos + Vector3(randf_range(-0.5, 0.5), 1.5, 0), 0.8)
	tween.parallel().tween_property(lbl, "modulate:a", 0.0, 0.8)
	tween.tween_callback(lbl.queue_free)

# === Victory / Defeat ===
func _on_victory():
	state = BattleState.VICTORY
	_hide_all_menus()
	var rewards = BattleManager.get_battle_rewards()
	BattleManager.end_battle(true)
	var text = "战斗胜利！\n"
	text += "获得经验: %d\n" % rewards["exp"]
	text += "获得灵石: %d\n" % rewards["gold"]
	if rewards["drops"].size() > 0:
		text += "掉落: "
		for d in rewards["drops"]:
			var item = InventoryMgr.ITEM_DB.get(d, {})
			text += item.get("name", d) + " "
	result_label.text = text
	result_panel.visible = true

func _on_defeat():
	state = BattleState.DEFEAT
	_hide_all_menus()
	BattleManager.end_battle(false)
	result_label.text = "战斗失败...\n你被送回了仙城。\n扣除少量灵石。"
	result_panel.visible = true

func _on_result_ok_pressed():
	get_tree().change_scene_to_file(BattleManager.return_scene)
