extends Control
## Tela de Game Over.

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	UIStyle.full_rect(self)
	get_tree().paused = true
	var dim := UIStyle.full_rect(ColorRect.new())
	dim.color = Color(0.12, 0.02, 0.0, 0.8)
	add_child(dim)
	var v := VBoxContainer.new()
	UIStyle.full_rect(v)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 16)
	add_child(v)
	v.add_child(UIStyle.title("A FUMAÇA VENCEU", 64, Color(1.0, 0.3, 0.2)))
	var flav := UIStyle.label(["Os pulmões de ferro falharam. Mas sua irmã ainda respira — levante-se.", "Londres engole mais um. Não hoje. Não você.", "O carvão cobra caro. Pague e volte."][GameState.deaths % 3], 20)
	flav.add_theme_font_override("font", Art.italic_font())
	v.add_child(flav)
	v.add_child(UIStyle.label("Quedas até aqui: %d" % GameState.deaths, 16, Color(0.75, 0.68, 0.6)))
	var retry := UIStyle.button("Levantar-se")
	retry.pressed.connect(func(): GameState.retry())
	var menu := UIStyle.button("Menu principal")
	menu.pressed.connect(func(): GameState.go_to_menu())
	for b in [retry, menu]:
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(b)
	retry.grab_focus()
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.5)
