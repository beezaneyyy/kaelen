extends Enemy
## Rato de mina: patrulha plataformas e vira em paredes e beiradas.

const SPEED := 75.0
const GRAVITY := 1400.0
var dir := -1


func _setup() -> void:
	max_hp = 2
	hp = max_hp
	body_size = Vector2(32, 20)


func _physics_process(delta: float) -> void:
	velocity.y = minf(velocity.y + GRAVITY * delta, 900.0)
	if is_on_floor():
		velocity.x = move_toward(velocity.x, dir * SPEED, 600.0 * delta)
		if is_on_wall() or not _ground_ahead():
			dir = -dir
			velocity.x = dir * SPEED
	move_and_slide()


func _ground_ahead() -> bool:
	var from := global_position + Vector2(dir * 16, -4)
	var q := PhysicsRayQueryParameters2D.create(from, from + Vector2(0, 24), 1 | 32)
	return not get_world_2d().direct_space_state.intersect_ray(q).is_empty()


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(dir, 1))
	var fur := flash_color(Color(0.36, 0.3, 0.29))
	var fur_dark := flash_color(Color(0.22, 0.18, 0.18))
	var pink := Color(0.75, 0.48, 0.45)
	var step := sin(anim_t * 18.0) * 3.0
	# cauda
	var tail := PackedVector2Array()
	for k in 6:
		tail.append(Vector2(-14 - k * 4, -6 - k * 1.5 + sin(anim_t * 6.0 + k * 0.8) * (k * 0.8)))
	draw_polyline(tail, Art.OUTLINE, 5.0)
	draw_polyline(tail, pink, 2.0)
	# patas
	for lx in [-8.0, 8.0]:
		var s2: float = step if lx > 0 else -step
		Art.limb(self, Vector2(lx, -6), Vector2(lx + s2, 0), 2.0, fur_dark)
	# corpo
	Art.poly(self, PackedVector2Array([Vector2(-16, -4), Vector2(-14, -14), Vector2(-4, -19), Vector2(8, -18), Vector2(16, -12), Vector2(22, -6), Vector2(14, -2), Vector2(-10, -2)]), fur)
	draw_colored_polygon(PackedVector2Array([Vector2(-12, -14), Vector2(-4, -18), Vector2(6, -17), Vector2(-2, -14)]), fur.lightened(0.15))
	# pelo eriçado
	for k in 4:
		draw_rect(Rect2(-10 + k * 5, -20 - (k % 2) * 2, 2, 3), fur_dark)
	# orelha, olho, focinho, dentes
	Art.circle(self, Vector2(8, -18), 3.5, pink)
	draw_rect(Rect2(13, -14, 3, 3), Color(1.0, 0.15, 0.1))
	draw_rect(Rect2(14, -14, 1, 1), Color(1, 0.8, 0.7))
	draw_rect(Rect2(21, -8, 3, 3), pink)
	draw_rect(Rect2(17, -4, 2, 3), Color(0.95, 0.9, 0.7))
