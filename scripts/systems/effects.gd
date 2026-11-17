class_name Effects
## Efeitos visuais com particulas pixeladas e brilhos aditivos.


static func burst(parent: Node, pos: Vector2, color: Color, amount := 14, speed := 180.0, lifetime := 0.5) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = amount
	p.lifetime = lifetime
	p.direction = Vector2.UP
	p.spread = 180.0
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	p.damping_min = speed * 0.6
	p.damping_max = speed * 1.2
	p.gravity = Vector2(0, 300)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.1
	p.color = color
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.6, 1.0])
	ramp.colors = PackedColorArray([Color(1.4, 1.3, 1.1, 1), Color(1, 1, 1, 0.9), Color(0.6, 0.6, 0.6, 0)])
	p.color_ramp = ramp
	Art.style_particles(p, true)
	p.z_index = 20
	p.position = pos
	parent.add_child(p)
	p.emitting = true
	var flash := Art.glow(24.0 + amount, color, 0.8)
	flash.position = pos
	parent.add_child(flash)
	var tw := flash.create_tween()
	tw.tween_property(flash, "modulate:a", 0.0, 0.25)
	tw.tween_callback(flash.queue_free)
	p.get_tree().create_timer(lifetime + 0.3, false).timeout.connect(p.queue_free)


static func smoke_puff(parent: Node, pos: Vector2, amount := 10, size := 8.0) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.explosiveness = 0.8
	p.amount = amount
	p.lifetime = 0.9
	p.direction = Vector2.UP
	p.spread = 70.0
	p.initial_velocity_min = 20.0
	p.initial_velocity_max = 70.0
	p.gravity = Vector2(0, -40)
	p.scale_amount_min = size * 0.25
	p.scale_amount_max = size * 0.45
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0.5))
	curve.add_point(Vector2(1, 1))
	p.scale_amount_curve = curve
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.32, 0.3, 0.3, 0.75))
	ramp.set_color(1, Color(0.16, 0.15, 0.15, 0.0))
	p.color_ramp = ramp
	Art.style_particles(p, false)
	p.z_index = 15
	p.position = pos
	parent.add_child(p)
	p.emitting = true
	p.get_tree().create_timer(1.3, false).timeout.connect(p.queue_free)


static func make_light(energy := 1.0, scale := 3.0, color := Color(1.0, 0.6, 0.25)) -> PointLight2D:
	var l := PointLight2D.new()
	l.texture = Art.soft_circle()
	l.color = color
	l.energy = energy
	l.texture_scale = scale * 2.0
	return l
