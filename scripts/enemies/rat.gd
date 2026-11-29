extends Enemy
## Inimigo terrestre: patrulha plataformas e vira em paredes e beiradas.
## Visual conforme a fase: rato gigante, minerador, operario ou infectado.

const GRAVITY := 1400.0
var dir := -1
var speed := 75.0


func _setup() -> void:
	if skin == "":
		skin = "enemy_rato"
	if skin == "enemy_rato":
		max_hp = 2
		body_size = Vector2(32, 20)
	else:
		# humanoides: mais altos, lentos e resistentes
		max_hp = 3
		body_size = Vector2(22, 50)
		speed = 55.0


func _physics_process(delta: float) -> void:
	velocity.y = minf(velocity.y + GRAVITY * delta, 900.0)
	if is_on_floor():
		velocity.x = move_toward(velocity.x, dir * speed, 600.0 * delta)
		if is_on_wall() or not _ground_ahead():
			dir = -dir
			velocity.x = dir * speed
	move_and_slide()


func _ground_ahead() -> bool:
	var from := global_position + Vector2(dir * 16, -4)
	var q := PhysicsRayQueryParameters2D.create(from, from + Vector2(0, 24), 1 | 32)
	return not get_world_2d().direct_space_state.intersect_ray(q).is_empty()


func _draw() -> void:
	var stride := 18.0 if skin == "enemy_rato" else 10.0
	var bob := -roundf(absf(sin(anim_t * stride)) * 1.0) * 2.0
	var tilt := sin(anim_t * stride) * (0.04 if skin == "enemy_rato" else 0.07)
	sprite.pose(dir, Vector2(0, bob), tilt)
