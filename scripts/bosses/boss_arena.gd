class_name BossArena
extends LevelBase
## Arena de chefe: cria o chefe, liga a barra de vida no HUD e mostra a
## tela de vitoria quando ele e derrotado.

const VICTORY_SCENE := preload("res://scenes/ui/boss_victory.tscn")

var boss_scene: PackedScene
var boss: Boss


func _post_build() -> void:
	music = "boss"
	Sfx.play_music("boss")
	boss = boss_scene.instantiate()
	boss.position = boss_spawn
	boss.arena_left = TILE
	boss.arena_right = (width - 1) * TILE
	boss.floor_y = boss_spawn.y
	world.add_child(boss)
	hud.bind_boss(boss)
	boss.defeated.connect(_on_boss_defeated)
	player.control_locked = true
	get_tree().create_timer(1.6).timeout.connect(func(): player.control_locked = false)


func _on_boss_defeated() -> void:
	if player.dead:
		return
	GameState.unlock(boss.ability_key)
	player.heal_full()
	get_tree().create_timer(0.6).timeout.connect(_show_victory)


func _show_victory() -> void:
	var v = VICTORY_SCENE.instantiate()
	v.boss_name = boss.boss_name
	v.last_words = boss.last_words
	v.ability_key = boss.ability_key
	hud.add_child(v)
