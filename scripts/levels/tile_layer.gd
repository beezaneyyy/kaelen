extends Node2D
## Desenha os blocos do cenario com texturas de pixel art, sombreamento por
## profundidade, bordas e pequenos objetos decorativos.

const TILE := 32
var map: Array = []
var theme_id := 0
var _solid := {}


func setup(m: Array, theme: int) -> void:
	map = m
	theme_id = theme
	for y in map.size():
		var row: String = map[y]
		for x in row.length():
			if row[x] == "#" or row[x] == "=":
				_solid[Vector2i(x, y)] = row[x]
	z_index = 0


func _is(x: int, y: int, c := "#") -> bool:
	return _solid.get(Vector2i(x, y), "") == c


func _depth(x: int, y: int) -> int:
	var d := 0
	while d < 5 and _is(x, y - d - 1):
		d += 1
	return d


func _draw() -> void:
	# 1) decoracao atras dos blocos
	for key in _solid:
		var cell: Vector2i = key
		if _solid[cell] == "#" and not _is(cell.x, cell.y - 1) and not _is(cell.x, cell.y - 1, "="):
			_draw_prop(cell)
	# 2) blocos
	for key in _solid:
		var cell: Vector2i = key
		var r := Rect2(cell.x * TILE, cell.y * TILE, TILE, TILE)
		if _solid[cell] == "=":
			_draw_girder(r)
			continue
		var depth := _depth(cell.x, cell.y)
		var tex := Art.tile(theme_id, 1 if depth == 0 else 0, absi(cell.x * 7 + cell.y * 13))
		draw_texture_rect(tex, r, false, Color(1, 1, 1).darkened(minf(depth * 0.08, 0.3)))
		# bordas laterais expostas
		if not _is(cell.x - 1, cell.y):
			draw_rect(Rect2(r.position, Vector2(2, TILE)), Color(1, 1, 1, 0.2))
		if not _is(cell.x + 1, cell.y):
			draw_rect(Rect2(r.position + Vector2(TILE - 2, 0), Vector2(2, TILE)), Color(0, 0, 0, 0.35))
		# borda inferior exposta (teto)
		if not _is(cell.x, cell.y + 1):
			draw_rect(Rect2(r.position + Vector2(0, TILE - 4), Vector2(TILE, 4)), Color(0, 0, 0, 0.5))
			if theme_id == 0 and (cell.x * 31 + cell.y) % 5 == 0:
				# estalactite
				draw_colored_polygon(PackedVector2Array([r.position + Vector2(8, TILE), r.position + Vector2(16, TILE + 14), r.position + Vector2(22, TILE)]), Color(0.13, 0.09, 0.08))


func _draw_girder(r: Rect2) -> void:
	var p := r.position
	draw_rect(Rect2(p, Vector2(TILE, 12)), Color(0.05, 0.035, 0.03))
	draw_rect(Rect2(p + Vector2(0, 2), Vector2(TILE, 8)), Color(0.5, 0.24, 0.1))
	draw_rect(Rect2(p + Vector2(0, 2), Vector2(TILE, 2)), Color(0.72, 0.4, 0.18))
	for i in 2:
		var x := p.x + i * 16
		draw_line(Vector2(x + 2, p.y + 10), Vector2(x + 8, p.y + 4), Color(0.25, 0.11, 0.05), 2)
		draw_line(Vector2(x + 8, p.y + 4), Vector2(x + 14, p.y + 10), Color(0.25, 0.11, 0.05), 2)
	draw_rect(Rect2(p + Vector2(2, 4), Vector2(2, 2)), Color(0.95, 0.75, 0.3))
	# correntes de suspensao
	if not _is(int(r.position.x / TILE) - 1, int(r.position.y / TILE), "="):
		draw_line(p + Vector2(4, 0), p + Vector2(4, -60), Color(0.12, 0.1, 0.09), 2)


func _draw_prop(cell: Vector2i) -> void:
	var h := absi(cell.x * 92821 + cell.y * 68917) % 100
	if h > 22:
		return
	var base := Vector2(cell.x * TILE + 16, cell.y * TILE)
	match theme_id:
		0:
			if h < 8:  # pilha de carvao
				for i in 5:
					var o := Vector2((i - 2) * 6, -4 - (2 - absi(i - 2)) * 4)
					draw_circle(base + o, 6, Color(0.07, 0.06, 0.07))
					draw_rect(Rect2(base + o + Vector2(-2, -4), Vector2(2, 2)), Color(0.4, 0.38, 0.45))
			elif h < 15:  # escora de madeira
				draw_rect(Rect2(base + Vector2(-4, -64), Vector2(8, 64)), Color(0.1, 0.06, 0.04))
				draw_rect(Rect2(base + Vector2(-2, -64), Vector2(4, 64)), Color(0.32, 0.2, 0.1))
				draw_rect(Rect2(base + Vector2(-14, -66), Vector2(28, 6)), Color(0.32, 0.2, 0.1))
			else:  # cristal de carvao incandescente
				draw_colored_polygon(PackedVector2Array([base + Vector2(-6, 0), base + Vector2(-2, -14), base + Vector2(2, -4), base + Vector2(6, -10), base + Vector2(8, 0)]), Color(0.75, 0.3, 0.08))
		1:
			if h < 10:  # barril
				Art.rect(self, Rect2(base + Vector2(-10, -26), Vector2(20, 26)), Color(0.4, 0.2, 0.08))
				draw_rect(Rect2(base + Vector2(-10, -20), Vector2(20, 2)), Color(0.55, 0.55, 0.55))
				draw_rect(Rect2(base + Vector2(-10, -8), Vector2(20, 2)), Color(0.55, 0.55, 0.55))
				draw_rect(Rect2(base + Vector2(-6, -24), Vector2(4, 20)), Color(0.6, 0.3, 0.12))
			else:  # cano vertical
				draw_rect(Rect2(base + Vector2(-6, -90), Vector2(12, 90)), Color(0.06, 0.05, 0.05))
				draw_rect(Rect2(base + Vector2(-4, -90), Vector2(8, 90)), Color(0.35, 0.3, 0.27))
				draw_rect(Rect2(base + Vector2(-4, -90), Vector2(2, 90)), Color(0.55, 0.5, 0.45))
				draw_rect(Rect2(base + Vector2(-8, -50), Vector2(16, 6)), Color(0.5, 0.25, 0.1))
		2:
			if h < 12:  # chamine
				Art.rect(self, Rect2(base + Vector2(-10, -40), Vector2(20, 40)), Color(0.4, 0.17, 0.11))
				draw_rect(Rect2(base + Vector2(-12, -44), Vector2(24, 6)), Color(0.25, 0.24, 0.27))
				draw_rect(Rect2(base + Vector2(-6, -46), Vector2(4, 4)), Color(0.15, 0.12, 0.12))
			else:  # antena / cata-vento
				draw_line(base, base + Vector2(0, -50), Color(0.12, 0.1, 0.1), 2)
				draw_line(base + Vector2(-8, -44), base + Vector2(8, -44), Color(0.12, 0.1, 0.1), 2)
		3:
			if h < 12:  # balaustre
				for i in 3:
					Art.rect(self, Rect2(base + Vector2(-14 + i * 10, -18), Vector2(6, 18)), Color(0.5, 0.45, 0.38))
				draw_rect(Rect2(base + Vector2(-16, -22), Vector2(32, 4)), Color(0.6, 0.54, 0.46))
