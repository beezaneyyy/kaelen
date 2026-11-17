extends Boss
## CHEFE 3 — Lorde Ashworth, o Aristocrata da Fumaça.
## O nobre que lucrou com cada chaminé de Londres e se tornou feito de fumaça.
## Voa pela arena. Ataques: ORBES de fumaca teleguiados, MERGULHO (fica caido
## no chao = vulneravel) e INVOCACAO de espectros com chuva de fuligem.

const WISP_SCENE := preload("res://scenes/enemies/wisp.tscn")

var hover_y := 0.0
var _dive_x := 0.0
var _soot_left := 0
var _target := Vector2.ZERO


func _setup() -> void:
	boss_name = "Lorde Ashworth"
	boss_title = "O Aristocrata da Fumaça"
	last_words = "Você acha que salvou Londres, rato? Eu SOU Londres... e a fumaça sempre volta."
	ability_key = "shield"
	max_hp = 40
	body_size = Vector2(60, 112)
	contact_damage = 15
	collision_mask = 0
	glow_color = Color(0.75, 0.3, 1.0)


func _ready() -> void:
	super._ready()
	hover_y = floor_y - 200.0
	_target = global_position
	var aura := CPUParticles2D.new()
	aura.amount = 40
	aura.lifetime = 1.2
	aura.position = Vector2(0, -40)
	aura.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	aura.emission_sphere_radius = 30.0
	aura.gravity = Vector2(0, -50)
	aura.scale_amount_min = 1.6
	aura.scale_amount_max = 3.2
	Art.style_particles(aura, false)
	aura.local_coords = false
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.15, 0.13, 0.15, 0.6))
	ramp.set_color(1, Color(0.1, 0.1, 0.1, 0.0))
	aura.color_ramp = ramp
	aura.show_behind_parent = true
	add_child(aura)


func _idle_time() -> float:
	return 0.9 if phase2 else 1.4


func _choose_attack() -> void:
	var options := ["orbs", "dive", "summon"]
	if get_tree().get_nodes_in_group("enemy").size() >= 3:
		options.erase("summon")
	start_attack(pick(options))


func _fly_to(target: Vector2, speed: float, delta: float) -> void:
	velocity = velocity.lerp((target - global_position).limit_length(speed), clampf(4.0 * delta, 0.0, 1.0))


func _idle_update(delta: float) -> void:
	face_player()
	if state_time < delta * 1.5 or global_position.distance_to(_target) < 20.0:
		var side := -1.0 if (player and player.global_position.x > (arena_left + arena_right) / 2.0) else 1.0
		var cx := (arena_left + arena_right) / 2.0 + side * randf_range(150.0, 400.0)
		_target = Vector2(cx, hover_y + randf_range(-40.0, 30.0))
	var bob := Vector2(0, sin(anim_t * 3.0) * 30.0)
	_fly_to(_target + bob, 260.0 if phase2 else 200.0, delta)


func _vulnerable_update(delta: float) -> void:
	velocity = velocity.lerp(Vector2.ZERO, clampf(8.0 * delta, 0.0, 1.0))
	# Nos ultimos instantes volta a se erguer
	if state == State.VULNERABLE and state_duration - state_time < 0.3:
		velocity.y = -200.0


func _move(_delta: float) -> void:
	move_and_slide()
	global_position.y = clampf(global_position.y, 120.0, floor_y)
	clamp_to_arena()


