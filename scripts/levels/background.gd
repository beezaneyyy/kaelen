extends CanvasLayer
## Fundo pintado (pixel art a partir dos mapas da Direcao de Arte), com
## parallax horizontal. O quadro e repetido espelhado para nao ter emenda.
## 0 favelas subterraneas -> 1 distrito industrial -> 2 Londres sufocada
## -> 3 Palacio de Westminster; 4 laboratorio do Alquimista (arena do chefe 2).

const W := 640.0
const H := 360.0
const PAINTED := ["bg_favelas", "bg_industrial", "bg_londres", "bg_westminster", "bg_laboratorio"]
## Escurece o quadro para os personagens se destacarem.
const TINT := [Color(0.62, 0.58, 0.56), Color(0.6, 0.55, 0.53), Color(0.58, 0.56, 0.6), Color(0.62, 0.6, 0.6), Color(0.55, 0.6, 0.55)]
## Nevoa baixa de cada mapa (fumaca, brasa, veneno).
const HAZE := [Color(0.5, 0.3, 0.18, 0.3), Color(0.6, 0.22, 0.08, 0.3), Color(0.35, 0.3, 0.34, 0.35), Color(0.45, 0.32, 0.28, 0.3), Color(0.3, 0.6, 0.25, 0.25)]
const PARALLAX := 0.12

var theme_id := 0
var _canvas: Control
var _tex: Texture2D


func _ready() -> void:
	layer = -10
	_tex = load("res://assets/backgrounds/%s.png" % PAINTED[clampi(theme_id, 0, PAINTED.size() - 1)])
	_canvas = Control.new()
	_canvas.position = Vector2.ZERO
	_canvas.size = Vector2(W, H)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_canvas.draw.connect(_on_draw)
	add_child(_canvas)


func _process(_delta: float) -> void:
	_canvas.queue_redraw()


func _cam() -> Vector2:
	var cam := get_viewport().get_camera_2d()
	return cam.get_screen_center_position() if cam else Vector2(640, 360)


func _on_draw() -> void:
	var id := clampi(theme_id, 0, PAINTED.size() - 1)
	var tint: Color = TINT[id]
	# 1 pixel do quadro = 2 pixels da tela: textura mais "grossa" que os personagens
	var tw := _tex.get_width() * H / _tex.get_height()
	var cx := roundf(_cam().x * PARALLAX / 2.0)
	var first := int(floor(cx / tw))
	for i in range(first, first + int(W / tw) + 2):
		var x := i * tw - cx
		if posmod(i, 2) == 0:
			_canvas.draw_texture_rect(_tex, Rect2(x, 0, tw, H), false, tint)
		else:
			_canvas.draw_set_transform(Vector2(x + tw, 0), 0.0, Vector2(-1, 1))
			_canvas.draw_texture_rect(_tex, Rect2(0, 0, tw, H), false, tint)
			_canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_haze(H - 90, 90, HAZE[id])


func _haze(y: float, h: float, c: Color) -> void:
	for i in 4:
		_canvas.draw_rect(Rect2(0, y + i * h / 4.0, W, h / 4.0 + 1), Color(c, c.a * (i + 1) / 4.0))
