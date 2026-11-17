class_name HUD
extends CanvasLayer
## HUD: vida do jogador, habilidades, barra do chefe, titulo da fase, avisos
## e menu de pausa.

const PAUSE_SCENE := preload("res://scenes/ui/pause_menu.tscn")
const SLOT_SCRIPT := preload("res://scripts/ui/ability_slot.gd")

var player: Player
var boss: Boss
var _hp_bar: ProgressBar
var _hp_label: Label
var _slots := {}
var _slot_labels := {}
var _boss_box: VBoxContainer
var _boss_bar: ProgressBar
var _boss_label: Label
var _boss_state: Label
var _title: Label
var _subtitle: Label
var _chapter: Label
var _ornament: Label
var _band: ColorRect
var _title_box: VBoxContainer
var _toast: Label
var _toast_t := 0.0
var _pause: Control
var _hint: RichTextLabel
var _hint_tween: Tween
var _hint_text := ""


func _ready() -> void:
	layer = 10
	add_to_group("hud")
	var root := UIStyle.full_rect(Control.new())
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# Painel do jogador
	var panel := PanelContainer.new()
	panel.position = Vector2(16, 14)
	panel.add_theme_stylebox_override("panel", UIStyle.iron_panel(10))
	root.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	panel.add_child(v)
	var hrow := HBoxContainer.new()
	hrow.add_theme_constant_override("separation", 10)
	v.add_child(hrow)
	var name_l := UIStyle.label("KAELEN", 20, Color(1.0, 0.72, 0.35), HORIZONTAL_ALIGNMENT_LEFT)
	name_l.add_theme_font_override("font", Art.title_font())
	hrow.add_child(name_l)
	_hp_bar = UIStyle.bar(Color(0.75, 0.2, 0.08), 220, 18)
	_hp_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hrow.add_child(_hp_bar)
	_hp_label = UIStyle.label("100", 16, Palette.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	hrow.add_child(_hp_label)

	var srow := HBoxContainer.new()
	srow.add_theme_constant_override("separation", 10)
	v.add_child(srow)
	for k in GameState.ABILITY_ORDER:
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 2)
		var slot = SLOT_SCRIPT.new()
		slot.key = k
		col.add_child(slot)
		var kl := UIStyle.label(GameState.ABILITY_INFO[k]["keys"], 13, Palette.TEXT)
		col.add_child(kl)
		srow.add_child(col)
		_slots[k] = slot
		_slot_labels[k] = kl
	srow.add_child(UIStyle.label("J atacar\nESC pausa", 12, Color(0.7, 0.65, 0.58), HORIZONTAL_ALIGNMENT_LEFT))

	# Barra do chefe
	_boss_box = VBoxContainer.new()
	_boss_box.position = Vector2(640 - 360, 720 - 76)
	_boss_box.custom_minimum_size = Vector2(720, 0)
	_boss_box.visible = false
	root.add_child(_boss_box)
	var brow := HBoxContainer.new()
	_boss_box.add_child(brow)
	_boss_label = UIStyle.label("", 20, Palette.FLAME, HORIZONTAL_ALIGNMENT_LEFT)
	_boss_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	brow.add_child(_boss_label)
	_boss_state = UIStyle.label("", 16, Palette.YELLOW, HORIZONTAL_ALIGNMENT_RIGHT)
	brow.add_child(_boss_state)
	_boss_bar = UIStyle.bar(Color(0.85, 0.4, 0.05), 720, 22)
	_boss_box.add_child(_boss_bar)

	# Titulo da fase
	# Cartão de título (capítulo / nome / ornamento / subtítulo)
	_band = ColorRect.new()
	_band.color = Color(0.03, 0.02, 0.02, 0.0)
	_band.position = Vector2(0, 250)
	_band.size = Vector2(1280, 220)
	_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_band)
	_title_box = VBoxContainer.new()
	UIStyle.full_rect(_title_box)
	_title_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_title_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_box.add_theme_constant_override("separation", 2)
	_title_box.modulate.a = 0.0
	root.add_child(_title_box)
	_chapter = UIStyle.label("", 18, Color(1.0, 0.82, 0.45))
	_title = UIStyle.title("", 60, Color(1.0, 0.7, 0.32))
	_ornament = UIStyle.label("━━━━━━━━  ◆  ━━━━━━━━", 16, Color(0.85, 0.5, 0.2))
	_subtitle = UIStyle.label("", 20, Color(0.95, 0.9, 0.82))
	_subtitle.add_theme_font_override("font", Art.italic_font())
	for n in [_chapter, _title, _ornament, _subtitle]:
		_title_box.add_child(n)

	_toast = UIStyle.title("", 24, Palette.YELLOW)
	_toast.position = Vector2(340, 110)
	_toast.custom_minimum_size = Vector2(600, 0)
	_toast.modulate.a = 0.0
	root.add_child(_toast)

	_hint = RichTextLabel.new()
	_hint.bbcode_enabled = true
	_hint.fit_content = true
	_hint.scroll_active = false
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint.add_theme_font_override("normal_font", Art.body_font())
	_hint.add_theme_font_override("bold_font", Art.title_font())
	_hint.add_theme_font_size_override("normal_font_size", 19)
	_hint.add_theme_font_size_override("bold_font_size", 19)
	_hint.add_theme_color_override("default_color", Color(0.95, 0.9, 0.82))
	_hint.add_theme_color_override("font_outline_color", Color.BLACK)
	_hint.add_theme_constant_override("outline_size", 4)
	_hint.add_theme_stylebox_override("normal", UIStyle.iron_panel(16))
	_hint.position = Vector2(270, 552)
	_hint.size = Vector2(740, 0)
	_hint.custom_minimum_size = Vector2(740, 0)
	_hint.modulate.a = 0.0
	root.add_child(_hint)

	_pause = PAUSE_SCENE.instantiate()
	add_child(_pause)

	GameState.abilities_changed.connect(_refresh_abilities)
	_refresh_abilities()


