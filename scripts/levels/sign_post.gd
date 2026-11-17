extends Node2D
## Placa com dica: quando Kaelen se aproxima, o texto aparece no HUD.

var text := ""
var _near := false


func _process(_delta: float) -> void:
	var p := get_tree().get_first_node_in_group("player") as Node2D
	var near := p != null and absf(p.global_position.x - global_position.x) < 110.0 \
			and absf(p.global_position.y - global_position.y) < 120.0
	if near != _near:
		_near = near
		var hud = get_tree().get_first_node_in_group("hud")
		if hud:
			if near:
				hud.show_hint(text)
			else:
				hud.hide_hint(text)
	queue_redraw()


func _draw() -> void:
	var wood := Color(0.48, 0.32, 0.17)
	Art.rect(self, Rect2(-3, -30, 6, 30), wood.darkened(0.3))
	Art.rect(self, Rect2(-18, -48, 36, 22), wood)
	draw_rect(Rect2(-16, -46, 32, 2), wood.lightened(0.2))
	var bounce := -2.0 if _near else 0.0
	draw_rect(Rect2(-2, -44 + bounce, 4, 9), Palette.YELLOW)
	draw_rect(Rect2(-2, -33 + bounce, 4, 4), Palette.YELLOW)
