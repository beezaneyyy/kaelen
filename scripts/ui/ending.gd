extends Control
## Tela final: mostra o final escolhido (O Amor ou O Sacrificio) e estatisticas.

const BACKDROP := preload("res://scripts/ui/menu_backdrop.gd")

const ENDINGS := {
	"love": {
		"title": "FINAL 1 — O AMOR",
		"text": "Kaelen salva a irmã. Os dois conseguem escapar de Londres,\nmas a população continua condenada à contaminação.\nA revolução nunca acontece.",
	},
	"sacrifice": {
		"title": "FINAL 2 — O SACRIFÍCIO",
		"text": "Kaelen utiliza a cura para salvar a população. Sua irmã morre,\nmas milhares de pessoas finalmente têm uma chance\nde viver sem a doença.",
	},
}


func _ready() -> void:
	UIStyle.full_rect(self)
	var choice := GameState.ending_choice if ENDINGS.has(GameState.ending_choice) else "sacrifice"
	var data: Dictionary = ENDINGS[choice]
	var bg = BACKDROP.new()
	bg.mode = "palace" if choice == "sacrifice" else "city"
	add_child(bg)
	var dim := UIStyle.full_rect(ColorRect.new())
	dim.color = Color(0, 0, 0, 0.5)
	add_child(dim)
	# O Amor: os irmãos juntos. O Sacrifício: Kaelen sozinho.
	if choice == "love":
		add_child(Art.portrait("brittany_portrait", Vector2(1280 - 40 - 44 * 3, 700), 3.0, true))
		add_child(Art.portrait("kaelen_portrait", Vector2(1280 - 60 - 44 * 3 - 89 * 3, 700), 3.0))
	else:
		add_child(Art.portrait("kaelen_portrait", Vector2(40, 700), 3.0))
	var v := VBoxContainer.new()
	UIStyle.full_rect(v)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 16)
	add_child(v)
	v.add_child(UIStyle.label("A   J O R N A D A   C H E G O U   A O   F I M", 16, Color(1.0, 0.85, 0.5)))
	v.add_child(UIStyle.title(data["title"], 58, Color(1.0, 0.62, 0.28) if choice == "sacrifice" else Color(1.0, 0.45, 0.4)))
	var body := UIStyle.label(data["text"], 24)
	body.add_theme_font_override("font", Art.italic_font())
	body.visible_ratio = 0.0
	v.add_child(body)
	get_tree().create_timer(1.4).timeout.connect(func(): if is_instance_valid(body): create_tween().tween_property(body, "visible_ratio", 1.0, 4.0))
	v.add_child(UIStyle.label("Das minas de Whitechapel ao Palácio de Westminster.", 16, Color(0.75, 0.7, 0.62)))
	v.add_child(UIStyle.label("Tempo: %s    ·    Mortes: %d" % [GameState.format_time(GameState.play_time), GameState.deaths], 16, Color(0.75, 0.7, 0.62)))
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 12)
	v.add_child(spacer)
	var menu := UIStyle.button("Voltar ao menu")
	menu.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	menu.pressed.connect(func(): GameState.go_to_menu())
	v.add_child(menu)
	menu.grab_focus()
	Sfx.play_music("calm")
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 1.5)
