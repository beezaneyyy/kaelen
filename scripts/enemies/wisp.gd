extends Enemy
## Inimigo flutuante (mulher contaminada / cultista): vaga como fumaca e
## persegue Kaelen quando ele se aproxima.
## Atravessa paredes (fumaca nao colide).

const SPEED := 95.0
var home := Vector2.ZERO
var chasing := false
var _glow: Sprite2D


func _setup() -> void:
	if skin == "":
		skin = "enemy_mulher"
	max_hp = 2
	body_size = Vector2(24, 46)
	collision_mask = 0
	home = global_position
	_glow = Art.glow(18.0, Palette.EMBER, 0.9)
	_glow.position = Vector2(0, -50)
	add_child(_glow)


func _physics_process(delta: float) -> void:
	var p := player_node()
	var target := home + Vector2(sin(anim_t * 1.3) * 40.0, sin(anim_t * 2.1) * 16.0)
	if p and not p.dead:
		var d := p.global_position.distance_to(global_position)
		if d < 280.0:
			chasing = true
		elif d > 480.0:
			chasing = false
		if chasing:
			target = p.global_position + Vector2(0, -26)
	var desired := (target - global_position).limit_length(SPEED * (1.0 if chasing else 0.7))
	if (target - global_position).length() < 4.0:
		desired = Vector2.ZERO
	velocity = velocity.lerp(desired, clampf(3.0 * delta, 0.0, 1.0))
	move_and_slide()


func take_damage(amount: int, from_pos: Vector2, kind := "normal") -> void:
	super.take_damage(amount, from_pos, kind)
	velocity = (global_position - from_pos).normalized() * 260.0


func _draw() -> void:
	var eye := Color(1.0, 0.6, 0.2) if not chasing else Color(1.0, 0.3, 0.12)
	_glow.modulate = Color(eye.r, eye.g, eye.b, 0.9)
	var face := -1 if velocity.x < -5.0 else 1
	var hover := roundf(sin(anim_t * 2.5) * 2.0) * 2.0
	sprite.pose(face, Vector2(0, hover - 8.0), sin(anim_t * 1.7) * 0.05)
	sprite.modulate.a = 0.85
	# rastro de fumaca sob o corpo (ela nao toca o chao)
	for k in 3:
		var pts := PackedVector2Array()
		for j in 5:
			pts.append(Vector2(-10 + k * 10 + sin(anim_t * 5.0 + j + k) * 4.0, -10 + hover + j * 5))
		draw_polyline(pts, Color(0.16, 0.12, 0.12, 0.6), 5.0 - k)
	for k in 3:
		var o := Vector2(sin(anim_t * 4.0 + k * 1.6) * 8.0, -8 + cos(anim_t * 3.0 + k) * 4.0)
		draw_circle(o, 12.0 - k * 2.0, Color(0.2, 0.15, 0.14, 0.3))
