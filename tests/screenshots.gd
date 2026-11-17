extends Node
## Gera capturas de tela de cada etapa (precisa de janela; nao use --headless).

const OUT := "user://screenshots/"
var is_runner := false


func _ready() -> void:
	if not is_runner:
		var r = get_script().new()
		r.is_runner = true
		r.process_mode = Node.PROCESS_MODE_ALWAYS
		get_tree().root.add_child.call_deferred(r)
		return
	_run.call_deferred()


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(OUT)
	img.save_png(OUT + name + ".png")
	print("saved ", ProjectSettings.globalize_path(OUT + name + ".png"))


func _wait(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _run() -> void:
	get_tree().change_scene_to_file(GameState.MENU_SCENE)
	await _wait(60)
	await _shot("00_menu")
	GameState.new_game()
	GameState.abilities = {"dash": true, "impact": true, "shield": true}
	for i in GameState.STAGES.size():
		GameState.go_to_stage(i)
		await _wait(75)
		if i == 0 or i == 1:
			await _shot("%02d_title" % (i + 1))
		await _wait(75)
		var p = get_tree().get_first_node_in_group("player")
		if i == 6 and p:
			p.global_position.x += 400
			p.shield_timer = 3.0
		elif p and i % 2 == 0:
			p.global_position.x += 900
		await _wait(40 if i % 2 == 0 else 90)
		await _shot("%02d_stage" % (i + 1))
	GameState.go_to_final_choice()
	await _wait(60)
	await _shot("08_choice")
	GameState.choose_ending("sacrifice")
	await _wait(150)
	await _shot("09_ending")
	get_tree().quit()
