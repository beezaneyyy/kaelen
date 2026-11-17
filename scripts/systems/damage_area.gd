class_name DamageArea
extends Area2D
## Area reutilizavel que causa dano continuo ao jogador enquanto ele estiver
## sobreposto (o jogador possui invencibilidade temporaria apos ser atingido).

var damage := 10
var active := true


func _init() -> void:
	collision_layer = 0
	collision_mask = 2
	monitorable = false


static func make_rect(size: Vector2, offset: Vector2, dmg: int) -> DamageArea:
	var a := DamageArea.new()
	a.damage = dmg
	var shape := RectangleShape2D.new()
	shape.size = size
	var cs := CollisionShape2D.new()
	cs.shape = shape
	cs.position = offset
	a.add_child(cs)
	return a


func _physics_process(_delta: float) -> void:
	if not active:
		return
	for b in get_overlapping_bodies():
		if b.is_in_group("player"):
			b.take_damage(damage, global_position)
