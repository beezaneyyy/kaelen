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
	sprite_name = "boss_alquimista"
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
	var brass := tint(Color(0.88, 0.66, 0.28))
	var steel := Color(0.7, 0.72, 0.76)
	var elixir := Color(0.45, 1.0, 0.45)
	var sq := Vector2(1.0, 1.0 + sin(anim_t * 2.2) * 0.02)
	var rot := 0.0
	if state == State.ATTACK and attack_name == "slam":
		if attack_step == 0:
			sq = Vector2(1.1, 0.88)
		elif not is_on_floor():
			sq = Vector2(0.92, 1.1)
	if state == State.ATTACK and attack_name == "punch":
		rot = 0.1 if attack_step > 0 else -0.08
	if is_vulnerable():
		sq = Vector2(1.08, 0.88)
		rot = -0.08
	sprite.pose(facing, Vector2.ZERO, rot * facing, sq)
	var top := -140.0 * sq.y
	# brilho: lanterna (frente) ou frasco rachado (vulneravel)
	if is_vulnerable():
		set_core_glow(Vector2(-22, top + 60), 50.0, 1.0)
	else:
		set_core_glow(Vector2(-30, -40), 30.0, 0.6)

	draw_set_transform(Vector2.ZERO, 0.0, Vector2(facing, 1))
	# Vapor verde escapando da mascara
	Art.puff(self, Vector2(-6, top + 8), anim_t * 1.3, 4, -1.0, Color(0.7, 0.95, 0.7))

	# Frasco exposto/rachado quando vulneravel
	if is_vulnerable():
		Art.circle(self, Vector2(-22, top + 60), 9.0, elixir)
		draw_circle(Vector2(-22, top + 60), 5.0, Color(0.9, 1, 0.9))
		Art.puff(self, Vector2(-22, top + 50), anim_t * 2.0, 4, 1.0, Color(0.6, 1.0, 0.6))

	# Bicos de vapor alquimico (aviso de jato alto/baixo)
	if state == State.ATTACK and attack_name == "steam" and attack_step == 1:
		var y := -74.0 if _volley_high else -18.0
		var r := 9.0 + sin(anim_t * 40.0) * 3.0
		Art.rect(self, Rect2(30, y - 5, 14, 10), brass.darkened(0.2))
		draw_circle(Vector2(56, y), r + 3.0, Color(elixir, 0.35))
		draw_circle(Vector2(56, y), r, Color(0.85, 1.0, 0.8, 0.85))

	# Braco-pistao: so aparece no soco (ou preso no chao)
	var arm_len := -1.0
	if state == State.ATTACK and attack_name == "punch":
		arm_len = 6.0 if attack_step == 0 else 20.0 + 200.0 * _punch_ext
	elif is_vulnerable() and attack_name == "punch":
		arm_len = 120.0
	if arm_len >= 0.0:
		var ay := -66.0
		Art.circle(self, Vector2(18, ay - 4), 9.0, brass)
		Art.rect(self, Rect2(22, ay - 5, arm_len, 10), steel)
		draw_rect(Rect2(22, ay - 5, arm_len, 3), steel.lightened(0.3))
		var fist := Rect2(22 + arm_len, ay - 12, 22, 24)
		Art.rect(self, fist, brass.darkened(0.1))
		draw_rect(Rect2(fist.position + Vector2(2, 2), Vector2(4, 20)), brass.lightened(0.2))
		Art.rivets(self, fist.position + Vector2(16, 4), fist.position + Vector2(16, 20), 3, Art.OUTLINE)

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_vulnerable_marks(Vector2(0, top - 20))
