class_name Boss
extends CharacterBody2D
## Base dos chefes: maquina de estados simples (INTRO, IDLE, ATTACK,
## VULNERABLE, HURT, DEAD), barra de vida e janela de vulnerabilidade.
##
## - Em IDLE o chefe recebe dano normal.
## - Em VULNERABLE (apos certos ataques) recebe DANO DOBRADO.
## - Em ATTACK/INTRO ele esta blindado (faiscas e som metalico).

signal hp_changed(hp: int, max_hp: int)
signal defeated

enum State { INTRO, IDLE, ATTACK, VULNERABLE, HURT, DEAD }

const HURT_TIME := 0.18

var boss_name := "Chefe"
var boss_title := ""
var last_words := ""
var ability_key := "dash"
var max_hp := 20
var hp := 20
var body_size := Vector2(60, 80)
var contact_damage := 15

var state := State.INTRO
var state_time := 0.0
var state_duration := 0.0
var resume_state := State.IDLE
var resume_remaining := 0.0
var attack_name := ""
var attack_step := 0
var last_attacks: Array[String] = []
var phase2 := false
var facing := -1
var flash := 0.0
var anim_t := 0.0

var player: Player
var contact: DamageArea
var arena_left := 64.0
var arena_right := 1216.0
var floor_y := 640.0
var glow_color := Palette.EMBER
var core_glow: Sprite2D
## Sprite pixel art do chefe (assets/sprites), definido em _setup().
var sprite_name := ""
var sprite: CharSprite
var _death_fx_t := 0.0
var _defeated_emitted := false


func _ready() -> void:
	add_to_group("boss")
	collision_layer = 4
	collision_mask = 1
	_setup()
	hp = max_hp
	var cs := CollisionShape2D.new()
	var s := RectangleShape2D.new()
	s.size = body_size
	cs.shape = s
	cs.position = Vector2(0, -body_size.y / 2.0)
	add_child(cs)
	contact = DamageArea.make_rect(body_size * 0.85, Vector2(0, -body_size.y / 2.0), contact_damage)
	add_child(contact)
	player = get_tree().get_first_node_in_group("player")
	z_index = 4
	if sprite_name != "":
		sprite = CharSprite.make(sprite_name)
		add_child(sprite)
	core_glow = Art.glow(40.0, glow_color, 1.0)
	add_child(core_glow)
	_enter(State.INTRO, 1.8)
	Sfx.play("roar")


## Configuracao da subclasse (nome, vida, tamanho).
func _setup() -> void:
	pass


func _idle_time() -> float:
	return 1.0


## Escolhe e inicia um ataque. Implementado pelas subclasses.
func _choose_attack() -> void:
	pass


func _attack_update(_delta: float) -> void:
	pass


func _idle_update(_delta: float) -> void:
	pass


func _vulnerable_update(_delta: float) -> void:
	pass


func _physics_process(delta: float) -> void:
	anim_t += delta
	state_time += delta
	flash = maxf(flash - delta, 0.0)
	match state:
		State.INTRO:
			_idle_update(delta)
			if state_time >= state_duration:
				_enter(State.IDLE, _idle_time())
		State.IDLE:
			_idle_update(delta)
			if state_time >= state_duration and _player_alive():
				attack_step = 0
				_choose_attack()
		State.ATTACK:
			_attack_update(delta)
		State.VULNERABLE:
			_vulnerable_update(delta)
			if state_time >= state_duration:
				_enter(State.IDLE, _idle_time())
		State.HURT:
			if resume_state == State.VULNERABLE:
				_vulnerable_update(delta)
			if state_time >= HURT_TIME:
				state = resume_state
				state_time = 0.0
				state_duration = resume_remaining
		State.DEAD:
			_dead_update(delta)
	_move(delta)
	contact.active = state in [State.IDLE, State.ATTACK, State.INTRO]
	if sprite:
		sprite.flash = 1.0 if flash > 0.0 else 0.0
	queue_redraw()


## Movimento fisico executado todo frame (gravidade, move_and_slide).
func _move(_delta: float) -> void:
	pass


func _enter(s: State, duration := 0.0) -> void:
	state = s
	state_time = 0.0
	state_duration = duration


func start_attack(attack: String) -> void:
	attack_name = attack
	attack_step = 0
	last_attacks.append(attack)
	if last_attacks.size() > 2:
		last_attacks.pop_front()
	_enter(State.ATTACK)


## Escolhe um ataque evitando repetir o mesmo tres vezes seguidas.
func pick(options: Array) -> String:
	var pool := options.duplicate()
	if last_attacks.size() == 2 and last_attacks[0] == last_attacks[1]:
		pool.erase(last_attacks[0])
	return pool[randi() % pool.size()]


