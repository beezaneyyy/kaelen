class_name Player
extends CharacterBody2D
## Kaelen: movimento, pulo, ataque com a foice mecanica e as tres habilidades
## (Dash / Impacto / Escudo). Desenhado com formas geometricas em _draw().
## A origem do no fica nos pes do personagem.

signal hp_changed(hp: int, max_hp: int)
signal died

const SPEED := 270.0
const ACCEL := 2400.0
const FRICTION := 2800.0
const GRAVITY := 1500.0
const JUMP_VELOCITY := -600.0
const MAX_FALL := 950.0
const COYOTE := 0.1
const JUMP_BUFFER := 0.12

const ATTACK_TIME := 0.28
const ATTACK_HIT_AT := 0.07
const ATTACK_COOLDOWN := 0.1
const ATTACK_DAMAGE := 1

const DASH_SPEED := 760.0
const DASH_TIME := 0.17
const DASH_COOLDOWN := 0.55
const IMPACT_TIME := 0.4
const IMPACT_COOLDOWN := 2.2
const IMPACT_DAMAGE := 4
const SHIELD_TIME := 3.0
const SHIELD_COOLDOWN := 8.0
const INVULN_TIME := 1.0

const MASK_WORLD := 1
const MASK_GRATES := 8
const MASK_SMOKE := 16
const MASK_ONE_WAY := 32

var max_hp := 100
var hp := 100
var facing := 1
var anim := "idle"
var anim_time := 0.0

var coyote_timer := 0.0
var jump_buffer := 0.0
var attack_timer := 0.0
var attack_cd := 0.0
var attack_hit_done := false
var dash_timer := 0.0
var dash_extra := 0.0
var dash_cd := 0.0
var air_dash_ready := true
var impact_timer := 0.0
var impact_done := true
var impact_cd := 0.0
var plunging := false
var shield_timer := 0.0
var shield_cd := 0.0
var shield_flash := 0.0
var invuln_timer := 0.0
var hurt_timer := 0.0
var dead := false
var control_locked := false

var respawn_point := Vector2.ZERO
var kill_y := 100000.0
var camera: Camera2D
var _shake := 0.0
var _body_shape: RectangleShape2D
var _trail: CPUParticles2D
var _shield_particles: CPUParticles2D
var _filter_glow: Sprite2D
const SCARF_POINTS := 6
var _scarf: PackedVector2Array = PackedVector2Array()
var _neck_local := Vector2(0, -36)


func _ready() -> void:
	add_to_group("player")
	collision_layer = 2
	collision_mask = MASK_WORLD | MASK_GRATES | MASK_SMOKE | MASK_ONE_WAY
	floor_snap_length = 6.0
	z_index = 5

	_body_shape = RectangleShape2D.new()
	_body_shape.size = Vector2(20, 44)
	var cs := CollisionShape2D.new()
	cs.shape = _body_shape
	cs.position = Vector2(0, -22)
	add_child(cs)

	camera = Camera2D.new()
	camera.position = Vector2(0, -60)
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 7.0
	camera.zoom = Vector2.ONE / PixelView.SHRINK
	add_child(camera)

	add_child(Effects.make_light(0.9, 4.0, Color(1.0, 0.7, 0.4)))

	_trail = CPUParticles2D.new()
	_trail.emitting = false
	_trail.amount = 30
	_trail.lifetime = 0.35
	_trail.position = Vector2(0, -22)
	_trail.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_trail.emission_rect_extents = Vector2(8, 18)
	_trail.gravity = Vector2(0, -60)
	_trail.scale_amount_min = 2.0
	_trail.scale_amount_max = 5.0
	_trail.color = Palette.EMBER
	_trail.local_coords = false
	_trail.scale_amount_min = 0.4
	_trail.scale_amount_max = 0.9
	Art.style_particles(_trail, true)
	add_child(_trail)

	_shield_particles = CPUParticles2D.new()
	_shield_particles.emitting = false
	_shield_particles.amount = 40
	_shield_particles.lifetime = 0.8
	_shield_particles.position = Vector2(0, -24)
	_shield_particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	_shield_particles.emission_sphere_radius = 34.0
	_shield_particles.gravity = Vector2(0, -30)
	_shield_particles.scale_amount_min = 4.0
	_shield_particles.scale_amount_max = 9.0
	_shield_particles.color = Color(0.55, 0.52, 0.6, 0.55)
	_shield_particles.scale_amount_min = 1.0
	_shield_particles.scale_amount_max = 2.2
	Art.style_particles(_shield_particles, false)
	add_child(_shield_particles)
	_filter_glow = Art.glow(7.0, Palette.EMBER, 0.6)
	add_child(_filter_glow)
	for i in SCARF_POINTS:
		_scarf.append(global_position + Vector2(-i * 5.0, -36.0))

	respawn_point = global_position
	hp_changed.emit(hp, max_hp)