func _attack_update(delta: float) -> void:
	match attack_name:
		"orbs":
			velocity = velocity.lerp(Vector2.ZERO, clampf(5.0 * delta, 0.0, 1.0))
			if attack_step == 0 and state_time >= 0.55:
				var n := 6 if phase2 else 4
				for i in n:
					var a := -PI / 2.0 + (i - (n - 1) / 2.0) * 0.6
					var b := spawn_projectile(global_position + Vector2(0, -50), Vector2(cos(a), sin(a)) * 190.0, 15, "smoke", 11.0)
					b.homing_target = player
					b.homing_time = 1.4
					b.homing_strength = 2.2
					b.hits_world = false
					b.lifetime = 4.5
				Sfx.play("shield", -4.0)
				next_step()
			elif attack_step == 1 and state_time >= 0.6:
				end_attack()
		"dive":
			if attack_step == 0:  # sobe acima do jogador
				_dive_x = player.global_position.x if player else global_position.x
				_fly_to(Vector2(_dive_x, floor_y - 380.0), 600.0, delta)
				if state_time >= 0.9:
					velocity = Vector2.ZERO
					_dive_x = player.global_position.x if player else global_position.x
					Sfx.play("roar", -6.0)
					next_step()
			elif attack_step == 1:  # pausa com linha de aviso
				velocity = Vector2.ZERO
				global_position.x = move_toward(global_position.x, _dive_x, 600.0 * delta)
				if state_time >= (0.3 if phase2 else 0.45):
					next_step()
			elif attack_step == 2:
				velocity = Vector2(0, 950.0)
				if global_position.y >= floor_y - 1.0:
					global_position.y = floor_y
					velocity = Vector2.ZERO
					Sfx.play("impact")
					if player:
						player.shake(12.0)
					Effects.smoke_puff(get_parent(), global_position, 24, 16.0)
					for d in [-1, 1]:
						var w := spawn_projectile(Vector2(global_position.x + d * 40, floor_y), Vector2(d * 320.0, 0), 12, "wave")
						w.hits_world = false
						w.color = Color(0.4, 0.38, 0.45)
						w.lifetime = 2.5
					become_vulnerable(2.4)
		"summon":
			velocity = velocity.lerp(Vector2.ZERO, clampf(5.0 * delta, 0.0, 1.0))
			if attack_step == 0 and state_time >= 0.5:
				var count := 3 if phase2 else 2
				for i in count:
					var w := WISP_SCENE.instantiate()
					w.position = Vector2(randf_range(arena_left + 100.0, arena_right - 100.0), 160.0 + randf() * 80.0)
					get_parent().add_child(w)
					Effects.smoke_puff(get_parent(), w.position, 12, 10.0)
				_soot_left = 12 if phase2 else 8
				Sfx.play("roar", -8.0)
				next_step()
			elif attack_step == 1 and state_time >= 0.18:
				state_time = 0.0
				var x := randf_range(arena_left + 30.0, arena_right - 30.0)
				if _soot_left % 3 == 0 and player:
					x = player.global_position.x
				var b := spawn_projectile(Vector2(x, 40.0), Vector2(0, 260), 12, "soot", 9.0)
				b.hits_world = true
				_soot_left -= 1
				if _soot_left <= 0:
					next_step()
			elif attack_step == 2 and state_time >= 0.6:
				end_attack()


