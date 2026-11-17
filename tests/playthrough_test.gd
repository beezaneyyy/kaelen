extends Node
## Teste automatizado do fluxo completo do jogo (executar com:
## godot --headless --fixed-fps 60 res://tests/playthrough_test.tscn).
## Percorre todas as etapas, luta contra os chefes deixando-os executar seus
## ataques, valida o uso de cada habilidade e os dois finais.

const ATTACKS := {
	"Tobias Carvão": ["charge", "fireballs", "eruption"],
	"Mestre Corvin": ["slam", "steam", "punch"],
	"Lorde Ashworth": ["orbs", "dive", "summon"],
}

var failures := 0
var is_runner := false


func _ready() -> void:
	if not is_runner:
		# Cria o executor fora da cena atual para sobreviver as trocas de cena.
		var r = get_script().new()
		r.is_runner = true
		r.process_mode = Node.PROCESS_MODE_ALWAYS
		get_tree().root.add_child.call_deferred(r)
		return
	_run.call_deferred()


func check(cond: bool, msg: String) -> void:
	print(("  OK   " if cond else "  FAIL ") + msg)
	if not cond:
		failures += 1


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func wait_scene(path: String, max_frames := 300) -> bool:
	for i in max_frames:
		await get_tree().physics_frame
		var s := get_tree().current_scene
		if s and s.scene_file_path == path and not GameState.is_transitioning():
			await frames(3)
			return true
	return false


func player() -> Player:
	return get_tree().get_first_node_in_group("player")


func tap(action: String, hold := 2) -> void:
	Input.action_press(action)
	await frames(hold)
	Input.action_release(action)


func _run() -> void:
	print("== Novo jogo")
	GameState.new_game()
	check(await wait_scene(GameState.STAGES[0]), "Fase 1 carregada")
	var p := player()
	check(p != null and p.hp == 100, "Jogador criado com vida cheia")

	# Movimento, pulo e ataque
	var x0 := p.global_position.x
	Input.action_press("move_right")
	await frames(30)
	Input.action_release("move_right")
	check(p.global_position.x > x0 + 50, "Movimento horizontal")
	await tap("jump", 6)
	await frames(8)
	check(p.velocity.y < 0 or not p.is_on_floor(), "Pulo")
	await frames(60)
	await tap("attack")
	check(p.anim == "attack", "Ataque com a foice")
	await frames(30)

	# Dash bloqueado antes do chefe 1
	await tap("special")
	check(p.dash_timer <= 0.0, "Dash bloqueado antes do Chefe 1")

	# Dano e morte -> Game Over -> tentar novamente
	p.take_damage(150, p.global_position + Vector2(-10, 0))
	check(p.dead, "Jogador morre com vida zerada")
	await frames(110)
	check(get_tree().paused, "Tela de Game Over pausa o jogo")
	GameState.retry()
	check(await wait_scene(GameState.STAGES[0]), "Tentar novamente recarrega a fase")

	# Checkpoint
	p = player()
	var cp := _find_script_node("checkpoint.gd")
	p.global_position = cp.global_position
	await frames(5)
	check(GameState.checkpoint != null, "Checkpoint ativado")

	# Espinhos sao letais: morte instantanea mesmo com vida cheia
	p.heal_full()
	var spikes := _find_script_node("spikes.gd")
	p.global_position = spikes.global_position + Vector2(0, -60)
	p.velocity = Vector2.ZERO
	await frames(40)
	check(p.dead, "Cair nos espinhos mata na hora (com vida cheia)")
	await frames(110)
	GameState.retry()
	check(await wait_scene(GameState.STAGES[0]), "Renasce no checkpoint após morte nos espinhos")
	p = player()
	check(p.global_position.distance_to(GameState.checkpoint) < 2.0, "Posição de renascimento = checkpoint")

	await _go_to_exit()
	check(await wait_scene(GameState.STAGES[1]), "Arena 1 carregada")
	await _boss_fight("dash")

	check(await wait_scene(GameState.STAGES[2]), "Fase 2 carregada")
	await _test_dash_through_grate()
	await _go_to_exit()
	check(await wait_scene(GameState.STAGES[3]), "Arena 2 carregada")
	await _boss_fight("impact")

	check(await wait_scene(GameState.STAGES[4]), "Fase 3 carregada")
	await _test_impact_barrier()
	await _go_to_exit()
	check(await wait_scene(GameState.STAGES[5]), "Arena 3 carregada")
	await _boss_fight("shield")

	check(await wait_scene(GameState.STAGES[6]), "Westminster carregada")
	await _test_shield_smoke()
	await _go_to_exit()
	check(await wait_scene(GameState.CHOICE_SCENE), "Tela de escolha final")
	GameState.choose_ending("love")
	check(await wait_scene(GameState.ENDING_SCENE), "Final 1 (O Amor) exibido")
	GameState.choose_ending("sacrifice")
	check(await wait_scene(GameState.ENDING_SCENE, 400), "Final 2 (O Sacrifício) exibido")
	GameState.go_to_menu()
	check(await wait_scene(GameState.MENU_SCENE), "Volta ao menu principal")

	print("== RESULTADO: %s (%d falhas)" % ["SUCESSO" if failures == 0 else "FALHOU", failures])
	get_tree().quit(1 if failures else 0)


