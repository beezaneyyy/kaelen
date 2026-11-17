extends Area2D
## Saida da fase: elevador/porta que leva a proxima etapa.

var theme_id := 0
var _used := false
var _t := 0.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	var cs := CollisionShape2D.new()
	var s := RectangleShape2D.new()
	s.size = Vector2(40, 70)
	cs.shape = s
	cs.position = Vector2(0, -35)
	add_child(cs)
	var l := Effects.make_light(1.3, 4.0, Color(1.0, 0.8, 0.4))
	l.position = Vector2(0, -50)
	add_child(l)
	var g := Art.glow(70.0, Color(1.0, 0.7, 0.35), 0.7)
	g.position = Vector2(0, -40)
	add_child(g)
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node) -> void:
	if _used or not body.is_in_group("player") or body.dead:
		return
	_used = true
	body.control_locked = true
	Sfx.play("checkpoint")
	GameState.next_stage()


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var frame := Color(0.45, 0.24, 0.12) if theme_id != 3 else Color(0.62, 0.55, 0.45)
	var glow := 0.6 + 0.25 * sin(_t * 4.0)
	# moldura
	Art.rect(self, Rect2(-28, -88, 56, 88), frame)
	draw_rect(Rect2(-26, -86, 4, 84), frame.lightened(0.2))
	Art.rivets(self, Vector2(-24, -82), Vector2(24, -82), 6, Color(0.9, 0.7, 0.35))
	# passagem iluminada
	draw_rect(Rect2(-20, -80, 40, 80), Color(0.06, 0.04, 0.03))
	draw_rect(Rect2(-18, -78, 36, 78), Color(1.0, 0.72, 0.35, glow * 0.75))
	draw_rect(Rect2(-12, -78, 24, 78), Color(1.0, 0.88, 0.6, glow * 0.6))
	for i in 3:
		var y := -18.0 - i * 20.0 - fmod(_t * 30.0, 20.0)
		Art.poly(self, PackedVector2Array([Vector2(-7, y), Vector2(0, y - 8), Vector2(7, y)]), Color(1, 0.95, 0.75), Color(0.6, 0.3, 0.1))
	if theme_id == 3:
		Art.poly(self, PackedVector2Array([Vector2(-32, -88), Vector2(0, -124), Vector2(32, -88)]), frame)
		draw_circle(Vector2(0, -100), 6.0, Color(1, 0.85, 0.5))
