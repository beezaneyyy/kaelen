extends Area2D
## Checkpoint: lampiao que acende, salva a posicao e recupera a vida.

var theme_id := 0
var lit := false
var _light: PointLight2D
var _t := 0.0
var _glow: Sprite2D


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	var cs := CollisionShape2D.new()
	var s := RectangleShape2D.new()
	s.size = Vector2(40, 80)
	cs.shape = s
	cs.position = Vector2(0, -40)
	add_child(cs)
	_light = Effects.make_light(1.2, 3.5)
	_light.position = Vector2(0, -62)
	add_child(_light)
	if GameState.checkpoint != null and GameState.checkpoint.distance_to(global_position) < 4.0:
		lit = true
	_light.enabled = lit
	_glow = Art.glow(40.0, Color(1.0, 0.6, 0.25), 0.9)
	_glow.position = Vector2(0, -66)
	add_child(_glow)
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node) -> void:
	if lit or not body.is_in_group("player"):
		return
	lit = true
	_light.enabled = true
	GameState.checkpoint = global_position
	body.respawn_point = global_position
	body.heal_full()
	Sfx.play("checkpoint")
	Effects.burst(get_parent(), global_position + Vector2(0, -62), Palette.FLAME, 16, 120.0)
	var hud = get_tree().get_first_node_in_group("hud")
	if hud:
		hud.toast("Lampião aceso — fôlego recuperado")


func _process(delta: float) -> void:
	_t += delta
	if lit:
		_light.energy = 1.1 + sin(_t * 9.0) * 0.12
	queue_redraw()


func _draw() -> void:
	var iron := Color(0.25, 0.24, 0.26)
	Art.rect(self, Rect2(-10, -6, 20, 6), iron)
	Art.rect(self, Rect2(-3, -58, 6, 52), iron)
	draw_rect(Rect2(-2, -56, 2, 48), iron.lightened(0.25))
	Art.rect(self, Rect2(-8, -40, 16, 4), iron)
	# lanterna
	Art.rect(self, Rect2(-10, -76, 20, 20), iron)
	var flame := Color(1.0, 0.7, 0.25) if lit else Color(0.16, 0.15, 0.17)
	draw_rect(Rect2(-7, -73, 14, 14), flame)
	if lit:
		var f := 3.0 + sin(_t * 12.0)
		draw_rect(Rect2(-2, -68 - f, 4, 4 + f), Color(1, 0.97, 0.8))
	draw_line(Vector2(0, -76), Vector2(0, -56), iron, 2.0)
	Art.poly(self, PackedVector2Array([Vector2(-13, -76), Vector2(0, -86), Vector2(13, -76)]), iron.lightened(0.1))
	_glow.visible = lit
