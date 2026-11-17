class_name UIStyle
## Funcoes auxiliares para criar elementos de interface com o visual industrial.


static func box(bg: Color, border: Color, border_w := 2, margin := 8.0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(border_w)
	s.set_content_margin_all(margin)
	s.shadow_color = Color(0, 0, 0, 0.45)
	s.shadow_size = 4
	s.shadow_offset = Vector2(0, 3)
	return s


## Painel de ferro com borda de latao.
static func iron_panel(margin := 12.0) -> StyleBoxFlat:
	var s := box(Color(0.07, 0.06, 0.06, 0.88), Color(0.55, 0.38, 0.18), 2, margin)
	s.border_width_top = 3
	s.border_color = Color(0.62, 0.44, 0.2)
	s.corner_radius_top_left = 2
	s.corner_radius_top_right = 2
	s.expand_margin_left = 2
	return s


static func label(text: String, size := 18, color := Palette.TEXT, align := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = align
	l.add_theme_font_override("font", Art.title_font() if size >= 26 else Art.body_font())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", maxi(2, int(size / 6.0)))
	return l


static func button(text: String, min_width := 280.0) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(min_width, 48)
	b.add_theme_font_override("font", Art.title_font())
	b.add_theme_font_size_override("font_size", 21)
	b.add_theme_color_override("font_color", Palette.TEXT)
	b.add_theme_color_override("font_hover_color", Color(1, 0.9, 0.6))
	b.add_theme_color_override("font_focus_color", Color(1, 0.9, 0.6))
	b.add_theme_stylebox_override("normal", box(Color(0.09, 0.07, 0.06, 0.92), Color(0.4, 0.26, 0.13)))
	b.add_theme_stylebox_override("hover", box(Color(0.24, 0.12, 0.05, 0.95), Palette.EMBER))
	b.add_theme_stylebox_override("focus", box(Color(0.28, 0.13, 0.05, 0.95), Color(0.95, 0.72, 0.3), 3))
	b.add_theme_stylebox_override("pressed", box(Color(0.45, 0.2, 0.06, 0.95), Color(1, 0.85, 0.4), 3))
	b.focus_entered.connect(func(): Sfx.play("select", -12.0, 0.0))
	return b


static func bar(fill: Color, width := 260.0, height := 18.0) -> ProgressBar:
	var p := ProgressBar.new()
	p.custom_minimum_size = Vector2(width, height)
	p.show_percentage = false
	var bg := box(Color(0.05, 0.04, 0.035, 0.95), Color(0.5, 0.36, 0.18), 2, 0)
	bg.shadow_size = 0
	var fl := box(fill, fill.darkened(0.4), 0, 0)
	fl.shadow_size = 0
	fl.border_width_top = 3
	fl.border_color = fill.lightened(0.35)
	fl.expand_margin_top = -2
	p.add_theme_stylebox_override("background", bg)
	p.add_theme_stylebox_override("fill", fl)
	return p


static func full_rect(c: Control) -> Control:
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return c


## Título com brilho (sombra colorida sem deslocamento).
static func title(text: String, size := 48, color := Palette.FLAME) -> Label:
	var l := label(text, size, color)
	l.add_theme_font_override("font", Art.title_font())
	l.add_theme_constant_override("outline_size", maxi(4, int(size / 7.0)))
	l.add_theme_color_override("font_shadow_color", Color(color, 0.55))
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", 0)
	l.add_theme_constant_override("shadow_outline_size", maxi(10, int(size / 3.0)))
	return l


## Converte marcações simples em BBCode colorido:
## [key]K[/key] tecla · [hl]texto[/hl] destaque · [danger]texto[/danger] perigo.
static func rich(text: String) -> String:
	return "[center]" + text \
		.replace("[key]", "[b][color=#ffd36b][bgcolor=#2a1a0e] ").replace("[/key]", " [/bgcolor][/color][/b]") \
		.replace("[hl]", "[b][color=#ff9a45]").replace("[/hl]", "[/color][/b]") \
		.replace("[danger]", "[b][color=#ff4a3a]").replace("[/danger]", "[/color][/b]") + "[/center]"
