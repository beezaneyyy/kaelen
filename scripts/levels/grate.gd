extends StaticBody2D
## Grade de vapor: solida, mas o jogador a atravessa durante o DASH (camada 4).

var rect := Rect2()
var _t := 0.0


func setup(r: Rect2) -> void:
	rect = r
	collision_layer = 8
	var cs := CollisionShape2D.new()
	var s := RectangleShape2D.new()
	s.size = Vector2(r.size.x - 8, r.size.y)
	cs.shape = s
	cs.position = r.get_center()
	add_child(cs)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var x0 := rect.position.x + 4
	var w := rect.size.x - 8
	var pulse := 0.5 + 0.5 * sin(_t * 3.0)
	draw_rect(Rect2(x0, rect.position.y, w, rect.size.y), Color(1.0, 0.4, 0.08, 0.1 + 0.08 * pulse))
	var n := maxi(int(w / 8.0), 2)
	for i in n + 1:
		var x := x0 + i * (w / n)
		draw_line(Vector2(x, rect.position.y), Vector2(x, rect.end.y), Art.OUTLINE, 4.0)
		draw_line(Vector2(x, rect.position.y), Vector2(x, rect.end.y), Color(0.42, 0.4, 0.42), 2.0)
	var y := rect.position.y
	while y < rect.end.y:
		Art.rect(self, Rect2(x0 - 2, y, w + 4, 6), Color(0.5, 0.25, 0.1))
		y += 48.0
	for i in 8:
		var py := rect.end.y - fmod(_t * 70.0 + i * 41.0, rect.size.y)
		draw_rect(Rect2(rect.get_center().x + sin(_t * 3.0 + i) * 6.0 - 1, py, 2, 2), Color(1.0, 0.75, 0.3))
