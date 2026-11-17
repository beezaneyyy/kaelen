extends Node2D
## Respiradouro de vapor: alterna entre ligado (causa dano) e desligado.
## Pode ser atravessado com tempo certo, com o DASH ou com o ESCUDO.

const ON_TIME := 1.3
const OFF_TIME := 1.7
const HEIGHT := 112.0

var theme_id := 0
var _t := 0.0
var _area: DamageArea
var _particles: CPUParticles2D
var _was_on := false
var _glow: Sprite2D


func _ready() -> void:
	_t = fmod(position.x * 0.013, ON_TIME + OFF_TIME)
	_area = DamageArea.make_rect(Vector2(26, HEIGHT), Vector2(0, -HEIGHT / 2.0), 15)
	add_child(_area)
	_particles = CPUParticles2D.new()
	_particles.amount = 40
	_particles.lifetime = 0.5
	_particles.position = Vector2(0, -6)
	_particles.direction = Vector2.UP
	_particles.spread = 10.0
	_particles.initial_velocity_min = 200.0
	_particles.initial_velocity_max = 260.0
	_particles.gravity = Vector2.ZERO
	_particles.scale_amount_min = 5.0
	_particles.scale_amount_max = 10.0
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.95, 0.95, 0.92, 0.8))
	ramp.set_color(1, Color(0.8, 0.8, 0.8, 0.0))
	_particles.color_ramp = ramp
	_particles.scale_amount_min = 1.5
	_particles.scale_amount_max = 3.0
	Art.style_particles(_particles, false)
	add_child(_particles)
	_glow = Art.glow(16.0, Palette.EMBER, 1.0)
	_glow.position = Vector2(12, -18)
	add_child(_glow)


func _process(delta: float) -> void:
	_t = fmod(_t + delta, ON_TIME + OFF_TIME)
	var on := _t < ON_TIME
	_area.active = on
	_particles.emitting = on
	if on and not _was_on and _near_player():
		Sfx.play("steam", -10.0)
	_was_on = on
	queue_redraw()


func _near_player() -> bool:
	var p := get_tree().get_first_node_in_group("player") as Node2D
	return p != null and p.global_position.distance_to(global_position) < 500.0


func _draw() -> void:
	Art.rect(self, Rect2(-16, -8, 32, 8), Color(0.3, 0.29, 0.3))
	Art.rect(self, Rect2(-10, -14, 20, 6), Color(0.5, 0.26, 0.12))
	for i in 3:
		draw_rect(Rect2(-8 + i * 6, -13, 2, 4), Art.OUTLINE)
	var warn := _t > ON_TIME + OFF_TIME - 0.5
	var lit := _t < ON_TIME or (warn and int(_t * 12.0) % 2 == 0)
	var lamp := Color(1.0, 0.35, 0.1) if lit else Color(0.25, 0.1, 0.08)
	Art.circle(self, Vector2(12, -18), 3.0, lamp)
	_glow.visible = lit
