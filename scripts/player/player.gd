class_name Player
extends CharacterBody2D
## Kaelen: movimento, pulo, ataque com a foice mecanica e as tres habilidades
## (Dash / Impacto / Escudo). Sprite pixel art (CharSprite) animado por pose;
## efeitos (golpe, escudo, rastro) desenhados em _draw().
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
var _sprite: CharSprite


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
	_sprite = CharSprite.make("kaelen")
	add_child(_sprite)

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


func _draw() -> void:
	var t := anim_time
	var pos := Vector2.ZERO
	var rot := 0.0
	var sq := Vector2.ONE
	var piv := Vector2(10, -30)
	match anim:
		"idle":
			sq = Vector2(1.0, 1.0 + sin(t * 3.0) * 0.025)
		"run":
			pos.y = -roundf(absf(sin(t * 15.0)) * 2.0) * 2.0
			rot = 0.07 * facing
		"jump":
			sq = Vector2(0.9, 1.1)
		"fall":
			sq = Vector2(1.05, 0.96)
		"dash":
			rot = 0.28 * facing
			sq = Vector2(1.12, 0.92)
		"attack":
			var p := clampf(1.0 - attack_timer / ATTACK_TIME, 0.0, 1.0)
			var e := 1.0 - pow(1.0 - minf(p * 1.6, 1.0), 3.0)
			rot = lerpf(-0.18, 0.22, e) * facing
			pos.x = 4.0 * e * facing
		"impact":
			if plunging:
				rot = 0.45 * facing
				sq = Vector2(0.92, 1.08)
			else:
				var ip := clampf(1.0 - impact_timer / IMPACT_TIME, 0.0, 1.0)
				sq = Vector2(1.12, 0.86) if ip > 0.3 else Vector2(0.94, 1.06)
		"hurt":
			rot = -0.25 * facing
		"dead":
			rot = -PI / 2.0 * facing
			pos.y = -6.0
	_sprite.pose(facing, pos, rot, sq)
	_sprite.flash = 1.0 if hurt_timer > 0.0 and int(hurt_timer * 30.0) % 2 == 0 else 0.0
	_filter_glow.position = Vector2(8 * facing, -52) + pos
	_filter_glow.visible = anim != "dead"

	draw_set_transform(Vector2.ZERO, 0.0, Vector2(facing, 1))
	# Rastro do dash: imagens residuais em brasa
	if anim == "dash":
		var tex := _sprite.texture
		var sz := tex.get_size() * Art.PX
		for i in range(1, 4):
			draw_set_transform(Vector2(-i * 18.0 * facing, 0), 0.0, Vector2(facing * _sprite.native_dir, 1))
			draw_texture_rect(tex, Rect2(Vector2(-sz.x / 2.0, -sz.y), sz), false, Color(1.0, 0.45, 0.1, 0.4 - i * 0.1))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(facing, 1))
	if anim == "attack":
		var p2 := clampf(1.0 - attack_timer / ATTACK_TIME, 0.0, 1.0)
		if p2 < 0.8:
			var e2 := 1.0 - pow(1.0 - minf(p2 * 1.6, 1.0), 3.0)
			var a0 := -PI / 2.0 - 1.3
			var a1 := -PI / 2.0 + lerpf(-1.3, 2.7, e2)
			var fade := 1.0 - p2
			draw_arc(piv, 49.0, a0 + 0.9 * p2, a1, 20, Color(0.85, 0.2, 0.12, fade), 8.0)
			draw_arc(piv, 51.0, a0 + 1.2 * p2, a1, 20, Color(0.89, 0.23, 0.19, fade), 4.0)
			draw_arc(piv, 53.0, a0 + 1.5 * p2, a1, 20, Color(1.0, 0.9, 0.8, fade), 2.0)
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
		draw_circle(Vector2(0, -30), 44.0, Color(0.35, 0.33, 0.42, a * 0.55))
		for i in 3:
			var ang := anim_time * 3.0 + i * TAU / 3.0
			draw_arc(Vector2(0, -30), 42.0, ang, ang + 1.4, 10, Color(0.85, 0.82, 0.95, a + 0.25), 3.0)
		if shield_timer < 0.8 and int(shield_timer * 12.0) % 2 == 0:
			draw_arc(Vector2(0, -30), 48.0, 0.0, TAU, 32, Color(1, 1, 1, 0.5), 2.0)
