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
	sprite_name = "boss_whitmore"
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
					w.skin = "enemy_cultista"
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
	var eye := Color(0.85, 0.45, 1.0) if not phase2 else Color(1.0, 0.35, 0.2)
	glow_color = eye
	if is_vulnerable():
		# Caido no chao: corpo tombado, coracao de carvao exposto
		set_core_glow(Vector2(0, -24), 50.0, 1.2)
		sprite.pose(facing, Vector2(0, -4), -PI / 2.0 * facing, Vector2(0.9, 0.9))
		sprite.self_modulate = Color(0.8, 0.78, 0.8)
		Art.circle(self, Vector2(0, -24), 11.0, Color(0.8, 0.4, 1.0) if not phase2 else eye)
		draw_circle(Vector2(0, -24), 6.0, Color(0.97, 0.9, 1.0))
		draw_vulnerable_marks(Vector2(0, -72))
		return
	sprite.self_modulate = Color(1, 1, 1) if not phase2 else Color(1.15, 0.85, 0.85)
	var casting := state == State.ATTACK and attack_name != "dive"
	var hover := roundf(sin(anim_t * 2.0) * 2.0) * 2.0
	var rot := sin(anim_t * 1.5) * 0.03
	var sq := Vector2(1.0, 1.0)
	if casting:
		sq = Vector2(1.06, 1.04)
	if state == State.ATTACK and attack_name == "dive":
		sq = Vector2(0.9, 1.1)
	sprite.pose(facing, Vector2(0, -8 + hover), rot, sq)
	# brilho da bengala de cristal (mao estendida)
	set_core_glow(Vector2(52, -92 + hover), 26.0 if not casting else 40.0, 0.9 if not casting else 1.3)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(facing, 1))
	# Da cintura para baixo o corpo se desfaz em fumaca
	for k in 6:
		var y := -4.0 - k * 7.0
		var r := 22.0 - k * 2.0 + sin(anim_t * 5.0 + k) * 2.0
		draw_circle(Vector2(sin(anim_t * 3.0 + k) * 5.0, y), r, Color(0.1, 0.08, 0.1, 0.62 - k * 0.07))
	Art.puff(self, Vector2(-6, -150 + hover), anim_t * 1.2, 5, 0.6, Color(0.16, 0.13, 0.18))
	if casting:
		draw_circle(Vector2(52, -92 + hover), 12.0, Color(eye, 0.35))
		draw_circle(Vector2(52, -92 + hover), 5.0, Color(1, 0.95, 1, 0.9))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