# ------------------------------------------------------------------ fisica

func _physics_process(delta: float) -> void:
	if dead:
		velocity.y = minf(velocity.y + GRAVITY * delta, MAX_FALL)
		velocity.x = move_toward(velocity.x, 0.0, FRICTION * delta)
		move_and_slide()
		_update_anim(delta)
		return

	_tick_timers(delta)
	var on_floor := is_on_floor()
	if on_floor:
		coyote_timer = COYOTE
		air_dash_ready = true
	else:
		coyote_timer -= delta

	var can_act := not control_locked and hurt_timer <= 0.0
	var input_dir := 0.0
	if can_act:
		input_dir = Input.get_axis("move_left", "move_right")

	if dash_timer > 0.0:
		velocity = Vector2(facing * DASH_SPEED, 0.0)
		dash_timer -= delta
		if dash_timer <= 0.0:
			_end_dash()
	elif plunging:
		velocity = Vector2(0.0, 1100.0)
		if on_floor:
			plunging = false
			_start_ground_impact()
	elif impact_timer > 0.0:
		velocity.x = move_toward(velocity.x, 0.0, FRICTION * delta)
		velocity.y = minf(velocity.y + GRAVITY * delta, MAX_FALL)
	else:
		if input_dir != 0.0:
			velocity.x = move_toward(velocity.x, input_dir * SPEED, ACCEL * delta)
			if attack_timer <= 0.0:
				facing = 1 if input_dir > 0.0 else -1
		else:
			velocity.x = move_toward(velocity.x, 0.0, FRICTION * delta)
		velocity.y = minf(velocity.y + GRAVITY * delta, MAX_FALL)

		if can_act and Input.is_action_just_pressed("jump"):
			jump_buffer = JUMP_BUFFER
		if jump_buffer > 0.0 and coyote_timer > 0.0 and can_act:
			velocity.y = JUMP_VELOCITY
			jump_buffer = 0.0
			coyote_timer = 0.0
			Sfx.play("jump", -8.0)
		if Input.is_action_just_released("jump") and velocity.y < -200.0:
			velocity.y *= 0.5

		if can_act and Input.is_action_just_pressed("attack") and attack_cd <= 0.0 and attack_timer <= 0.0:
			_start_attack()
		if can_act and Input.is_action_just_pressed("special"):
			_use_special(on_floor)

	move_and_slide()
	_process_attack(delta)
	_process_impact()
	_update_anim(delta)

	if global_position.y > kill_y:
		_fell_out()


func _process(delta: float) -> void:
	if camera:
		_shake = move_toward(_shake, 0.0, delta * 40.0)
		camera.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake
	_update_scarf(delta)
	if invuln_timer > 0.0 and not dead:
		modulate.a = 0.35 if int(invuln_timer * 20.0) % 2 == 0 else 1.0
	else:
		modulate.a = 1.0
	queue_redraw()


