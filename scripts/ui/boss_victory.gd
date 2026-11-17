extends Control
## Tela de vitória sobre um chefe: últimas palavras, essência absorvida e
## poder desbloqueado, com entrada animada em sequência.

var boss_name := ""
var last_words := ""
var ability_key := "dash"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	UIStyle.full_rect(self)
	get_tree().paused = true
	var info: Dictionary = GameState.ABILITY_INFO[ability_key]
	var dim := UIStyle.full_rect(ColorRect.new())
	dim.color = Color(0.05, 0.02, 0.01, 0.0)
	add_child(dim)
	var center := CenterContainer.new()
	UIStyle.full_rect(center)
	add_child(center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UIStyle.iron_panel(30))
	center.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.custom_minimum_size = Vector2(700, 0)
	panel.add_child(v)

	var head := UIStyle.label("D E R R O T A D O", 16, Color(1.0, 0.82, 0.45))
	var name_l := UIStyle.title(boss_name.to_upper(), 50, Color(1.0, 0.6, 0.25))
	var quote := UIStyle.label("“%s”" % last_words, 18, Color(0.85, 0.8, 0.75))
	quote.add_theme_font_override("font", Art.italic_font())
	quote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	quote.custom_minimum_size = Vector2(660, 0)
	var orn := UIStyle.label("━━━━━━  ◆  ━━━━━━", 14, Color(0.8, 0.45, 0.18))
	var ess_h := UIStyle.label("Kaelen absorve a", 15, Color(0.72, 0.66, 0.6))
	var ess := UIStyle.title(info["essence"], 30, Color(1.0, 0.85, 0.5))
	var pow_l := RichTextLabel.new()
	pow_l.bbcode_enabled = true
	pow_l.fit_content = true
	pow_l.scroll_active = false
	pow_l.add_theme_font_override("normal_font", Art.body_font())
	pow_l.add_theme_font_override("bold_font", Art.title_font())
	pow_l.add_theme_font_size_override("normal_font_size", 22)
	pow_l.add_theme_font_size_override("bold_font_size", 22)
	pow_l.add_theme_color_override("default_color", Color(0.95, 0.9, 0.82))
	pow_l.text = UIStyle.rich("NOVO PODER: [hl]%s[/hl]   [key]%s[/key]" % [info["power"], info["keys"]])
	var desc := UIStyle.label(info["desc"], 17, Color(0.9, 0.86, 0.8))
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(660, 0)
	var cont := UIStyle.button("Continuar a jornada")
	cont.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	cont.pressed.connect(_continue)
	var items: Array = [head, name_l, quote, orn, ess_h, ess, pow_l, desc, cont]
	for it in items:
		it.modulate.a = 0.0
		v.add_child(it)

	Sfx.play("victory")
	var tw := create_tween()
	tw.tween_property(dim, "color:a", 0.85, 0.5)
	for it in items:
		tw.tween_property(it, "modulate:a", 1.0, 0.28)
		if it == quote:
			quote.visible_ratio = 0.0
			tw.tween_property(quote, "visible_ratio", 1.0, last_words.length() * 0.03)
			tw.tween_interval(0.3)
		if it == ess:
			tw.tween_callback(func(): Sfx.play("shield", -4.0))
	tw.tween_callback(cont.grab_focus)


func _continue() -> void:
	GameState.next_stage()
