extends Node2D
## Cortina de fumaca toxica: bloqueia e fere Kaelen, a menos que o ESCUDO
## de fumaca esteja ativo (camada 5 de colisao).

var rect := Rect2()
var _t := 0.0
var _area: DamageArea


func setup(r: Rect2) -> void:
	rect = r
	var body := StaticBody2D.new()
	body.collision_layer = 16
	var cs := CollisionShape2D.new()
	var s := RectangleShape2D.new()
	s.size = r.size
	cs.shape = s
	cs.position = r.get_center()
	body.add_child(cs)
	add_child(body)
	_area = DamageArea.make_rect(r.size + Vector2(10, 0), r.get_center(), 10)
	add_child(_area)
	var p := CPUParticles2D.new()
	p.amount = 70
	p.lifetime = 2.5
	p.preprocess = 2.5
	p.position = r.get_center()
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = r.size / 2.0
	p.direction = Vector2.UP
	p.spread = 40.0
	p.initial_velocity_min = 10.0
	p.initial_velocity_max = 35.0
	p.gravity = Vector2.ZERO
	p.scale_amount_min = 3.0
	p.scale_amount_max = 6.0
	Art.style_particles(p, false)
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
	ramp.colors = PackedColorArray([Color(0.3, 0.38, 0.22, 0.0), Color(0.3, 0.38, 0.22, 0.6), Color(0.15, 0.18, 0.12, 0.0)])
	p.color_ramp = ramp
	p.z_index = 7
	add_child(p)


func _ready() -> void:
	# Mesmo durante o escudo a area so causa dano se o escudo estiver desligado
	_area.active = true


func _physics_process(_delta: float) -> void:
	var player = get_tree().get_first_node_in_group("player")
	if player:
		_area.active = player.shield_timer <= 0.0


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var a := 0.5 + 0.08 * sin(_t * 2.0)
	draw_rect(rect, Color(0.16, 0.2, 0.12, a))
	draw_rect(rect.grow_individual(-6, 0, -6, 0), Color(0.22, 0.28, 0.15, a * 0.6))
	for i in 7:
		var y := rect.position.y + fmod(_t * 22.0 + i * rect.size.y / 7.0, rect.size.y)
		var r := 16.0 + 6.0 * sin(_t + i)
		draw_circle(Vector2(rect.get_center().x + sin(_t * 0.8 + i) * 14.0, y), r, Color(0.3, 0.38, 0.2, 0.3))
	# bolhas tóxicas
	for i in 5:
		var py := rect.end.y - fmod(_t * 40.0 + i * 67.0, rect.size.y)
		draw_rect(Rect2(rect.get_center().x - 20 + i * 10, py, 4, 4), Color(0.6, 0.85, 0.3, 0.7))