func _tick_timers(delta: float) -> void:
	jump_buffer -= delta
	attack_cd -= delta
	dash_cd -= delta
	impact_cd -= delta
	shield_cd -= delta
	invuln_timer -= delta
	hurt_timer -= delta
	shield_flash -= delta
	if shield_timer > 0.0:
		shield_timer -= delta
		if shield_timer <= 0.0:
			if _overlapping(MASK_SMOKE):
				shield_timer = 0.05  # nao termina dentro da cortina de fumaca
			else:
				_shield_particles.emitting = false
				set_collision_mask_value(5, true)
	_trail.emitting = dash_timer > 0.0 or plunging


# --------------------------------------------------------------- combate

func _start_attack() -> void:
	attack_timer = ATTACK_TIME
	attack_hit_done = false
	Sfx.play("swing", -6.0)


func _process_attack(delta: float) -> void:
	if attack_timer <= 0.0:
		return
	attack_timer -= delta
	if not attack_hit_done and attack_timer <= ATTACK_TIME - ATTACK_HIT_AT:
		attack_hit_done = true
		if _do_hit(Vector2(facing * 34, -26), Vector2(64, 54), ATTACK_DAMAGE, "normal"):
			shake(3.0)
	if attack_timer <= 0.0:
		attack_cd = ATTACK_COOLDOWN


func _do_hit(offset: Vector2, size: Vector2, dmg: int, kind: String) -> bool:
	var shape := RectangleShape2D.new()
	shape.size = size
	var q := PhysicsShapeQueryParameters2D.new()
	q.shape = shape
	q.transform = Transform2D(0.0, global_position + offset)
	q.collision_mask = 1 | 4
	q.exclude = [get_rid()]
	var results := get_world_2d().direct_space_state.intersect_shape(q, 32)
	var hit_any := false
	var seen := {}
	for r in results:
		var c: Object = r.collider
		if c == null or seen.has(c):
			continue
		seen[c] = true
		if c.has_method("take_damage"):
			c.take_damage(dmg, global_position, kind)
			hit_any = true
	return hit_any


func _use_special(on_floor: bool) -> void:
	if Input.is_action_pressed("move_up"):
		if GameState.abilities["shield"] and shield_cd <= 0.0:
			_start_shield()
		else:
			Sfx.play("denied", -10.0)
	elif Input.is_action_pressed("move_down"):
		if GameState.abilities["impact"] and impact_cd <= 0.0:
			impact_cd = IMPACT_COOLDOWN
			attack_timer = 0.0
			if on_floor:
				_start_ground_impact()
			else:
				plunging = true
				Sfx.play("dash", -8.0)
		else:
			Sfx.play("denied", -10.0)
	else:
		if GameState.abilities["dash"] and dash_cd <= 0.0 and (on_floor or air_dash_ready):
			_start_dash(on_floor)
		else:
			Sfx.play("denied", -10.0)


func _start_dash(on_floor: bool) -> void:
	var dir := Input.get_axis("move_left", "move_right")
	if dir != 0.0:
		facing = 1 if dir > 0.0 else -1
	dash_timer = DASH_TIME
	dash_extra = 0.0
	dash_cd = DASH_COOLDOWN
	attack_timer = 0.0
	if not on_floor:
		air_dash_ready = false
	set_collision_mask_value(4, false)  # atravessa grades
	Sfx.play("dash", -4.0)
	Effects.burst(get_parent(), global_position + Vector2(0, -20), Palette.EMBER, 12, 160.0, 0.4)


func _end_dash() -> void:
	# Se terminar dentro de uma grade, continua o dash um pouco mais.
	if _overlapping(MASK_GRATES) and dash_extra < 0.4:
		dash_timer = 0.02
		dash_extra += 0.02
		return
	set_collision_mask_value(4, true)
	velocity.x = facing * SPEED * 0.7


func _start_ground_impact() -> void:
	impact_timer = IMPACT_TIME
	impact_done = false
	velocity.x = 0.0


