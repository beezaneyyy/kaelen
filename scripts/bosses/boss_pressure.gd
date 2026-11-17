extends Boss
## CHEFE 2 — Mestre Corvin, o Alquimista da Pressão.
## Destilou a fumaça das fábricas em elixires e prendeu o próprio corpo num
## traje de pressão. Ataques: SALTO com botas de pressão (ondas de choque;
## vulneravel ao aterrissar), JATOS DE VAPOR ALQUÍMICO (altos/baixos) e
## SOCO DO BRAÇO-PISTÃO (braço preso = vulneravel).

const GRAVITY := 2000.0

var _slams_left := 0
var _volleys := 0
var _volley_high := false
var _punch: DamageArea
var _punch_ext := 0.0


func _setup() -> void:
	boss_name = "Mestre Corvin"
	boss_title = "O Alquimista da Pressão"
	last_words = "A fórmula... era perfeita. Faltava só... um coração disposto a queimar."
	ability_key = "impact"
	max_hp = 32
	body_size = Vector2(64, 108)
	contact_damage = 18
	glow_color = Color(0.45, 1.0, 0.45)


func _idle_time() -> float:
	return 0.6 if phase2 else 0.95


func _choose_attack() -> void:
	face_player()
	start_attack(pick(["slam", "steam", "punch"]))


func _idle_update(_delta: float) -> void:
	face_player()
	velocity.x = 0.0


func _vulnerable_update(_delta: float) -> void:
	velocity.x = 0.0


func _move(delta: float) -> void:
	velocity.y = minf(velocity.y + GRAVITY * delta, 1400.0)
	move_and_slide()
	clamp_to_arena()


func _attack_update(_delta: float) -> void:
	match attack_name:
		"slam":
			if attack_step == 0:
				velocity.x = 0.0
				if _slams_left <= 0:
					_slams_left = 2 if phase2 else 1
				if state_time >= 0.45:
					var tx := player.global_position.x if player else global_position.x
					var flight := 0.9
					velocity.y = -GRAVITY * flight / 2.0
					velocity.x = clampf((tx - global_position.x) / flight, -700.0, 700.0)
					Sfx.play("steam", -4.0)
					next_step()
			elif attack_step == 1:
				if state_time > 0.1 and is_on_floor():
					velocity.x = 0.0
					_land()
					_slams_left -= 1
					if _slams_left > 0:
						attack_step = 0
						state_time = 0.2
						face_player()
					else:
						become_vulnerable(1.8)
		"steam":
			velocity.x = 0.0
			var total := 5 if phase2 else 3
			if attack_step == 0:
				_volleys = 0
				_volley_high = randf() < 0.5
				next_step()
			elif attack_step == 1:  # telegrafa a altura do jato
				if state_time >= (0.3 if phase2 else 0.42):
					var y := -74.0 if _volley_high else -18.0
					var b := spawn_projectile(global_position + Vector2(facing * 50, y), Vector2(facing * 430, 0), 15, "steam", 14.0)
					b.hits_world = true
					b.color = Color(0.6, 1.0, 0.55)
					Sfx.play("steam", -6.0)
					_volleys += 1
					if _volleys >= total:
						next_step()
					else:
						_volley_high = not _volley_high if randf() < 0.7 else _volley_high
						state_time = 0.0
			elif attack_step == 2 and state_time >= 0.5:
				end_attack()
		"punch":
			if attack_step == 0:  # avanca e arma o braco
				face_player()
				velocity.x = facing * 140.0
				if state_time >= 0.6:
					velocity.x = 0.0
					_punch = DamageArea.make_rect(Vector2(190, 34), Vector2(facing * 135, -58), 20)
					_punch.add_to_group("hostile")
					add_child(_punch)
					Sfx.play("impact", -4.0)
					if player:
						player.shake(6.0)
					next_step()
			elif attack_step == 1:
				_punch_ext = minf(state_time / 0.08, 1.0)
				if state_time >= 0.3:
					if is_instance_valid(_punch):
						_punch.queue_free()
					next_step()
			elif attack_step == 2:  # braco preso no chao
				_punch_ext = 1.0
				if state_time >= 0.1:
					become_vulnerable(1.5)


