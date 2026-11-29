extends Control
## Escolha final: a cura so pode salvar a irma de Kaelen OU a populacao.

const BACKDROP := preload("res://scripts/ui/menu_backdrop.gd")


func _ready() -> void:
	UIStyle.full_rect(self)
	var bg = BACKDROP.new()
	bg.mode = "palace"
	add_child(bg)
	var dim := UIStyle.full_rect(ColorRect.new())
	dim.color = Color(0, 0, 0, 0.45)
	add_child(dim)
	# A irmã à esquerda, Kaelen à direita olhando para ela
	var sister := Art.portrait("brittany_portrait", Vector2(40, 700), 3.0)
	sister.modulate = Color(0.85, 0.8, 0.8, 0.9)
	add_child(sister)
	add_child(Art.portrait("kaelen_portrait", Vector2(1280 - 40 - 89 * 3, 700), 3.0, true))
	var v := VBoxContainer.new()
	UIStyle.full_rect(v)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 14)
	add_child(v)
	v.add_child(UIStyle.label("E P Í L O G O", 18, Color(1.0, 0.85, 0.5)))
	v.add_child(UIStyle.title("Uma Única Dose", 58, Color(1.0, 0.65, 0.3)))
	var text := UIStyle.label(
		"No coração do palácio, sobre um altar de ferro, brilha a Cura:\n" +
		"as três essências de carvão, fundidas num único frasco de luz.\n\n" +
		"Kaelen sente o peso do vidro na mão. Só existe o bastante para uma escolha.\n" +
		"A irmã, que tosse sangue num catre das minas...\n" +
		"ou as chaminés de Londres — e milhares que nunca souberam o seu nome.", 20)
	text.add_theme_font_override("font", Art.italic_font())
	text.visible_ratio = 0.0
	create_tween().tween_property(text, "visible_ratio", 1.0, 5.0)
	v.add_child(text)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 16)
	v.add_child(spacer)
	var love := UIStyle.button("Salvar minha irmã", 420)
	love.pressed.connect(func(): GameState.choose_ending("love"))
	var sacrifice := UIStyle.button("Curar a população", 420)
	sacrifice.pressed.connect(func(): GameState.choose_ending("sacrifice"))
	for b in [love, sacrifice]:
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(b)
	love.grab_focus()
	Sfx.play_music("calm")
