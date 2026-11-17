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
	var cloth := tint(Color(0.38, 0.33, 0.3))
	var pants := tint(Color(0.3, 0.26, 0.34))
	var skin := tint(Color(0.72, 0.48, 0.36))
	var soot := Color(0.12, 0.1, 0.1)
	var leather := tint(Color(0.48, 0.3, 0.16))
	var brass := Color(0.88, 0.66, 0.28)
	var sh := Vector2.ZERO
	if state == State.ATTACK and attack_step == 0:
		sh = Vector2(randf_range(-2, 2), 0)
	var heat := 0.45 + 0.15 * sin(anim_t * 5.0)
	if state == State.ATTACK:
		heat = 0.95
	if is_vulnerable():
		heat = 1.25
	var fire := Color(1.0, 0.42, 0.08).lerp(Color(1.0, 0.92, 0.55), clampf(heat - 0.3, 0.0, 1.0))
	# brilho: lanterna do capacete
	set_core_glow(Vector2(18, -112) + sh, 30.0 + heat * 10.0, 0.9)

	draw_set_transform(Vector2.ZERO, 0.0, Vector2(facing, 1))
	# Saco de carvão nas costas
	Art.poly(self, PackedVector2Array([Vector2(-40, -90) + sh, Vector2(-22, -96) + sh, Vector2(-18, -50) + sh, Vector2(-44, -54) + sh]), tint(Color(0.42, 0.34, 0.24)))
	for k in 3:
		Art.circle(self, Vector2(-34 + k * 7, -94) + sh, 4.0, soot)

	# Pernas e botas
	var step := sin(anim_t * 8.0) * 4.0 if absf(velocity.x) > 10.0 else 0.0
	for side in [-1, 1]:
		var lx := -22.0 if side < 0 else 6.0
		var off: float = step * side
		Art.rect(self, Rect2(lx + off, -34, 18, 26), pants)
		Art.rect(self, Rect2(lx + off - 2, -12, 24, 12), tint(Color(0.24, 0.16, 0.12)))
		draw_rect(Rect2(lx + off, -12, 20, 2), Color(0.45, 0.32, 0.24))

	# Tronco largo: camisa encardida + suspensórios
	var body := PackedVector2Array([Vector2(-32, -32), Vector2(30, -32), Vector2(36, -64), Vector2(28, -96), Vector2(-26, -96), Vector2(-34, -64)])
	for k in body.size():
		body[k] += sh
	Art.poly(self, body, cloth)
	draw_colored_polygon(PackedVector2Array([Vector2(-32, -34) + sh, Vector2(-22, -34) + sh, Vector2(-22, -94) + sh, Vector2(-26, -94) + sh, Vector2(-34, -64) + sh]), cloth.lightened(0.15))
	draw_colored_polygon(PackedVector2Array([Vector2(22, -34) + sh, Vector2(30, -34) + sh, Vector2(36, -64) + sh, Vector2(28, -94) + sh, Vector2(24, -94) + sh]), cloth.darkened(0.3))
	# veias de carvão em brasa no peito
	draw_polyline(PackedVector2Array([Vector2(-8, -88) + sh, Vector2(-2, -76) + sh, Vector2(-10, -64) + sh, Vector2(-4, -50) + sh]), fire, 3.0)
	draw_polyline(PackedVector2Array([Vector2(12, -86) + sh, Vector2(6, -72) + sh, Vector2(14, -58) + sh]), fire, 2.0)
	for x in [-14.0, 16.0]:
		draw_rect(Rect2(Vector2(x, -96) + sh, Vector2(5, 64)), Art.OUTLINE)
		draw_rect(Rect2(Vector2(x + 1, -96) + sh, Vector2(3, 64)), leather)
		draw_rect(Rect2(Vector2(x, -46) + sh, Vector2(5, 4)), brass)
	# Cinto com lanterna
	Art.rect(self, Rect2(Vector2(-32, -40) + sh, Vector2(66, 8)), leather.darkened(0.2))
	Art.rect(self, Rect2(Vector2(-4, -42) + sh, Vector2(10, 12)), brass)

	# Braço com picareta em brasa
	var arm_a := -1.2 if (attack_name == "fireballs" and state == State.ATTACK) else 0.4
	if state == State.ATTACK and attack_name == "charge":
		arm_a = 1.0
	if state == State.ATTACK and attack_name == "eruption":
		arm_a = 1.3
	var shoulder := Vector2(24, -86) + sh
	var hand := shoulder + Vector2(cos(arm_a), sin(arm_a)) * 30.0
	Art.limb(self, shoulder, hand, 12.0, skin)
	draw_line(shoulder + Vector2(2, 4), hand, fire, 2.0)  # veia de brasa no braço
	Art.circle(self, shoulder, 8.0, cloth.lightened(0.1))
	var hd := Vector2(cos(arm_a), sin(arm_a))
	var hn := Vector2(-hd.y, hd.x)
	var tip := hand + hd * 40.0
	Art.limb(self, hand - hd * 8.0, tip, 4.0, Color(0.45, 0.3, 0.16))
	var pick := PackedVector2Array([tip - hn * 22.0 + hd * 4.0, tip - hn * 4.0 - hd * 3.0, tip + hn * 4.0 - hd * 3.0, tip + hn * 22.0 + hd * 4.0, tip + hn * 6.0 + hd * 3.0, tip - hn * 6.0 + hd * 3.0])
	Art.poly(self, pick, Color(0.55, 0.55, 0.6))
	draw_rect(Rect2(tip + hn * 18.0 - Vector2(2, 2), Vector2(5, 5)), fire)
	draw_rect(Rect2(tip - hn * 20.0 - Vector2(2, 2), Vector2(5, 5)), fire)
	Art.circle(self, hand, 6.0, skin)

	# Cabeça: barba de fuligem e capacete com lanterna
	var head := Vector2(8, -104) + sh
	Art.circle(self, head, 13.0, skin)
	Art.poly(self, PackedVector2Array([head + Vector2(-8, 0), head + Vector2(16, -2), head + Vector2(14, 14), head + Vector2(4, 20), head + Vector2(-6, 12)]), soot)
	draw_rect(Rect2(head + Vector2(2, 4), Vector2(10, 2)), Color(0.6, 0.2, 0.1))
	var eye := Color(1.0, 0.75, 0.3) if not is_vulnerable() else Color(0.6, 0.6, 0.6)
	draw_rect(Rect2(head + Vector2(8, -5), Vector2(4, 3)), eye)
	draw_rect(Rect2(head + Vector2(0, -8), Vector2(12, 2)), soot)
	Art.poly(self, PackedVector2Array([head + Vector2(-15, -8), head + Vector2(-10, -20), head + Vector2(2, -24), head + Vector2(16, -20), head + Vector2(20, -8)]), tint(Color(0.85, 0.6, 0.18)))
	draw_rect(Rect2(head + Vector2(-17, -10), Vector2(40, 4)), Art.OUTLINE)
	draw_rect(Rect2(head + Vector2(-16, -9), Vector2(38, 2)), tint(Color(0.7, 0.48, 0.14)))
	Art.rect(self, Rect2(head + Vector2(6, -20), Vector2(10, 8)), Color(0.4, 0.4, 0.44))
	draw_rect(Rect2(head + Vector2(8, -18), Vector2(6, 4)), Color(1, 0.95, 0.7))
	if is_vulnerable():
		Art.puff(self, head + Vector2(0, -24), anim_t * 2.0, 3, 1.0, Color(0.3, 0.27, 0.26))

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