func _draw() -> void:
	# Linha de aviso do mergulho
	if state == State.ATTACK and attack_name == "dive" and attack_step == 1:
		var h := floor_y - global_position.y
		var a := 0.2 + 0.2 * sin(anim_t * 30.0)
		draw_rect(Rect2(-34, 0, 68, h), Color(0.7, 0.2, 0.9, a * 0.6))
		draw_rect(Rect2(-4, 0, 8, h), Color(0.9, 0.5, 1.0, a + 0.3))
	var coat := tint(Color(0.2, 0.17, 0.26))
	var coat_hi := tint(Color(0.34, 0.28, 0.42))
	var skin := tint(Color(0.88, 0.84, 0.82))
	var gold := Color(0.95, 0.75, 0.3)
	var eye := Color(0.85, 0.45, 1.0) if not phase2 else Color(1.0, 0.35, 0.2)
	glow_color = eye
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(facing, 1))
	if is_vulnerable():
		set_core_glow(Vector2(0, -30), 50.0, 1.2)
		# Caído: fraque rasgado, cartola tombada, bengala no chão
		Art.poly(self, PackedVector2Array([Vector2(-54, 0), Vector2(-34, -30), Vector2(-4, -44), Vector2(26, -36), Vector2(50, 0)]), coat)
		draw_colored_polygon(PackedVector2Array([Vector2(-30, -28), Vector2(-4, -40), Vector2(10, -36), Vector2(-10, -24)]), coat_hi)
		Art.circle(self, Vector2(0, -24), 11.0, Color(0.8, 0.4, 1.0))
		draw_circle(Vector2(0, -24), 6.0, Color(0.97, 0.9, 1.0))
		Art.circle(self, Vector2(32, -36), 10.0, skin)
		Art.circle(self, Vector2(36, -38), 3.0, gold)
		Art.rect(self, Rect2(-52, -18, 24, 16), Color(0.1, 0.09, 0.1))
		Art.limb(self, Vector2(-20, -4), Vector2(30, -2), 2.0, Color(0.15, 0.12, 0.12))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		draw_vulnerable_marks(Vector2(0, -72))
		return
	set_core_glow(Vector2(30, -70), 26.0, 0.9)
	var sway := sin(anim_t * 4.0) * 5.0
	# Pernas que se desfazem em fumaça
	for k in 6:
		var y := -6.0 - k * 6.0
		var r := 16.0 - k * 1.2 + sin(anim_t * 5.0 + k) * 2.0
		draw_circle(Vector2(sin(anim_t * 3.0 + k) * 4.0, y), r, Color(0.16, 0.13, 0.2, 0.55))
	# Fraque com caudas
	var tails := PackedVector2Array([Vector2(-20, -60), Vector2(-28 - sway, -14), Vector2(-14, -24), Vector2(-6, -40)])
	Art.poly(self, tails, coat.darkened(0.2))
	Art.poly(self, PackedVector2Array([Vector2(-20, -100), Vector2(20, -100), Vector2(22, -50), Vector2(12, -40), Vector2(-14, -40), Vector2(-22, -56)]), coat)
	draw_colored_polygon(PackedVector2Array([Vector2(-18, -98), Vector2(-10, -98), Vector2(-12, -44), Vector2(-20, -54)]), coat_hi)
	# Colete, plastrom e corrente de relógio
	Art.poly(self, PackedVector2Array([Vector2(-4, -100), Vector2(12, -100), Vector2(10, -50), Vector2(-2, -50)]), tint(Color(0.55, 0.15, 0.2)))
	Art.poly(self, PackedVector2Array([Vector2(-2, -102), Vector2(10, -102), Vector2(6, -88), Vector2(2, -88)]), Color(0.95, 0.94, 0.9))
	draw_polyline(PackedVector2Array([Vector2(0, -70), Vector2(6, -66), Vector2(10, -70)]), gold, 2.0)
	for k in 3:
		draw_rect(Rect2(3, -84 + k * 10, 2, 2), gold)
	# Rosto pálido, bigode e monóculo
	var face := Vector2(4, -112)
	Art.circle(self, face, 11.0, skin)
	draw_rect(Rect2(face + Vector2(-8, 6), Vector2(18, 4)), skin.darkened(0.12))
	Art.poly(self, PackedVector2Array([face + Vector2(-2, 3), face + Vector2(14, 1), face + Vector2(18, 6), face + Vector2(6, 5), face + Vector2(-4, 7)]), Color(0.25, 0.22, 0.24))
	draw_rect(Rect2(face + Vector2(-1, -3), Vector2(4, 3)), Art.OUTLINE)
	draw_rect(Rect2(face + Vector2(0, -2), Vector2(2, 1)), eye)
	Art.circle(self, face + Vector2(9, -2), 4.0, gold)
	draw_circle(face + Vector2(9, -2), 2.5, eye)
	draw_line(face + Vector2(9, 2), face + Vector2(6, 20), gold, 1.5)
	# Cartola alta
	Art.rect(self, Rect2(face + Vector2(-16, -14), Vector2(34, 5)), Color(0.08, 0.07, 0.09))
	Art.rect(self, Rect2(face + Vector2(-10, -46), Vector2(22, 33)), Color(0.1, 0.09, 0.11))
	draw_rect(Rect2(face + Vector2(-10, -20), Vector2(22, 4)), eye.darkened(0.3))
	draw_rect(Rect2(face + Vector2(-8, -44), Vector2(3, 22)), Color(0.24, 0.22, 0.28))
	Art.puff(self, face + Vector2(0, -48), anim_t * 1.2, 5, 0.6, Color(0.16, 0.13, 0.18))
	# Braços: luvas brancas e bengala de cristal
	var spread := 1.0 if (state == State.ATTACK and attack_name != "dive") else 0.3
	var back_hand := Vector2(-20 - 26 * spread, -60 - 30 * spread)
	Art.limb(self, Vector2(-16, -94), back_hand, 6.0, coat_hi)
	Art.circle(self, back_hand, 4.0, Color(0.95, 0.94, 0.9))
	var hand := Vector2(26 + 12 * spread, -66 - 20 * spread)
	Art.limb(self, Vector2(16, -94), hand, 6.0, coat_hi)
	Art.limb(self, hand + Vector2(0, -4), hand + Vector2(4, 50), 2.0, Color(0.12, 0.1, 0.1))
	Art.circle(self, hand + Vector2(0, -6), 5.0, eye)
	draw_rect(Rect2(hand + Vector2(-2, -9), Vector2(2, 2)), Color(1, 1, 1))
	Art.circle(self, hand, 4.0, Color(0.95, 0.94, 0.9))
	if spread > 0.5:
		draw_circle(back_hand, 9.0, Color(eye, 0.35))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
