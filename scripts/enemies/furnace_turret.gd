extends Enemy
## Atirador estacionario (fanatico com tocha / soldado da nobreza com
## mosquete): mira e dispara projeteis em brasa em Kaelen.

const FIRE_INTERVAL := 2.4
const RANGE := 540.0
var _cd := 1.5
var _charging := 0.0
var _facing := -1
var _glow: Sprite2D


func _setup() -> void:
	if skin == "":
		skin = "enemy_fanatico"
	max_hp = 4
	body_size = Vector2(24, 52)


func _ready() -> void:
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
	var origin := global_position + _muzzle()
	b.position = origin
	b.velocity = (p.global_position + Vector2(0, -22) - origin).normalized() * 270.0
	b.damage = 12
	b.radius = 8.0
	get_parent().add_child(b)
	Sfx.play("fire", -8.0)


## Ponta da arma: tocha erguida (fanatico) ou cano do mosquete (soldado).
func _muzzle() -> Vector2:
	if skin == "enemy_soldado":
		return Vector2(_facing * 26, -36)
	return Vector2(_facing * 14, -54)


func _draw() -> void:
	var charge := _charging > 0.0
	var heat := 1.0 if charge else 0.45 + 0.15 * sin(anim_t * 4.0)
	_glow.position = _muzzle()
	_glow.modulate = Color(1.0 * heat, 0.4 * heat, 0.15 * heat, 1)
	var recoil := -2.0 * _facing if charge else 0.0
	sprite.pose(_facing, Vector2(recoil, 0), (-0.06 if charge else 0.0) * _facing, Vector2(1.0, 1.0 + sin(anim_t * 2.5) * 0.02))
	if charge:
		var m := _muzzle()
		var r := 4.0 + (0.45 - _charging) * 12.0
		draw_circle(m, r + 2.0, Color(1.0, 0.35, 0.1, 0.35))
		draw_circle(m, r, Color(1.0, 0.85, 0.5, 0.9))
