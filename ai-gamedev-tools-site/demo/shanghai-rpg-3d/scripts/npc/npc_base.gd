extends StaticBody3D

@export var npc_name := "NPC"
@export var npc_type := "talk"  # "blacksmith", "potion", "dungeon"
@export var dialogue_lines := ["..."]

var dialogue_index := 0

func get_npc_name() -> String:
	return npc_name

func interact():
	match npc_type:
		"blacksmith":
			_open_shop("weapon")
		"potion":
			_open_shop("potion")
		"dungeon":
			_enter_dungeon()
		_:
			_show_dialogue()

func _show_dialogue():
	var hud = get_tree().get_first_node_in_group("hud")
	if hud and hud.has_method("show_dialogue"):
		hud.show_dialogue(npc_name, dialogue_lines)

func _open_shop(shop_type: String):
	var hud = get_tree().get_first_node_in_group("hud")
	if hud and hud.has_method("open_shop"):
		hud.open_shop(shop_type)

func _enter_dungeon():
	var hud = get_tree().get_first_node_in_group("hud")
	if hud and hud.has_method("show_dungeon_confirm"):
		hud.show_dungeon_confirm()
