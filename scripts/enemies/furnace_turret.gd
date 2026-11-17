extends Enemy
## Caldeira sentinela: estacionaria, dispara bolas de fogo em Kaelen.

const FIRE_INTERVAL := 2.4
const RANGE := 540.0
var _cd := 1.5
var _charging := 0.0
var _facing := -1
var _glow: Sprite2D


func _setup() -> void:
	max_hp = 4
	hp = max_hp
	body_size = Vector2(34, 40)


func _ready() -> void:
	body_size = Vector2(34, 40)
	super._ready()
	_glow = Art.glow(26.0, Palette.EMBER, 1.0)
	add_child(_glow)


func _physics_process(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 800.0 * delta)
	velocity.y = minf(velocity.y + 1400.0 * delta, 900.0)
	move_and_slide()
	var p := player_node()
	if p == null or p.dead:
		return
	_facing = 1 if p.global_position.x > global_position.x else -1
	var d := p.global_position.distance_to(global_position)
	if _charging > 0.0:
		_charging -= delta
		if _charging <= 0.0:
			_fire(p)
	else:
		_cd -= delta
		if _cd <= 0.0 and d < RANGE:
			_charging = 0.45
			_cd = FIRE_INTERVAL


func _fire(p: Node2D) -> void:
	var b := Projectile.new()
	var origin := global_position + Vector2(_facing * 18, -26)
	b.position = origin
	b.velocity = (p.global_position + Vector2(0, -22) - origin).normalized() * 270.0
	b.damage = 12
	b.radius = 8.0
	get_parent().add_child(b)
	Sfx.play("fire", -8.0)


func _draw() -> void:
	var body := flash_color(Color(0.5, 0.26, 0.12))
	var iron := flash_color(Color(0.3, 0.29, 0.3))
	var brass := Color(0.85, 0.62, 0.25)
	var charge := _charging > 0.0
	var heat := 1.0 if charge else 0.45 + 0.15 * sin(anim_t * 4.0)
	_glow.position = Vector2(_facing * 20, -26)
	_glow.modulate = Color(1.0 * heat, 0.5 * heat, 0.15 * heat, 1)
	Art.puff(self, Vector2(-6, -60), anim_t, 3, 1.0, Color(0.25, 0.22, 0.22))
	# pernas
	Art.limb(self, Vector2(-10, -8), Vector2(-14, 0), 3.0, iron)
	Art.limb(self, Vector2(10, -8), Vector2(14, 0), 3.0, iron)
	# caldeira com cúpula
	Art.cylinder(self, Rect2(-16, -42, 32, 36), body)
	Art.poly(self, PackedVector2Array([Vector2(-16, -42), Vector2(-10, -50), Vector2(10, -50), Vector2(16, -42)]), body.darkened(0.15))
	Art.cylinder(self, Rect2(-9, -60, 8, 12), iron)
	draw_rect(Rect2(-17, -30, 34, 3), Art.OUTLINE)
	Art.rivets(self, Vector2(-13, -29), Vector2(13, -29), 5, brass)
	# canhão / boca da fornalha
	var mx := _facing * 14.0
	Art.rect(self, Rect2(mx - 6 + _facing * 6, -32, 12, 12), iron)
	draw_rect(Rect2(mx - 4 + _facing * 8, -30, 8, 8), Color(1.0, 0.45, 0.1).lerp(Color(1, 0.95, 0.6), heat - 0.3))
	# manômetro
	Art.circle(self, Vector2(-_facing * 6, -16), 4.0, brass)
	draw_circle(Vector2(-_facing * 6, -16), 2.5, Color(0.9, 0.86, 0.75))