func _land() -> void:
	Sfx.play("impact")
	if player:
		player.shake(14.0)
	Effects.burst(get_parent(), global_position, Palette.FLAME, 24, 300.0)
	Effects.smoke_puff(get_parent(), global_position, 16, 14.0)
	for d in [-1, 1]:
		var w := spawn_projectile(Vector2(global_position.x + d * 50, floor_y), Vector2(d * (460.0 if phase2 else 380.0), 0), 15, "wave")
		w.hits_world = false
		w.color = Color(0.55, 1.0, 0.5)
		w.lifetime = 3.0


func _draw() -> void:
	var coat := tint(Color(0.22, 0.32, 0.26))
	var leather := tint(Color(0.45, 0.3, 0.18))
	var brass := tint(Color(0.88, 0.66, 0.28))
	var steel := Color(0.7, 0.72, 0.76)
	var elixir := Color(0.45, 1.0, 0.45)
	var crouch := 0.0
	if state == State.ATTACK and attack_name == "slam" and attack_step == 0:
		crouch = 10.0
	if is_vulnerable():
		crouch = 14.0
	var top := -112.0 + crouch
	set_core_glow(Vector2(-20, top + 40), 30.0 if not is_vulnerable() else 50.0, 0.5 if not is_vulnerable() else 1.0)

	draw_set_transform(Vector2.ZERO, 0.0, Vector2(facing, 1))
	# Vapor das válvulas do tanque
	Art.puff(self, Vector2(-30, top + 2), anim_t * 1.3, 4, -1.0, Color(0.7, 0.95, 0.7))

	# Tanque de pressão nas costas
	Art.cylinder(self, Rect2(-40, top + 6, 22, 56), brass.darkened(0.15))
	draw_rect(Rect2(-40, top + 20, 22, 3), Art.OUTLINE)
	draw_rect(Rect2(-40, top + 44, 22, 3), Art.OUTLINE)
	Art.rect(self, Rect2(-34, top - 2, 10, 8), steel.darkened(0.3))
	# Tubo do tanque até a máscara
	draw_polyline(PackedVector2Array([Vector2(-22, top + 14), Vector2(-8, top + 6), Vector2(6, top + 16)]), Art.OUTLINE, 6.0)
	draw_polyline(PackedVector2Array([Vector2(-22, top + 14), Vector2(-8, top + 6), Vector2(6, top + 16)]), Color(0.3, 0.3, 0.3), 3.0)

	# Pernas com botas de pressão
	for side in [-1, 1]:
		var hip := Vector2(side * 10, top + 74)
		var foot := Vector2(side * 14, -10)
		Art.limb(self, hip, foot, 9.0, tint(Color(0.25, 0.22, 0.24)))
		Art.rect(self, Rect2(foot + Vector2(-12, -6), Vector2(24, 16)), brass)
		draw_rect(Rect2(foot + Vector2(-12, 6), Vector2(24, 4)), Art.OUTLINE)
		Art.cylinder(self, Rect2(foot + Vector2(-16, -14), Vector2(6, 14)), steel.darkened(0.2))

	# Casaco longo de alquimista
	Art.poly(self, PackedVector2Array([Vector2(-20, top + 14), Vector2(22, top + 14), Vector2(28, top + 84), Vector2(14, top + 92), Vector2(-24, top + 88)]), coat)
	draw_colored_polygon(PackedVector2Array([Vector2(-18, top + 16), Vector2(-10, top + 16), Vector2(-14, top + 86), Vector2(-22, top + 86)]), coat.lightened(0.15))
	# Bandoleira de frascos brilhantes
	draw_line(Vector2(-16, top + 18), Vector2(22, top + 70), Art.OUTLINE, 7.0)
	draw_line(Vector2(-16, top + 18), Vector2(22, top + 70), leather, 4.0)
	var colors := [elixir, Color(0.8, 0.45, 1.0), Color(1.0, 0.55, 0.2), elixir]
	for k in 4:
		var fp := Vector2(-10, top + 26).lerp(Vector2(18, top + 64), k / 3.0)
		Art.rect(self, Rect2(fp + Vector2(-3, -6), Vector2(7, 10)), colors[k].darkened(0.1))
		draw_rect(Rect2(fp + Vector2(-2, -5), Vector2(2, 4)), Color(1, 1, 1, 0.8))
		draw_rect(Rect2(fp + Vector2(-1, -9), Vector2(3, 3)), leather)
	Art.rect(self, Rect2(-22, top + 70, 48, 6), leather.darkened(0.2))

	# Manômetro no peito
	var gauge := Vector2(12, top + 34)
	Art.circle(self, gauge, 8.0, brass)
	draw_circle(gauge, 6.0, Color(0.9, 0.86, 0.75))
	var pressure := 0.15 if is_vulnerable() else (0.92 if state == State.ATTACK else 0.5 + 0.1 * sin(anim_t * 3.0))
	var na := lerpf(PI * 0.8, PI * 2.2, pressure)
	draw_line(gauge, gauge + Vector2(cos(na), sin(na)) * 5.0, Palette.BLOOD, 2.0)

	# Cabeça: capuz de couro + máscara de gás
	var head := Vector2(4, top + 2)
	Art.circle(self, head, 13.0, leather.darkened(0.3))
	Art.poly(self, PackedVector2Array([head + Vector2(-4, -6), head + Vector2(14, -8), head + Vector2(18, 6), head + Vector2(10, 14), head + Vector2(-2, 10)]), tint(Color(0.32, 0.3, 0.3)))
	var lens := elixir if not is_vulnerable() else Color(0.4, 0.45, 0.4)
	Art.circle(self, head + Vector2(6, -2), 4.0, brass)
	draw_circle(head + Vector2(6, -2), 2.5, lens)
	Art.circle(self, head + Vector2(14, 0), 3.5, brass)
	draw_circle(head + Vector2(14, 0), 2.0, lens)
	Art.cylinder(self, Rect2(head + Vector2(8, 8), Vector2(10, 8)), steel.darkened(0.25))
	# Cartola curta de alquimista com óculos
	Art.rect(self, Rect2(head + Vector2(-14, -16), Vector2(30, 4)), Color(0.14, 0.12, 0.12))
	Art.rect(self, Rect2(head + Vector2(-8, -30), Vector2(20, 15)), Color(0.14, 0.12, 0.12))
	Art.circle(self, head + Vector2(-2, -20), 3.0, brass)
	Art.circle(self, head + Vector2(6, -20), 3.0, brass)

	# Frasco exposto/rachado quando vulnerável
	if is_vulnerable():
		Art.circle(self, Vector2(-20, top + 40), 9.0, elixir)
		draw_circle(Vector2(-20, top + 40), 5.0, Color(0.9, 1, 0.9))
		Art.puff(self, Vector2(-20, top + 30), anim_t * 2.0, 4, 1.0, Color(0.6, 1.0, 0.6))

	# Bicos de vapor alquímico (aviso de jato alto/baixo)
	if state == State.ATTACK and attack_name == "steam" and attack_step == 1:
		var y := -74.0 if _volley_high else -18.0
		var r := 9.0 + sin(anim_t * 40.0) * 3.0
		draw_circle(Vector2(56, y), r + 3.0, Color(elixir, 0.35))
		draw_circle(Vector2(56, y), r, Color(0.85, 1.0, 0.8, 0.85))
	for ny in [-74.0, -18.0]:
		Art.rect(self, Rect2(30, ny - 5, 14, 10), brass.darkened(0.2))

	# Braço-pistão (manopla)
	var arm_len := 20.0
	if state == State.ATTACK and attack_name == "punch":
		arm_len = 6.0 if attack_step == 0 else 20.0 + 200.0 * _punch_ext
	elif state == State.VULNERABLE and attack_name == "punch":
		arm_len = 120.0
	var ay := top + 46.0
	Art.circle(self, Vector2(22, ay - 4), 9.0, brass)
	Art.rect(self, Rect2(26, ay - 5, arm_len, 10), steel)
	draw_rect(Rect2(26, ay - 5, arm_len, 3), steel.lightened(0.3))
	var fist := Rect2(26 + arm_len, ay - 12, 22, 24)
	Art.rect(self, fist, brass.darkened(0.1))
	draw_rect(Rect2(fist.position + Vector2(2, 2), Vector2(4, 20)), brass.lightened(0.2))
	Art.rivets(self, fist.position + Vector2(16, 4), fist.position + Vector2(16, 20), 3, Art.OUTLINE)

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_vulnerable_marks(Vector2(0, top - 44))
