extends Control
## Icone de habilidade no HUD (bloqueada / pronta / em recarga).

var key := "dash"
var unlocked := false
var cooldown_ratio := 0.0  # 1 = acabou de usar, 0 = pronta
var active := false


func _ready() -> void:
	custom_minimum_size = Vector2(58, 58)


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	draw_rect(r, Color(0.07, 0.06, 0.05, 0.9))
	var border := Palette.IRON
	if unlocked:
		border = Palette.YELLOW if active else (Palette.EMBER if cooldown_ratio <= 0.0 else Palette.RUST)
	draw_rect(r, border, false, 2.0)
	var c := size / 2.0
	var col := Palette.FLAME if unlocked else Color(0.25, 0.23, 0.22)
	match key:
		"dash":
			for i in 3:
				var x := c.x - 14 + i * 9
				draw_colored_polygon(PackedVector2Array([Vector2(x, c.y - 10), Vector2(x + 10, c.y), Vector2(x, c.y + 10)]), Color(col, 0.5 + i * 0.25))
		"impact":
			draw_rect(Rect2(c.x - 3, c.y - 16, 6, 18), col)
			draw_colored_polygon(PackedVector2Array([Vector2(c.x - 10, c.y), Vector2(c.x + 10, c.y), Vector2(c.x, c.y + 12)]), col)
			draw_line(Vector2(c.x - 18, c.y + 14), Vector2(c.x + 18, c.y + 14), col, 3.0)
		"shield":
			draw_arc(c, 15.0, 0, TAU, 24, col, 3.0)
			draw_circle(c, 9.0, Color(col, 0.4))
	if not unlocked:
		draw_string(ThemeDB.fallback_font, Vector2(c.x - 5, c.y + 7), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Palette.TEXT)
	elif cooldown_ratio > 0.0:
		draw_rect(Rect2(0, 0, size.x, size.y * cooldown_ratio), Color(0, 0, 0, 0.6))