func _process_impact() -> void:
	if impact_timer <= 0.0:
		return
	impact_timer -= get_physics_process_delta_time()
	if not impact_done and impact_timer <= IMPACT_TIME - 0.12:
		impact_done = true
		_do_hit(Vector2(facing * 40, -34), Vector2(160, 84), IMPACT_DAMAGE, "impact")
		Sfx.play("impact")
		shake(11.0)
		Effects.burst(get_parent(), global_position + Vector2(facing * 40, 0), Palette.FLAME, 26, 320.0, 0.6)
		Effects.smoke_puff(get_parent(), global_position + Vector2(facing * 40, -4), 14, 12.0)


func _start_shield() -> void:
	shield_timer = SHIELD_TIME
	shield_cd = SHIELD_COOLDOWN
	_shield_particles.emitting = true
	set_collision_mask_value(5, false)  # atravessa cortinas toxicas
	Sfx.play("shield")


func _overlapping(mask: int) -> bool:
	var q := PhysicsShapeQueryParameters2D.new()
	q.shape = _body_shape
	q.transform = Transform2D(0.0, global_position + Vector2(0, -22))
	q.collision_mask = mask
	return not get_world_2d().direct_space_state.intersect_shape(q, 1).is_empty()


func take_damage(amount: int, from_pos: Vector2, _kind := "normal") -> void:
	if dead or invuln_timer > 0.0 or dash_timer > 0.0 or GameState.is_transitioning():
		return
	if shield_timer > 0.0:
		if shield_flash <= 0.0:
			Sfx.play("block", -6.0)
		shield_flash = 0.15
		return
	hp = maxi(hp - amount, 0)
	hp_changed.emit(hp, max_hp)
	invuln_timer = INVULN_TIME
	hurt_timer = 0.22
	var dir := signf(global_position.x - from_pos.x)
	if dir == 0.0:
		dir = -facing
	velocity = Vector2(dir * 300.0, -300.0)
	plunging = false
	impact_timer = 0.0
	attack_timer = 0.0
	Sfx.play("hurt")
	shake(7.0)
	Effects.burst(get_parent(), global_position + Vector2(0, -24), Palette.BLOOD, 10, 160.0)
	if hp <= 0:
		_die()


func heal_full() -> void:
	hp = max_hp
	hp_changed.emit(hp, max_hp)


func _fell_out() -> void:
	# Cair num abismo e morte instantanea.
	kill()


## Morte instantanea (espinhos e abismos): ignora escudo e invencibilidade.
func kill() -> void:
	if dead:
		return
	hp = 0
	hp_changed.emit(hp, max_hp)
	velocity = Vector2.ZERO
	shake(10.0)
	Effects.burst(get_parent(), global_position + Vector2(0, -24), Palette.BLOOD, 18, 220.0)
	_die()


func _die() -> void:
	dead = true
	dash_timer = 0.0
	shield_timer = 0.0
	_shield_particles.emitting = false
	GameState.deaths += 1
	Sfx.play("death")
	died.emit()


func shake(amount: float) -> void:
	_shake = maxf(_shake, amount)


# -------------------------------------------------------------- animacao

func _update_anim(delta: float) -> void:
	var new_anim := "idle"
	if dead:
		new_anim = "dead"
	elif hurt_timer > 0.0:
		new_anim = "hurt"
	elif dash_timer > 0.0:
		new_anim = "dash"
	elif plunging or impact_timer > 0.0:
		new_anim = "impact"
	elif attack_timer > 0.0:
		new_anim = "attack"
	elif not is_on_floor():
		new_anim = "jump" if velocity.y < 0.0 else "fall"
	elif absf(velocity.x) > 20.0:
		new_anim = "run"
	if new_anim != anim:
		anim = new_anim
		anim_time = 0.0
	else:
		anim_time += delta


