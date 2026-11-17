extends CanvasLayer
## Fundo em camadas com parallax, desenhado em pixel art (640x360).
## Cada tema representa uma etapa da subida de Kaelen:
## 0 minas -> 1 fundicao -> 2 telhados -> 3 Westminster.

const W := 640.0
const H := 360.0

var theme_id := 0
var _canvas: Control
var _t := 0.0


func _ready() -> void:
	layer = -10
	_canvas = Control.new()
	_canvas.position = Vector2.ZERO
	_canvas.size = Vector2(W, H)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_on_draw)
	add_child(_canvas)


func _process(delta: float) -> void:
	_t += delta
	_canvas.queue_redraw()


func _cam() -> Vector2:
	var cam := get_viewport().get_camera_2d()
	return cam.get_screen_center_position() if cam else Vector2(640, 360)


func _rng(seed_value: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed_value
	return r


## Ceu em faixas (posterizado), tipico de pixel art.
func _bands(colors: Array, start := 0.0) -> void:
	# Interpola as cores-chave em 18 faixas (degradê posterizado)
	var n := 18
	var bh := (H - start) / n
	for i in n:
		var f := float(i) / (n - 1) * (colors.size() - 1)
		var k := mini(int(f), colors.size() - 2)
		var c: Color = colors[k].lerp(colors[k + 1], f - k)
		_canvas.draw_rect(Rect2(0, start + i * bh, W, bh + 1), c)


func _haze(y: float, h: float, c: Color) -> void:
	for i in 4:
		_canvas.draw_rect(Rect2(0, y + i * h / 4.0, W, h / 4.0 + 1), Color(c, c.a * (i + 1) / 4.0))


## Silhuetas repetidas com parallax: cada segmento e gerado por semente.
func _skyline(factor: float, seg_w: float, base_y: float, color: Color, rim: Color, kind: String) -> void:
	var cx := _cam().x * factor / 2.0
	var first := int(floor(cx / seg_w))
	for i in range(first - 1, first + int(W / seg_w) + 2):
		var x := i * seg_w - cx
		var r := _rng(i * 7919 + int(factor * 1000))
		match kind:
			"mine":
				var w := r.randf_range(seg_w * 0.3, seg_w * 0.6)
				_canvas.draw_rect(Rect2(x, 0, w, H), color)
				_canvas.draw_rect(Rect2(x + w - 2, 0, 2, H), rim)
			"beams":
				_canvas.draw_rect(Rect2(x, 40, 8, H), color)
				_canvas.draw_rect(Rect2(x + seg_w * 0.55, 40, 8, H), color)
				_canvas.draw_rect(Rect2(x - 6, 34, seg_w * 0.55 + 20, 8), color)
				_canvas.draw_rect(Rect2(x - 6, 34, seg_w * 0.55 + 20, 2), rim)
				# lamparina pendurada
				var lx := x + seg_w * 0.28
				_canvas.draw_line(Vector2(lx, 42), Vector2(lx, 62), color, 1)
				var flick := 0.75 + 0.25 * sin(_t * 9.0 + i)
				_canvas.draw_circle(Vector2(lx, 66), 14, Color(1.0, 0.55, 0.2, 0.12 * flick))
				_canvas.draw_rect(Rect2(lx - 2, 63, 4, 5), Color(1.0, 0.7, 0.3, flick))
			"factory":
				var h := r.randf_range(90, 170)
				var w := r.randf_range(seg_w * 0.5, seg_w * 0.9)
				_canvas.draw_rect(Rect2(x, base_y - h, w, H), color)
				# telhado serrilhado de fabrica
				var teeth := int(w / 16)
				for k in teeth:
					_canvas.draw_colored_polygon(PackedVector2Array([Vector2(x + k * 16, base_y - h), Vector2(x + k * 16, base_y - h - 10), Vector2(x + k * 16 + 16, base_y - h)]), color)
				if r.randf() < 0.8:
					var sx := x + r.randf_range(4, w - 14)
					var sh := r.randf_range(40, 90)
					_canvas.draw_rect(Rect2(sx, base_y - h - sh, 10, sh), color)
					_canvas.draw_rect(Rect2(sx - 1, base_y - h - sh, 12, 3), rim)
					_smoke(Vector2(sx + 5, base_y - h - sh), i)
				for k in int(w / 14):
					if r.randf() < 0.45:
						var wy := base_y - h + 20 + (k % 3) * 18
						_canvas.draw_rect(Rect2(x + 4 + k * 14, wy, 5, 7), Color(1.0, 0.6, 0.2, 0.55 + 0.25 * sin(_t + i + k)))
			"roofs":
				var h := r.randf_range(50, 130)
				var w := seg_w - r.randf_range(0, 10)
				var top := base_y - h
				_canvas.draw_rect(Rect2(x, top, w, H), color)
				if r.randf() < 0.6:
					_canvas.draw_colored_polygon(PackedVector2Array([Vector2(x - 3, top), Vector2(x + w / 2.0, top - 22), Vector2(x + w + 3, top)]), color)
				_canvas.draw_rect(Rect2(x, top, w, 1), rim)
				for k in r.randi_range(1, 3):
					var cx2 := x + r.randf_range(6, w - 12)
					_canvas.draw_rect(Rect2(cx2, top - 16, 6, 16), color)
					if r.randf() < 0.5:
						_smoke(Vector2(cx2 + 3, top - 16), i * 3 + k)
				for k in int(w / 12):
					for row in 2:
						if r.randf() < 0.3:
							_canvas.draw_rect(Rect2(x + 4 + k * 12, top + 12 + row * 16, 4, 6), Color(1.0, 0.72, 0.35, 0.65))


func _smoke(p: Vector2, idx: int) -> void:
	for k in 5:
		var pt := fmod(_t * 0.25 + k * 0.2 + idx * 0.137, 1.0)
		var pos := p + Vector2(pt * 40.0 + sin(pt * 6.0 + idx) * 4.0, -pt * 70.0)
		_canvas.draw_circle(pos, 3 + pt * 12, Color(0.16, 0.13, 0.13, 0.5 * (1.0 - pt)))


func _shafts(color: Color) -> void:
	var cx := _cam().x * 0.1 / 2.0
	for i in 4:
		var x := fmod(i * 190.0 - cx, W + 200.0) - 100.0
		var a := 0.5 + 0.5 * sin(_t * 0.7 + i * 2.0)
		_canvas.draw_colored_polygon(PackedVector2Array([Vector2(x, 0), Vector2(x + 30, 0), Vector2(x + 110, H), Vector2(x + 40, H)]), Color(color, color.a * a))


func _on_draw() -> void:
	match theme_id:
		0: _draw_mines()
		1: _draw_foundry()
		2: _draw_rooftops()
		_: _draw_westminster()


func _draw_mines() -> void:
	_bands([Color(0.14, 0.1, 0.1), Color(0.2, 0.13, 0.11), Color(0.28, 0.17, 0.12), Color(0.38, 0.22, 0.13), Color(0.48, 0.28, 0.15)])
	_skyline(0.15, 90, H, Color(0.22, 0.15, 0.13), Color(0.36, 0.22, 0.15), "mine")
	_shafts(Color(1.0, 0.7, 0.4, 0.09))
	_skyline(0.35, 150, H, Color(0.27, 0.17, 0.11), Color(0.6, 0.35, 0.16), "beams")
	_haze(H - 90, 90, Color(0.65, 0.35, 0.15, 0.3))


func _draw_foundry() -> void:
	_bands([Color(0.2, 0.12, 0.1), Color(0.3, 0.16, 0.1), Color(0.42, 0.2, 0.1), Color(0.58, 0.27, 0.1), Color(0.74, 0.36, 0.12), Color(0.88, 0.48, 0.16)])
	_skyline(0.12, 110, H - 40, Color(0.32, 0.17, 0.12), Color(0.8, 0.42, 0.15), "factory")
	_haze(H - 150, 60, Color(0.5, 0.2, 0.05, 0.25))
	# engrenagem gigante girando
	var gx := 470.0 - fmod(_cam().x * 0.2 / 2.0, 900.0)
	if gx < -120:
		gx += 900.0
	_gear(Vector2(gx, 230), 70.0, _t * 0.3, Color(0.3, 0.16, 0.11))
	_skyline(0.3, 160, H + 10, Color(0.22, 0.12, 0.09), Color(0.95, 0.55, 0.2), "factory")
	_haze(H - 60, 60, Color(0.6, 0.25, 0.05, 0.3))


func _gear(c: Vector2, radius: float, rot: float, col: Color) -> void:
	for i in 12:
		var a := rot + i * TAU / 12.0
		var d := Vector2(cos(a), sin(a))
		var n := Vector2(-d.y, d.x)
		var p0 := c + d * radius * 0.9
		var p1 := c + d * radius * 1.15
		_canvas.draw_colored_polygon(PackedVector2Array([p0 - n * 7, p1 - n * 5, p1 + n * 5, p0 + n * 7]), col)
	_canvas.draw_circle(c, radius, col)
	_canvas.draw_circle(c, radius * 0.55, col.lightened(0.06))
	_canvas.draw_circle(c, radius * 0.2, col)
	for i in 6:
		var a := rot + i * TAU / 6.0
		_canvas.draw_line(c, c + Vector2(cos(a), sin(a)) * radius * 0.55, col, 5)


func _draw_rooftops() -> void:
	_bands([Color(0.3, 0.22, 0.3), Color(0.42, 0.27, 0.3), Color(0.58, 0.32, 0.28), Color(0.75, 0.4, 0.25), Color(0.9, 0.52, 0.25), Color(0.98, 0.66, 0.32)])
	# sol abafado pela fuligem
	var sun := Vector2(430 - _cam().x * 0.02 / 2.0, 150)
	_canvas.draw_circle(sun, 46, Color(1.0, 0.6, 0.25, 0.18))
	_canvas.draw_circle(sun, 32, Color(1.0, 0.72, 0.4, 0.5))
	_canvas.draw_circle(sun, 26, Color(1.0, 0.82, 0.55, 0.85))
	_canvas.draw_rect(Rect2(sun.x - 60, sun.y + 4, 120, 3), Color(0.45, 0.2, 0.12, 0.7))
	_canvas.draw_rect(Rect2(sun.x - 40, sun.y + 12, 90, 2), Color(0.45, 0.2, 0.12, 0.6))
	_skyline(0.1, 70, H - 70, Color(0.5, 0.28, 0.26), Color(0.95, 0.6, 0.35), "roofs")
	_haze(H - 160, 80, Color(0.7, 0.35, 0.15, 0.25))
	_skyline(0.25, 90, H - 20, Color(0.33, 0.18, 0.18), Color(1.0, 0.65, 0.3), "roofs")
	_haze(H - 70, 70, Color(0.55, 0.25, 0.12, 0.35))


func _draw_westminster() -> void:
	_bands([Color(0.4, 0.3, 0.38), Color(0.52, 0.34, 0.34), Color(0.55, 0.3, 0.22), Color(0.75, 0.42, 0.22), Color(0.9, 0.58, 0.28), Color(0.98, 0.72, 0.38)])
	var off := -_cam().x * 0.08 / 2.0
	var sun := Vector2(330 + off * 0.3, 260)
	_canvas.draw_circle(sun, 70, Color(1.0, 0.85, 0.5, 0.25))
	_canvas.draw_circle(sun, 44, Color(1.0, 0.9, 0.6, 0.8))
	var c := Color(0.36, 0.24, 0.26)
	var rim := Color(1.0, 0.75, 0.45)
	var base := H - 70
	# corpo do palacio
	_canvas.draw_rect(Rect2(off + 80, base - 50, 520, 140), c)
	_canvas.draw_rect(Rect2(off + 80, base - 50, 520, 1), rim)
	for i in 26:
		var x := off + 80 + i * 20
		_canvas.draw_colored_polygon(PackedVector2Array([Vector2(x + 2, base - 50), Vector2(x + 6, base - 64), Vector2(x + 10, base - 50)]), c)
		if i % 2 == 0:
			_canvas.draw_rect(Rect2(x + 4, base - 34, 4, 10), Color(1.0, 0.78, 0.4, 0.7))
			_canvas.draw_rect(Rect2(x + 4, base - 14, 4, 10), Color(1.0, 0.78, 0.4, 0.5))
	# torre Victoria
	_canvas.draw_rect(Rect2(off + 40, base - 170, 64, 260), c)
	for i in 4:
		_canvas.draw_colored_polygon(PackedVector2Array([Vector2(off + 40 + i * 18, base - 170), Vector2(off + 46 + i * 18, base - 192), Vector2(off + 52 + i * 18, base - 170)]), c)
	_canvas.draw_rect(Rect2(off + 103, base - 170, 1, 260), rim)
	# torre do relogio
	var tx := off + 540
	_canvas.draw_rect(Rect2(tx, base - 220, 40, 300), c)
	_canvas.draw_rect(Rect2(tx - 4, base - 160, 48, 8), c)
	_canvas.draw_colored_polygon(PackedVector2Array([Vector2(tx - 4, base - 220), Vector2(tx + 20, base - 280), Vector2(tx + 44, base - 220)]), c)
	_canvas.draw_rect(Rect2(tx + 19, base - 296, 2, 18), c)
	_canvas.draw_circle(Vector2(tx + 20, base - 192), 12, Color(1.0, 0.9, 0.6))
	_canvas.draw_line(Vector2(tx + 20, base - 192), Vector2(tx + 20, base - 201), c, 2)
	_canvas.draw_line(Vector2(tx + 20, base - 192), Vector2(tx + 26, base - 190), c, 2)
	_canvas.draw_rect(Rect2(tx, base - 220, 1, 300), rim)
	_haze(H - 90, 90, Color(0.95, 0.6, 0.3, 0.3))
