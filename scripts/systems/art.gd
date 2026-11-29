class_name Art
## Direcao de arte: texturas geradas proceduralmente (pixel art), brilhos
## aditivos, fontes e utilitarios de desenho com contorno.
##
## O mundo e renderizado em 640x360 (metade da resolucao) e ampliado 2x com
## filtro "nearest", entao 1 pixel da arte = 2 unidades do mundo.

const PX := 2.0  # tamanho de um "pixel" de arte em unidades do mundo
const OUTLINE := Color(0.05, 0.035, 0.03)

static var _cache := {}


# ------------------------------------------------------------ fontes

static func title_font() -> Font:
	if not _cache.has("font_title"):
		var f := SystemFont.new()
		f.font_names = PackedStringArray(["Georgia", "Noto Serif", "DejaVu Serif", "Liberation Serif", "Times New Roman", "serif"])
		f.font_weight = 700
		_cache["font_title"] = f
	return _cache["font_title"]


static func italic_font() -> Font:
	if not _cache.has("font_italic"):
		var f := SystemFont.new()
		f.font_names = PackedStringArray(["Georgia", "Noto Serif", "DejaVu Serif", "Liberation Serif", "Times New Roman", "serif"])
		f.font_italic = true
		_cache["font_italic"] = f
	return _cache["font_italic"]


static func body_font() -> Font:
	if not _cache.has("font_body"):
		var f := SystemFont.new()
		f.font_names = PackedStringArray(["Georgia", "Noto Serif", "DejaVu Serif", "Liberation Serif", "Times New Roman", "serif"])
		_cache["font_body"] = f
	return _cache["font_body"]


# ------------------------------------------------------------ texturas basicas

static func soft_circle() -> Texture2D:
	if not _cache.has("soft"):
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.45), Color(1, 1, 1, 0)])
		var t := GradientTexture2D.new()
		t.gradient = g
		t.width = 64
		t.height = 64
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		_cache["soft"] = t
	return _cache["soft"]


## Pequeno disco pixelado para particulas (fumaca, brasas).
static func dot() -> Texture2D:
	if not _cache.has("dot"):
		var img := Image.create(6, 6, false, Image.FORMAT_RGBA8)
		for y in 6:
			for x in 6:
				var d := Vector2(x - 2.5, y - 2.5).length()
				if d < 2.2:
					img.set_pixel(x, y, Color(1, 1, 1, 1))
				elif d < 3.0:
					img.set_pixel(x, y, Color(1, 1, 1, 0.5))
		_cache["dot"] = ImageTexture.create_from_image(img)
	return _cache["dot"]


static func add_material() -> CanvasItemMaterial:
	if not _cache.has("add"):
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		_cache["add"] = m
	return _cache["add"]


## Brilho aditivo (halo) — usado em fogo, lampioes, olhos, nucleos.
static func glow(radius: float, color: Color, energy := 1.0) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = soft_circle()
	s.material = add_material()
	s.modulate = Color(color.r * energy, color.g * energy, color.b * energy, color.a)
	s.scale = Vector2.ONE * (radius * 2.0 / 64.0)
	s.z_index = 30
	return s


## Retrato pixel art (assets/sprites) para telas em resolucao cheia,
## ancorado no canto inferior esquerdo em `pos`, ampliado `zoom` vezes.
static func portrait(sprite_name: String, pos: Vector2, zoom := 3.0, mirror := false) -> TextureRect:
	var r := TextureRect.new()
	r.texture = load("res://assets/sprites/%s.png" % sprite_name)
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.flip_h = mirror
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.size = r.texture.get_size() * zoom
	r.position = pos - Vector2(0, r.size.y)
	return r


static func vignette() -> Texture2D:
	if not _cache.has("vignette"):
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
		g.colors = PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0.0), Color(0.02, 0.0, 0.0, 0.35)])
		var t := GradientTexture2D.new()
		t.gradient = g
		t.width = 128
		t.height = 72
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.05, 0.5)
		_cache["vignette"] = t
	return _cache["vignette"]


# ------------------------------------------------------------ tiles (16x16 px)

static func _hash(x: int, y: int, s: int) -> float:
	var h := (x * 374761393 + y * 668265263 + s * 2147483647) & 0x7fffffff
	h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff
	return float(h % 1000) / 1000.0


static func _shade(c: Color, f: float) -> Color:
	return c.lightened(f) if f > 0.0 else c.darkened(-f)