func next_step() -> void:
	attack_step += 1
	state_time = 0.0


func become_vulnerable(duration: float) -> void:
	_enter(State.VULNERABLE, duration)
	Effects.smoke_puff(get_parent(), global_position + Vector2(0, -body_size.y), 12, 12.0)


func end_attack() -> void:
	_enter(State.IDLE, _idle_time())


func face_player() -> void:
	if player:
		facing = 1 if player.global_position.x > global_position.x else -1


func _player_alive() -> bool:
	return player != null and not player.dead


func is_vulnerable() -> bool:
	return state == State.VULNERABLE or (state == State.HURT and resume_state == State.VULNERABLE)


func take_damage(amount: int, from_pos: Vector2, _kind := "normal") -> void:
	if state == State.DEAD:
		return
	var effective := resume_state if state == State.HURT else state
	var hit_pos := global_position + Vector2(signf(from_pos.x - global_position.x) * body_size.x * 0.4, -body_size.y * 0.5)
	if effective != State.IDLE and effective != State.VULNERABLE:
		Sfx.play("clank", -4.0)
		Effects.burst(get_parent(), hit_pos, Palette.YELLOW, 8, 200.0, 0.3)
		return
	var dmg := amount * (2 if effective == State.VULNERABLE else 1)
	hp = maxi(hp - dmg, 0)
	hp_changed.emit(hp, max_hp)
	flash = 0.12
	Sfx.play("hit")
	Effects.burst(get_parent(), hit_pos, Palette.EMBER, 12, 220.0, 0.4)
	if hp <= 0:
		_die()
		return
	if not phase2 and hp <= max_hp / 2.0:
		phase2 = true
		_on_phase2()
	if state != State.HURT:
		resume_state = state
		resume_remaining = maxf(state_duration - state_time - HURT_TIME, 0.05)
		_enter(State.HURT)


func _on_phase2() -> void:
	Sfx.play("roar", 2.0)
	if player:
		player.shake(8.0)


func _die() -> void:
	_enter(State.DEAD)
	velocity = Vector2.ZERO
	contact.active = false
	Sfx.play("boss_die")
	Sfx.play_music("")
	get_tree().call_group("hostile", "queue_free")
	for e in get_tree().get_nodes_in_group("enemy"):
		e.die()


func _dead_update(delta: float) -> void:
	_death_fx_t -= delta
	if state_time < 2.2 and _death_fx_t <= 0.0:
		_death_fx_t = 0.15
		var p := global_position + Vector2(randf_range(-1, 1) * body_size.x * 0.6, -randf() * body_size.y)
		Effects.burst(get_parent(), p, Palette.FLAME, 14, 260.0)
		if player:
			player.shake(5.0)
	modulate.a = clampf(1.0 - (state_time - 1.6) / 0.8, 0.0, 1.0)
	if state_time >= 2.4 and not _defeated_emitted:
		_defeated_emitted = true
		defeated.emit()


func apply_gravity(delta: float, g := 1800.0) -> void:
	velocity.y = minf(velocity.y + g * delta, 1200.0)


func clamp_to_arena() -> void:
	global_position.x = clampf(global_position.x, arena_left + body_size.x / 2.0, arena_right - body_size.x / 2.0)


func spawn_projectile(pos: Vector2, vel: Vector2, dmg: int, style := "orb", radius := 9.0) -> Projectile:
	var b := Projectile.new()
	b.position = pos
	b.velocity = vel
	b.damage = dmg
	b.style = style
	b.radius = radius
	get_parent().add_child(b)
	return b


func tint(c: Color) -> Color:
	return Color(1, 1, 1) if flash > 0.0 else c


func draw_vulnerable_marks(center: Vector2) -> void:
	if not is_vulnerable():
		return
	for i in 3:
		var a := anim_t * 4.0 + i * TAU / 3.0
		var p := center + Vector2(cos(a) * 24.0, sin(a) * 7.0)
		draw_rect(Rect2(p - Vector2(3, 3), Vector2(6, 6)), Art.OUTLINE)
		draw_rect(Rect2(p - Vector2(2, 2), Vector2(4, 4)), Palette.YELLOW)


## Posiciona o brilho do nucleo (coordenadas locais ja espelhadas pelo facing).
func set_core_glow(local_pos: Vector2, radius: float, energy: float) -> void:
	core_glow.position = Vector2(local_pos.x * facing, local_pos.y)
	core_glow.scale = Vector2.ONE * (radius * 2.0 / 64.0)
	core_glow.modulate = Color(glow_color.r * energy, glow_color.g * energy, glow_color.b * energy, 1.0)
	core_glow.visible = state != State.DEAD or state_time < 1.6