func _update_scarf(delta: float) -> void:
	if _scarf.is_empty():
		return
	var anchor := global_position + Vector2(_neck_local.x * facing, _neck_local.y)
	_scarf[0] = anchor
	var t := Time.get_ticks_msec() / 1000.0
	var wind := Vector2(-facing * 40.0 - velocity.x * 0.25, -velocity.y * 0.08 + 18.0)
	for i in range(1, _scarf.size()):
		var target := _scarf[i] + wind * delta + Vector2(0, sin(t * 9.0 + i * 0.9) * 22.0 * delta)
		var dir := (target - _scarf[i - 1])
		if dir.length() < 0.01:
			dir = Vector2(-facing, 0)
		_scarf[i] = _scarf[i - 1] + dir.normalized() * 5.0


func _limb(a: Vector2, b: Vector2, w: float, col: Color) -> void:
	draw_line(a, b, Art.OUTLINE, w + 4.0)
	draw_line(a, b, col, w)


func _draw() -> void:
	var o := Art.OUTLINE
	var coat := Color(0.36, 0.44, 0.56)
	var coat_shadow := Color(0.24, 0.29, 0.38)
	var coat_light := Color(0.58, 0.68, 0.8)
	var pants := Color(0.42, 0.3, 0.22)
	var boots := Color(0.26, 0.18, 0.14)
	var iron := Color(0.52, 0.53, 0.58)
	var brass := Color(0.82, 0.6, 0.24)
	var scarf := Color(0.95, 0.22, 0.14)
	var bob := 0.0
	var leg_a := 0.0
	var lean := 0.0
	var tail := 0.0
	var scythe_angle := 0.35
	var pivot := Vector2(8, -26)

	match anim:
		"idle":
			bob = roundf(sin(anim_time * 3.0) * 1.0) * 2.0 * 0.5
			tail = sin(anim_time * 2.0) * 1.5
		"run":
			leg_a = sin(anim_time * 15.0) * 0.75
			bob = -absf(sin(anim_time * 15.0)) * 2.0
			lean = 0.14
			tail = 5.0 + sin(anim_time * 15.0) * 2.0
		"jump":
			leg_a = 0.5
			tail = -3.0
		"fall":
			leg_a = -0.35
			tail = 6.0
		"dash":
			lean = 0.5
			leg_a = 0.9
			scythe_angle = 1.75
			tail = 10.0
		"attack":
			var p := clampf(1.0 - attack_timer / ATTACK_TIME, 0.0, 1.0)
			var e := 1.0 - pow(1.0 - minf(p * 1.6, 1.0), 3.0)
			scythe_angle = lerpf(-1.3, 2.7, e)
			lean = 0.18 * e
			tail = 3.0
		"impact":
			if plunging:
				scythe_angle = 3.0
				leg_a = -0.2
				tail = -6.0
			else:
				var ip := clampf(1.0 - impact_timer / IMPACT_TIME, 0.0, 1.0)
				scythe_angle = lerpf(-0.8, 2.9, minf(ip * 3.0, 1.0))
				bob = 4.0 if ip > 0.3 else 0.0
		"hurt":
			lean = -0.3
			scythe_angle = -0.4
		"dead":
			lean = -1.45
			bob = 16.0
			scythe_angle = 2.2

	# Cachecol (simulado em coordenadas do mundo, desenhado antes do corpo)
	if _scarf.size() > 1 and anim != "dead":
		var pts := PackedVector2Array()
		for q in _scarf:
			pts.append(to_local(q))
		draw_polyline(pts, o, 7.0)
		draw_polyline(pts, scarf, 4.0)
		draw_rect(Rect2(pts[pts.size() - 1] - Vector2(2, 2), Vector2(4, 6)), scarf.darkened(0.2))

	draw_set_transform(Vector2.ZERO, 0.0, Vector2(facing, 1))

	# Rastro do dash (imagens residuais em brasa)
	if anim == "dash":
		for i in range(1, 4):
			draw_rect(Rect2(-10 - i * 16, -42, 18, 38), Color(1.0, 0.45, 0.1, 0.3 - i * 0.08))

	var hip := Vector2(0, -18 + bob)
	var foot_back := hip + Vector2(sin(-leg_a) * 14.0, cos(leg_a) * 16.0 - bob + 2.0)
	var foot_front := hip + Vector2(sin(leg_a) * 14.0, cos(leg_a) * 16.0 - bob + 2.0)
	# Perna de tras
	_limb(hip + Vector2(-2, 0), foot_back, 4.0, pants.darkened(0.35))
	draw_rect(Rect2(foot_back + Vector2(-3, -3), Vector2(9, 4)), boots.darkened(0.3))

	# Tronco (inclinado)
	draw_set_transform(hip, lean * facing, Vector2(facing, 1))
	# braco de tras
	_limb(Vector2(-3, -18), Vector2(-7, -6), 4.0, coat_shadow)
	# aba traseira do casaco
	Art.poly(self, PackedVector2Array([Vector2(-9, -2), Vector2(0, -2), Vector2(-3, 12), Vector2(-12 - tail, 10 + tail * 0.2)]), coat_shadow)
	# corpo do casaco
	Art.poly(self, PackedVector2Array([Vector2(-8, -24), Vector2(6, -24), Vector2(9, 0), Vector2(7, 9), Vector2(1, 9), Vector2(-9, 0)]), coat)
	draw_rect(Rect2(-6, -22, 3, 20), coat_light)  # luz na borda
	draw_line(Vector2(2, -22), Vector2(4, 8), coat_shadow, 2.0)  # abertura do casaco
	# cinto e fivela
	draw_rect(Rect2(-9, -6, 18, 4), Color(0.16, 0.1, 0.07))
	draw_rect(Rect2(1, -7, 5, 6), brass)
	draw_rect(Rect2(2, -6, 3, 4), Color(0.16, 0.1, 0.07))
	# ombreira de ferro
	Art.poly(self, PackedVector2Array([Vector2(-1, -25), Vector2(9, -24), Vector2(10, -18), Vector2(0, -18)]), iron)
	draw_rect(Rect2(1, -24, 6, 2), iron.lightened(0.3))
	# cabeca: capuz, rosto, oculos e respirador
	Art.circle(self, Vector2(0, -31), 7.5, Color(0.3, 0.27, 0.3))
	draw_rect(Rect2(1, -35, 7, 9), Color(0.78, 0.57, 0.43))
	draw_rect(Rect2(-6, -36, 15, 4), Color(0.12, 0.1, 0.1))
	draw_rect(Rect2(-5, -35, 15, 2), brass.darkened(0.2))
	Art.circle(self, Vector2(6, -34), 2.5, Color(1.0, 0.75, 0.3))
	draw_rect(Rect2(5, -35, 2, 1), Color(1, 1, 0.9))
	Art.rect(self, Rect2(3, -30, 9, 6), iron)
	draw_rect(Rect2(4, -30, 7, 2), iron.lightened(0.3))
	Art.circle(self, Vector2(11, -24), 3.0, iron.darkened(0.25))
	draw_circle(Vector2(11, -24), 1.6, Color(1.0, 0.55, 0.15))
	_neck_local = hip + Vector2(-2, -24).rotated(lean)
	var can := hip + Vector2(11, -24).rotated(lean)
	_filter_glow.position = Vector2(can.x * facing, can.y)
	_filter_glow.visible = anim != "dead"

	# Perna da frente (desenhada por cima do casaco)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(facing, 1))
	_limb(hip + Vector2(2, 0), foot_front, 4.0, pants)
	draw_rect(Rect2(foot_front + Vector2(-3, -3), Vector2(9, 4)), boots)
	draw_rect(Rect2(foot_front + Vector2(-3, -3), Vector2(9, 1)), boots.lightened(0.25))

	# Foice mecanica + braco da frente
	var piv := pivot + Vector2(0, bob)
	_draw_scythe(piv, scythe_angle)
	_limb(Vector2(2, -38 + bob).rotated(0.0), piv, 4.0, coat)
	Art.circle(self, piv, 2.5, Color(0.16, 0.12, 0.1))
	if anim == "attack":
		var p2 := clampf(1.0 - attack_timer / ATTACK_TIME, 0.0, 1.0)
		if p2 < 0.8:
			var a0 := -PI / 2.0 - 1.3
			var a1 := -PI / 2.0 + scythe_angle
			var fade := 1.0 - p2
			draw_arc(piv, 49.0, a0 + 0.9 * p2, a1, 20, Color(0.85, 0.3, 0.06, fade), 8.0)
			draw_arc(piv, 51.0, a0 + 1.2 * p2, a1, 20, Color(1.0, 0.75, 0.35, fade), 4.0)
			draw_arc(piv, 53.0, a0 + 1.5 * p2, a1, 20, Color(1.0, 0.97, 0.85, fade), 2.0)
	if anim == "impact" and not plunging and impact_done:
		var r := (IMPACT_TIME - impact_timer) * 320.0
		var fade := clampf(impact_timer * 3.0, 0.0, 1.0)
		draw_arc(Vector2(40, 0), r, PI, TAU, 24, Color(1.0, 0.55, 0.15, fade), 6.0)
		draw_arc(Vector2(40, 0), r * 0.7, PI, TAU, 24, Color(1.0, 0.9, 0.6, fade), 2.0)

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Escudo de fumaca
	if shield_timer > 0.0:
		var a := 0.35 + 0.1 * sin(anim_time * 10.0)
		if shield_flash > 0.0:
			a = 0.85
		draw_circle(Vector2(0, -24), 40.0, Color(0.35, 0.33, 0.42, a * 0.55))
		for i in 3:
			var ang := anim_time * 3.0 + i * TAU / 3.0
			draw_arc(Vector2(0, -24), 38.0, ang, ang + 1.4, 10, Color(0.85, 0.82, 0.95, a + 0.25), 3.0)
		if shield_timer < 0.8 and int(shield_timer * 12.0) % 2 == 0:
			draw_arc(Vector2(0, -24), 44.0, 0.0, TAU, 32, Color(1, 1, 1, 0.5), 2.0)