## Retorna a textura de um tile. variant: 0 interior, 1 superficie (topo exposto).
static func tile(theme_id: int, variant: int, seed_value: int) -> Texture2D:
	var key := "tile_%d_%d_%d" % [theme_id, variant, seed_value % 4]
	if _cache.has(key):
		return _cache[key]
	var s := seed_value % 4
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	match theme_id:
		0: _tile_rock(img, variant, s)
		1: _tile_metal(img, variant, s)
		2: _tile_brick(img, variant, s)
		_: _tile_stone(img, variant, s)
	var t := ImageTexture.create_from_image(img)
	_cache[key] = t
	return t


@warning_ignore("integer_division")
static func _tile_rock(img: Image, variant: int, s: int) -> void:
	var base := Color(0.34, 0.25, 0.2)
	for y in 16:
		for x in 16:
			var n := _hash(x / 3, y / 3, s) * 0.5 + _hash(x, y, s + 7) * 0.5
			var c := _shade(base, (n - 0.5) * 0.35)
			# veio de carvao
			if s % 2 == 0 and absf(float(y) - (5.0 + s * 3.0) - sin(x * 0.5 + s * 2.0) * 1.5) < 1.0 and x > 2 + s and x < 13:
				c = Color(0.12, 0.1, 0.12)
				if _hash(x, y, s + 3) > 0.8:
					c = Color(0.35, 0.33, 0.4)  # brilho do carvao
			img.set_pixel(x, y, c)
	if _hash(s, 1, 9) > 0.5:
		var bx := 3 + s * 2
		img.set_pixel(bx, 12, Color(0.9, 0.45, 0.12))  # brasa incrustada
	if variant == 1:
		for x in 16:
			var h := 2 + int(_hash(x, 0, s) * 2.0)
			for y in h:
				img.set_pixel(x, y, Color(0.78, 0.55, 0.32) if y == 0 else Color(0.55, 0.38, 0.24))
			img.set_pixel(x, h, Color(0.18, 0.12, 0.09))


@warning_ignore("integer_division")
static func _tile_metal(img: Image, variant: int, s: int) -> void:
	var base := Color(0.42, 0.41, 0.43)
	for y in 16:
		for x in 16:
			var c := base
			var n := _hash(x, y, s)
			c = _shade(c, (n - 0.5) * 0.08)
			if x == 0 or y == 0:
				c = base.lightened(0.18)
			elif x == 15 or y == 15:
				c = base.darkened(0.45)
			# manchas de ferrugem escorrendo
			var rx := 4 + s * 3
			if s == 2 and absi(x - rx) <= 1 and y > 3 and _hash(x, y / 2, s + 5) > 0.35:
				c = c.lerp(Color(0.5, 0.24, 0.1), 0.6)
			img.set_pixel(x, y, c)
	for p in [Vector2i(2, 2), Vector2i(13, 2), Vector2i(2, 13), Vector2i(13, 13)]:
		img.set_pixel(p.x, p.y, Color(0.55, 0.53, 0.5))
		img.set_pixel(p.x + 1, p.y + 1, Color(0.08, 0.08, 0.08))
	if variant == 1:
		for x in 16:
			var stripe := ((x + 0) / 4) % 2 == 0
			img.set_pixel(x, 0, Color(0.95, 0.72, 0.15) if stripe else Color(0.1, 0.09, 0.08))
			img.set_pixel(x, 1, Color(0.75, 0.55, 0.1) if stripe else Color(0.07, 0.06, 0.05))
			img.set_pixel(x, 2, Color(0.06, 0.05, 0.05))


@warning_ignore("integer_division")
static func _tile_brick(img: Image, variant: int, s: int) -> void:
	var mortar := Color(0.3, 0.2, 0.17)
	for y in 16:
		for x in 16:
			var row := y / 4
			var off := 4 if row % 2 == 1 else 0
			var bx := (x + off) % 8
			var c: Color
			if y % 4 == 3 or bx == 7:
				c = mortar
			else:
				var bid := (x + off) / 8 + row * 3 + s * 11
				var tone := _hash(bid, row, s) - 0.5
				c = _shade(Color(0.58, 0.28, 0.2), tone * 0.25)
				if y % 4 == 0:
					c = c.lightened(0.1)
				# fuligem
				c = c.lerp(Color(0.15, 0.1, 0.1), _hash(x, y, s + 2) * 0.15)
			img.set_pixel(x, y, c)
	if variant == 1:
		for x in 16:
			img.set_pixel(x, 0, Color(0.72, 0.72, 0.78))
			img.set_pixel(x, 1, Color(0.48, 0.48, 0.55))
			img.set_pixel(x, 2, Color(0.48, 0.48, 0.55) if x % 5 != 0 else Color(0.3, 0.3, 0.36))
			img.set_pixel(x, 3, Color(0.07, 0.06, 0.07))


