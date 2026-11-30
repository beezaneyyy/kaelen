extends Control
## Menu principal: Novo jogo / Sair.

const BACKDROP := preload("res://scripts/ui/menu_backdrop.gd")


func _ready() -> void:
	UIStyle.full_rect(self)
	get_tree().paused = false
	var bg = BACKDROP.new()
	bg.mode = "city"
	add_child(bg)
	var v := VBoxContainer.new()
	UIStyle.full_rect(v)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 12)
	add_child(v)
	var logo := UIStyle.title("ASHES OF SCIENCE", 84, Color(1.0, 0.62, 0.25))
	v.add_child(logo)
	v.add_child(UIStyle.label("D A S   M I N A S   A   W E S T M I N S T E R", 20, Color(1.0, 0.85, 0.5)))
	var tw := create_tween().set_loops()
	tw.tween_property(logo, "modulate", Color(1.15, 1.05, 0.95), 1.6).set_trans(Tween.TRANS_SINE)
	tw.tween_property(logo, "modulate", Color(0.9, 0.85, 0.85), 1.6).set_trans(Tween.TRANS_SINE)
	var story := UIStyle.label(
		"Londres respira fumaça — e quem mora embaixo dela morre devagar.\n" +
		"Kaelen, ex-mineiro e caçador de ratos, é um dos poucos que aguentam o ar.\n" +
		"Com uma foice mecânica e um respirador de ferro, ele vai subir até Westminster\n" +
		"e arrancar a cura das mãos de quem lucra com a doença da sua irmã.", 18)
	story.add_theme_font_override("font", Art.italic_font())
	v.add_child(story)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 20)
	v.add_child(spacer)
	var play := UIStyle.button("Novo jogo")
	play.pressed.connect(func(): GameState.new_game())
	var quit := UIStyle.button("Sair")
	quit.pressed.connect(func(): get_tree().quit())
	for b in [play, quit]:
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(b)
	var controls := UIStyle.label("A/D ou setas: mover   ·   Espaço: pular   ·   J: atacar   ·   K: habilidade (↑+K / ↓+K)   ·   ESC: pausar", 14, Color(0.75, 0.7, 0.62))
	controls.position = Vector2(0, 680)
	controls.size = Vector2(1280, 24)
	add_child(controls)
	play.grab_focus()
	Sfx.play_music("ambient")
