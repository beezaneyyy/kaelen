extends Boss
## CHEFE 1 — Tobias Carvão, o Mineiro Incandescente.
## Um capataz das minas que respirou carvão por tanto tempo que passou a queimar por dentro.
## Ataques: INVESTIDA de ombro (fica atordoado ao bater na parede = vulneravel),
## arremesso de CARVÃO EM BRASA em arco e, na fase 2, ERUPÇÃO: crava a picareta
## no chão e abre colunas de fogo.

var _charge_dir := 1
var _shots := 0
var _pillar_x := 0.0
var _pillar: DamageArea


func _setup() -> void:
	boss_name = "Tobias Carvão"
	boss_title = "O Mineiro Incandescente"
	last_words = "Quarenta anos... cavando pra eles... e a mina... finalmente esfriou."
	ability_key = "dash"
	max_hp = 24
	body_size = Vector2(64, 86)
	sprite_name = "boss_minerador"
	contact_damage = 15


func _idle_time() -> float:
	return 0.7 if phase2 else 1.1


func _choose_attack() -> void:
	face_player()
	var options := ["charge", "fireballs"]
	if phase2:
		options.append("eruption")
	start_attack(pick(options))


func _idle_update(_delta: float) -> void:
	face_player()
	if player and absf(player.global_position.x - global_position.x) > 140.0:
		velocity.x = facing * 60.0
	else:
		velocity.x = 0.0


func _vulnerable_update(_delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 40.0)


func _move(delta: float) -> void:
	if state == State.HURT:
		velocity.x = 0.0
	apply_gravity(delta)
	move_and_slide()
	clamp_to_arena()


func _attack_update(delta: float) -> void:
	match attack_name:
		"charge":
			if attack_step == 0:  # telegrafa: raspa os pes, fornalha brilha
				velocity.x = 0.0
				if state_time >= 0.75:
					_charge_dir = facing
					Sfx.play("fire")
					next_step()
			elif attack_step == 1:
				velocity.x = _charge_dir * (700.0 if phase2 else 560.0)
				if int(state_time * 20.0) % 2 == 0:
					Effects.burst(get_parent(), global_position + Vector2(-_charge_dir * 30, -10), Palette.EMBER, 2, 80.0, 0.3)
				var hit_wall := is_on_wall() \
						or global_position.x <= arena_left + body_size.x / 2.0 + 2.0 \
						or global_position.x >= arena_right - body_size.x / 2.0 - 2.0
				if hit_wall or state_time > 3.0:
					velocity.x = 0.0
					Sfx.play("impact")
					if player:
						player.shake(12.0)
					Effects.burst(get_parent(), global_position + Vector2(_charge_dir * 34, -40), Palette.YELLOW, 20, 260.0)
					if phase2:
						_drop_rocks()
					become_vulnerable(2.2)
		"fireballs":
			velocity.x = 0.0
			var count := 5 if phase2 else 3
			if attack_step == 0 and state_time >= 0.55:
				_shots = 0
				next_step()
			elif attack_step == 1 and state_time >= 0.22:
				_lob_fireball(_shots, count)
				_shots += 1
				state_time = 0.0
				if _shots >= count:
					next_step()
			elif attack_step == 2 and state_time >= 0.7:
				end_attack()
		"eruption":
			velocity.x = 0.0
			if attack_step % 2 == 0:
				if _pillar == null:
					_pillar_x = player.global_position.x if player else global_position.x
					_pillar = DamageArea.make_rect(Vector2(52, 220), Vector2(0, -110), 18)
					_pillar.active = false
					_pillar.global_position = Vector2(_pillar_x, floor_y)
					_pillar.add_to_group("hostile")
					get_parent().add_child(_pillar)
				if state_time >= 0.65:
					_pillar.active = true
					Sfx.play("fire")
					Effects.burst(get_parent(), Vector2(_pillar_x, floor_y - 20), Palette.FLAME, 30, 420.0, 0.6)
					next_step()
			else:
				if state_time >= 0.45:
					if is_instance_valid(_pillar):
						_pillar.queue_free()
					_pillar = null
					if attack_step >= 5:
						become_vulnerable(1.2)
					else:
						next_step()


