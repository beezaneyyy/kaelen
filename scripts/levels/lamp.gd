extends Node2D
## Lampiao pendurado: apenas decoracao e iluminacao quente.

var theme_id := 0
var _t := 0.0
var _light: PointLight2D


func _ready() -> void:
	_t = position.x
	_light = Effects.make_light(1.3, 4.0)
	add_child(_light)
	var g := Art.glow(30.0, Color(1.0, 0.6, 0.25), 0.8)
	add_child(g)


func _process(delta: float) -> void:
	_t += delta
	_light.energy = 0.85 + sin(_t * 8.0) * 0.08 + sin(_t * 13.0) * 0.05
	queue_redraw()


func _draw() -> void:
	draw_line(Vector2(0, -48), Vector2(0, -10), Art.OUTLINE, 2.0)
	Art.rect(self, Rect2(-7, -10, 14, 4), Color(0.25, 0.24, 0.26))
	Art.rect(self, Rect2(-6, -6, 12, 13), Color(0.25, 0.24, 0.26))
	var f := Palette.FLAME.lerp(Palette.YELLOW, 0.5 + 0.5 * sin(_t * 10.0))
	draw_rect(Rect2(-4, -4, 8, 9), f)
	draw_rect(Rect2(-2, -2, 4, 5), Color(1, 0.97, 0.8))
