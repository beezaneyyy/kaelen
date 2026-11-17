extends StaticBody2D
## Barreira reforcada: so pode ser destruida com o ataque de IMPACTO.

var rect := Rect2()
var _flash := 0.0
var _hint_cd := 0.0


func setup(r: Rect2) -> void:
	rect = r
	collision_layer = 1
	add_to_group("barrier")
	var cs := CollisionShape2D.new()
	var s := RectangleShape2D.new()
	s.size = r.size
	cs.shape = s
	cs.position = r.get_center()
	add_child(cs)


func take_damage(_amount: int, from_pos: Vector2, kind := "normal") -> void:
	if kind == "impact":
		Sfx.play("break")
		for i in int(rect.size.y / 32.0):
			Effects.burst(get_parent(), Vector2(rect.get_center().x, rect.position.y + 16 + i * 32), Palette.RUST, 10, 260.0, 0.7)
		Effects.smoke_puff(get_parent(), rect.get_center(), 16, 14.0)
		queue_free()
	else:
		_flash = 0.12
		Sfx.play("clank", -6.0)
		Effects.burst(get_parent(), Vector2(rect.get_center().x, from_pos.y - 24), Palette.YELLOW, 6, 150.0, 0.3)
		if _hint_cd <= 0.0:
			_hint_cd = 3.0
			var hud = get_tree().get_first_node_in_group("hud")
			if hud:
				hud.toast("Reforçada demais... é preciso um IMPACTO (↓ + K)" if GameState.abilities["impact"] else "Reforçada demais para a foice comum.")


func _process(delta: float) -> void:
	_flash -= delta
	_hint_cd -= delta
	queue_redraw()


func _draw() -> void:
	var wood := Color(0.42, 0.26, 0.14) if _flash <= 0.0 else Color(0.95, 0.85, 0.6)
	Art.rect(self, rect, wood)
	var y := rect.position.y
	var k := 0
	while y < rect.end.y:
		draw_rect(Rect2(rect.position.x, y, rect.size.x, 2), Art.OUTLINE)
		draw_rect(Rect2(rect.position.x + 2, y + 2, rect.size.x - 4, 2), wood.lightened(0.15))
		if k % 2 == 0:
			draw_rect(Rect2(rect.position.x + 6, y + 6, 2, 2), Color(0.85, 0.65, 0.3))
		y += 16.0
		k += 1
	# cintas de ferro
	for yy in [rect.position.y + 8, rect.end.y - 14]:
		Art.rect(self, Rect2(rect.position.x - 4, yy, rect.size.x + 8, 6), Color(0.3, 0.29, 0.31))
	# X de giz indica o ponto fraco (impacto)
	var c := rect.get_center()
	draw_line(c + Vector2(-11, -11), c + Vector2(11, 11), Art.OUTLINE, 6.0)
	draw_line(c + Vector2(11, -11), c + Vector2(-11, 11), Art.OUTLINE, 6.0)
	draw_line(c + Vector2(-10, -10), c + Vector2(10, 10), Palette.YELLOW, 3.0)
	draw_line(c + Vector2(10, -10), c + Vector2(-10, 10), Palette.YELLOW, 3.0)