func bind_player(p: Player) -> void:
	player = p
	p.hp_changed.connect(_on_hp_changed)
	_on_hp_changed(p.hp, p.max_hp)


func bind_boss(b: Boss) -> void:
	boss = b
	_boss_box.visible = true
	_boss_label.text = "%s — %s" % [b.boss_name, b.boss_title]
	_boss_bar.max_value = b.max_hp
	_boss_bar.value = b.max_hp
	b.hp_changed.connect(func(hp: int, _m: int): _boss_bar.value = hp)
	b.defeated.connect(func(): _boss_box.visible = false)


func _on_hp_changed(hp: int, max_hp: int) -> void:
	_hp_bar.max_value = max_hp
	_hp_bar.value = hp
	_hp_label.text = str(hp)


func _refresh_abilities() -> void:
	for k in _slots:
		_slots[k].unlocked = GameState.abilities[k]
		_slot_labels[k].modulate.a = 1.0 if GameState.abilities[k] else 0.35
		_slots[k].queue_redraw()


func show_title(title: String, subtitle: String, chapter := "", boss := false) -> void:
	_chapter.text = " ".join(chapter.split(""))  # espaçamento entre letras
	_title.text = title
	_subtitle.text = subtitle
	var accent := Color(1.0, 0.32, 0.22) if boss else Color(1.0, 0.7, 0.32)
	_title.add_theme_color_override("font_color", accent)
	_title.add_theme_color_override("font_shadow_color", Color(accent, 0.55))
	_ornament.add_theme_color_override("font_color", accent.darkened(0.2))
	_subtitle.visible_ratio = 0.0
	_ornament.visible_ratio = 0.0
	_title_box.position.y = 24.0
	var tw := create_tween()
	tw.tween_property(_band, "color:a", 0.6, 0.4)
	tw.parallel().tween_property(_title_box, "modulate:a", 1.0, 0.5)
	tw.parallel().tween_property(_title_box, "position:y", 0.0, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_ornament, "visible_ratio", 1.0, 0.35)
	tw.tween_property(_subtitle, "visible_ratio", 1.0, subtitle.length() * 0.025)
	tw.tween_interval(1.8)
	tw.tween_property(_title_box, "modulate:a", 0.0, 0.7)
	tw.parallel().tween_property(_band, "color:a", 0.0, 0.7)


func show_hint(text: String) -> void:
	_hint_text = text
	_hint.text = UIStyle.rich(text)
	_hint.size = Vector2(740, 0)
	_hint.visible_ratio = 0.0
	if _hint_tween:
		_hint_tween.kill()
	_hint_tween = create_tween()
	_hint_tween.tween_property(_hint, "visible_ratio", 1.0, clampf(text.length() * 0.018, 0.4, 1.6))
	Sfx.play("select", -14.0, 0.0)


func hide_hint(text: String) -> void:
	if _hint_text == text:
		_hint_text = ""


func toast(text: String, duration := 2.2) -> void:
	_toast.text = text
	_toast_t = duration
	_toast.pivot_offset = Vector2(300, 12)
	_toast.scale = Vector2(1.35, 1.35)
	create_tween().tween_property(_toast, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	_hint.modulate.a = move_toward(_hint.modulate.a, 1.0 if _hint_text != "" else 0.0, delta * 5.0)
	_toast_t -= delta
	_toast.modulate.a = clampf(_toast_t * 3.0, 0.0, 1.0)
	if player:
		_update_slot("dash", player.dash_cd / Player.DASH_COOLDOWN, player.dash_timer > 0.0)
		_update_slot("impact", player.impact_cd / Player.IMPACT_COOLDOWN, player.impact_timer > 0.0 or player.plunging)
		_update_slot("shield", player.shield_cd / Player.SHIELD_COOLDOWN, player.shield_timer > 0.0)
	if boss and _boss_box.visible:
		_boss_state.text = "VULNERÁVEL! (dano x2)" if boss.is_vulnerable() else ""


func _update_slot(k: String, ratio: float, is_active: bool) -> void:
	var s = _slots[k]
	s.cooldown_ratio = clampf(ratio, 0.0, 1.0)
	s.active = is_active
	s.queue_redraw()