@warning_ignore("integer_division")
static func _tile_stone(img: Image, variant: int, s: int) -> void:
	for y in 16:
		for x in 16:
			var c := Color(0.6, 0.54, 0.46)
			c = _shade(c, (_hash(x / 2, y / 2, s) - 0.5) * 0.12)
			if y == 7 or (y < 7 and x == 0) or (y > 7 and x == 8):
				c = Color(0.2, 0.17, 0.14)
			elif y == 8 or (y < 7 and x == 1) or (y > 8 and x == 9):
				c = c.lightened(0.15)
			img.set_pixel(x, y, c)
	if variant == 1:
		for x in 16:
			img.set_pixel(x, 0, Color(0.68, 0.6, 0.5))
			img.set_pixel(x, 1, Color(0.55, 0.48, 0.4))
			img.set_pixel(x, 2, Color(0.2, 0.17, 0.14))


# ------------------------------------------------------------ desenho

## Poligono preenchido com contorno escuro de 1 pixel de arte.
static func poly(ci: CanvasItem, pts: PackedVector2Array, fill: Color, outline := OUTLINE) -> void:
	ci.draw_colored_polygon(pts, fill)
	var closed := pts.duplicate()
	closed.append(pts[0])
	ci.draw_polyline(closed, outline, PX)


static func rect(ci: CanvasItem, r: Rect2, fill: Color, outline := OUTLINE) -> void:
	ci.draw_rect(r, fill)
	ci.draw_rect(r, outline, false, PX)


static func circle(ci: CanvasItem, center: Vector2, radius: float, fill: Color, outline := OUTLINE) -> void:
	ci.draw_circle(center, radius + PX, outline)
	ci.draw_circle(center, radius, fill)


## Configura particulas com textura de pixel (evita quadrados chapados).
static func style_particles(p: CPUParticles2D, additive := false) -> void:
	p.texture = dot()
	if additive:
		p.material = add_material()


## Membro (braco/perna) com contorno.
static func limb(ci: CanvasItem, a: Vector2, b: Vector2, w: float, col: Color) -> void:
	ci.draw_line(a, b, OUTLINE, w + 4.0)
	ci.draw_line(a, b, col, w)


## Retangulo com sombreamento cilindrico (luz a esquerda), contornado.
static func cylinder(ci: CanvasItem, r: Rect2, col: Color, horizontal := false) -> void:
	ci.draw_rect(r.grow(PX), OUTLINE)
	var bands := [0.25, 0.1, 0.0, -0.15, -0.35]
	var n := bands.size()
	for i in n:
		var c := col.lightened(bands[i]) if bands[i] > 0.0 else col.darkened(-bands[i])
		if horizontal:
			var h := r.size.y / n
			ci.draw_rect(Rect2(r.position.x, r.position.y + i * h, r.size.x, h + 0.5), c)
		else:
			var w := r.size.x / n
			ci.draw_rect(Rect2(r.position.x + i * w, r.position.y, w + 0.5, r.size.y), c)


static func rivets(ci: CanvasItem, from: Vector2, to: Vector2, count: int, col := Color(0.85, 0.65, 0.3)) -> void:
	for i in count:
		var p := from.lerp(to, float(i) / maxf(count - 1, 1))
		ci.draw_rect(Rect2(p - Vector2(1, 1), Vector2(2, 2)), col)


static func puff(ci: CanvasItem, origin: Vector2, t: float, count := 4, spread := 1.0, col := Color(0.25, 0.22, 0.22)) -> void:
	for k in count:
		var pt := fmod(t * 0.9 + k / float(count), 1.0)
		var pos := origin + Vector2(pt * 18.0 * spread + sin(pt * 7.0 + k) * 3.0, -pt * 46.0)
		ci.draw_circle(pos, 3.0 + pt * 9.0, Color(col, 0.6 * (1.0 - pt)))
