extends Control
## Menu de pausa (ESC).

var _resume: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	UIStyle.full_rect(self)
	visible = false
	var dim := UIStyle.full_rect(ColorRect.new())
	dim.color = Color(0, 0, 0, 0.65)
	add_child(dim)
	var v := VBoxContainer.new()
	UIStyle.full_rect(v)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 14)
	add_child(v)
	v.add_child(UIStyle.label("PAUSADO", 44, Palette.FLAME))
	v.add_child(UIStyle.label("A/D mover · Espaço pular · J atacar · K habilidade (↑ / ↓ + K)", 16))
	_resume = UIStyle.button("Continuar")
	_resume.pressed.connect(toggle)
	var menu := UIStyle.button("Menu principal")
	menu.pressed.connect(func(): GameState.go_to_menu())
	for b in [_resume, menu]:
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(b)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if get_tree().paused and not visible:
			return  # outra tela (vitoria / game over) esta pausando o jogo
		toggle()
		get_viewport().set_input_as_handled()


func toggle() -> void:
	if GameState.is_transitioning():
		return
	visible = not visible
	get_tree().paused = visible
	if visible:
		_resume.grab_focus()
