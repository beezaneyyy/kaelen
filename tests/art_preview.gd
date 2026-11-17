extends Node2D
## Vitrine de arte: desenha personagens, inimigos e chefes lado a lado e
## salva uma captura (precisa de janela).

var view: PixelView


func _ready() -> void:
	view = PixelView.new()
	add_child(view)
	var w := view.world
	var bg := preload("res://scripts/levels/background.gd").new()
	bg.theme_id = int(OS.get_environment("PREVIEW_THEME")) if OS.get_environment("PREVIEW_THEME") != "" else 1
	w.add_child(bg)
	var floor_tiles := preload("res://scripts/levels/tile_layer.gd").new()
	var rows := []
	for y in 23:
		rows.append("#".repeat(40) if y in [10, 11, 20, 21, 22] else ".".repeat(40))
	floor_tiles.setup(rows, bg.theme_id)
	w.add_child(floor_tiles)
	view.add_static_camera()

	var anims := [["idle", 0.0], ["run", 0.1], ["jump", 0.0], ["attack", 0.0], ["dash", 0.0], ["impact", 0.0], ["shield", 0.0], ["hurt", 0.0]]
	for i in anims.size():
		var p: Player = preload("res://scenes/player/player.tscn").instantiate()
		p.position = Vector2(80 + i * 90, 320)
		w.add_child(p)
		p.camera.enabled = false
		p.set_physics_process(false)
		p.remove_from_group("player")
		var a: String = anims[i][0]
		p.anim = a
		if a == "attack":
			p.attack_timer = Player.ATTACK_TIME * 0.55
		elif a == "shield":
			p.anim = "idle"
			p.shield_timer = 2.0
		elif a == "impact":
			p.impact_timer = Player.IMPACT_TIME * 0.5
			p.impact_done = true
		if a == "run":
			p.anim_time = 0.1
	var enemies := ["rat", "wisp", "furnace_turret"]
	for i in enemies.size():
		var e: Node2D = load("res://scenes/enemies/%s.tscn" % enemies[i]).instantiate()
		e.position = Vector2(820 + i * 120, 320 - (40 if enemies[i] == "wisp" else 0))
		w.add_child(e)
		e.set_physics_process(false)
	var bosses := ["boss_furnace", "boss_pressure", "boss_smoke"]
	for i in bosses.size():
		for v in 2:
			var b: Boss = load("res://scenes/bosses/%s.tscn" % bosses[i]).instantiate()
			b.position = Vector2(110 + i * 420 + v * 190, 640)
			w.add_child(b)
			b.set_physics_process(false)
			if v == 1:
				b.state = Boss.State.VULNERABLE
				b.attack_name = "punch"
	await get_tree().create_timer(1.0).timeout
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(OS.get_environment("PREVIEW_OUT") if OS.get_environment("PREVIEW_OUT") != "" else "user://art_preview.png")
	get_tree().quit()
