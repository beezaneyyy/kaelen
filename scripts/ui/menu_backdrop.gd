extends Control
## Fundo animado em pixel art para o menu, a escolha final e os finais.
## mode: "city" (telhados de Londres) ou "palace" (Westminster ao amanhecer).
## Mostra Kaelen parado sobre um beiral, com o cachecol ao vento.

var mode := "city"
var show_kaelen := true


func _ready() -> void:
	UIStyle.full_rect(self)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var view := PixelView.new()
	add_child(view)
	var theme_id := 2 if mode == "city" else 3
	var bg := preload("res://scripts/levels/background.gd").new()
	bg.theme_id = theme_id
	view.world.add_child(bg)
	var fx := preload("res://scripts/levels/ambient_particles.gd").new()
	fx.theme_id = 0 if mode == "city" else 3
	view.world.add_child(fx)
	view.add_static_camera(Vector2(640, 360) if mode == "city" else Vector2(900, 360))
	if not show_kaelen:
		return
	# Beiral com Kaelen
	var rows := []
	for y in 23:
		var row := ".".repeat(40)
		if y >= 18:
			row = ".".repeat(29) + "#".repeat(11)
		rows.append(row)
	var tiles := preload("res://scripts/levels/tile_layer.gd").new()
	tiles.setup(rows, theme_id)
	view.world.add_child(tiles)
	var k: Player = preload("res://scenes/player/player.tscn").instantiate()
	k.position = Vector2(1080, 576)
	view.world.add_child(k)
	k.remove_from_group("player")
	k.camera.enabled = false
	k.set_physics_process(false)
	k.facing = -1
