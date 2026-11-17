extends CanvasLayer
## Camada de atmosfera na frente do cenario: brasas/fuligem flutuando,
## neblina baixa e vinheta escura nas bordas (coordenadas 640x360).

var theme_id := 0


func _ready() -> void:
	layer = 2
	var embers := CPUParticles2D.new()
	embers.amount = 50
	embers.lifetime = 6.0
	embers.preprocess = 6.0
	embers.position = Vector2(320, 380)
	embers.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	embers.emission_rect_extents = Vector2(360, 10)
	embers.direction = Vector2(0.3, -1)
	embers.spread = 25.0
	embers.gravity = Vector2.ZERO
	embers.initial_velocity_min = 12.0
	embers.initial_velocity_max = 40.0
	embers.scale_amount_min = 0.18
	embers.scale_amount_max = 0.4
	embers.orbit_velocity_min = 0.0
	embers.angular_velocity_min = 0.0
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.2, 0.7, 1.0])
	if theme_id >= 2:
		embers.color = Color(0.55, 0.5, 0.48)
		ramp.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.6), Color(1, 1, 1, 0.4), Color(1, 1, 1, 0)])
		Art.style_particles(embers, false)
	else:
		embers.color = Color(1.0, 0.55, 0.2)
		ramp.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 0.6, 0.4, 0.8), Color(1, 1, 1, 0)])
		Art.style_particles(embers, true)
	embers.color_ramp = ramp
	add_child(embers)

	var vig := TextureRect.new()
	vig.texture = Art.vignette()
	vig.position = Vector2.ZERO
	vig.size = Vector2(640, 360)
	vig.stretch_mode = TextureRect.STRETCH_SCALE
	vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(vig)
