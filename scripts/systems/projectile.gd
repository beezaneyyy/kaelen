class_name Projectile
extends Area2D
## Projetil generico usado por inimigos e chefes (bolas de fogo, vapor,
## orbes de fumaca, ondas de choque, fuligem).

var velocity := Vector2.ZERO
var gravity_force := 0.0
var damage := 10
var radius := 9.0
var color := Palette.EMBER
var lifetime := 5.0
var hits_world := true
var style := "orb"  # orb, wave, steam, smoke, soot
var homing_target: Node2D = null
var homing_time := 0.0
var homing_strength := 2.5
var _t := 0.0


func _ready() -> void:
	add_to_group("hostile")
	collision_layer = 0
	collision_mask = 2 | (1 if hits_world else 0)
	var cs := CollisionShape2D.new()
	if style == "wave":
		var r := RectangleShape2D.new()
		r.size = Vector2(26, 34)
		cs.shape = r
		cs.position = Vector2(0, -17)
	else:
		var c := CircleShape2D.new()
		c.radius = radius
		cs.shape = c
	add_child(cs)
	body_entered.connect(_on_body_entered)
	z_index = 6
	var gcol := color
	if style == "smoke":
		gcol = Color(0.75, 0.3, 1.0)
	elif style == "steam" or style == "soot":
		gcol = Color(0.6, 0.55, 0.5)
	var g := Art.glow(radius * 3.2, gcol, 0.55 if style in ["steam", "soot"] else 1.0)
	if style == "wave":
		g.position = Vector2(0, -16)
	add_child(g)


func _physics_process(delta: float) -> void:
	_t += delta
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()
		return
	if homing_time > 0.0 and is_instance_valid(homing_target):
		homing_time -= delta
		var to := (homing_target.global_position + Vector2(0, -24) - global_position).normalized()
		velocity = velocity.lerp(to * velocity.length(), clampf(homing_strength * delta, 0.0, 1.0))
	velocity.y += gravity_force * delta
	position += velocity * delta
	queue_redraw()


func _on_body_entered(body: Node) -> void:
	if body.is_in_group("player"):
		body.take_damage(damage, global_position - velocity.normalized() * 30.0)
		_pop()
	elif hits_world:
		_pop()


func _pop() -> void:
	Effects.burst(get_parent(), global_position, color, 10, 140.0)
	queue_free()


func _draw() -> void:
	match style:
		"wave":
			var h := 34.0 + sin(_t * 30.0) * 3.0
			draw_rect(Rect2(-14, -h - 2, 28, h + 2), Art.OUTLINE)
			draw_rect(Rect2(-12, -h, 24, h), Color(color, 0.7))
			draw_rect(Rect2(-7, -h * 0.8, 14, h * 0.8), color.lightened(0.3))
			draw_rect(Rect2(-3, -h * 0.6, 6, h * 0.6), Color(1, 1, 0.9))
		"steam":
			for i in 4:
				var off := Vector2(-velocity.x * 0.03 * i, sin(_t * 20.0 + i) * 2.0)
				var sc := Color(0.95, 0.95, 0.92) if color == Palette.EMBER else color
				draw_circle(off, radius * (1.0 - i * 0.18), Color(sc.lightened(i * 0.15), 0.75 - i * 0.15))
		"smoke":
			Art.circle(self, Vector2.ZERO, radius, Color(0.2, 0.17, 0.22))
			draw_circle(Vector2(-3, -3), radius * 0.4, Color(0.32, 0.28, 0.35))
			draw_circle(Vector2(sin(_t * 9.0), cos(_t * 9.0)) * 3.0, radius * 0.4, Color(0.9, 0.5, 1.0))
		"soot":
			Art.circle(self, Vector2.ZERO, radius, Color(0.12, 0.1, 0.09))
			draw_rect(Rect2(-3, -3, 3, 3), Palette.EMBER)
		_:
			draw_circle(Vector2.ZERO, radius + 2.0, Color(0.6, 0.15, 0.05))
			draw_circle(Vector2.ZERO, radius, color)
			draw_circle(Vector2(-1, -1), radius * 0.55, Color(1, 0.95, 0.7))
