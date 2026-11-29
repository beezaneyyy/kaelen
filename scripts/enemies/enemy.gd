class_name Enemy
extends CharacterBody2D
## Base dos inimigos simples: vida, dano por contato, feedback de dano e morte.

var max_hp := 2
var hp := 2
var contact_damage := 10
var body_size := Vector2(28, 20)
var flash := 0.0
var dead := false
var anim_t := 0.0
var contact: DamageArea
## Nome do sprite em assets/sprites (definido pela fase antes de entrar na cena).
var skin := ""
var sprite: CharSprite


func _ready() -> void:
	add_to_group("enemy")
	collision_layer = 4
	collision_mask = 1 | 8 | 32
	_setup()
	hp = max_hp
	anim_t = randf() * 10.0
	var cs := CollisionShape2D.new()
	var s := RectangleShape2D.new()
	s.size = body_size
	cs.shape = s
	cs.position = Vector2(0, -body_size.y / 2.0)
	add_child(cs)
	contact = DamageArea.make_rect(body_size, Vector2(0, -body_size.y / 2.0), contact_damage)
	add_child(contact)
	if skin != "":
		sprite = CharSprite.make(skin)
		add_child(sprite)


func _setup() -> void:
	pass


func _process(delta: float) -> void:
	anim_t += delta
	flash = maxf(flash - delta, 0.0)
	if sprite:
		sprite.flash = 1.0 if flash > 0.0 else 0.0
	queue_redraw()


func take_damage(amount: int, from_pos: Vector2, _kind := "normal") -> void:
	if dead:
		return
	hp -= amount
	flash = 0.12
	Sfx.play("hit", -4.0)
	velocity.x = signf(global_position.x - from_pos.x) * 220.0
	velocity.y = -120.0
	Effects.burst(get_parent(), global_position + Vector2(0, -body_size.y / 2.0), Palette.YELLOW, 6, 160.0, 0.3)
	if hp <= 0:
		die()


func die() -> void:
	dead = true
	Sfx.play("enemy_die", -4.0)
	Effects.burst(get_parent(), global_position + Vector2(0, -body_size.y / 2.0), Palette.EMBER, 16, 220.0)
	Effects.smoke_puff(get_parent(), global_position + Vector2(0, -body_size.y / 2.0))
	queue_free()


func player_node() -> Node2D:
	return get_tree().get_first_node_in_group("player") as Node2D


func flash_color(c: Color) -> Color:
	return Color(1, 1, 1) if flash > 0.0 else c