func _lob_fireball(i: int, count: int) -> void:
	var target_x := global_position.x
	if player:
		target_x = player.global_position.x + (i - (count - 1) / 2.0) * 90.0
	var t := 1.0
	var origin := global_position + Vector2(facing * 20, -80)
	var g := 900.0
	var vel := Vector2((target_x - origin.x) / t, (floor_y - 10.0 - origin.y - 0.5 * g * t * t) / t)
	var b := spawn_projectile(origin, vel, 15, "orb", 11.0)
	b.gravity_force = g
	Sfx.play("fire", -6.0)


func _drop_rocks() -> void:
	for i in 4:
		var x := randf_range(arena_left + 60.0, arena_right - 60.0)
		var b := spawn_projectile(Vector2(x, 70.0 - i * 90.0), Vector2(0, 120), 12, "soot", 12.0)
		b.gravity_force = 600.0


func _draw() -> void:
	var sh := Vector2.ZERO
	if state == State.ATTACK and attack_step == 0:
		sh = Vector2(roundf(randf_range(-1, 1)) * 2.0, 0)
	var heat := 0.45 + 0.15 * sin(anim_t * 5.0)
	if state == State.ATTACK:
		heat = 0.95
	if is_vulnerable():
		heat = 1.25
	# lanterna do capacete / brasa interna
	set_core_glow(Vector2(30, -104) + sh, 30.0 + heat * 10.0, 0.9)

	var rot := 0.0
	var sq := Vector2.ONE
	var moving := absf(velocity.x) > 10.0
	var pos := sh
	if moving:
		pos.y -= roundf(absf(sin(anim_t * 8.0)) * 2.0) * 2.0
	else:
		sq.y = 1.0 + sin(anim_t * 2.5) * 0.02
	if state == State.ATTACK:
		match attack_name:
			"charge":
				rot = 0.18 if attack_step > 0 else -0.05
			"fireballs":
				rot = -0.1
				sq = Vector2(0.96, 1.05)
			"eruption":
				rot = 0.12
				sq = Vector2(1.08, 0.92)
	if is_vulnerable():
		rot = -0.14 + sin(anim_t * 3.0) * 0.04
		sq = Vector2(1.04, 0.95)
	sprite.pose(facing, pos, rot * facing, sq)
	# brilho de brasa ao esquentar
	sprite.self_modulate = Color(1.0, 1.0, 1.0).lerp(Color(1.4, 0.85, 0.6), clampf(heat - 0.45, 0.0, 0.8))
	if is_vulnerable():
		sprite.self_modulate = Color(0.75, 0.72, 0.72)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(facing, 1))
		Art.puff(self, Vector2(20, -128), anim_t * 2.0, 3, 1.0, Color(0.3, 0.27, 0.26))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	draw_vulnerable_marks(Vector2(10, -150))
	# Aviso e coluna da erupção
	if state == State.ATTACK and attack_name == "eruption":
		var lx := _pillar_x - global_position.x
		var fy := floor_y - global_position.y
		if attack_step % 2 == 0 and is_instance_valid(_pillar):
			var blink := 0.5 + 0.5 * sin(anim_t * 30.0)
			draw_rect(Rect2(lx - 28, fy - 6, 56, 6), Color(1, 0.4, 0.1, blink))
			for k in 3:
				draw_rect(Rect2(lx - 20 + k * 16, fy - 10 - k * 2, 4, 4), Color(1, 0.7, 0.3, blink))
		elif attack_step % 2 == 1:
			draw_rect(Rect2(lx - 28, fy - 220, 56, 220), Color(1, 0.4, 0.08, 0.85))
			draw_rect(Rect2(lx - 18, fy - 220, 36, 220), Color(1, 0.7, 0.25, 0.9))
			draw_rect(Rect2(lx - 8, fy - 220, 16, 220), Color(1, 0.97, 0.75))