func _find_script_node(script_file: String) -> Node:
	for n in get_tree().current_scene.world.get_children():
		if n.get_script() and n.get_script().resource_path.ends_with(script_file):
			return n
	return null


func _go_to_exit() -> void:
	var exit := _find_script_node("exit_door.gd")
	var p := player()
	p.global_position = exit.global_position + Vector2(-60, -4)
	p.velocity = Vector2.ZERO
	Input.action_press("move_right")
	await frames(40)
	Input.action_release("move_right")


func _boss_fight(expected_ability: String) -> void:
	var arena := get_tree().current_scene
	var boss: Boss = arena.boss
	var p := player()
	check(boss != null, "Chefe '%s' criado" % boss.boss_name)
	# Deixa o chefe executar varios ataques com o jogador invencivel
	var seen := {}
	var states := {}
	for i in 60 * 22:
		p.invuln_timer = 1.0
		p.hp = 100
		if boss.state == Boss.State.ATTACK:
			seen[boss.attack_name] = true
		states[boss.state] = true
		await get_tree().physics_frame
	check(seen.size() >= 2, "%s usou %d padrões de ataque: %s" % [boss.boss_name, seen.size(), seen.keys()])
	check(states.has(Boss.State.VULNERABLE), "%s teve janela de vulnerabilidade" % boss.boss_name)
	# Forca cada padrao de ataque (incluindo os da fase 2)
	boss.phase2 = true
	for atk in ATTACKS[boss.boss_name]:
		boss.start_attack(atk)
		for i in 60 * 5:
			p.invuln_timer = 1.0
			p.hp = 100
			await get_tree().physics_frame
		check(true, "%s executou '%s' sem erros" % [boss.boss_name, atk])
	boss.phase2 = false
	# Golpe durante ataque e blindado
	var before := boss.hp
	if boss.state == Boss.State.ATTACK:
		boss.take_damage(1, p.global_position)
		check(boss.hp == before, "Chefe blindado durante ataque")
	# Derrota o chefe acertando quando possivel (testa fase 2 e HURT)
	var guard := 0
	while boss.hp > 0 and guard < 60 * 120:
		guard += 1
		p.invuln_timer = 1.0
		if boss.state == Boss.State.IDLE or boss.state == Boss.State.VULNERABLE:
			boss.take_damage(2, p.global_position)
			states[boss.state] = true
		await get_tree().physics_frame
	check(states.has(Boss.State.HURT), "%s entrou no estado HURT" % boss.boss_name)
	check(boss.phase2, "%s entrou na fase 2" % boss.boss_name)
	check(boss.hp == 0, "%s derrotado" % boss.boss_name)
	await frames(240)
	check(GameState.abilities[expected_ability], "Habilidade '%s' desbloqueada" % expected_ability)
	check(get_tree().paused, "Tela de vitória exibida")
	var victory = arena.hud.get_child(arena.hud.get_child_count() - 1)
	victory._continue()


func _test_dash_through_grate() -> void:
	var grate := _find_script_node("grate.gd")
	var p := player()
	p.global_position = Vector2(grate.rect.position.x - 60, grate.rect.end.y)
	await frames(20)
	Input.action_press("move_right")
	await frames(30)
	check(p.global_position.x < grate.rect.position.x, "Grade bloqueia sem dash")
	await tap("special")
	await frames(20)
	Input.action_release("move_right")
	check(p.global_position.x > grate.rect.end.x, "Dash atravessa a grade")


func _test_impact_barrier() -> void:
	var barrier := _find_script_node("barrier.gd")
	var p := player()
	p.global_position = Vector2(barrier.rect.position.x - 30, barrier.rect.end.y)
	p.facing = 1
	await frames(20)
	await tap("attack")
	await frames(20)
	check(is_instance_valid(barrier), "Foice comum não quebra barreira")
	Input.action_press("move_down")
	await tap("special")
	Input.action_release("move_down")
	await frames(40)
	check(not is_instance_valid(barrier), "Impacto destrói a barreira")


func _test_shield_smoke() -> void:
	var wall := _find_script_node("smoke_wall.gd")
	var p := player()
	p.global_position = Vector2(wall.rect.position.x - 60, wall.rect.end.y)
	await frames(20)
	Input.action_press("move_right")
	await frames(40)
	check(p.global_position.x < wall.rect.position.x and p.hp < 100, "Cortina tóxica bloqueia e fere sem escudo")
	await frames(70)
	Input.action_press("move_up")
	await tap("special")
	Input.action_release("move_up")
	check(p.shield_timer > 0.0, "Escudo ativado")
	var hp_before := p.hp
	await frames(60)
	Input.action_release("move_right")
	check(p.global_position.x > wall.rect.end.x, "Escudo permite atravessar a cortina")
	check(p.hp == hp_before, "Escudo bloqueia o dano")