func _draw_scythe(pivot: Vector2, a: float) -> void:
	var d := Vector2(sin(a), -cos(a))
	var b := Vector2(cos(a), sin(a))
	var tip := pivot + d * 36.0
	var base := pivot - d * 16.0
	draw_line(base, tip, Art.OUTLINE, 7.0)
	draw_line(base, tip, Color(0.4, 0.25, 0.13), 3.0)
	for k in [0.15, 0.55]:
		var ring := base.lerp(tip, k)
		draw_line(ring - d * 2.0, ring + d * 2.0, Color(0.82, 0.6, 0.24), 5.0)
	# engrenagem do mecanismo
	var gear := pivot + d * 22.0
	Art.circle(self, gear, 4.0, Color(0.45, 0.45, 0.5))
	draw_circle(gear, 1.5, Color(0.15, 0.12, 0.1))
	var blade := PackedVector2Array([
		tip - d * 3.0,
		tip + b * 10.0 + d * 6.0,
		tip + b * 24.0 + d * 4.0,
		tip + b * 34.0 - d * 7.0,
		tip + b * 20.0 - d * 1.0,
		tip + b * 6.0 - d * 3.0,
	])
	Art.poly(self, blade, Color(0.72, 0.74, 0.8))
	draw_polyline(PackedVector2Array([tip + b * 10.0 + d * 4.0, tip + b * 24.0 + d * 2.0]), Color(0.95, 0.97, 1.0), 2.0)
	draw_polyline(PackedVector2Array([tip + b * 6.0 - d * 3.0, tip + b * 20.0 - d * 1.0, tip + b * 34.0 - d * 7.0]), Palette.EMBER, 2.0)
