extends Node

func _ready():
	var font = SystemFont.new()
	font.font_names = PackedStringArray(["Noto Sans SC", "Noto Sans CJK SC", "WenQuanYi Micro Hei", "Microsoft YaHei", "PingFang SC", "Hiragino Sans GB", "sans-serif"])
	font.antialiased = true
	font.hinting = TextServer.HINTING_NORMAL
	var theme = Theme.new()
	theme.default_font = font
	theme.default_font_size = 20
	get_tree().root.theme = theme
	print("[FontLoader] SystemFont applied")
