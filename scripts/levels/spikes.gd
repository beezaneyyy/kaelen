extends Node2D
## Espinhos / estilhacos: perigo ambiental LETAL (morte instantanea).

var theme_id := 0


func _ready() -> void:
	# Espinhos sao letais: tocar = morte instantanea.
	var a := Area2D.new()
	a.collision_layer = 0
	a.collision_mask = 2
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(26, 10)
	cs.shape = shape
	cs.position = Vector2(0, -5)
	a.add_child(cs)
	a.body_entered.connect(_on_body_entered)
	add_child(a)


func _on_body_entered(body: Node) -> void:
	if body.is_in_group("player"):
		body.kill()


func _draw() -> void:
	var metal := Color(0.55, 0.53, 0.52) if theme_id != 2 else Color(0.55, 0.7, 0.72)
	draw_rect(Rect2(-16, -4, 32, 4), Art.OUTLINE)
	draw_rect(Rect2(-16, -4, 32, 2), Color(0.3, 0.2, 0.15))
	for i in 4:
		var x := -16.0 + i * 8.0
		Art.poly(self, PackedVector2Array([Vector2(x, -2), Vector2(x + 4, -18), Vector2(x + 8, -2)]), metal)
		draw_line(Vector2(x + 3, -14), Vector2(x + 3, -4), metal.lightened(0.35), 1.5)
		draw_rect(Rect2(x + 3, -18, 2, 4), Color(0.55, 0.15, 0.1))
